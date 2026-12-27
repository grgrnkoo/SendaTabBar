import UIKit

/// The effect view must be a direct child of the glass container to participate in merging.
final class GlassSurface: UIVisualEffectView {
    private let wash = UIView()

    init() {
        let material: UIVisualEffect
        if #available(iOS 26, *) {
            let glass = UIGlassEffect(style: .regular)
            glass.isInteractive = true
            material = glass
        } else {
            material = UIBlurEffect(style: .systemThickMaterial)
        }
        super.init(effect: material)
        layer.cornerCurve = .circular
        if #available(iOS 26, *) {
            cornerConfiguration = .capsule()
            clipsToBounds = false
            contentView.clipsToBounds = false
        } else {
            clipsToBounds = true
        }
        // A plain layer gives the moving lens a backdrop inside the tray.
        wash.backgroundColor = UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor.tertiarySystemFill.resolvedColor(with: traits)
                : UIColor.white.withAlphaComponent(0.50)
        }
        wash.isUserInteractionEnabled = false
        contentView.addSubview(wash)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    override func layoutSubviews() {
        super.layoutSubviews()
        let radius = min(bounds.width, bounds.height) / 2
        layer.cornerRadius = radius
        wash.frame = contentView.bounds
        wash.layer.cornerRadius = radius
        if #unavailable(iOS 26) {
            layer.borderWidth = 1 / max(traitCollection.displayScale, 1)
            layer.borderColor = (traitCollection.userInterfaceStyle == .dark
                ? UIColor.white.withAlphaComponent(0.10)
                : UIColor.black.withAlphaComponent(0.06)).cgColor
        }
    }
}
