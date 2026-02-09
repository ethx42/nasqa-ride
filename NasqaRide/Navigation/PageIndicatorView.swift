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
        // Glove-friendly sizes for riding (80-88pt touch targets)
        static let collapsedSize: CGFloat = 88
        static let edgeMargin: CGFloat = 24
        static let expandedPadding: CGFloat = 8

        enum IconSize {
            static let collapsed: CGFloat = 44
            static let expanded: CGFloat = 28
            static let label: CGFloat = 14
        }

        enum Spacing {
            static let dots: CGFloat = 12  // More separation to prevent accidental taps
            static let iconLabel: CGFloat = 4
        }

        enum Handle {
            static let width: CGFloat = 5
            static let length: CGFloat = 48
            static let cornerRadius: CGFloat = 3
            static let padding: CGFloat = 10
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
            
            // Calculate responsive sizes based on available space
            let availableSpace = responsiveSpace(geometry: geometry, orientation: orientation)

            pillContent(orientation: orientation, availableSpace: availableSpace)
                .onAppear {
                    // #region agent log
                    _dbg("geometry-info", h: "H4", [
                        "w": Double(geometry.size.width), "h": Double(geometry.size.height),
                        "orientation": orientation == .landscape ? "landscape" : "portrait",
                        "ios": UIDevice.current.systemVersion, "model": UIDevice.current.model,
                        "edge": edge.rawValue,
                        "state": viewModel.state == .collapsed ? "collapsed" : "expanded",
                        "availableSpace": Double(availableSpace)
                    ])
                    // #endregion
                    
                    // Schedule initial dimming after inactivity
                    viewModel.scheduleDim()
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
    private func pillContent(orientation: PageIndicatorViewModel.Orientation, availableSpace: CGFloat) -> some View {
        Group {
            switch viewModel.state {
            case .collapsed:
                collapsedPill(orientation: orientation)
                    .transition(.scale.combined(with: .opacity))
            case .expanded:
                expandedPill(orientation: orientation, availableSpace: availableSpace)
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
            .font(.system(size: Layout.IconSize.collapsed, weight: .heavy))
            .foregroundStyle(Color.accentColor)
            .frame(width: Layout.collapsedSize, height: Layout.collapsedSize)
        .background(glassBackground(shape: .circle))
        .contentShape(Circle())
        .opacity(viewModel.isDimmed ? 0.4 : 1.0)
        .highPriorityGesture(
            TapGesture()
                .onEnded { _ in
                    // #region agent log
                    _dbg("collapsed-pill-TAP", h: "H3", ["isDragging": viewModel.isDragging])
                    // #endregion
                    guard !viewModel.isDragging else { return }
                    viewModel.brighten()
                    viewModel.expand()
                }
        )
        .simultaneousGesture(pillDragGesture(orientation: orientation))
    }

    // MARK: - Expanded Pill

    /// Responsive pill that adapts to screen size while maintaining glove-friendly targets
    @ViewBuilder
    private func expandedPill(orientation: PageIndicatorViewModel.Orientation, availableSpace: CGFloat) -> some View {
        let edge = viewModel.currentEdge(for: orientation)
        let isVertical = edge.isHorizontal // Vertical pill when on horizontal edges

        Group {
            if isVertical {
                // Landscape: Dots only (no handle)
                dotsStack(isVertical: true, availableSpace: availableSpace)
            } else {
                // Portrait: Dots only (no handle)
                dotsStack(isVertical: false, availableSpace: availableSpace)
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
    private func dotsStack(isVertical: Bool, availableSpace: CGFloat) -> some View {
        // Calculate responsive item size that fits within available space
        let itemSize = responsiveItemSize(availableSpace: availableSpace)
        
        Group {
            if isVertical {
                VStack(spacing: Layout.Spacing.dots) {
                    ForEach(0..<totalPages, id: \.self) { index in
                        dotItem(index: index, showLabel: false, itemSize: itemSize)
                    }
                }
            } else {
                HStack(spacing: Layout.Spacing.dots) {
                    ForEach(0..<totalPages, id: \.self) { index in
                        // Portrait: icons only, no labels
                        dotItem(index: index, showLabel: false, itemSize: itemSize)
                    }
                }
            }
        }
        .coordinateSpace(name: "dotsContainer")
        .highPriorityGesture(slidingGlassGesture(isVertical: isVertical, itemSize: itemSize))
    }

    // MARK: - Dot Item

    @ViewBuilder
    private func dotItem(index: Int, showLabel: Bool, itemSize: CGFloat) -> some View {
        let isBeingDragged = hoveredIndex != nil
        let shouldShowLens = isBeingDragged && index == activeHighlightIndex

        // Base icon (gets distorted by lens when active)
        iconView(for: index)
        .frame(width: itemSize, height: itemSize)
        .contentShape(Rectangle())
            .overlay {
                // Glass lens overlay - does NOT affect pill size
                if shouldShowLens {
                    ZStack {
                        // Layer 1: Glass lens (distorts what's below)
                        slidingGlassLens(itemSize: itemSize)
                            .zIndex(1)
                        
                        // Layer 2: Sharp icon on top of lens (always crisp)
                        iconView(for: index)
                            .zIndex(2)
                    }
                    .transition(.scale(scale: 0.8).combined(with: .opacity))
                    .allowsHitTesting(false)
                }
            }
    }

    // MARK: - Sliding Glass Lens

    /// Crystalline glass film that slides between icons during drag interaction.
    /// CLEAN SOLUTION: Pure Circle with .clear glassEffect for sharp edge distortion.
    /// The .clear mode provides minimal blur with maximum lensing/refraction at edges.
    /// Size is responsive: 1.25x the item size for proper coverage
    @ViewBuilder
    private func slidingGlassLens(itemSize: CGFloat) -> some View {
        let lensSize = itemSize * 1.25
        
        if #available(iOS 26.0, *) {
            // Pure glass lens: .clear mode creates sharp edge distortion with minimal blur
            Circle()
                .frame(width: lensSize, height: lensSize)
                .glassEffect(.clear.interactive())
                .matchedGeometryEffect(id: "slidingGlassLens", in: glassNamespace)
        } else {
            // Fallback: bright border stroke with higher contrast
            Circle()
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            .white,
                            .white.opacity(0.85),
                            .white.opacity(0.6)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 3
                )
                .frame(width: lensSize, height: lensSize)
                .matchedGeometryEffect(id: "slidingGlassLens", in: glassNamespace)
        }
    }

    // MARK: - Sliding Glass Gesture

    /// Drag gesture that slides the glass lens across icons like the iOS Photos gallery.
    /// - Touch and hold: glass lens appears on the touched icon
    /// - Drag across icons: lens slides to follow finger with haptic ticks
    /// - Release: activates the icon under the lens
    private func slidingGlassGesture(isVertical: Bool, itemSize: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named("dotsContainer"))
            .onChanged { value in
                let newIndex = computeHoveredIndex(
                    at: value.location, isVertical: isVertical, itemSize: itemSize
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
    private func computeHoveredIndex(at location: CGPoint, isVertical: Bool, itemSize: CGFloat) -> Int {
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
                         weight: isActive ? .heavy : .semibold))
            .foregroundStyle(isActive ? Color.accentColor : Color.white.opacity(0.95))
            .animation(.easeInOut(duration: 0.2), value: isActive)
    }

    @ViewBuilder
    private func labelView(for index: Int) -> some View {
        let isActive = index == activeHighlightIndex
        Text(labels[index])
            .font(.system(size: Layout.IconSize.label,
                         weight: isActive ? .heavy : .bold))
            .foregroundStyle(isActive ? .primary : Color.white.opacity(0.9))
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

    // MARK: - Responsive Sizing

    /// Calculates available space for the pill based on screen size and orientation
    private func responsiveSpace(geometry: GeometryProxy, orientation: PageIndicatorViewModel.Orientation) -> CGFloat {
        let edge = viewModel.currentEdge(for: orientation)
        
        // Subtract padding and margins from total available space
        let totalPadding = (Layout.edgeMargin * 2) + (Layout.expandedPadding * 2)
        
        switch edge {
        case .top, .bottom:
            // Portrait: use screen width
            return geometry.size.width - totalPadding
        case .leading, .trailing:
            // Landscape: use screen height
            return geometry.size.height - totalPadding
        }
    }
    
    /// Calculates optimal item size that fits within available space while maintaining glove-friendly minimums
    private func responsiveItemSize(availableSpace: CGFloat) -> CGFloat {
        // Total spacing between items
        let totalSpacing = Layout.Spacing.dots * CGFloat(totalPages - 1)
        
        // Space available for all items
        let spaceForItems = availableSpace - totalSpacing
        
        // Divide equally among items
        let calculatedSize = spaceForItems / CGFloat(totalPages)
        
        // Minimum size for glove-friendly interaction (60pt)
        let minimumSize: CGFloat = 60
        
        // Maximum size to prevent oversized buttons
        let maximumSize: CGFloat = NasqaTheme.recommendedTouchTarget
        
        // Clamp between min and max
        return max(minimumSize, min(calculatedSize, maximumSize))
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
