import SwiftUI
import UIKit

/// Clean, maintainable page indicator following iOS design patterns
/// Separates concerns: ViewModel handles state, View handles UI
struct PageIndicatorView_v2: View {

    // MARK: - Dependencies

    @State private var viewModel = PageIndicatorViewModel()

    let totalPages: Int
    let currentPage: Int
    let labels: [String]
    let icons: [String]
    var onPageSelected: ((Int) -> Void)?

    // MARK: - Layout Constants

    private enum Layout {
        static let collapsedSize: CGFloat = 60
        static let edgeMargin: CGFloat = 20
        static let expandedPadding: CGFloat = 12

        enum IconSize {
            static let collapsed: CGFloat = 28
            static let expanded: CGFloat = 16
            static let chevron: CGFloat = 10
            static let label: CGFloat = 11
        }

        enum Spacing {
            static let dots: CGFloat = 16
            static let iconLabel: CGFloat = 4
        }

        enum Handle {
            static let width: CGFloat = 4
            static let length: CGFloat = 36
            static let cornerRadius: CGFloat = 2.5
            static let padding: CGFloat = 8
        }

        enum Animation {
            static let springResponse: Double = 0.35
            static let springDamping: Double = 0.68
            static let bouncyDuration: Double = 0.5
        }
    }

    // MARK: - Body

    var body: some View {
        GeometryReader { geometry in
            let orientation: PageIndicatorViewModel.Orientation =
                geometry.size.width > geometry.size.height ? .landscape : .portrait

            pillContent(orientation: orientation)
                .offset(viewModel.dragOffset)
                .animation(
                    .spring(response: Layout.Animation.springResponse,
                           dampingFraction: Layout.Animation.springDamping),
                    value: viewModel.dragOffset
                )
                .position(
                    x: xPosition(in: geometry, orientation: orientation),
                    y: yPosition(in: geometry, orientation: orientation)
                )
                .animation(.bouncy(duration: Layout.Animation.bouncyDuration),
                          value: viewModel.currentEdge(for: orientation))
        }
    }

    // MARK: - Pill Content

    @ViewBuilder
    private func pillContent(orientation: PageIndicatorViewModel.Orientation) -> some View {
        Group {
            switch viewModel.state {
            case .collapsed:
                collapsedPill()
                    .transition(.scale.combined(with: .opacity))
            case .expanded:
                expandedPill(orientation: orientation)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(.bouncy(duration: 0.4), value: viewModel.state)
    }

    // MARK: - Collapsed Pill

    @ViewBuilder
    private func collapsedPill() -> some View {
        ZStack {
            // Current page icon
            Image(systemName: icons[currentPage])
                .font(.system(size: Layout.IconSize.collapsed, weight: .semibold))
                .foregroundStyle(Color.accentColor)

            // Chevron indicator
            VStack {
                Spacer()
                Image(systemName: "chevron.up")
                    .font(.system(size: Layout.IconSize.chevron, weight: .bold))
                    .foregroundStyle(.white.opacity(0.6))
                    .padding(.bottom, 6)
            }
        }
        .frame(width: Layout.collapsedSize, height: Layout.collapsedSize)
        .background(glassBackground(shape: .circle))
        .contentShape(Circle())
        .highPriorityGesture(
            TapGesture()
                .onEnded { _ in
                    guard !viewModel.isDragging else { return }
                    viewModel.expand()
                }
        )
        .simultaneousGesture(
            DragGesture(minimumDistance: 5)
                .onChanged { value in
                    viewModel.startDrag()
                    viewModel.updateDrag(translation: value.translation)
                }
                .onEnded { value in
                    let orientation: PageIndicatorViewModel.Orientation =
                        abs(value.translation.width) > abs(value.translation.height) ? .landscape : .portrait
                    viewModel.endDrag(translation: value.translation, orientation: orientation)
                }
        )
    }

    // MARK: - Expanded Pill

    @ViewBuilder
    private func expandedPill(orientation: PageIndicatorViewModel.Orientation) -> some View {
        let edge = viewModel.currentEdge(for: orientation)
        let isVertical = edge.isHorizontal // Vertical pill when on horizontal edges

        Group {
            if isVertical {
                VStack(spacing: 0) {
                    if edge == .trailing {
                        dragHandle(isVertical: true)
                        dotsStack(isVertical: true)
                    } else {
                        dotsStack(isVertical: true)
                        dragHandle(isVertical: true)
                    }
                }
            } else {
                VStack(spacing: 0) {
                    if edge == .bottom {
                        dragHandle(isVertical: false)
                        dotsStack(isVertical: false)
                    } else {
                        dotsStack(isVertical: false)
                        dragHandle(isVertical: false)
                    }
                }
            }
        }
        .padding(Layout.expandedPadding)
        .background(glassBackground(shape: .capsule))
    }

    // MARK: - Drag Handle

    @ViewBuilder
    private func dragHandle(isVertical: Bool) -> some View {
        RoundedRectangle(cornerRadius: Layout.Handle.cornerRadius)
            .fill(.white.opacity(0.5))
            .frame(
                width: isVertical ? Layout.Handle.width : Layout.Handle.length,
                height: isVertical ? Layout.Handle.length : Layout.Handle.width
            )
            .padding(isVertical ? .vertical : .horizontal, Layout.Handle.padding)
            .contentShape(Rectangle())
            .highPriorityGesture(
                DragGesture(minimumDistance: 5)
                    .onChanged { value in
                        viewModel.startDrag()
                        viewModel.updateDrag(translation: value.translation)
                    }
                    .onEnded { value in
                        let orientation: PageIndicatorViewModel.Orientation = isVertical ? .landscape : .portrait
                        viewModel.endDrag(translation: value.translation, orientation: orientation)
                    }
            )
    }

    // MARK: - Dots Stack

    @ViewBuilder
    private func dotsStack(isVertical: Bool) -> some View {
        if isVertical {
            VStack(spacing: Layout.Spacing.dots) {
                ForEach(0..<totalPages, id: \.self) { index in
                    dotItem(index: index, showLabel: false)
                }
            }
        } else {
            HStack(spacing: Layout.Spacing.dots) {
                ForEach(0..<totalPages, id: \.self) { index in
                    dotItem(index: index, showLabel: true)
                }
            }
        }
    }

    // MARK: - Dot Item

    @ViewBuilder
    private func dotItem(index: Int, showLabel: Bool) -> some View {
        let content = Group {
            if showLabel {
                VStack(spacing: Layout.Spacing.iconLabel) {
                    iconView(for: index)
                    labelView(for: index)
                }
            } else {
                iconView(for: index)
            }
        }
        .frame(
            minWidth: NasqaTheme.minimumTouchTarget,
            minHeight: NasqaTheme.minimumTouchTarget
        )
        .contentShape(Rectangle())

        if #available(iOS 26.0, *) {
            content
                .glassEffect(.regular.interactive())
                .onTapGesture {
                    handleDotTap(index: index)
                }
        } else {
            content
                .onTapGesture {
                    handleDotTap(index: index)
                }
        }
    }

    @ViewBuilder
    private func iconView(for index: Int) -> some View {
        Image(systemName: icons[index])
            .font(.system(size: Layout.IconSize.expanded,
                         weight: index == currentPage ? .bold : .regular))
            .foregroundStyle(index == currentPage ? Color.accentColor : Color.white.opacity(0.5))
    }

    @ViewBuilder
    private func labelView(for index: Int) -> some View {
        Text(labels[index])
            .font(.system(size: Layout.IconSize.label,
                         weight: index == currentPage ? .bold : .semibold))
            .foregroundStyle(index == currentPage ? .primary : .secondary)
            .lineLimit(1)
    }

    private func handleDotTap(index: Int) {
        let haptic = UIImpactFeedbackGenerator(style: .light)
        haptic.impactOccurred()

        onPageSelected?(index)
        viewModel.scheduleAutoCollapse()
    }

    // MARK: - Glass Background

    @ViewBuilder
    private func glassBackground(shape: GlassShape) -> some View {
        if #available(iOS 26.0, *) {
            switch shape {
            case .circle:
                Circle().glassEffect(.regular)
            case .capsule:
                Capsule().glassEffect(.regular)
            }
        } else {
            switch shape {
            case .circle:
                Circle().fill(.ultraThinMaterial)
            case .capsule:
                Capsule().fill(.ultraThinMaterial)
            }
        }
    }

    private enum GlassShape {
        case circle, capsule
    }

    // MARK: - Positioning

    private func xPosition(in geometry: GeometryProxy,
                          orientation: PageIndicatorViewModel.Orientation) -> CGFloat {
        let edge = viewModel.currentEdge(for: orientation)

        switch edge {
        case .leading:
            let width = viewModel.state == .expanded ? 100.0 : Layout.collapsedSize
            return Layout.edgeMargin + (width / 2)
        case .trailing:
            let width = viewModel.state == .expanded ? 100.0 : Layout.collapsedSize
            return geometry.size.width - Layout.edgeMargin - (width / 2)
        case .top, .bottom:
            return geometry.size.width / 2
        }
    }

    private func yPosition(in geometry: GeometryProxy,
                          orientation: PageIndicatorViewModel.Orientation) -> CGFloat {
        let edge = viewModel.currentEdge(for: orientation)

        switch edge {
        case .top:
            let height = viewModel.state == .expanded ? 140.0 : 80.0
            return Layout.edgeMargin + (height / 2)
        case .bottom:
            let height = viewModel.state == .expanded ? 140.0 : 80.0
            return geometry.size.height - Layout.edgeMargin - (height / 2)
        case .leading, .trailing:
            return geometry.size.height / 2
        }
    }
}

// MARK: - Public API Extension

extension PageIndicatorViewModel {
    func scheduleAutoCollapse() {
        guard state == .expanded else { return }

        autoCollapseTask?.cancel()
        autoCollapseTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(3))
            if !Task.isCancelled {
                collapse()
            }
        }
    }
}
