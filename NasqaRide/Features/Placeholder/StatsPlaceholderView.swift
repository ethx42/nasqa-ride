import SwiftUI

struct StatsPlaceholderView: View {
    var body: some View {
        ContentUnavailableView(
            "Ride Statistics",
            systemImage: "chart.bar.fill",
            description: Text("Track your rides and view statistics.\nComing in a future update.")
        )
    }
}
