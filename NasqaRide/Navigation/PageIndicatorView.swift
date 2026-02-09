import SwiftUI
import UIKit

struct PageIndicatorView: View {
    let totalPages: Int
    let currentPage: Int
    let labels: [String]
    let icons: [String]
    var onPageSelected: ((Int) -> Void)?

    // Position persistence: portrait (true = bottom, false = top), landscape (true = right, false = left)
    @AppStorage("pageIndicatorPortraitBottom") private var isPortraitBottom: Bool = true
    @AppStorage("pageIndicatorLandscapeRight") private var isLandscapeRight: Bool = false

    @State private var pillDragOffset: CGSize = .zero
    @State private var isDraggingPill: Bool = false
    @State private var isExpanded: Bool = false
    @State private var autoCollapseTask: Task<Void, Never>?

    var body: some View {
        GeometryReader { geometry in
            let isLandscape = geometry.size.width > geometry.size.height

            pillContent(isLandscape: isLandscape)
                .offset(pillDragOffset)
                .animation(.spring(response: 0.35, dampingFraction: 0.68), value: pillDragOffset)
                .position(
                    x: xPosition(in: geometry, isLandscape: isLandscape),
                    y: yPosition(in: geometry, isLandscape: isLandscape)
                )
                .animation(.bouncy(duration: 0.5), value: isPortraitBottom)
                .animation(.bouncy(duration: 0.5), value: isLandscapeRight)
        }
    }

    // MARK: - Pill Content

    @ViewBuilder
    private func pillContent(isLandscape: Bool) -> some View {
        Group {
            if isExpanded {
                expandedPill(isLandscape: isLandscape)
                    .transition(.scale.combined(with: .opacity))
            } else {
                collapsedCircle(isLandscape: isLandscape)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(.bouncy(duration: 0.4), value: isExpanded)
    }

    // MARK: - Collapsed Circle

    @ViewBuilder
    private func collapsedCircle(isLandscape: Bool) -> some View {
        ZStack {
            // Main icon centered (no glass effect here - background has it)
            Image(systemName: icons[currentPage])
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(Color.accentColor)

            // Chevron indicator at bottom
            VStack {
                Spacer()
                Image(systemName: "chevron.up")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.white.opacity(0.6))
                    .padding(.bottom, 6)
            }
        }
        .frame(width: 60, height: 60)
        .background(collapsedBackground)
        .contentShape(Circle())
        .gesture(
            DragGesture(minimumDistance: 5)
                .onChanged { value in
                    // If not dragging, treat as potential expand tap
                    if !isDraggingPill && abs(value.translation.width) < 10 && abs(value.translation.height) < 10 {
                        return
                    }

                    // Start pill drag
                    if !isDraggingPill {
                        isDraggingPill = true
                        let haptic = UIImpactFeedbackGenerator(style: .medium)
                        haptic.impactOccurred()
                        autoCollapseTask?.cancel()
                    }

                    pillDragOffset = value.translation
                }
                .onEnded { value in
                    // If was just a tap (minimal movement), expand instead
                    if !isDraggingPill {
                        expandPill()
                        return
                    }

                    isDraggingPill = false

                    let threshold: CGFloat = 100
                    let isLandscapeOrientation = value.translation.width != 0

                    if isLandscapeOrientation {
                        // Landscape: horizontal snap
                        if abs(value.translation.width) > threshold {
                            let newPosition = value.translation.width > 0

                            if newPosition != isLandscapeRight {
                                isLandscapeRight = newPosition

                                let haptic = UIImpactFeedbackGenerator(style: .rigid)
                                haptic.impactOccurred(intensity: 1.0)
                            }
                        }
                    } else {
                        // Portrait: vertical snap
                        if abs(value.translation.height) > threshold {
                            let newPosition = value.translation.height > 0

                            if newPosition != isPortraitBottom {
                                isPortraitBottom = newPosition

                                let haptic = UIImpactFeedbackGenerator(style: .rigid)
                                haptic.impactOccurred(intensity: 1.0)
                            }
                        }
                    }

                    withAnimation(.bouncy(duration: 0.5)) {
                        pillDragOffset = .zero
                    }
                }
        )
    }

    // MARK: - Expanded Pill

    @ViewBuilder
    private func expandedPill(isLandscape: Bool) -> some View {
        Group {
            if isLandscape {
                // Landscape: Vertical pill with handle on interior side
                VStack(spacing: 0) {
                    if isLandscapeRight {
                        // Right side: handle on left (toward interior)
                        dragHandle(isVertical: true)
                        dotsContent(isLandscape: true)
                    } else {
                        // Left side: handle on right (toward interior)
                        dotsContent(isLandscape: true)
                        dragHandle(isVertical: true)
                    }
                }
                .padding(12)
            } else {
                // Portrait: Horizontal pill with handle on interior side
                VStack(spacing: 0) {
                    if isPortraitBottom {
                        // Bottom: handle on top (toward interior)
                        dragHandle(isVertical: false)
                        dotsContent(isLandscape: false)
                    } else {
                        // Top: handle on bottom (toward interior)
                        dotsContent(isLandscape: false)
                        dragHandle(isVertical: false)
                    }
                }
                .padding(12)
            }
        }
        .background(expandedBackground)
    }

    // MARK: - Drag Handle (Grabber)

    private func dragHandle(isVertical: Bool) -> some View {
        RoundedRectangle(cornerRadius: 2.5)
            .fill(.white.opacity(0.5))
            .frame(
                width: isVertical ? 4 : 36,
                height: isVertical ? 36 : 4
            )
            .padding(isVertical ? .vertical : .horizontal, 8)
            .contentShape(Rectangle())
            .gesture(handleDragGesture(isLandscape: isVertical))
    }

    // MARK: - Collapse Handle (for collapsed state)

    private func collapseHandle(isLandscape: Bool) -> some View {
        RoundedRectangle(cornerRadius: 2.5)
            .fill(.white.opacity(0.5))
            .frame(
                width: isLandscape ? 4 : 36,
                height: isLandscape ? 36 : 4
            )
            .padding(isLandscape ? .vertical : .horizontal, 8)
            .contentShape(Rectangle())
            .gesture(handleDragGesture(isLandscape: isLandscape))
    }

    private func shouldShowHandleAbove(isLandscape: Bool) -> Bool {
        if isLandscape {
            return isLandscapeRight  // Right: handle on left (above in VStack)
        } else {
            return isPortraitBottom  // Bottom: handle on top (above in VStack)
        }
    }

    // MARK: - Dots Content (Interactive Glass)

    @ViewBuilder
    private func dotsContent(isLandscape: Bool) -> some View {
        if isLandscape {
            // Landscape: Vertical stack of dots
            VStack(spacing: 16) {
                ForEach(0..<totalPages, id: \.self) { index in
                    dotItem(index: index, isLandscape: true)
                }
            }
        } else {
            // Portrait: Horizontal stack of dots
            HStack(spacing: 16) {
                ForEach(0..<totalPages, id: \.self) { index in
                    dotItem(index: index, isLandscape: false)
                }
            }
        }
    }

    @ViewBuilder
    private func dotItem(index: Int, isLandscape: Bool) -> some View {
        let dotContent = Group {
            if isLandscape {
                HStack(spacing: 8) {
                    Image(systemName: icons[index])
                        .font(.system(size: 16, weight: index == currentPage ? .bold : .regular))
                        .foregroundStyle(index == currentPage ? Color.accentColor : Color.white.opacity(0.5))

                    Text(labels[index])
                        .font(.system(size: 11, weight: index == currentPage ? .bold : .semibold))
                        .foregroundStyle(index == currentPage ? .primary : .secondary)
                        .lineLimit(1)
                }
                .frame(minWidth: 60)
            } else {
                VStack(spacing: 4) {
                    Image(systemName: icons[index])
                        .font(.system(size: 16, weight: index == currentPage ? .bold : .regular))
                        .foregroundStyle(index == currentPage ? Color.accentColor : Color.white.opacity(0.5))

                    Text(labels[index])
                        .font(.system(size: 11, weight: index == currentPage ? .bold : .semibold))
                        .foregroundStyle(index == currentPage ? .primary : .secondary)
                        .lineLimit(1)
                }
                .frame(minWidth: 60)
            }
        }
        .frame(minWidth: NasqaTheme.minimumTouchTarget, minHeight: NasqaTheme.minimumTouchTarget)
        .contentShape(Rectangle())

        if #available(iOS 26.0, *) {
            dotContent
                .glassEffect(.regular.interactive())
                .onTapGesture {
                    let impact = UIImpactFeedbackGenerator(style: .light)
                    impact.impactOccurred()
                    onPageSelected?(index)
                    scheduleAutoCollapse()
                }
        } else {
            dotContent
                .onTapGesture {
                    let impact = UIImpactFeedbackGenerator(style: .light)
                    impact.impactOccurred()
                    onPageSelected?(index)
                    scheduleAutoCollapse()
                }
        }
    }

    // MARK: - Backgrounds

    private var collapsedBackground: some View {
        Group {
            if #available(iOS 26.0, *) {
                Circle()
                    .glassEffect(.regular)
            } else {
                Circle()
                    .fill(.ultraThinMaterial)
            }
        }
    }

    private var expandedBackground: some View {
        Group {
            if #available(iOS 26.0, *) {
                Capsule()
                    .glassEffect(.regular)
            } else {
                Capsule()
                    .fill(.ultraThinMaterial)
            }
        }
    }

    // MARK: - Position Calculation

    private func xPosition(in geometry: GeometryProxy, isLandscape: Bool) -> CGFloat {
        if isLandscape {
            // Landscape: left or right edge
            let pillWidth: CGFloat = isExpanded ? 100 : 60
            let edgeMargin: CGFloat = 20

            if isLandscapeRight {
                return geometry.size.width - edgeMargin - (pillWidth / 2)
            } else {
                return edgeMargin + (pillWidth / 2)
            }
        } else {
            // Portrait: centered horizontally
            return geometry.size.width / 2
        }
    }

    private func yPosition(in geometry: GeometryProxy, isLandscape: Bool) -> CGFloat {
        if isLandscape {
            // Landscape: centered vertically
            return geometry.size.height / 2
        } else {
            // Portrait: top or bottom
            let pillHeight: CGFloat = isExpanded ? 140 : 80
            let edgeMargin: CGFloat = 20

            if isPortraitBottom {
                return geometry.size.height - edgeMargin - (pillHeight / 2)
            } else {
                return edgeMargin + (pillHeight / 2)
            }
        }
    }

    // MARK: - Expand/Collapse Logic

    private func expandPill() {
        let impact = UIImpactFeedbackGenerator(style: .medium)
        impact.impactOccurred()

        withAnimation(.bouncy(duration: 0.4)) {
            isExpanded = true
        }

        scheduleAutoCollapse()
    }

    private func collapsePill() {
        withAnimation(.bouncy(duration: 0.4)) {
            isExpanded = false
        }

        autoCollapseTask?.cancel()
        autoCollapseTask = nil
    }

    private func scheduleAutoCollapse() {
        autoCollapseTask?.cancel()

        autoCollapseTask = Task {
            try? await Task.sleep(for: .seconds(3))

            if !Task.isCancelled {
                await MainActor.run {
                    collapsePill()
                }
            }
        }
    }

    // MARK: - Handle Drag Gesture

    private func handleDragGesture(isLandscape: Bool) -> some Gesture {
        DragGesture(minimumDistance: 5)
            .onChanged { value in
                if !isDraggingPill {
                    isDraggingPill = true
                    // Medium haptic to signal drag start
                    let haptic = UIImpactFeedbackGenerator(style: .medium)
                    haptic.impactOccurred()

                    // Cancel auto-collapse during drag
                    autoCollapseTask?.cancel()
                }

                // Update offset during drag
                pillDragOffset = value.translation
            }
            .onEnded { value in
                isDraggingPill = false

                // Determine snap based on drag distance and direction
                let threshold: CGFloat = 100

                if isLandscape {
                    // Landscape: horizontal snap (left/right)
                    if abs(value.translation.width) > threshold {
                        let newPosition = value.translation.width > 0

                        if newPosition != isLandscapeRight {
                            isLandscapeRight = newPosition

                            // Strong snap haptic
                            let haptic = UIImpactFeedbackGenerator(style: .rigid)
                            haptic.impactOccurred(intensity: 1.0)
                        }
                    }
                } else {
                    // Portrait: vertical snap (top/bottom)
                    if abs(value.translation.height) > threshold {
                        let newPosition = value.translation.height > 0

                        if newPosition != isPortraitBottom {
                            isPortraitBottom = newPosition

                            // Strong snap haptic
                            let haptic = UIImpactFeedbackGenerator(style: .rigid)
                            haptic.impactOccurred(intensity: 1.0)
                        }
                    }
                }

                // Animate back to resting position
                withAnimation(.bouncy(duration: 0.5)) {
                    pillDragOffset = .zero
                }

                // Resume auto-collapse if expanded
                if isExpanded {
                    scheduleAutoCollapse()
                }
            }
    }
}

