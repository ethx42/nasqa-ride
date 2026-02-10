import MapKit
import SwiftUI

struct NavigationHUDView: View {
    @Environment(RouteService.self) private var routeService
    @Environment(ThemeManager.self) private var themeManager

    let cancelAction: () -> Void

    var body: some View {
        VStack {
            topBar
            Spacer()
            bottomBar
        }
    }

    // MARK: - Top Bar (Next Instruction)

    private var topBar: some View {
        HStack {
            Image(systemName: turnIcon)
                .font(.system(size: 36, weight: .bold))
                .foregroundStyle(NasqaColors.hudText(isHighContrast: themeManager.isHighContrastEnabled))

            VStack(alignment: .leading) {
                Text(distanceToManeuverText)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(NasqaColors.hudText(isHighContrast: themeManager.isHighContrastEnabled))

                Text(routeService.nextInstruction)
                    .font(.headline)
                    .lineLimit(2)
                    .foregroundStyle(NasqaColors.hudText(isHighContrast: themeManager.isHighContrastEnabled))
            }

            Spacer()
        }
        .padding(16)
        .background(NasqaColors.navigationHUDBackground(isHighContrast: themeManager.isHighContrastEnabled), in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(NasqaColors.borderColor(isHighContrast: themeManager.isHighContrastEnabled), lineWidth: 1))
        .padding(.horizontal, NasqaTheme.screenEdgeMargin)
    }

    // MARK: - Bottom Bar (Remaining + ETA + Cancel)

    private var bottomBar: some View {
        HStack(spacing: 32) {
            VStack {
                Text(remainingDistanceText)
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundStyle(NasqaColors.hudText(isHighContrast: themeManager.isHighContrastEnabled))
                Text("remaining")
                    .font(.caption)
                    .foregroundStyle(NasqaColors.hudText(isHighContrast: themeManager.isHighContrastEnabled).opacity(0.7))
            }

            VStack {
                Text(etaText)
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundStyle(NasqaColors.hudText(isHighContrast: themeManager.isHighContrastEnabled))
                Text("ETA")
                    .font(.caption)
                    .foregroundStyle(NasqaColors.hudText(isHighContrast: themeManager.isHighContrastEnabled).opacity(0.7))
            }

            Spacer()

            GloveButton(action: cancelAction) {
                Image(systemName: "xmark")
                    .font(.title2)
                    .foregroundStyle(.red)
            }
        }
        .padding(16)
        .background(NasqaColors.navigationHUDBackground(isHighContrast: themeManager.isHighContrastEnabled), in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(NasqaColors.borderColor(isHighContrast: themeManager.isHighContrastEnabled), lineWidth: 1))
        .padding(.horizontal, NasqaTheme.screenEdgeMargin)
        .padding(.bottom, NasqaTheme.screenEdgeMargin + 16)
    }

    // MARK: - Formatting Helpers

    private var turnIcon: String {
        let instruction = routeService.nextInstruction.lowercased()
        if instruction.contains("u-turn") {
            return "arrow.uturn.left"
        } else if instruction.contains("left") {
            return "arrow.turn.up.left"
        } else if instruction.contains("right") {
            return "arrow.turn.up.right"
        } else {
            return "arrow.up"
        }
    }

    private var distanceToManeuverText: String {
        formatDistance(routeService.distanceToNextManeuver)
    }

    private var remainingDistanceText: String {
        formatDistance(routeService.remainingDistance)
    }

    private var etaText: String {
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = [.hour, .minute]
        formatter.unitsStyle = .abbreviated
        return formatter.string(from: routeService.estimatedTimeRemaining) ?? "--"
    }

    private func formatDistance(_ meters: CLLocationDistance) -> String {
        if meters >= 1000 {
            return String(format: "%.1f km", meters / 1000)
        } else {
            return "\(Int(meters)) m"
        }
    }
}
