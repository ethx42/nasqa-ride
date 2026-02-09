import SwiftUI

/// View model for page indicator state management
/// Follows MVVM pattern and Single Source of Truth principle
@Observable
final class PageIndicatorViewModel {
    // MARK: - State

    var state: PillState = .collapsed
    var dragOffset: CGSize = .zero
    private(set) var isDragging: Bool = false
    var isDimmed: Bool = false // Collapsed pill becomes translucent after inactivity
    private var autoCollapseTask: Task<Void, Never>?
    private var autoDimTask: Task<Void, Never>?

    // MARK: - Configuration

    struct Configuration {
        let totalPages: Int
        let currentPage: Int
        let labels: [String]
        let icons: [String]
        let onPageSelected: ((Int) -> Void)?
    }

    // MARK: - Types

    enum PillState {
        case collapsed
        case expanded
    }

    enum PillEdge: String, Codable {
        case top, bottom, leading, trailing

        var axis: Axis {
            switch self {
            case .top, .bottom: return .vertical
            case .leading, .trailing: return .horizontal
            }
        }

        var isVertical: Bool {
            axis == .vertical
        }

        var isHorizontal: Bool {
            axis == .horizontal
        }
    }

    // MARK: - Persistence

    @ObservationIgnored
    @AppStorage("pageIndicatorPortraitEdge")
    var portraitEdge: PillEdge = .bottom

    @ObservationIgnored
    @AppStorage("pageIndicatorLandscapeEdge")
    var landscapeEdge: PillEdge = .trailing

    // MARK: - Computed Properties

    func currentEdge(for orientation: Orientation) -> PillEdge {
        orientation == .portrait ? portraitEdge : landscapeEdge
    }

    enum Orientation {
        case portrait, landscape
    }

    // MARK: - Business Logic

    func expand() {
        let haptic = UIImpactFeedbackGenerator(style: .medium)
        haptic.impactOccurred()

        brighten() // Cancel dimming when expanding
        state = .expanded
        scheduleAutoCollapse()
    }

    func collapse() {
        state = .collapsed
        autoCollapseTask?.cancel()
        autoCollapseTask = nil
        scheduleDim() // Start dimming timer after collapse
    }

    func startDrag() {
        guard !isDragging else { return }

        isDragging = true
        brighten() // Cancel dimming when user starts dragging

        let haptic = UIImpactFeedbackGenerator(style: .medium)
        haptic.impactOccurred()

        autoCollapseTask?.cancel()
    }

    func updateDrag(translation: CGSize) {
        dragOffset = translation
    }

    func endDrag(translation: CGSize, orientation: Orientation) {
        isDragging = false

        let threshold: CGFloat = 100
        let currentEdge = self.currentEdge(for: orientation)

        // Determine if should snap to opposite edge
        let shouldSnap: Bool
        let newEdge: PillEdge

        switch currentEdge {
        case .leading:
            shouldSnap = translation.width > threshold
            newEdge = .trailing
        case .trailing:
            shouldSnap = translation.width < -threshold
            newEdge = .leading
        case .top:
            shouldSnap = translation.height > threshold
            newEdge = .bottom
        case .bottom:
            shouldSnap = translation.height < -threshold
            newEdge = .top
        }

        if shouldSnap {
            // Update edge based on orientation
            if orientation == .portrait {
                portraitEdge = newEdge
            } else {
                landscapeEdge = newEdge
            }

            let haptic = UIImpactFeedbackGenerator(style: .rigid)
            haptic.impactOccurred(intensity: 1.0)
        }

        // Reset drag offset
        dragOffset = .zero

        // Resume auto-collapse if expanded, or schedule dimming if collapsed
        if state == .expanded {
            scheduleAutoCollapse()
        } else {
            scheduleDim()
        }
    }

    func cancelAutoCollapse() {
        autoCollapseTask?.cancel()
        autoCollapseTask = nil
    }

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

    // MARK: - Dimming (Transparency)

    /// Dims the collapsed pill after inactivity to reduce visual obstruction
    func scheduleDim() {
        guard state == .collapsed else { return }

        autoDimTask?.cancel()

        autoDimTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(4))

            if !Task.isCancelled {
                withAnimation(.easeInOut(duration: 0.5)) {
                    isDimmed = true
                }
            }
        }
    }

    /// Brightens the pill on any user interaction
    func brighten() {
        autoDimTask?.cancel()
        autoDimTask = nil

        if isDimmed {
            withAnimation(.easeInOut(duration: 0.3)) {
                isDimmed = false
            }
        }
    }
}
