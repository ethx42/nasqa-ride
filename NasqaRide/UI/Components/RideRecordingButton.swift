import SwiftUI

struct RideRecordingButton: View {
    let isRecording: Bool
    let elapsedTime: TimeInterval
    let onToggle: () -> Void

    var body: some View {
        GloveButton(action: onToggle) {
            VStack(spacing: 4) {
                if isRecording {
                    Image(systemName: "stop.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.red)
                        .symbolEffect(.pulse)
                } else {
                    Image(systemName: "record.circle")
                        .font(.title2)
                        .foregroundStyle(.red)
                }

                if isRecording {
                    Text(formattedTime)
                        .font(.caption2)
                        .monospacedDigit()
                        .foregroundStyle(.primary)
                }
            }
        }
    }

    // MARK: - Time Formatting

    private var formattedTime: String {
        let totalSeconds = Int(elapsedTime)
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let seconds = totalSeconds % 60

        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%d:%02d", minutes, seconds)
        }
    }
}
