import SwiftUI

/// #region agent log
private func _dbg(_ msg: String, h: String, _ data: [String: Any] = [:]) {
    let p: [String: Any] = ["timestamp": Int(Date().timeIntervalSince1970 * 1000), "message": msg, "hypothesisId": h, "data": data]
    guard let d = try? JSONSerialization.data(withJSONObject: p), let s = String(data: d, encoding: .utf8) else { return }
    print("[NASQA_DEBUG] \(s)")
}

// #endregion

struct MainTabView: View {
    @State private var selectedScreen: Int = 0 // Start on Map
    @Environment(LocationService.self) private var locationService
    @Environment(CallObserverService.self) private var callObserverService
    @Environment(ScreenLockService.self) private var screenLockService

    private let screenLabels = ["Map", "Music", "Calls", "Stats", "Settings"]
    private let screenIcons = ["map.fill", "music.note", "phone.fill", "chart.bar.fill", "gearshape.fill"]

    var body: some View {
        ZStack {
            // All interactive content — disabled when screen is locked
            Group {
                // Manual view switching — eliminates UIPageViewController
                // gesture conflicts that block edge swipes on physical devices
                Group {
                    switch selectedScreen {
                    case 0: MapScreenView()
                    case 1: MusicView()
                    case 2: CallsView()
                    case 3: StatsView()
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
                                    if value.translation.width > 50, selectedScreen > 0 {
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
                                    if value.translation.width < -50, selectedScreen < 4 {
                                        withAnimation {
                                            selectedScreen += 1
                                        }
                                    }
                                }
                        )
                }
                .zIndex(1)
                .allowsHitTesting(selectedScreen != 4) // Disable edge zones on Settings to allow NavigationStack back-swipe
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
                .zIndex(10) // Above all other gesture layers

                // Lock button — only visible on Map screen when unlocked
                if selectedScreen == 0, !screenLockService.isLocked {
                    VStack {
                        Spacer()
                        HStack {
                            Spacer()
                            GloveButton(action: { screenLockService.lock() }) {
                                Image(systemName: "lock.fill")
                                    .font(.title2)
                            }
                            .padding(.trailing, NasqaTheme.screenEdgeMargin)
                            .padding(.bottom, 100) // Above bottom controls, below recenter area
                        }
                    }
                    .zIndex(15) // Above page indicator, below call banner
                }

                // Active call banner (non-blocking, above content)
                if callObserverService.hasActiveCall {
                    VStack {
                        ActiveCallBanner(callStartTime: callObserverService.callStartTime)
                        Spacer()
                    }
                    .zIndex(50) // Above page indicator, below incoming overlay
                    .transition(.move(edge: .top))
                    .animation(.easeInOut(duration: 0.2), value: callObserverService.hasActiveCall)
                }
            }
            .allowsHitTesting(!screenLockService.isLocked)

            // Screen lock overlay — above all content, consumes all touches
            if screenLockService.isLocked {
                ScreenLockOverlay(onUnlock: { screenLockService.unlock() })
                    .zIndex(200)
                    .transition(.opacity)
                    .animation(.easeInOut(duration: 0.3), value: screenLockService.isLocked)
            }

            // Incoming call overlay — above lock overlay when locked
            if callObserverService.hasIncomingCall {
                IncomingCallOverlay(
                    onAccept: {
                        // System handles actual call acceptance
                        // Overlay dismisses naturally when call state changes
                    },
                    onReject: {
                        // System handles actual call rejection
                        // Overlay dismisses naturally when call state changes
                    }
                )
                .zIndex(screenLockService.isLocked ? 300 : 100)
                .transition(.opacity)
                .animation(.easeInOut(duration: 0.3), value: callObserverService.hasIncomingCall)
            }
        }
        .sensoryFeedback(.impact, trigger: screenLockService.hapticTrigger)
        .onChange(of: selectedScreen) { oldValue, newValue in
            // #region agent log
            _dbg("selectedScreen-CHANGED", h: "H6", ["old": oldValue, "new": newValue])
            // #endregion
        }
    }
}
