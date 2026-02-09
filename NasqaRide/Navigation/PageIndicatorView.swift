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

    // MARK: - Layout Constants

    private enum Layout {
        static let collapsedSize: CGFloat = 60
        static let edgeMargin: CGFloat = 20
        static let dragThreshold: CGFloat = 100
        static let dragMinimumDistance: CGFloat = 5

        enum IconSize {
            static let collapsedIcon: CGFloat = 28
            static let expandedIcon: CGFloat = 16
            static let chevron: CGFloat = 10
            static let label: CGFloat = 11
        }

        enum Spacing {
            static let dots: CGFloat = 16
            static let dotIcon: CGFloat = 8
            static let dotLabel: CGFloat = 4
        }

        enum HandleSize {
            static let width: CGFloat = 4
            static let height: CGFloat = 36
            static let cornerRadius: CGFloat = 2.5
        }
    }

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
                .font(.system(size: Layout.IconSize.collapsedIcon, weight: .semibold))
                .foregroundStyle(Color.accentColor)

            // Chevron indicator at bottom
            VStack {
                Spacer()
                Image(systemName: "chevron.up")
                    .font(.system(size: Layout.IconSize.chevron, weight: .bold))
                    .foregroundStyle(.white.opacity(0.6))
                    .padding(.bottom, 6)
            }
        }
        .frame(width: Layout.collapsedSize, height: Layout.collapsedSize)
        .background(collapsedBackground)
        .contentShape(Circle())
        .onTapGesture {
            if !isDraggingPill {
                expandPill()
            }
        }
        .gesture(handleDragGesture(isLandscape: isLandscape))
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
        RoundedRectangle(cornerRadius: Layout.HandleSize.cornerRadius)
            .fill(.white.opacity(0.5))
            .frame(
                width: isVertical ? Layout.HandleSize.width : Layout.HandleSize.height,
                height: isVertical ? Layout.HandleSize.height : Layout.HandleSize.width
            )
            .padding(isVertical ? .vertical : .horizontal, 8)
            .contentShape(Rectangle())
            .gesture(handleDragGesture(isLandscape: isVertical))
    }

    // MARK: - Dots Content (Interactive Glass)

    @ViewBuilder
    private func dotsContent(isLandscape: Bool) -> some View {
        if isLandscape {
            // Landscape: Vertical stack of dots
            VStack(spacing: Layout.Spacing.dots) {
                ForEach(0..<totalPages, id: \.self) { index in
                    dotItem(index: index, isLandscape: true)
                }
            }
        } else {
            // Portrait: Horizontal stack of dots
            HStack(spacing: Layout.Spacing.dots) {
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
                HStack(spacing: Layout.Spacing.dotIcon) {
                    Image(systemName: icons[index])
                        .font(.system(size: Layout.IconSize.expandedIcon, weight: index == currentPage ? .bold : .regular))
                        .foregroundStyle(index == currentPage ? Color.accentColor : Color.white.opacity(0.5))

                    Text(labels[index])
                        .font(.system(size: Layout.IconSize.label, weight: index == currentPage ? .bold : .semibold))
                        .foregroundStyle(index == currentPage ? .primary : .secondary)
                        .lineLimit(1)
                }
                .frame(minWidth: Layout.collapsedSize)
            } else {
                VStack(spacing: Layout.Spacing.dotLabel) {
                    Image(systemName: icons[index])
                        .font(.system(size: Layout.IconSize.expandedIcon, weight: index == currentPage ? .bold : .regular))
                        .foregroundStyle(index == currentPage ? Color.accentColor : Color.white.opacity(0.5))

                    Text(labels[index])
                        .font(.system(size: Layout.IconSize.label, weight: index == currentPage ? .bold : .semibold))
                        .foregroundStyle(index == currentPage ? .primary : .secondary)
                        .lineLimit(1)
                }
                .frame(minWidth: Layout.collapsedSize)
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
            let pillWidth: CGFloat = isExpanded ? 100 : Layout.collapsedSize

            if isLandscapeRight {
                return geometry.size.width - Layout.edgeMargin - (pillWidth / 2)
            } else {
                return Layout.edgeMargin + (pillWidth / 2)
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

            if isPortraitBottom {
                return geometry.size.height - Layout.edgeMargin - (pillHeight / 2)
            } else {
                return Layout.edgeMargin + (pillHeight / 2)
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
        DragGesture(minimumDistance: Layout.dragMinimumDistance)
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

                if isLandscape {
                    // Landscape: horizontal snap (left/right)
                    if abs(value.translation.width) > Layout.dragThreshold {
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
                    if abs(value.translation.height) > Layout.dragThreshold {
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

