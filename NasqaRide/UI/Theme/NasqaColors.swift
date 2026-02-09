import SwiftUI

/// Color definitions that adapt to high-contrast mode for extreme lighting readability.
///
/// High-contrast mode uses opaque black backgrounds and pure white text for maximum
/// visibility in direct sunlight. Standard mode uses translucent system colors.
enum NasqaColors {
    // MARK: - HUD Colors

    /// Background for HUD overlays (navigation, recording, etc.).
    static func hudBackground(isHighContrast: Bool) -> Color {
        isHighContrast
            ? Color.black.opacity(0.9)
            : Color(.systemBackground).opacity(0.8)
    }

    /// Text color on HUD overlays.
    static func hudText(isHighContrast: Bool) -> Color {
        isHighContrast ? Color.white : Color.primary
    }

    // MARK: - Button Colors

    /// Background for interactive buttons.
    static func buttonBackground(isHighContrast: Bool) -> Color {
        isHighContrast ? Color.black : Color(.systemGray5)
    }

    /// Foreground (text/icon) for interactive buttons.
    static func buttonForeground(isHighContrast: Bool) -> Color {
        isHighContrast ? Color.white : Color.primary
    }

    // MARK: - Navigation

    /// Background for the navigation HUD (slightly more opaque than general HUD).
    static func navigationHUDBackground(isHighContrast: Bool) -> Color {
        isHighContrast
            ? Color.black.opacity(0.95)
            : Color(.systemBackground).opacity(0.85)
    }

    /// Width for route polyline overlay.
    static func routePolylineWidth(isHighContrast: Bool) -> CGFloat {
        isHighContrast ? 8 : 5
    }

    // MARK: - Borders

    /// Border color for UI elements (visible only in high-contrast mode).
    static func borderColor(isHighContrast: Bool) -> Color {
        isHighContrast ? Color.white.opacity(0.8) : Color.clear
    }
}

// MARK: - Night Mode View Modifier

extension View {
    /// Applies a red-tinted monochrome filter across the entire view hierarchy for
    /// night vision preservation. Forces dark color scheme and tints all content red
    /// to minimize pupil constriction while maintaining screen readability.
    ///
    /// Apply at the app root level so the red overlay covers safe area and all subviews.
    func nightModeFilter(isEnabled: Bool) -> some View {
        Group {
            if isEnabled {
                self
                    .preferredColorScheme(.dark)
                    .tint(.red)
                    .overlay {
                        Color.red
                            .blendMode(.color)
                            .opacity(0.5)
                            .allowsHitTesting(false)
                            .ignoresSafeArea()
                    }
                    .colorMultiply(Color(red: 1.0, green: 0.3, blue: 0.3))
            } else {
                self
            }
        }
    }
}
