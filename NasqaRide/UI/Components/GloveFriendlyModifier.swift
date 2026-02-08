import SwiftUI

struct GloveFriendlyModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .frame(minWidth: NasqaTheme.minimumTouchTarget,
                   minHeight: NasqaTheme.minimumTouchTarget)
            .contentShape(Rectangle())
    }
}

extension View {
    func gloveFriendly() -> some View {
        modifier(GloveFriendlyModifier())
    }
}
