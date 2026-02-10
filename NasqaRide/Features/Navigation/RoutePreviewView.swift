import MapKit
import SwiftUI

struct RoutePreviewView: View {
    @Environment(RouteService.self) private var routeService
    @Environment(TileCacheService.self) private var tileCacheService
    @Environment(ThemeManager.self) private var themeManager

    let onStartNavigation: () -> Void
    let onCancel: () -> Void
    let onDownloadMaps: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Text(routeService.destinationName)
                .font(.headline)
                .foregroundStyle(NasqaColors.hudText(isHighContrast: themeManager.isHighContrastEnabled))

            HStack(spacing: 24) {
                Text(totalDistanceText)
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                    .foregroundStyle(NasqaColors.hudText(isHighContrast: themeManager.isHighContrastEnabled).opacity(0.7))

                Text(etaText)
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                    .foregroundStyle(NasqaColors.hudText(isHighContrast: themeManager.isHighContrastEnabled).opacity(0.7))
            }

            HStack(spacing: 16) {
                GloveButton(action: onCancel) {
                    Image(systemName: "xmark")
                        .font(.title2)
                        .foregroundStyle(.primary)
                }

                if !tileCacheService.isDownloading {
                    GloveButton(action: onDownloadMaps) {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.down.circle")
                                .font(.title2)
                            Text("Download")
                                .font(.headline)
                        }
                        .foregroundStyle(.secondary)
                    }
                }

                GloveButton(action: onStartNavigation) {
                    HStack(spacing: 8) {
                        Image(systemName: "arrow.triangle.turn.up.right.diamond.fill")
                            .font(.title2)
                        Text("Start")
                            .font(.headline)
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 4)
                    .background(.green, in: RoundedRectangle(cornerRadius: NasqaTheme.primaryButtonCornerRadius))
                }
            }
        }
        .padding(16)
        .background(NasqaColors.hudBackground(isHighContrast: themeManager.isHighContrastEnabled), in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(NasqaColors.borderColor(isHighContrast: themeManager.isHighContrastEnabled), lineWidth: 1))
        .padding(.horizontal, NasqaTheme.screenEdgeMargin)
        .padding(.bottom, NasqaTheme.screenEdgeMargin + 16)
    }

    // MARK: - Formatting Helpers

    private var totalDistanceText: String {
        guard let route = routeService.currentRoute else { return "--" }
        return formatDistance(route.distance)
    }

    private var etaText: String {
        guard let route = routeService.currentRoute else { return "--" }
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = [.hour, .minute]
        formatter.unitsStyle = .abbreviated
        return formatter.string(from: route.expectedTravelTime) ?? "--"
    }

    private func formatDistance(_ meters: CLLocationDistance) -> String {
        if meters >= 1000 {
            return String(format: "%.1f km", meters / 1000)
        } else {
            return "\(Int(meters)) m"
        }
    }
}
