import SwiftUI

struct ScreenHeaderView: View {
    let title: String
    let icon: String  // SF Symbol name

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title2)
            Text(title)
                .font(NasqaTypography.sectionHeader)
        }
        .padding(.horizontal, NasqaTheme.screenEdgeMargin)
    }
}
