import SwiftUI

/// Compact banner displayed at the top of the screen during an active call.
///
/// Non-blocking -- 44pt height allows the map and other content to remain visible.
/// Extends into the status bar area for a native feel similar to iOS green call bar.
struct ActiveCallBanner: View {
    /// Call start time for elapsed duration display. Nil if unknown.
    var callStartTime: Date?

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "phone.fill")
                .font(.subheadline)

            Text("On Call")
                .font(.subheadline)
                .fontWeight(.semibold)

            if let callStartTime {
                Text(callStartTime, style: .timer)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .monospacedDigit()
            }
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity)
        .frame(height: 44)
        .background(
            UnevenRoundedRectangle(
                topLeadingRadius: 0,
                bottomLeadingRadius: 12,
                bottomTrailingRadius: 12,
                topTrailingRadius: 0
            )
            .fill(.green)
        )
        .ignoresSafeArea(edges: .top)
    }
}
