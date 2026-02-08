import SwiftUI

struct GloveButton<Label: View>: View {
    let action: () -> Void
    @ViewBuilder let label: () -> Label

    var body: some View {
        Button(action: action) {
            label()
                .frame(minWidth: NasqaTheme.minimumTouchTarget,
                       minHeight: NasqaTheme.minimumTouchTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(GloveButtonStyle())
    }
}

struct GloveButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(NasqaTheme.buttonInternalPadding)
            .background(
                RoundedRectangle(cornerRadius: NasqaTheme.primaryButtonCornerRadius)
                    .fill(configuration.isPressed
                          ? Color.accentColor.opacity(0.3)
                          : Color(.systemGray5))
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .opacity(configuration.isPressed ? 0.9 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}
