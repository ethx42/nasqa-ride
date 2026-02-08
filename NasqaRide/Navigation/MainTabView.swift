import SwiftUI

struct MainTabView: View {
    @State private var selectedScreen: Int = 0  // Start on Map
    @Environment(LocationService.self) private var locationService

    private let screenLabels = ["Map", "Music", "Calls", "Stats", "Settings"]

    var body: some View {
        ZStack {
            TabView(selection: $selectedScreen) {
                MapScreenView()
                    .tag(0)

                MusicPlaceholderView()
                    .tag(1)

                CallsPlaceholderView()
                    .tag(2)

                StatsPlaceholderView()
                    .tag(3)

                SettingsView()
                    .tag(4)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .ignoresSafeArea()

            // Custom glove-visible page indicator at top
            VStack {
                PageIndicatorView(
                    totalPages: 5,
                    currentPage: selectedScreen,
                    labels: screenLabels
                )
                .padding(.top, 8)
                Spacer()
            }
        }
    }
}
