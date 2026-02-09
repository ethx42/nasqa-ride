import Foundation
import UIKit

/// Manages theme state for extreme lighting conditions: high-contrast mode for direct
/// sunlight readability and red-tinted night mode for night vision preservation.
///
/// Monitors screen brightness via UIScreen.brightnessDidChangeNotification to auto-enable
/// high-contrast when brightness exceeds 0.8 (indicating outdoor/sunlight use).
///
/// State is backed by UserDefaults so SettingsView @AppStorage toggles stay in sync.
/// Call syncFromDefaults() after settings changes to re-read stored values.
@Observable
@MainActor
class ThemeManager {
    // MARK: - Published State

    /// Opaque HUD backgrounds, bold borders, maximum text contrast.
    var isHighContrastEnabled: Bool = false

    /// Red-tinted monochrome filter for night vision preservation.
    var isNightModeEnabled: Bool = false

    /// When true, isHighContrastEnabled tracks screen brightness > 0.8.
    var autoBrightnessDetection: Bool = false

    // MARK: - Private

    @ObservationIgnored
    private var brightnessObserver: NSObjectProtocol?

    // MARK: - Init

    init() {
        syncFromDefaults()
        startMonitoring()
    }

    nonisolated deinit {
        if let observer = brightnessObserver {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    // MARK: - Brightness Monitoring

    /// Registers for UIScreen brightness change notifications. When autoBrightnessDetection
    /// is enabled, automatically toggles isHighContrastEnabled at the 0.8 threshold.
    func startMonitoring() {
        // Remove existing observer to prevent duplicates
        stopMonitoring()

        brightnessObserver = NotificationCenter.default.addObserver(
            forName: UIScreen.brightnessDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                if self.autoBrightnessDetection {
                    self.isHighContrastEnabled = UIScreen.main.brightness > 0.8
                }
            }
        }
    }

    /// Removes the brightness observer.
    func stopMonitoring() {
        if let observer = brightnessObserver {
            NotificationCenter.default.removeObserver(observer)
            brightnessObserver = nil
        }
    }

    /// Re-reads all theme values from UserDefaults. Call after SettingsView @AppStorage
    /// changes to keep the service in sync.
    func syncFromDefaults() {
        let defaults = UserDefaults.standard
        isHighContrastEnabled = defaults.bool(forKey: "highContrastEnabled")
        isNightModeEnabled = defaults.bool(forKey: "nightModeEnabled")
        autoBrightnessDetection = defaults.bool(forKey: "autoBrightnessDetection")
    }
}
