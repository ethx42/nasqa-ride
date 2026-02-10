import SwiftUI

struct ScreenLockOverlay: View {
    @Environment(ThemeManager.self) private var themeManager

    let onUnlock: () -> Void

    // MARK: - State

    @State private var progress: Double = 0
    @State private var isPressing: Bool = false
    @State private var unlockTriggered: Bool = false
    @State private var timer: Timer?

    // MARK: - Constants

    private enum Constants {
        static let unlockDuration: Double = 2.5 // seconds
        static let timerInterval: Double = 0.05 // 50ms tick
        static let ringDiameter: CGFloat = 100
        static let ringStrokeWidth: CGFloat = 6
        static let iconSize: CGFloat = 36
        static let titleSize: CGFloat = 24
    }

    var body: some View {
        ZStack {
            // Full-screen dimmed overlay
            Color.black.opacity(themeManager.isHighContrastEnabled ? 0.7 : 0.4)
                .ignoresSafeArea()

            // Center content
            VStack(spacing: 16) {
                // Circular progress ring with lock icon
                ZStack {
                    // Background ring
                    Circle()
                        .stroke(Color.white.opacity(0.3), lineWidth: Constants.ringStrokeWidth)
                        .frame(width: Constants.ringDiameter, height: Constants.ringDiameter)

                    // Progress ring
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(Color.white, style: StrokeStyle(
                            lineWidth: Constants.ringStrokeWidth,
                            lineCap: .round
                        ))
                        .frame(width: Constants.ringDiameter, height: Constants.ringDiameter)
                        .rotationEffect(.degrees(-90))
                        .animation(.linear(duration: Constants.timerInterval), value: progress)

                    // Lock icon
                    Image(systemName: "lock.fill")
                        .font(.system(size: Constants.iconSize))
                        .foregroundStyle(.white)
                }

                // LOCKED text
                Text("LOCKED")
                    .font(.system(size: Constants.titleSize, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)

                // Caption
                Text("Hold anywhere to unlock")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.7))
            }
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if !isPressing {
                        isPressing = true
                        startUnlockTimer()
                    }
                }
                .onEnded { _ in
                    isPressing = false
                    stopUnlockTimer()
                    if progress < 1.0 {
                        withAnimation(.easeOut(duration: 0.2)) {
                            progress = 0
                        }
                    }
                }
        )
        .allowsHitTesting(true)
        .sensoryFeedback(.success, trigger: unlockTriggered)
    }

    // MARK: - Timer

    private func startUnlockTimer() {
        timer?.invalidate()
        progress = 0
        timer = Timer.scheduledTimer(withTimeInterval: Constants.timerInterval, repeats: true) { _ in
            Task { @MainActor in
                progress += Constants.timerInterval / Constants.unlockDuration
                if progress >= 1.0 {
                    progress = 1.0
                    stopUnlockTimer()
                    unlockTriggered.toggle()
                    onUnlock()
                }
            }
        }
    }

    private func stopUnlockTimer() {
        timer?.invalidate()
        timer = nil
    }
}
