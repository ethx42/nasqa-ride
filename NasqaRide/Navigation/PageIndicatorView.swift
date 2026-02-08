import SwiftUI

struct PageIndicatorView: View {
    let totalPages: Int
    let currentPage: Int
    let labels: [String]
    var onPageSelected: ((Int) -> Void)?

    var body: some View {
        HStack(spacing: NasqaTheme.pageDotSpacing) {
            ForEach(0..<totalPages, id: \.self) { index in
                VStack(spacing: 4) {
                    Circle()
                        .fill(index == currentPage
                              ? Color.accentColor
                              : Color.gray.opacity(0.5))
                        .frame(width: NasqaTheme.pageDotSize,
                               height: NasqaTheme.pageDotSize)

                    if index == currentPage {
                        Text(labels[index])
                            .font(.caption2)
                            .fontWeight(.bold)
                    }
                }
                .frame(minWidth: NasqaTheme.minimumTouchTarget, minHeight: NasqaTheme.minimumTouchTarget)
                .contentShape(Rectangle())
                .onTapGesture {
                    onPageSelected?(index)
                }
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial, in: Capsule())
    }
}
