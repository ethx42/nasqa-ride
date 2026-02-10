import SwiftUI

// MARK: - Settings Key Registry

/// Centralizes all UserDefaults keys used throughout the app.
/// CaseIterable enables bulk reset via `resetAllSettings()`.
enum SettingsKey: String, CaseIterable {
    case voiceNavigationEnabled
    case voiceVolume
    case defaultMapStyle
    case autoLockEnabled
    case autoLockSpeedThreshold
    case hapticFeedbackEnabled
    case highContrastEnabled
    case autoBrightnessDetection
    case nightModeEnabled
    case hasCompletedOnboarding
}

// MARK: - Default Values

/// Single source of truth for all settings defaults.
/// Used by @AppStorage declarations and resetAllSettings().
enum SettingsDefaults {
    static let voiceNavigationEnabled: Bool = true
    static let voiceVolume: Double = 1.0
    static let defaultMapStyle: String = "standard"
    static let autoLockEnabled: Bool = false
    static let autoLockSpeedThreshold: Double = 30.0
    static let hapticFeedbackEnabled: Bool = true
    static let highContrastEnabled: Bool = false
    static let autoBrightnessDetection: Bool = false
    static let nightModeEnabled: Bool = false
}

// MARK: - View Model

@Observable
@MainActor
class SettingsViewModel {
    /// Controls the reset confirmation dialog presentation.
    var showResetConfirmation: Bool = false

    /// App version from bundle
    var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.1.0"
    }

    var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }

    /// Removes all settings keys from UserDefaults, restoring factory defaults.
    /// Posts a `SettingsDidReset` notification so services can re-read their values.
    func resetAllSettings() {
        let defaults = UserDefaults.standard
        for key in SettingsKey.allCases {
            defaults.removeObject(forKey: key.rawValue)
        }
        // Explicitly set to false -- removeObject does not reliably trigger @AppStorage KVO
        defaults.set(false, forKey: SettingsKey.hasCompletedOnboarding.rawValue)
        NotificationCenter.default.post(
            name: Notification.Name("SettingsDidReset"),
            object: nil
        )
    }
}
