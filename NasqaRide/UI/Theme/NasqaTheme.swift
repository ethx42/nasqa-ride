import SwiftUI

enum NasqaTheme {
    // Touch targets
    static let minimumTouchTarget: CGFloat = 60 // ~20mm at @2x
    static let recommendedTouchTarget: CGFloat = 80 // ~21mm at @3x
    static let primaryButtonHeight: CGFloat = 56
    static let primaryButtonCornerRadius: CGFloat = 16

    // Spacing
    static let minimumInterElementSpacing: CGFloat = 16
    static let screenEdgeMargin: CGFloat = 16
    static let buttonInternalPadding: CGFloat = 12

    // Page indicator
    static let pageDotSize: CGFloat = 12
    static let pageDotSpacing: CGFloat = 16

    /// Lock button
    static let lockButtonSize: CGFloat = 60
}
