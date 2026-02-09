import SwiftUI
import UIKit

// #region agent log
private func _dbg(_ msg: String, h: String, _ data: [String: Any] = [:]) {
    let p: [String: Any] = ["timestamp": Int(Date().timeIntervalSince1970 * 1000), "message": msg, "hypothesisId": h, "data": data]
    guard let d = try? JSONSerialization.data(withJSONObject: p), let s = String(data: d, encoding: .utf8) else { return }
    print("[NASQA_DEBUG] \(s)")
}
// #endregion

/// Clean, maintainable page indicator following iOS design patterns
/// Separates concerns: ViewModel handles state, View handles UI
struct PageIndicatorView: View {

    // MARK: - Dependencies

    @State private var viewModel = PageIndicatorViewModel()

    // Sliding glass lens state
    @Namespace private var glassNamespace
    @State private var hoveredIndex: Int? = nil

    let totalPages: Int
    let currentPage: Int
    let labels: [String]
    let icons: [String]
    var onPageSelected: ((Int) -> Void)?

    /// The index to highlight: hovered during drag, or current page when idle
    private var activeHighlightIndex: Int {
        hoveredIndex ?? currentPage
    }

    // MARK: - Layout Constants

    private enum Layout {
        static let collapsedSize: CGFloat = 60
        static let edgeMargin: CGFloat = 20
        static let expandedPadding: CGFloat = 4  // Reduced for tighter fit

        enum IconSize {
            static let collapsed: CGFloat = 28
            static let expanded: CGFloat = 16
            static let label: CGFloat = 11
        }

        enum Spacing {
            static let dots: CGFloat = 4
            static let iconLabel: CGFloat = 2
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

            let edge = viewModel.currentEdge(for: orientation)

            pillContent(orientation: orientation)
                .onAppear {
                    // #region agent log
                    _dbg("geometry-info", h: "H4", [
                        "w": Double(geometry.size.width), "h": Double(geometry.size.height),
                        "orientation": orientation == .landscape ? "landscape" : "portrait",
                        "ios": UIDevice.current.systemVersion, "model": UIDevice.current.model,
                        "edge": edge.rawValue,
                        "state": viewModel.state == .collapsed ? "collapsed" : "expanded"
                    ])
                    // #endregion
                }
                .offset(viewModel.dragOffset)
                .animation(
                    .spring(response: Layout.Animation.springResponse,
                           dampingFraction: Layout.Animation.springDamping),
                    value: viewModel.dragOffset
                )
                .padding(Layout.edgeMargin)
                .frame(maxWidth: .infinity, maxHeight: .infinity,
                       alignment: alignment(for: edge))
                .animation(.bouncy(duration: Layout.Animation.bouncyDuration),
                          value: edge)
        }
    }

    // MARK: - Pill Content

    @ViewBuilder
    private func pillContent(orientation: PageIndicatorViewModel.Orientation) -> some View {
        Group {
            switch viewModel.state {
            case .collapsed:
                collapsedPill(orientation: orientation)
                    .transition(.scale.combined(with: .opacity))
            case .expanded:
                expandedPill(orientation: orientation)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(.bouncy(duration: 0.4), value: viewModel.state)
    }

    // MARK: - Collapsed Pill

    /// Collapsed pill with proper orientation dependency injection (SOLID: Dependency Inversion)
    @ViewBuilder
    private func collapsedPill(orientation: PageIndicatorViewModel.Orientation) -> some View {
        // Current page icon (centered, no additional indicators)
        Image(systemName: icons[currentPage])
            .font(.system(size: Layout.IconSize.collapsed, weight: .semibold))
            .foregroundStyle(Color.accentColor)
            .frame(width: Layout.collapsedSize, height: Layout.collapsedSize)
        .background(glassBackground(shape: .circle))
        .contentShape(Circle())
        .highPriorityGesture(
            TapGesture()
                .onEnded { _ in
                    // #region agent log
                    _dbg("collapsed-pill-TAP", h: "H3", ["isDragging": viewModel.isDragging])
                    // #endregion
                    guard !viewModel.isDragging else { return }
                    viewModel.expand()
                }
        )
        .simultaneousGesture(pillDragGesture(orientation: orientation))
    }

    // MARK: - Expanded Pill

    /// Restored original working structure with tight fit
    @ViewBuilder
    private func expandedPill(orientation: PageIndicatorViewModel.Orientation) -> some View {
        let edge = viewModel.currentEdge(for: orientation)
        let isVertical = edge.isHorizontal // Vertical pill when on horizontal edges

        Group {
            if isVertical {
                // Landscape: Solo dots (sin handle)
                dotsStack(isVertical: true)
            } else {
                // Portrait: Handle + dots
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
            .highPriorityGesture(pillDragGesture(orientation: isVertical ? .landscape : .portrait))
    }

    // MARK: - Gestures

    /// Enterprise-level gesture handler following Single Responsibility Principle
    /// Extracted for reusability and testability
    private func pillDragGesture(orientation: PageIndicatorViewModel.Orientation) -> some Gesture {
        DragGesture(minimumDistance: 5)
            .onChanged { value in
                viewModel.startDrag()
                viewModel.updateDrag(translation: value.translation)
            }
            .onEnded { value in
                viewModel.endDrag(translation: value.translation, orientation: orientation)
            }
    }

    // MARK: - Dots Stack

    @ViewBuilder
    private func dotsStack(isVertical: Bool) -> some View {
        let content = Group {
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
        .coordinateSpace(name: "dotsContainer")
        .highPriorityGesture(slidingGlassGesture(isVertical: isVertical))

        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: Layout.Spacing.dots) {
                content
            }
        } else {
            content
        }
    }

    // MARK: - Dot Item

    @ViewBuilder
    private func dotItem(index: Int, showLabel: Bool) -> some View {
        let isHighlighted = index == activeHighlightIndex
        let isBeingDragged = hoveredIndex != nil

        ZStack {
            // Glass lens layer (behind icons) - aparece/desaparece con transición suave
            if isHighlighted {
                slidingGlassLens()
                    .zIndex(0)
                    .transition(.scale.combined(with: .opacity))
            }

            // Content layer (icons/labels on top)
            Group {
                if showLabel {
                    VStack(spacing: Layout.Spacing.iconLabel) {
                        iconView(for: index)
                        labelView(for: index)
                    }
                } else {
                    iconView(for: index)
                }
            }
            .zIndex(1)
        }
        .frame(minWidth: 44, minHeight: 44)
        .contentShape(Rectangle())
        .scaleEffect(isHighlighted && isBeingDragged ? 1.1 : 1.0)
        .animation(
            .spring(response: 0.25, dampingFraction: 0.7),
            value: isHighlighted && isBeingDragged
        )
    }

    // MARK: - Sliding Glass Lens

    /// Crystalline glass film that slides between icons during drag interaction.
    /// On iOS 26+: uses Liquid Glass API for authentic glass material.
    /// On older iOS: uses matched geometry with translucent fill as fallback.
    @ViewBuilder
    private func slidingGlassLens() -> some View {
        if #available(iOS 26.0, *) {
            RoundedRectangle(cornerRadius: 12)
                .fill(.clear)
                .frame(width: 48, height: 48)
                .glassEffect(.regular.interactive())
                .matchedGeometryEffect(id: "slidingGlassLens", in: glassNamespace)
        } else {
            // Fallback cristalino más brillante para iOS < 26
            ZStack {
                // Base muy sutil con blur
                RoundedRectangle(cornerRadius: 12)
                    .fill(.thinMaterial)
                    .frame(width: 48, height: 48)
                    .opacity(0.6)
                
                // Highlight brillante superior (refracción)
                RoundedRectangle(cornerRadius: 12)
                    .fill(
                        LinearGradient(
                            colors: [.white.opacity(0.5), .white.opacity(0.1), .clear],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 48, height: 48)
                
                // Borde luminoso muy sutil
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(.white.opacity(0.7), lineWidth: 0.5)
                    .frame(width: 48, height: 48)
            }
            .shadow(color: .white.opacity(0.2), radius: 6, x: 0, y: 0)
            .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
            .matchedGeometryEffect(id: "slidingGlassLens", in: glassNamespace)
        }
    }

    // MARK: - Sliding Glass Gesture

    /// Drag gesture that slides the glass lens across icons like the iOS Photos gallery.
    /// - Touch and hold: glass lens appears on the touched icon
    /// - Drag across icons: lens slides to follow finger with haptic ticks
    /// - Release: activates the icon under the lens
    private func slidingGlassGesture(isVertical: Bool) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named("dotsContainer"))
            .onChanged { value in
                let newIndex = computeHoveredIndex(
                    at: value.location, isVertical: isVertical
                )

                if hoveredIndex != newIndex {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                        hoveredIndex = newIndex
                    }
                    let haptic = UISelectionFeedbackGenerator()
                    haptic.selectionChanged()
                }

                viewModel.cancelAutoCollapse()
            }
            .onEnded { _ in
                if let index = hoveredIndex {
                    handleDotTap(index: index)
                }
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                    hoveredIndex = nil
                }
            }
    }

    /// Computes which icon index the finger is hovering over based on touch position
    private func computeHoveredIndex(at location: CGPoint, isVertical: Bool) -> Int {
        let itemSize: CGFloat = 44
        let spacing: CGFloat = Layout.Spacing.dots
        let slotSize = itemSize + spacing
        let pos = isVertical ? location.y : location.x

        // Find nearest icon center: centers are at i*slotSize + itemSize/2
        let index = Int(round(max(0, pos - itemSize / 2) / slotSize))
        return max(0, min(totalPages - 1, index))
    }

    // MARK: - Icon & Label Views

    @ViewBuilder
    private func iconView(for index: Int) -> some View {
        let isActive = index == activeHighlightIndex
        Image(systemName: icons[index])
            .font(.system(size: Layout.IconSize.expanded,
                         weight: isActive ? .bold : .regular))
            .foregroundStyle(isActive ? Color.accentColor : Color.white.opacity(0.5))
            .animation(.easeInOut(duration: 0.2), value: isActive)
    }

    @ViewBuilder
    private func labelView(for index: Int) -> some View {
        let isActive = index == activeHighlightIndex
        Text(labels[index])
            .font(.system(size: Layout.IconSize.label,
                         weight: isActive ? .bold : .semibold))
            .foregroundStyle(isActive ? .primary : .secondary)
            .lineLimit(1)
            .animation(.easeInOut(duration: 0.2), value: isActive)
    }

    private func handleDotTap(index: Int) {
        // #region agent log
        _dbg("dot-TAP", h: "H3", ["index": index, "currentPage": currentPage])
        // #endregion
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

    private func alignment(for edge: PageIndicatorViewModel.PillEdge) -> Alignment {
        switch edge {
        case .top: return .top
        case .bottom: return .bottom
        case .leading: return .leading
        case .trailing: return .trailing
        }
    }
}
