import SwiftUI

/// Full-screen overlay displayed when an incoming call is detected.
///
/// Shows giant accept/reject circles over a semi-transparent background so the map
/// remains partially visible. The system handles actual call accept/reject for
/// cellular calls; these buttons dismiss the overlay and notify the parent.
///
/// iOS limitation: CXCall does NOT expose caller info for cellular calls.
/// The overlay displays "Incoming Call" generically.
struct IncomingCallOverlay: View {
    let onAccept: () -> Void
    let onReject: () -> Void

    var body: some View {
        ZStack {
            // Semi-transparent background (map visible behind)
            Color.black.opacity(0.7)
                .ignoresSafeArea()

            VStack(spacing: 32) {
                Spacer()

                // Incoming call label
                Text("Incoming Call")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundStyle(.white)

                // Phone ring icon
                Image(systemName: "phone.ring.fill")
                    .font(.system(size: 60))
                    .foregroundStyle(.white)

                Spacer()

                // Accept / Reject buttons
                HStack(spacing: 48) {
                    // Reject button
                    Button(action: onReject) {
                        Image(systemName: "phone.down.fill")
                            .font(.system(size: 40))
                            .foregroundStyle(.white)
                            .frame(width: 100, height: 100)
                            .background(Circle().fill(.red))
                    }
                    .accessibilityLabel("Reject Call")

                    // Accept button
                    Button(action: onAccept) {
                        Image(systemName: "phone.fill")
                            .font(.system(size: 40))
                            .foregroundStyle(.white)
                            .frame(width: 100, height: 100)
                            .background(Circle().fill(.green))
                    }
                    .accessibilityLabel("Accept Call")
                }

                Spacer()
                    .frame(height: 80)
            }
        }
    }
}
