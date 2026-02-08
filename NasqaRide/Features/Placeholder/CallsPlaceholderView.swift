import SwiftUI

struct CallsPlaceholderView: View {
    var body: some View {
        ContentUnavailableView(
            "Call Management",
            systemImage: "phone.fill",
            description: Text("Manage calls with glove-friendly controls.\nComing in a future update.")
        )
    }
}
