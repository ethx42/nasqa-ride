import SwiftUI

// #region agent log
private func _dbg(_ msg: String, h: String, _ data: [String: Any] = [:]) {
    let p: [String: Any] = ["timestamp": Int(Date().timeIntervalSince1970 * 1000), "message": msg, "hypothesisId": h, "data": data]
    guard let d = try? JSONSerialization.data(withJSONObject: p), let s = String(data: d, encoding: .utf8) else { return }
    print("[NASQA_DEBUG] \(s)")
}
// #endregion

struct MainTabView: View {
    @State private var selectedScreen: Int = 0  // Start on Map
    @Environment(LocationService.self) private var locationService

    private let screenLabels = ["Map", "Music", "Calls", "Stats", "Settings"]
    private let screenIcons = ["map.fill", "music.note", "phone.fill", "chart.bar.fill", "gearshape.fill"]

    var body: some View {
        ZStack {
            // Manual view switching — eliminates UIPageViewController
            // gesture conflicts that block edge swipes on physical devices
            Group {
                switch selectedScreen {
                case 0: MapScreenView()
                case 1: MusicPlaceholderView()
                case 2: CallsPlaceholderView()
                case 3: StatsPlaceholderView()
                case 4: SettingsView()
                default: MapScreenView()
                }
            }
            .ignoresSafeArea()

            // Edge swipe zones for navigation
            HStack(spacing: 0) {
                // Left edge swipe zone
                Color.clear
                    .frame(width: 60)
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 30)
                            .onChanged { value in
                                // #region agent log
                                _dbg("left-edge-CHANGED", h: "H1", ["tx": Double(value.translation.width)])
                                // #endregion
                            }
                            .onEnded { value in
                                // #region agent log
                                _dbg("left-edge-ENDED", h: "H2", ["tx": Double(value.translation.width), "screen": selectedScreen])
                                // #endregion
                                if value.translation.width > 50 && selectedScreen > 0 {
                                    withAnimation {
                                        selectedScreen -= 1
                                    }
                                }
                            }
                    )

                Spacer()

                // Right edge swipe zone
                Color.clear
                    .frame(width: 60)
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 30)
                            .onChanged { value in
                                // #region agent log
                                _dbg("right-edge-CHANGED", h: "H1", ["tx": Double(value.translation.width)])
                                // #endregion
                            }
                            .onEnded { value in
                                // #region agent log
                                _dbg("right-edge-ENDED", h: "H2", ["tx": Double(value.translation.width), "screen": selectedScreen])
                                // #endregion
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
            .ignoresSafeArea()

            // Custom glove-visible page indicator (highest priority)
            PageIndicatorView(
                totalPages: 5,
                currentPage: selectedScreen,
                labels: screenLabels,
                icons: screenIcons,
                onPageSelected: { index in
                    // #region agent log
                    _dbg("onPageSelected", h: "H6", ["index": index, "current": selectedScreen])
                    // #endregion
                    withAnimation {
                        selectedScreen = index
                    }
                }
            )
            .zIndex(10)  // Above all other gesture layers
        }
        .onChange(of: selectedScreen) { oldValue, newValue in
            // #region agent log
            _dbg("selectedScreen-CHANGED", h: "H6", ["old": oldValue, "new": newValue])
            // #endregion
        }
    }
}
