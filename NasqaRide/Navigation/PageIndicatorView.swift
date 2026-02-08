import SwiftUI
import UIKit

struct PageIndicatorView: View {
    let totalPages: Int
    let currentPage: Int
    let labels: [String]
    var onPageSelected: ((Int) -> Void)?

    // Position persistence: portrait (true = bottom, false = top), landscape (true = right, false = left)
    @AppStorage("pageIndicatorPortraitBottom") private var isPortraitBottom: Bool = true
    @AppStorage("pageIndicatorLandscapeRight") private var isLandscapeRight: Bool = false

    @State private var dragStartPage: Int?
    @State private var lastHapticPage: Int?
    @State private var pageSwipeHaptic: UIImpactFeedbackGenerator?
    @State private var pillDragOffset: CGSize = .zero
    @State private var isDraggingPill: Bool = false

    var body: some View {
        GeometryReader { geometry in
            let isLandscape = geometry.size.width > geometry.size.height

            pillContent(isLandscape: isLandscape)
                .position(
                    x: xPosition(in: geometry, isLandscape: isLandscape),
                    y: yPosition(in: geometry, isLandscape: isLandscape)
                )
                .gesture(pillDragGesture(in: geometry, isLandscape: isLandscape))
        }
    }

    // MARK: - Pill Content

    @ViewBuilder
    private func pillContent(isLandscape: Bool) -> some View {
        Group {
            if isLandscape {
                // Landscape: Vertical pill (VStack of dots)
                VStack(spacing: 10) {
                    ForEach(0..<totalPages, id: \.self) { index in
                        HStack(spacing: 4) {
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
                        .frame(width: 55)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            onPageSelected?(index)
                        }
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 10)
            } else {
                // Portrait: Horizontal pill (HStack of dots)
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
            }
        }
        .background(pillBackground)
    }

    private var pillBackground: some View {
        Capsule()
            .fill(.ultraThinMaterial)
    }
me 
    // MARK: - Position Calculation

    private func xPosition(in geometry: GeometryProxy, isLandscape: Bool) -> CGFloat {
        if isLandscape {
            // Landscape: left or right edge
            let pillWidth: CGFloat = 70
            let edgeMargin: CGFloat = 16

            let baseX: CGFloat
            if isLandscapeRight {
                baseX = geometry.size.width - edgeMargin - (pillWidth / 2)
            } else {
                baseX = edgeMargin + (pillWidth / 2)
            }

            return baseX + pillDragOffset.width
        } else {
            // Portrait: centered horizontally
            return geometry.size.width / 2 + pillDragOffset.width
        }
    }

    private func yPosition(in geometry: GeometryProxy, isLandscape: Bool) -> CGFloat {
        if isLandscape {
            // Landscape: centered vertically
            return geometry.size.height / 2 + pillDragOffset.height
        } else {
            // Portrait: top or bottom
            let pillHeight: CGFloat = 45
            let edgeMargin: CGFloat = 16

            let baseY: CGFloat
            if isPortraitBottom {
                baseY = geometry.size.height - edgeMargin - (pillHeight / 2)
            } else {
                baseY = edgeMargin + (pillHeight / 2)
            }

            return baseY + pillDragOffset.height
        }
    }

    // MARK: - Gestures

    private func pillDragGesture(in geometry: GeometryProxy, isLandscape: Bool) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                if isLandscape {
                    handleLandscapeDrag(value: value)
                } else {
                    handlePortraitDrag(value: value)
                }
            }
            .onEnded { value in
                if isDraggingPill {
                    handlePillDragEnd(value: value, isLandscape: isLandscape)
                } else {
                    // Reset page swipe state
                    dragStartPage = nil
                    lastHapticPage = nil
                    pageSwipeHaptic = nil
                }
            }
    }

    // MARK: - Landscape Drag (horizontal pill drag, vertical page swipe)

    private func handleLandscapeDrag(value: DragGesture.Value) {
        let pillDragDistance = value.translation.width
        let pageSwipeDistance = value.translation.height

        // Mode detection: long horizontal drag = pill repositioning, vertical drag = page swipe
        if abs(pillDragDistance) > 80 && !isDraggingPill {
            // Enter pill dragging mode
            isDraggingPill = true
            pillDragOffset = value.translation

            // Medium haptic to signal mode switch
            let haptic = UIImpactFeedbackGenerator(style: .medium)
            haptic.impactOccurred()
        } else if isDraggingPill {
            // Continue pill dragging
            pillDragOffset = value.translation
        } else {
            // Page swipe mode (vertical swipe through vertical pill in landscape)
            handlePageSwipe(dragDistance: pageSwipeDistance)
        }
    }

    // MARK: - Portrait Drag (horizontal page swipe, vertical pill drag)

    private func handlePortraitDrag(value: DragGesture.Value) {
        let pillDragDistance = value.translation.height
        let pageSwipeDistance = value.translation.width

        // Mode detection: long vertical drag = pill repositioning, horizontal drag = page swipe
        if abs(pillDragDistance) > 80 && !isDraggingPill {
            // Enter pill dragging mode
            isDraggingPill = true
            pillDragOffset = value.translation

            // Medium haptic to signal mode switch
            let haptic = UIImpactFeedbackGenerator(style: .medium)
            haptic.impactOccurred()
        } else if isDraggingPill {
            // Continue pill dragging
            pillDragOffset = value.translation
        } else {
            // Page swipe mode (horizontal swipe in portrait)
            handlePageSwipe(dragDistance: pageSwipeDistance)
        }
    }

    // MARK: - Page Swipe Logic

    private func handlePageSwipe(dragDistance: CGFloat) {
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

    // MARK: - Pill Drag End

    private func handlePillDragEnd(value: DragGesture.Value, isLandscape: Bool) {
        let threshold: CGFloat = 100

        if isLandscape {
            // Landscape: snap left or right
            if abs(value.translation.width) > threshold {
                let dragRight = value.translation.width > 0
                let newPosition = dragRight

                if newPosition != isLandscapeRight {
                    isLandscapeRight = newPosition

                    // Strong snap haptic
                    let haptic = UIImpactFeedbackGenerator(style: .rigid)
                    haptic.impactOccurred(intensity: 1.0)
                }
            }
        } else {
            // Portrait: snap top or bottom
            if abs(value.translation.height) > threshold {
                let dragDown = value.translation.height > 0
                let newPosition = dragDown

                if newPosition != isPortraitBottom {
                    isPortraitBottom = newPosition

                    // Strong snap haptic
                    let haptic = UIImpactFeedbackGenerator(style: .rigid)
                    haptic.impactOccurred(intensity: 1.0)
                }
            }
        }

        // Reset pill drag
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
            pillDragOffset = .zero
        }
        isDraggingPill = false
    }
}
