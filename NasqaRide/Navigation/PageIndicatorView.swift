import SwiftUI
import UIKit

struct PageIndicatorView: View {
    let totalPages: Int
    let currentPage: Int
    let labels: [String]
    var onPageSelected: ((Int) -> Void)?

    // Position persistence: true = right edge, false = left edge
    @AppStorage("pageIndicatorPosition") private var isOnRight: Bool = false

    @State private var dragStartPage: Int?
    @State private var lastHapticPage: Int?
    @State private var pageSwipeHaptic: UIImpactFeedbackGenerator?
    @State private var pillDragOffset: CGFloat = 0
    @State private var isDraggingPill: Bool = false

    var body: some View {
        GeometryReader { geometry in
            pillContent
                .position(
                    x: xPosition(in: geometry),
                    y: geometry.size.height / 2
                )
                .gesture(pillDragGesture(in: geometry))
        }
    }

    // MARK: - Pill Content

    @ViewBuilder
    private var pillContent: some View {
        HStack(spacing: 10) {
            ForEach(0..<totalPages, id: \.self) { index in
                VStack(spacing: 3) {
                    Circle()
                        .fill(index == currentPage
                              ? Color.accentColor
                              : Color.gray.opacity(0.5))
                        .frame(width: 8, height: 8)

                    Text(labels[index])
                        .font(.system(size: 9, weight: index == currentPage ? .bold : .regular))
                        .foregroundStyle(index == currentPage ? .primary : .secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .frame(width: 40)
                .contentShape(Rectangle())
                .onTapGesture {
                    onPageSelected?(index)
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(pillBackground)
    }

    @ViewBuilder
    private var pillBackground: some View {
        if #available(iOS 26.0, *) {
            Capsule()
                .glassEffect()
        } else {
            Capsule()
                .fill(.ultraThinMaterial)
        }
    }

    // MARK: - Position Calculation

    private func xPosition(in geometry: GeometryProxy) -> CGFloat {
        let pillWidth: CGFloat = 140  // Approximate width for 3 pages
        let edgeMargin: CGFloat = 16

        let baseX: CGFloat
        if isOnRight {
            baseX = geometry.size.width - edgeMargin - (pillWidth / 2)
        } else {
            baseX = edgeMargin + (pillWidth / 2)
        }

        return baseX + pillDragOffset
    }

    // MARK: - Gestures

    private func pillDragGesture(in geometry: GeometryProxy) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                let dragDistance = value.translation.width

                // Mode detection: long horizontal drag = pill repositioning, short drag = page swipe
                if abs(dragDistance) > 80 && !isDraggingPill {
                    // Enter pill dragging mode
                    isDraggingPill = true
                    pillDragOffset = dragDistance

                    // Medium haptic to signal mode switch
                    let haptic = UIImpactFeedbackGenerator(style: .medium)
                    haptic.impactOccurred()
                } else if isDraggingPill {
                    // Continue pill dragging
                    pillDragOffset = dragDistance
                } else {
                    // Page swipe mode (Instagram-style)
                    if dragStartPage == nil {
                        dragStartPage = currentPage
                        lastHapticPage = currentPage
                        pageSwipeHaptic = UIImpactFeedbackGenerator(style: .light)
                        pageSwipeHaptic?.prepare()
                    }

                    let pageWidth: CGFloat = 35
                    let pageOffset = Int(round(dragDistance / pageWidth))

                    let targetPage = (dragStartPage ?? currentPage) + pageOffset
                    let clampedPage = max(0, min(totalPages - 1, targetPage))

                    if clampedPage != currentPage {
                        onPageSelected?(clampedPage)

                        if clampedPage != lastHapticPage {
                            pageSwipeHaptic?.impactOccurred(intensity: 0.5)
                            lastHapticPage = clampedPage
                        }
                    }
                }
            }
            .onEnded { value in
                if isDraggingPill {
                    // Determine snap direction based on drag distance
                    let threshold: CGFloat = 100
                    if abs(value.translation.width) > threshold {
                        // Snap to new position
                        let dragDirection = value.translation.width > 0
                        let newPosition: Bool

                        if isOnRight {
                            // Currently on right: drag right does nothing, drag left moves to left
                            newPosition = dragDirection ? true : false
                        } else {
                            // Currently on left: drag left does nothing, drag right moves to right
                            newPosition = dragDirection ? true : false
                        }

                        // Only snap if position actually changed
                        if newPosition != isOnRight {
                            isOnRight = newPosition

                            // Strong snap haptic
                            let haptic = UIImpactFeedbackGenerator(style: .rigid)
                            haptic.impactOccurred(intensity: 1.0)
                        }
                    }

                    // Reset pill drag
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                        pillDragOffset = 0
                    }
                    isDraggingPill = false
                } else {
                    // Reset page swipe state
                    dragStartPage = nil
                    lastHapticPage = nil
                    pageSwipeHaptic = nil
                }
            }
    }
}
