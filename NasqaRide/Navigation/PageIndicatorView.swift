import SwiftUI
import UIKit

struct PageIndicatorView: View {
    let totalPages: Int
    let currentPage: Int
    let labels: [String]
    var onPageSelected: ((Int) -> Void)?

    @State private var dragStartPage: Int?
    @State private var lastHapticPage: Int?
    @State private var hapticGenerator: UIImpactFeedbackGenerator?

    var body: some View {
        GeometryReader { geometry in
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
                        // No haptic feedback on tap
                        onPageSelected?(index)
                    }
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
            .background(.ultraThinMaterial, in: Capsule())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        // Initialize haptic generator on first drag
                        if dragStartPage == nil {
                            dragStartPage = currentPage
                            lastHapticPage = currentPage
                            hapticGenerator = UIImpactFeedbackGenerator(style: .light)
                            hapticGenerator?.prepare()
                        }

                        // Ultra-sensitive: 35pt per page (can go from first to last in ~175pt)
                        let dragDistance = value.translation.width
                        let pageWidth: CGFloat = 35
                        let pageOffset = Int(round(dragDistance / pageWidth))

                        let targetPage = (dragStartPage ?? currentPage) + pageOffset
                        let clampedPage = max(0, min(totalPages - 1, targetPage))

                        if clampedPage != currentPage {
                            onPageSelected?(clampedPage)

                            // Trigger haptic feedback only if page actually changed
                            if clampedPage != lastHapticPage {
                                hapticGenerator?.impactOccurred(intensity: 0.5)
                                lastHapticPage = clampedPage
                            }
                        }
                    }
                    .onEnded { _ in
                        dragStartPage = nil
                        lastHapticPage = nil
                        hapticGenerator = nil
                    }
            )
        }
        .frame(height: 60)
    }
}
