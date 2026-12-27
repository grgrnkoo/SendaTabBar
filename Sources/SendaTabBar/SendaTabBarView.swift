import UIKit

/// Floating tab control. Give it the available width and use its intrinsic height.
public final class SendaTabBarView: UIView, UIGestureRecognizerDelegate {
    public static let height = TrayLayout.height
    public let items: [SendaTabItem]
    /// Called after a user changes tabs. Programmatic changes are silent.
    public var onSelect: ((Int) -> Void)?
    /// Called when the user taps the already selected destination.
    public var onReselect: ((Int) -> Void)?
    public var hapticsEnabled = true
    public var leadingAction: SendaTabAction? {
        didSet { updateAction(leadingAction, previous: oldValue, button: leadingButton, surface: leadingSurface) }
    }
    public var trailingAction: SendaTabAction? {
        didSet { updateAction(trailingAction, previous: oldValue, button: trailingButton, surface: trailingSurface) }
    }

    public override var intrinsicContentSize: CGSize {
        CGSize(width: UIView.noIntrinsicMetric, height: Self.height)
    }

    private var rtl: Bool { effectiveUserInterfaceLayoutDirection == .rightToLeft }
    private func mirrored(_ index: Int) -> Int { rtl ? items.count - 1 - index : index }
    private var layout: TrayLayout {
        TrayLayout.make(in: bounds, count: items.count, leading: leadingAction != nil,
                        trailing: trailingAction != nil, rtl: rtl)
    }

    public override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        let frames = layout
        return frames.capsuleFrame.contains(point) || frames.leadingFrame.contains(point)
            || frames.trailingFrame.contains(point)
    }

    private let leadingSurface = GlassSurface()
    private let capsuleSurface = GlassSurface()
    private let trailingSurface = GlassSurface()
    private let glassContainerView = UIVisualEffectView()

    private let restingIconsView = UIView()
    private let selectedIconsView = UIView()
    private let selectionMaskView = UIView()
    private var restingIcons: [Int: UIImageView] = [:]
    private var selectedIcons: [Int: UIImageView] = [:]

    private let restingPillView = UIView()
    private let indicatorView = UIVisualEffectView()
    private let leadingButton = UIButton(type: .system)
    private let trailingButton = UIButton(type: .system)
    private var tabButtons: [Int: UIButton] = [:]
    private var previousBoundsSize = CGSize.zero
    private var activeSelectionAnimations = 0
    private var isAnimatingSelection: Bool { activeSelectionAnimations > 0 }
    private var isDragging = false
    private var isTrackingFinger = false
    private var dragStartLocation = CGPoint.zero
    private var dragStartTimestamp: CFTimeInterval = 0
    private var didExceedDragThreshold = false
    private var dragInitialSelectedTab: Int?
    private var holdToken = 0
    private var isHoldCommitPending = false
    private var isFeedbackPending = false
    private var settleTargetX: CGFloat?
    private var settleAwaitsLift = false
    private var isIndicatorGlass = false
    private var morphReference: CGFloat = 0
    private var verticalSquash: CGFloat = 0
    private var horizontalStretch: CGFloat = 0
    private var edgeCompression: CGFloat = 0
    private var impact: CGFloat = 0
    private var impactTarget: CGFloat = 0
    private var isImpactArmed = false
    private var impactPeakSpeed: CGFloat = 0
    private var glassHeightProgress: CGFloat = 0
    private var lastDrawnX: CGFloat?
    private var drawnVelocity: CGFloat = 0
    private var lastLoopTimestamp: CFTimeInterval = 0
    private var flickVelocity: CGFloat = 0
    private var lastDragSample: (x: CGFloat, time: CFTimeInterval)?
    private var dragTargetX: CGFloat = 0
    private var lastFingerX: CGFloat = 0
    private var dragLink: CADisplayLink?
    private let dragRecognizer = UILongPressGestureRecognizer()
    private let selectionFeedback = UISelectionFeedbackGenerator()

    public private(set) var selectedIndex: Int

    public var isEnabled = true {
        didSet {
            guard oldValue != isEnabled else { return }
            ([leadingButton, trailingButton] + Array(tabButtons.values)).forEach {
                $0.isEnabled = isEnabled
            }
            dragRecognizer.isEnabled = isEnabled
        }
    }

    private var prefersReducedMotion: Bool { UIAccessibility.isReduceMotionEnabled }

    private var usesLegacyAppearance: Bool {
        if #available(iOS 26.0, *) {
            return false
        }
        return true
    }

    public init(items: [SendaTabItem], selectedIndex: Int = 0,
                leadingAction: SendaTabAction? = nil, trailingAction: SendaTabAction? = nil) {
        precondition((2...5).contains(items.count), "Supply two to five tab items.")
        self.items = items
        self.selectedIndex = items.indices.contains(selectedIndex) ? selectedIndex : 0
        self.leadingAction = leadingAction
        self.trailingAction = trailingAction
        super.init(frame: .zero)
        isOpaque = false
        tintAdjustmentMode = .normal

        if #available(iOS 26.0, *) {
            let container = UIGlassContainerEffect()
            container.spacing = TrayStyle.glassMergeSpacing
            glassContainerView.effect = container
            glassContainerView.clipsToBounds = false
            glassContainerView.contentView.clipsToBounds = false
        }
        addSubview(glassContainerView)

        let content = glassContainerView.contentView
        [leadingSurface, capsuleSurface, trailingSurface].forEach(content.addSubview)

        configureIndicator()
        content.addSubview(indicatorView)
        content.addSubview(restingPillView)

        for view in [restingIconsView, selectedIconsView] {
            view.isUserInteractionEnabled = false
            content.addSubview(view)
        }

        selectionMaskView.backgroundColor = .black
        selectionMaskView.layer.cornerCurve = .continuous
        // Both symbol weights stay still. A mask follows the lens between them.
        selectedIconsView.mask = selectionMaskView

        for tab in items.indices {
            restingIcons[tab] = addIcon(
                UIImage(systemName: items[tab].systemImage),
                weight: .regular,
                to: restingIconsView
            )
            selectedIcons[tab] = addIcon(
                UIImage(systemName: items[tab].selectedSystemImage),
                weight: .semibold,
                to: selectedIconsView
            )
        }

        leadingButton.addTarget(self, action: #selector(leadingPressed), for: .touchUpInside)
        trailingButton.addTarget(self, action: #selector(trailingPressed), for: .touchUpInside)
        leadingSurface.contentView.addSubview(leadingButton)
        trailingSurface.contentView.addSubview(trailingButton)
        updateAction(leadingAction, previous: nil, button: leadingButton, surface: leadingSurface)
        updateAction(trailingAction, previous: nil, button: trailingButton, surface: trailingSurface)

        for tab in items.indices {
            let button = UIButton(type: .system)
            button.tag = tab
            button.accessibilityLabel = items[tab].title
            button.accessibilityIdentifier = items[tab].systemImage
            button.accessibilityTraits.insert(.button)
            button.addTarget(self, action: #selector(tabPressed(_:)), for: .touchUpInside)
            addSubview(button)
            tabButtons[tab] = button
        }

        dragRecognizer.addTarget(self, action: #selector(handleDrag(_:)))
        dragRecognizer.minimumPressDuration = 0
        dragRecognizer.allowableMovement = .greatestFiniteMagnitude
        dragRecognizer.delegate = self
        addGestureRecognizer(dragRecognizer)

        updateSelectedTraits()
    }

    @available(*, unavailable)
    public required init?(coder: NSCoder) { nil }

    public override func didMoveToWindow() {
        super.didMoveToWindow()
        guard window == nil else { return }
        // A display link retains its target. An interrupted gesture may never get a release.
        cancelHoldCommit()
        stopMotionLoop()
        isDragging = false
        isTrackingFinger = false
        isFeedbackPending = false
        settleTargetX = nil
        isIndicatorGlass = false
        glassHeightProgress = 0
        morphReference = 0
        applyIndicatorMaterial()
        for view in [indicatorView, restingPillView, selectionMaskView, capsuleSurface, restingIconsView, selectedIconsView] {
            view.layer.removeAllAnimations()
            view.transform = .identity
        }
        resetDeformation()
        setNeedsLayout()
    }

    public override func layoutSubviews() {
        super.layoutSubviews()
        glassContainerView.frame = bounds
        let layout = self.layout
        place(leadingSurface, in: layout.leadingFrame)
        place(capsuleSurface, in: layout.capsuleFrame)
        place(trailingSurface, in: layout.trailingFrame)
        leadingButton.frame = leadingSurface.bounds
        trailingButton.frame = trailingSurface.bounds

        place(restingIconsView, in: layout.capsuleFrame)
        place(selectedIconsView, in: layout.capsuleFrame)

        for tab in items.indices {
            let segment = TrayLayout.segmentFrame(
                inCapsuleOfSize: layout.capsuleFrame.size,
                index: mirrored(tab),
                count: items.count
            )
            let selection = TrayLayout.selectionIndicatorFrame(
                inCapsuleOfSize: layout.capsuleFrame.size,
                index: mirrored(tab),
                count: items.count
            )
            let iconFrame = segment.offsetBy(dx: selection.midX - segment.midX, dy: 0)
            restingIcons[tab]?.frame = iconFrame
            selectedIcons[tab]?.frame = iconFrame
            tabButtons[tab]?.frame = segment.offsetBy(dx: layout.capsuleFrame.minX, dy: layout.capsuleFrame.minY)
        }

        let isMotionActive = isAnimatingSelection || isDragging || dragLink != nil
        let resting = selectionFrame(for: selectedIndex)
        if previousBoundsSize != bounds.size || !isMotionActive {
            setSelectionCenter(CGPoint(x: resting.midX, y: resting.midY))
            setSelectionSize(resting.size)
        }
        previousBoundsSize = bounds.size
    }

    /// Updates the visual selection without firing callbacks. Out-of-range indices are ignored.
    public func setSelectedIndex(_ tab: Int, animated: Bool) {
        guard items.indices.contains(tab), tab != selectedIndex else { return }
        selectedIndex = tab
        updateSelectedTraits()

        guard bounds.width > 0 else {
            setNeedsLayout()
            return
        }
        moveSelection(to: selectionFrame(for: tab), animated: animated)
    }

    // MARK: - Configuration

    private func configureIndicator() {
        restingPillView.isUserInteractionEnabled = false
        restingPillView.backgroundColor = TrayStyle.selectionFill
        restingPillView.layer.cornerCurve = .continuous
        restingPillView.clipsToBounds = true

        indicatorView.isUserInteractionEnabled = false
        indicatorView.layer.cornerCurve = .continuous
        indicatorView.clipsToBounds = false
        indicatorView.alpha = 0
        if #available(iOS 26.0, *) {
            indicatorView.cornerConfiguration = .capsule()
            let glass = UIGlassEffect(style: .clear)
            glass.tintColor = TrayStyle.selectionGlassTint
            indicatorView.effect = glass
        }
    }

    private func addIcon(_ image: UIImage?, weight: UIImage.SymbolWeight, to container: UIView) -> UIImageView {
        let view = UIImageView(
            image: image?.withConfiguration(
                UIImage.SymbolConfiguration(pointSize: TrayStyle.iconPointSize, weight: weight)
            )
        )
        view.tintColor = .label
        view.contentMode = .center
        view.isUserInteractionEnabled = false
        container.addSubview(view)
        return view
    }

    private func updateAction(_ action: SendaTabAction?, previous: SendaTabAction?,
                              button: UIButton, surface: GlassSurface) {
        surface.isHidden = action == nil
        if (previous == nil) != (action == nil) { setNeedsLayout() }
        guard let action, previous?.systemImage != action.systemImage || previous?.title != action.title else { return }
        let symbol = action.systemImage
        let accessibilityTitle = action.title
        var configuration = UIButton.Configuration.plain()
        configuration.image = UIImage(systemName: symbol)
        configuration.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(
            pointSize: TrayStyle.iconPointSize,
            weight: .medium
        )
        button.configuration = configuration
        button.tintColor = .label
        button.configurationUpdateHandler = { button in
            button.configuration?.baseForegroundColor = .label
        }
        button.accessibilityLabel = accessibilityTitle
        button.accessibilityIdentifier = symbol
        button.addTarget(self, action: #selector(legacyActionPressed(_:)), for: [.touchDown, .touchDragEnter])
        button.addTarget(
            self,
            action: #selector(legacyActionReleased(_:)),
            for: [.touchUpInside, .touchUpOutside, .touchCancel, .touchDragExit]
        )
    }

    private func updateSelectedTraits() {
        for (tab, button) in tabButtons {
            button.accessibilityTraits = tab == selectedIndex ? [.button, .selected] : [.button]
        }
    }

    // MARK: - Geometry

    private var capsuleFrame: CGRect { layout.capsuleFrame }

    private func place(_ view: UIView, in frame: CGRect) {
        view.bounds = CGRect(origin: .zero, size: frame.size)
        view.center = CGPoint(x: frame.midX, y: frame.midY)
    }

    private func selectionFrame(for tab: Int) -> CGRect {
        let capsule = capsuleFrame
        return TrayLayout.selectionIndicatorFrame(
            inCapsuleOfSize: capsule.size,
            index: mirrored(tab),
            count: items.count
        ).offsetBy(dx: capsule.minX, dy: capsule.minY)
    }

    private func setSelectionCenter(_ center: CGPoint) {
        indicatorView.center = center
        restingPillView.center = center
        selectionMaskView.center = selectedIconsView.convert(center, from: self)
    }

    private func setSelectionSize(_ size: CGSize) {
        let rect = CGRect(origin: .zero, size: size)
        indicatorView.bounds = rect
        selectionMaskView.bounds = rect

        let capsule = capsuleFrame
        let drawnCenterX = indicatorView.layer.presentation()?.position.x
            ?? indicatorView.center.x
        let availableHalfWidth = max(
            0,
            min(drawnCenterX - capsule.minX, capsule.maxX - drawnCenterX)
        )
        let restingSize = CGSize(
            width: min(size.width, availableHalfWidth * 2),
            height: min(size.height, capsule.height)
        )
        restingPillView.bounds = CGRect(origin: .zero, size: restingSize)

        selectionMaskView.layer.cornerRadius = TrayLayout.selectionCornerRadius(
            forIndicatorHeight: size.height
        )
        restingPillView.layer.cornerRadius = TrayLayout.selectionCornerRadius(
            forIndicatorHeight: restingSize.height
        )
    }

    private func restingSelectionSize() -> CGSize {
        selectionFrame(for: selectedIndex).size
    }

    private func grownSelectionSize() -> CGSize {
        let capsule = capsuleFrame
        return TrayLayout.selectionIndicatorFrame(
            inCapsuleOfSize: capsule.size,
            index: mirrored(selectedIndex),
            count: items.count,
            inset: TrayStyle.selectionGlassInset,
            horizontalOutset: TrayStyle.selectionGlassHorizontalOutset,
            constrainedToCapsule: false
        ).size
    }

    private func applyIndicatorSize() {
        let resting = restingSelectionSize()
        let grown = grownSelectionSize()
        let width = resting.width + (grown.width - resting.width) * glassHeightProgress
        let height = resting.height + (grown.height - resting.height) * glassHeightProgress
        let landingSquash = 1 - impact * TrayStyle.selectionImpactSquash
        let landingStretch = 1 + impact * TrayStyle.selectionImpactStretch
        let indicatorHeight = height * (1 - verticalSquash) * landingStretch
        var indicatorWidth = width
            * (1 + horizontalStretch)
            * (1 - edgeCompression)
            * landingSquash
        if edgeCompression > 0 {
            indicatorWidth = max(
                indicatorWidth,
                indicatorHeight * TrayStyle.selectionRubberBandMinimumAspectRatio
            )
        }
        setSelectionSize(CGSize(width: indicatorWidth, height: indicatorHeight))
    }

    private func rubberBand(_ distance: CGFloat, limit: CGFloat) -> CGFloat {
        guard distance > 0, limit > 0 else { return 0 }
        let resistance: CGFloat = 0.55
        return (1 - 1 / (distance * resistance / limit + 1)) * limit
    }

    private func clampedCenterX(_ x: CGFloat, in capsule: CGRect) -> CGFloat {
        let half = restingSelectionSize().width / 2
        guard capsule.width > 2 * half else { return capsule.midX }
        return min(max(x, capsule.minX + half), capsule.maxX - half)
    }

    private func tab(atX x: CGFloat, in capsule: CGRect) -> Int? {
        let count = items.count
        guard capsule.width > 0, count > 0 else { return nil }
        let local = x - capsule.minX
        let segment = capsule.width / CGFloat(count)
        let magnet = segment * TrayStyle.selectionTabMagnet
        let held = CGFloat(mirrored(selectedIndex)) * segment
        if local >= held - magnet, local <= held + segment + magnet {
            return selectedIndex
        }
        return mirrored(TrayLayout.tabIndex(
            atX: local,
            inCapsuleOfWidth: capsule.width,
            count: count
        ))
    }

    // MARK: - Indicator state

    private func setIndicatorGlass(_ isGlass: Bool) {
        var showsGlass = isGlass
        if #unavailable(iOS 26.0) {
            showsGlass = false
        }
        guard showsGlass != isIndicatorGlass else { return }
        isIndicatorGlass = showsGlass
        morphReference = showsGlass ? 0 : glassHeightProgress
        applyIndicatorMaterial()
    }

    // Tie the crossfade to the current lift so an interrupted spring stays continuous.
    private func applyIndicatorMaterial() {
        let fraction = TrayStyle.selectionMorphFraction
        let visible: CGFloat
        if isIndicatorGlass {
            visible = min(1, glassHeightProgress / fraction)
        } else if morphReference > 0.001 {
            let remaining = glassHeightProgress / morphReference
            visible = min(1, max(0, (remaining - (1 - fraction)) / fraction))
        } else {
            visible = 0
        }
        indicatorView.alpha = visible
        restingPillView.alpha = 1 - visible
    }

    private func settleIndicator() {
        settleTargetX = nil
        setIndicatorGlass(false)
    }

    private func moveSelection(to target: CGRect, animated: Bool) {
        let targetCenter = CGPoint(x: target.midX, y: target.midY)

        guard animated, window != nil, !prefersReducedMotion else {
            setSelectionCenter(targetCenter)
            setSelectionSize(target.size)
            return
        }

        setIndicatorGlass(true)
        springSelectionCenter(to: targetCenter)
    }

    private func springSelectionCenter(
        to center: CGPoint,
        initialVelocity: CGFloat = 0
    ) {
        guard !prefersReducedMotion else {
            settleTargetX = nil
            settleAwaitsLift = false
            setIndicatorGlass(false)
            UIView.performWithoutAnimation {
                self.setSelectionCenter(center)
                self.applyIndicatorSize()
            }
            return
        }

        var velocity = initialVelocity
        if indicatorView.layer.animation(forKey: "position") != nil {
            let drawn = indicatorView.layer.presentation()?.position.x ?? indicatorView.center.x
            for layer in [indicatorView.layer, restingPillView.layer, selectionMaskView.layer] {
                layer.removeAnimation(forKey: "position")
            }
            UIView.performWithoutAnimation {
                self.setSelectionCenter(CGPoint(x: drawn, y: self.indicatorView.center.y))
            }
            lastDrawnX = nil
            if velocity == 0 {
                velocity = handoverVelocity(drawnVelocity, to: center.x)
            }
        }
        settleTargetX = center.x
        settleAwaitsLift = abs(center.x - indicatorView.center.x)
            <= TrayStyle.selectionSettleDistance
        isImpactArmed = true
        startMotionLoop()
        activeSelectionAnimations += 1
        let duration = TrayStyle.selectionTravelDuration
        let damping = min(1, abs(velocity) / TrayStyle.selectionTravelDampingReference)
        let bounce = TrayStyle.selectionTravelBounce
            + (TrayStyle.selectionTravelThrowBounce
                - TrayStyle.selectionTravelBounce) * damping
        UIView.animate(
            springDuration: duration,
            bounce: bounce,
            initialSpringVelocity: velocity
        ) {
            self.setSelectionCenter(center)
        } completion: { _ in
            self.activeSelectionAnimations = max(0, self.activeSelectionAnimations - 1)
        }
    }

    // MARK: - Drag

    @objc private func handleDrag(_ recognizer: UILongPressGestureRecognizer) {
        let capsule = capsuleFrame
        guard capsule.width > 0 else { return }
        let location = recognizer.location(in: self)

        switch recognizer.state {
        case .began:
            isDragging = true
            dragInitialSelectedTab = selectedIndex
            dragStartLocation = location
            dragStartTimestamp = CACurrentMediaTime()
            didExceedDragThreshold = false
            lastFingerX = location.x
            flickVelocity = 0
            settleTargetX = nil
            lastDragSample = (location.x, CACurrentMediaTime())
            if hapticsEnabled { selectionFeedback.prepare() }
            if !prefersReducedMotion {
                setTrayInteracting(true)
                setIndicatorGlass(true)
                startMotionLoop()
            }

            if tab(atX: location.x, in: capsule) == selectedIndex {
                isTrackingFinger = false
                dragTargetX = edgeResistedCenterX(location.x, in: capsule).x
            } else {
                isTrackingFinger = false
                let landing = tab(atX: location.x, in: capsule).map { selectionFrame(for: $0).midX }
                springSelectionCenter(to: CGPoint(
                    x: landing ?? clampedCenterX(location.x, in: capsule),
                    y: indicatorView.center.y
                ))
                scheduleHoldCommit()
            }

        case .changed:
            lastFingerX = location.x
            updateDragMotion(atX: location.x)
            if !isTrackingFinger,
               hypot(location.x - dragStartLocation.x, location.y - dragStartLocation.y)
                   > TrayStyle.selectionDragThreshold {
                didExceedDragThreshold = true
                beginFingerTracking()
            }
            guard isTrackingFinger else { return }
            let resisted = edgeResistedCenterX(location.x, in: capsule)
            edgeCompression = resisted.compression
            dragTargetX = resisted.x
            if prefersReducedMotion {
                UIView.performWithoutAnimation {
                    self.setSelectionCenter(
                        CGPoint(x: resisted.x, y: self.indicatorView.center.y)
                    )
                }
            }

        case .ended, .cancelled, .failed:
            cancelHoldCommit()
            isDragging = false
            isTrackingFinger = false

            let velocity = recognizer.state == .ended ? releaseVelocity() : 0
            lastDragSample = nil

            if recognizer.state == .ended {
                // A tap targets the fingertip. A throw starts from the moving lens.
                let origin = didExceedDragThreshold
                    ? (indicatorView.layer.presentation()?.position.x ?? indicatorView.center.x)
                    : location.x
                let projected = origin + velocity * TrayStyle.selectionFlickProjection
                let landing = min(max(projected, capsule.minX), capsule.maxX)
                let resolved = tab(atX: landing, in: capsule)
                if let resolved {
                    let isSingleTap = !didExceedDragThreshold
                        && CACurrentMediaTime() - dragStartTimestamp
                            < TrayStyle.selectionHoldCommitDelay
                    commit(
                        resolved,
                        allowsReselection: isSingleTap && resolved == dragInitialSelectedTab
                    )
                }
            }
            dragInitialSelectedTab = nil

            let target = selectionFrame(for: selectedIndex)
            let isAlreadyTravellingHere = velocity == 0
                && indicatorView.layer.animation(forKey: "position") != nil
                && settleTargetX.map { abs($0 - target.midX) <= 0.5 } == true
            if !isAlreadyTravellingHere {
                springSelectionCenter(
                    to: CGPoint(x: target.midX, y: target.midY),
                    initialVelocity: handoverVelocity(velocity, to: target.midX)
                )
            }
            setTrayInteracting(false)

        default:
            break
        }
    }

    private func updateDragMotion(atX x: CGFloat) {
        let now = CACurrentMediaTime()
        defer { lastDragSample = (x, now) }
        guard let last = lastDragSample else { return }
        let elapsed = max(now - last.time, 1.0 / 240.0)
        let velocity = (x - last.x) / CGFloat(elapsed)
        let flick = TrayStyle.selectionFlickSmoothing
        flickVelocity = flickVelocity * (1 - flick) + velocity * flick
    }

    private func releaseVelocity() -> CGFloat {
        guard let last = lastDragSample,
              CACurrentMediaTime() - last.time <= TrayStyle.selectionFlickIdleTimeout
        else { return 0 }
        return flickVelocity
    }

    private func handoverVelocity(_ velocity: CGFloat, to targetX: CGFloat) -> CGFloat {
        let distance = targetX - indicatorView.center.x
        guard abs(distance) > 0.5 else { return 0 }
        let ceiling = TrayStyle.selectionFlickMaximumSpringVelocity
        return min(ceiling, max(-ceiling, velocity / distance))
    }

    // Pick up the presentation position before removing an interrupted flight.
    private func beginFingerTracking() {
        isTrackingFinger = true
        cancelHoldCommit()
        settleTargetX = nil
        let capsule = capsuleFrame
        let model = indicatorView.center.x
        let drawn = indicatorView.layer.presentation()?.position.x
        let isCredible = drawn.map { $0 > capsule.minX - 40 && $0 < capsule.maxX + 40 } ?? false
        let presented = clampedCenterX(isCredible ? (drawn ?? model) : model, in: capsule)
        for layer in [indicatorView.layer, restingPillView.layer, selectionMaskView.layer] {
            layer.removeAnimation(forKey: "position")
        }
        UIView.performWithoutAnimation {
            self.setSelectionCenter(CGPoint(x: presented, y: self.indicatorView.center.y))
        }
        dragTargetX = presented
        startMotionLoop()
    }

    private func eased(_ value: CGFloat, towards target: CGFloat, rising: CGFloat, falling: CGFloat) -> CGFloat {
        value + (target - value) * (target > value ? rising : falling)
    }

    private func startMotionLoop() {
        guard !prefersReducedMotion, dragLink == nil else { return }
        lastDrawnX = nil
        lastLoopTimestamp = 0
        let link = CADisplayLink(target: self, selector: #selector(stepMotion(_:)))
        link.add(to: .main, forMode: .common)
        dragLink = link
    }

    private func hasArrivedAtTarget(drawn: CGFloat?, speed: CGFloat) -> Bool {
        guard let target = settleTargetX else { return false }
        guard indicatorView.layer.animation(forKey: "position") != nil else { return true }
        guard let drawn else { return false }
        return abs(drawn - target) <= TrayStyle.selectionSettleDistance
            && speed <= TrayStyle.selectionSettleSpeed
    }

    private func stopMotionLoop() {
        dragLink?.invalidate()
        dragLink = nil
        lastDrawnX = nil
    }

    // Use actual elapsed time and the presentation layer velocity for both taps and drags.
    @objc private func stepMotion(_ link: CADisplayLink) {
        let nominal = max(link.targetTimestamp - link.timestamp, 1.0 / 240.0)
        let measured = lastLoopTimestamp > 0 ? link.timestamp - lastLoopTimestamp : nominal
        let elapsed = min(
            max(measured, 1.0 / 240.0),
            TrayStyle.selectionMaximumStepSeconds
        )
        let follow = CGFloat(1 - exp(-elapsed / TrayStyle.selectionFollowTimeConstant))
        let growthRiseEase = CGFloat(1 - exp(-elapsed / TrayStyle.selectionGrowthRiseTimeConstant))
        let growthFallEase = CGFloat(1 - exp(-elapsed / TrayStyle.selectionGrowthTimeConstant))
        let deformEase = CGFloat(1 - exp(-elapsed / TrayStyle.selectionDeformationTimeConstant))
        let releaseEase = CGFloat(
            1 - exp(-elapsed / TrayStyle.selectionDeformationReleaseTimeConstant)
        )

        if isTrackingFinger {
            let current = indicatorView.center.x
            let next = current + (dragTargetX - current) * follow
            UIView.performWithoutAnimation {
                self.setSelectionCenter(CGPoint(x: next, y: self.indicatorView.center.y))
            }
        }

        lastLoopTimestamp = link.timestamp

        let drawn = indicatorView.layer.presentation()?.position.x
        drawnVelocity = 0
        if let drawn, let last = lastDrawnX {
            let step = drawn - last
            let velocity = step / CGFloat(elapsed)
            if abs(velocity) <= TrayStyle.selectionMaximumSpeed {
                drawnVelocity = velocity
            }
        }
        lastDrawnX = drawn
        let speed = abs(drawnVelocity)

        let impactRise = CGFloat(
            1 - exp(-elapsed / TrayStyle.selectionImpactRiseTimeConstant)
        )
        let impactRelease = CGFloat(
            1 - exp(-elapsed / TrayStyle.selectionImpactReleaseTimeConstant)
        )
        if speed > TrayStyle.selectionSettleSpeed {
            impactPeakSpeed = max(impactPeakSpeed, speed)
        } else if !isDragging, isImpactArmed, impactPeakSpeed > 0 {
            impactTarget = min(1, impactPeakSpeed / TrayStyle.selectionDeformationReference)
            impactPeakSpeed = 0
            isImpactArmed = false
        }
        if isDragging {
            impactTarget = 0
            impact -= impact * impactRise
        } else {
            impactTarget -= impactTarget * impactRelease
            impact = eased(impact, towards: impactTarget, rising: impactRise, falling: impactRelease)
        }

        let hasArrived = hasArrivedAtTarget(drawn: drawn, speed: speed)
        if isFeedbackPending, hasArrived {
            isFeedbackPending = false
            if hapticsEnabled { selectionFeedback.selectionChanged() }
        }
        if isHoldCommitPending, isDragging, hasArrived {
            performHoldCommit()
        }
        if settleTargetX != nil, !isDragging, hasArrived,
           !settleAwaitsLift || glassHeightProgress >= TrayStyle.selectionSettleLift {
            settleIndicator()
        }

        let intensity = min(1, speed / TrayStyle.selectionDeformationReference)
        let stretchTarget = intensity * TrayStyle.selectionStretchGain
        let squashTarget = intensity * TrayStyle.selectionSquashGain
        horizontalStretch = eased(horizontalStretch, towards: stretchTarget, rising: deformEase, falling: releaseEase)
        verticalSquash = eased(verticalSquash, towards: squashTarget, rising: deformEase, falling: releaseEase)

        let growthTarget: CGFloat = isIndicatorGlass ? 1 : 0
        glassHeightProgress = eased(
            glassHeightProgress,
            towards: growthTarget,
            rising: growthRiseEase,
            falling: growthFallEase
        )
        if !isDragging {
            edgeCompression += (0 - edgeCompression) * releaseEase
        }

        UIView.performWithoutAnimation {
            self.applyIndicatorMaterial()
            self.applyIndicatorSize()
        }

        let isIdle = !isDragging
            && !isAnimatingSelection
            && speed < 1
            && glassHeightProgress < 0.001
            && abs(horizontalStretch) < 0.001
            && abs(verticalSquash) < 0.001
            && edgeCompression < 0.001
            && impact < 0.001
        guard isIdle else { return }
        glassHeightProgress = 0
        resetDeformation()
        UIView.performWithoutAnimation {
            self.applyIndicatorMaterial()
            self.applyIndicatorSize()
        }
        stopMotionLoop()
    }

    private func resetDeformation() {
        horizontalStretch = 0
        verticalSquash = 0
        edgeCompression = 0
        impact = 0
        impactTarget = 0
        impactPeakSpeed = 0
        isImpactArmed = false
    }

    private func setTrayInteracting(_ isInteracting: Bool) {
        guard !UIAccessibility.isReduceMotionEnabled else { return }
        let scale = TrayStyle.trayInteractionScale
        let transform = isInteracting
            ? CGAffineTransform(scaleX: scale, y: scale)
            : .identity
        UIView.animate(
            springDuration: TrayStyle.trayInteractionDuration,
            bounce: TrayStyle.trayInteractionBounce
        ) {
            let scaled: [UIView] = [
                self.capsuleSurface,
                self.restingIconsView,
                self.selectedIconsView,
                self.indicatorView,
                self.restingPillView
            ]
            for view in scaled {
                view.transform = transform
            }
        }
    }

    private func edgeResistedCenterX(_ x: CGFloat, in capsule: CGRect) -> (x: CGFloat, compression: CGFloat) {
        let width = restingSelectionSize().width
        guard capsule.width > width else { return (capsule.midX, 0) }
        let half = width / 2
        let minimum = capsule.minX + half
        let maximum = capsule.maxX - half

        let overshoot = x < minimum ? minimum - x : (x > maximum ? x - maximum : 0)
        guard overshoot > 0 else { return (x, 0) }

        let limit = TrayStyle.selectionRubberBandLimit
        let resisted = rubberBand(overshoot, limit: limit)
        let minimumWidth = min(
            width,
            restingSelectionSize().height
                * TrayStyle.selectionRubberBandMinimumAspectRatio
        )
        let maximumCompression = min(
            TrayStyle.selectionEdgeCompressionMaximum,
            max(0, 1 - minimumWidth / width)
        )
        let compression = (resisted / limit) * maximumCompression
        let compressedHalf = width * (1 - compression) / 2

        return x < minimum
            ? (max(capsule.minX + compressedHalf, minimum - resisted), compression)
            : (min(capsule.maxX - compressedHalf, maximum + resisted), compression)
    }

    private func scheduleHoldCommit() {
        holdToken &+= 1
        let token = holdToken
        DispatchQueue.main.asyncAfter(deadline: .now() + TrayStyle.selectionHoldCommitDelay) { [weak self] in
            guard let self, self.holdToken == token, self.isDragging else { return }
            if self.prefersReducedMotion { self.performHoldCommit() }
            else { self.isHoldCommitPending = true }
        }
    }

    private func cancelHoldCommit() {
        holdToken &+= 1
        isHoldCommitPending = false
    }

    private func performHoldCommit() {
        isHoldCommitPending = false
        let capsule = capsuleFrame
        guard let tab = tab(atX: lastFingerX, in: capsule) else { return }
        commit(tab, allowsReselection: false)
        let target = selectionFrame(for: tab)
        guard settleTargetX.map({ abs($0 - target.midX) > 0.5 }) ?? true else { return }
        springSelectionCenter(to: CGPoint(x: target.midX, y: target.midY))
    }

    private func commit(_ tab: Int, allowsReselection: Bool = true) {
        let isChange = tab != selectedIndex
        if isChange || allowsReselection {
            requestSelectionFeedback(for: tab)
        }
        guard isChange else {
            if allowsReselection {
                onReselect?(tab)
            }
            return
        }
        selectedIndex = tab
        updateSelectedTraits()
        onSelect?(tab)
    }

    // A flick commits on release. Its feedback waits for the indicator to land.
    private func requestSelectionFeedback(for tab: Int) {
        let destination = selectionFrame(for: tab).midX
        let drawn = indicatorView.layer.presentation()?.position.x ?? indicatorView.center.x
        guard !prefersReducedMotion,
              abs(drawn - destination) > TrayStyle.selectionSettleDistance else {
            if hapticsEnabled { selectionFeedback.selectionChanged() }
            return
        }
        isFeedbackPending = true
    }

    // MARK: - Actions

    @objc private func legacyActionPressed(_ sender: UIButton) {
        guard usesLegacyAppearance, !prefersReducedMotion,
              let surface = actionSurface(for: sender) else { return }
        UIView.animate(
            withDuration: TrayStyle.legacyActionPressDuration,
            delay: 0,
            options: [.beginFromCurrentState, .allowUserInteraction, .curveEaseOut]
        ) {
            let scale = TrayStyle.legacyActionPressedScale
            surface.transform = CGAffineTransform(scaleX: scale, y: scale)
        }
    }

    @objc private func legacyActionReleased(_ sender: UIButton) {
        guard usesLegacyAppearance, !prefersReducedMotion,
              let surface = actionSurface(for: sender) else { return }
        UIView.animate(
            springDuration: TrayStyle.legacyActionReleaseDuration,
            bounce: TrayStyle.legacyActionReleaseBounce
        ) {
            surface.transform = .identity
        }
    }

    private func actionSurface(for button: UIButton) -> GlassSurface? {
        if button === leadingButton { return leadingSurface }
        if button === trailingButton { return trailingSurface }
        return nil
    }

    @objc private func leadingPressed() { leadingAction?.perform() }
    @objc private func trailingPressed() { trailingAction?.perform() }

    @objc private func tabPressed(_ sender: UIButton) {
        let tab = sender.tag
        guard tab != selectedIndex else {
            onReselect?(tab)
            return
        }
        setSelectedIndex(tab, animated: true)
        onSelect?(tab)
    }

    public override func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
        guard isEnabled else { return false }
        return capsuleFrame.contains(recognizer.location(in: self))
    }
}
