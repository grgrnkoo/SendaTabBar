import UIKit

enum TrayStyle {
    static let glassMergeSpacing: CGFloat = 4
    static let selectionOuterInset: CGFloat = 4
    static let selectionHorizontalOutset: CGFloat = 4
    static let iconPointSize: CGFloat = 20
    static let legacyActionPressedScale: CGFloat = 1.08
    static let legacyActionPressDuration: TimeInterval = 0.12
    static let legacyActionReleaseDuration: TimeInterval = 0.28
    static let legacyActionReleaseBounce: CGFloat = 0.18
    static let selectionTravelDuration: TimeInterval = 0.34
    static let selectionTravelBounce: CGFloat = 0.08
    static let selectionTravelThrowBounce: CGFloat = 0.14
    static let selectionTravelDampingReference: CGFloat = 8
    static let selectionMorphFraction: CGFloat = 0.45
    static let selectionSettleDistance: CGFloat = 14
    static let selectionSettleSpeed: CGFloat = 20
    static let selectionSettleLift: CGFloat = 0.95
    static let selectionHoldCommitDelay: TimeInterval = 0.35
    static let selectionDragThreshold: CGFloat = 8
    static let selectionGlassInset: CGFloat = -6
    static let selectionGlassHorizontalOutset: CGFloat = 9
    static let selectionGrowthRiseTimeConstant: CFTimeInterval = 0.09
    static let selectionGrowthTimeConstant: CFTimeInterval = 0.12
    static let selectionDeformationReference: CGFloat = 1500
    static let selectionMaximumSpeed: CGFloat = 1500
    static let selectionMaximumStepSeconds: CFTimeInterval = 0.1
    static let selectionStretchGain: CGFloat = 0.16
    static let selectionSquashGain: CGFloat = 0.12
    static let selectionDeformationTimeConstant: CFTimeInterval = 0.07
    static let selectionDeformationReleaseTimeConstant: CFTimeInterval = 0.22
    static let selectionFlickSmoothing: CGFloat = 0.75
    static let selectionImpactSquash: CGFloat = 0.035
    static let selectionImpactStretch: CGFloat = 0.028
    static let selectionImpactRiseTimeConstant: CFTimeInterval = 0.04
    static let selectionImpactReleaseTimeConstant: CFTimeInterval = 0.28
    static let selectionRubberBandLimit: CGFloat = 26
    static let selectionEdgeCompressionMaximum: CGFloat = 0.26
    static let selectionRubberBandMinimumAspectRatio: CGFloat = 1.15
    static let selectionFlickProjection: CGFloat = 0.10
    static let selectionTabMagnet: CGFloat = 0.18
    static let selectionFlickIdleTimeout: CFTimeInterval = 0.08
    static let selectionFlickMaximumSpringVelocity: CGFloat = 14
    static let selectionFollowTimeConstant: CFTimeInterval = 0.015
    static let trayInteractionScale: CGFloat = 1.01
    static let trayInteractionDuration: TimeInterval = 0.28
    static let trayInteractionBounce: CGFloat = 0.08

    static let selectionGlassTint = UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(white: 0.06, alpha: 0.5) : UIColor.black.withAlphaComponent(0.06)
    }

    // The tray already filters its backdrop. A second material would flatten the colors.
    static let selectionFill = UIColor { traits in
        let highContrast = traits.accessibilityContrast == .high
        return traits.userInterfaceStyle == .dark
            ? UIColor.white.withAlphaComponent(highContrast ? 0.24 : 0.14)
            : UIColor.black.withAlphaComponent(highContrast ? 0.16 : 0.08)
    }
}
