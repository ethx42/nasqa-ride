import SwiftUI

struct MainTabView: View {
    @State private var selectedScreen: Int = 0  // Start on Map
    @Environment(LocationService.self) private var locationService

    private let screenLabels = ["Map", "Music", "Calls", "Stats", "Settings"]
    private let screenIcons = ["map.fill", "music.note", "phone.fill", "chart.bar.fill", "gearshape.fill"]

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
            .scrollDisabled(true)
            .ignoresSafeArea()

            // Edge swipe zones for navigation
            HStack(spacing: 0) {
                // Left edge swipe zone
                Color.white.opacity(0.001)
                    .frame(width: 60)
                    .gesture(
                        DragGesture(minimumDistance: 30)
                            .onEnded { value in
                                if value.translation.width > 50 && selectedScreen > 0 {
                                    withAnimation {
                                        selectedScreen -= 1
                                    }
                                }
                            }
                    )

                Spacer()

                // Right edge swipe zone
                Color.white.opacity(0.001)
                    .frame(width: 60)
                    .gesture(
                        DragGesture(minimumDistance: 30)
                            .onEnded { value in
                                if value.translation.width < -50 && selectedScreen < 4 {
                                    withAnimation {
                                        selectedScreen += 1
                                    }
                                }
                            }
                    )
            }
            .zIndex(1)
            .allowsHitTesting(true)

            // Custom glove-visible page indicator at top
            VStack {
                PageIndicatorView(
                    totalPages: 5,
                    currentPage: selectedScreen,
                    labels: screenLabels,
                    icons: screenIcons,
                    onPageSelected: { index in
                        withAnimation {
                            selectedScreen = index
                        }
                    }
                )
                .padding(.top, 8)
                Spacer()
            }
        }
    }
}
