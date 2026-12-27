import CoreGraphics

struct TrayLayout: Equatable {
    static let height: CGFloat = 60
    static let gap: CGFloat = 24
    static let itemGap: CGFloat = 10

    let leadingFrame: CGRect
    let capsuleFrame: CGRect
    let trailingFrame: CGRect

    // First give up outer margins, then shrink the actions to preserve 44 pt targets.
    static func make(in bounds: CGRect, count: Int, leading: Bool, trailing: Bool, rtl: Bool) -> Self {
        let actions = CGFloat((leading ? 1 : 0) + (trailing ? 1 : 0))
        let minimum = CGFloat(count) * 44
        let allowance = max(0, bounds.width - minimum) / max(actions, 1)
        let gap = min(itemGap, max(0, allowance - 44))
        let diameter = min(height, max(0, allowance - gap))
        let stride = gap + diameter
        let central = max(0, bounds.width - actions * stride)
        let ideal: CGFloat = count == 2 ? 180 : 260
        let floorWidth = max(minimum, CGFloat(count) * 56)
        let width = min(central, ideal, max(floorWidth, central - 2 * Self.gap))
        let x = bounds.midX - (width + actions * stride) / 2
        let left = rtl ? trailing : leading
        let right = rtl ? leading : trailing
        let capsule = CGRect(x: x + (left ? stride : 0), y: bounds.midY - height / 2, width: width, height: height)
        let start = left ? CGRect(x: x, y: bounds.midY - diameter / 2, width: diameter, height: diameter) : .zero
        let end = right ? CGRect(x: capsule.maxX + gap, y: bounds.midY - diameter / 2,
                                 width: diameter, height: diameter) : .zero
        return Self(leadingFrame: rtl ? end : start, capsuleFrame: capsule, trailingFrame: rtl ? start : end)
    }

    static func segmentFrame(inCapsuleOfSize size: CGSize, index: Int, count: Int) -> CGRect {
        guard count > 0 else { return .zero }
        let width = size.width / CGFloat(count)
        return CGRect(x: CGFloat(index) * width, y: 0, width: width, height: size.height)
    }

    static func selectionIndicatorFrame(
        inCapsuleOfSize size: CGSize,
        index: Int,
        count: Int,
        inset outerInset: CGFloat = TrayStyle.selectionOuterInset,
        horizontalOutset: CGFloat = TrayStyle.selectionHorizontalOutset,
        constrainedToCapsule: Bool = true
    ) -> CGRect {
        let segment = segmentFrame(inCapsuleOfSize: size, index: index, count: count)
        guard !segment.isEmpty else { return .zero }
        let height = max(0, size.height - 2 * outerInset)
        let frame = CGRect(
            x: segment.minX - horizontalOutset,
            y: outerInset,
            width: max(0, segment.width + 2 * horizontalOutset),
            height: max(0, height)
        )
        guard constrainedToCapsule else { return frame }
        let restingBounds = CGRect(origin: .zero, size: size).insetBy(
            dx: max(0, outerInset),
            dy: 0
        )
        return frame.intersection(restingBounds)
    }

    static func selectionCornerRadius(forIndicatorHeight height: CGFloat) -> CGFloat {
        height / 2
    }

    static func tabIndex(atX x: CGFloat, inCapsuleOfWidth width: CGFloat, count: Int) -> Int {
        guard count > 0, width > 0 else { return 0 }
        let segment = width / CGFloat(count)
        return min(count - 1, max(0, Int(x / segment)))
    }
}
