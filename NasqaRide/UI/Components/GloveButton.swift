import SwiftUI

struct GloveButton<Label: View>: View {
    @Environment(ThemeManager.self) private var themeManager

    let action: () -> Void
    @ViewBuilder let label: () -> Label

    var body: some View {
        Button(action: action) {
            label()
                .frame(minWidth: NasqaTheme.minimumTouchTarget,
                       minHeight: NasqaTheme.minimumTouchTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(GloveButtonStyle(isHighContrast: themeManager.isHighContrastEnabled))
    }
}

struct GloveButtonStyle: ButtonStyle {
    var isHighContrast: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(NasqaTheme.buttonInternalPadding)
            .background(
                RoundedRectangle(cornerRadius: NasqaTheme.primaryButtonCornerRadius)
                    .fill(configuration.isPressed
                        ? (isHighContrast ? Color.white.opacity(0.3) : Color.accentColor.opacity(0.3))
                        : NasqaColors.buttonBackground(isHighContrast: isHighContrast))
            )
            .overlay(
                RoundedRectangle(cornerRadius: NasqaTheme.primaryButtonCornerRadius)
                    .stroke(NasqaColors.borderColor(isHighContrast: isHighContrast), lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .opacity(configuration.isPressed ? 0.9 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}
