import Foundation

@Observable
@MainActor
final class ScreenLockService {
    // MARK: - State

    var isLocked: Bool = false

    // MARK: - Configuration (read from UserDefaults)

    private(set) var autoLockEnabled: Bool
    private(set) var autoLockSpeedThresholdMps: Double // stored in m/s
    private(set) var hapticFeedbackEnabled: Bool

    // MARK: - Constants

    private enum Defaults {
        static let autoLockEnabledKey = "autoLockEnabled"
        static let autoLockSpeedThresholdKey = "autoLockSpeedThreshold"
        static let hapticFeedbackEnabledKey = "hapticFeedbackEnabled"
        static let defaultSpeedKmh: Double = 30.0
    }

    // MARK: - Haptic Trigger

    /// Toggled to trigger .sensoryFeedback in the view layer
    var hapticTrigger: Bool = false

    // MARK: - Initialization

    init() {
        let defaults = UserDefaults.standard

        autoLockEnabled = defaults.bool(forKey: Defaults.autoLockEnabledKey)

        let storedSpeed = defaults.double(forKey: Defaults.autoLockSpeedThresholdKey)
        let speedKmh = storedSpeed > 0 ? storedSpeed : Defaults.defaultSpeedKmh
        autoLockSpeedThresholdMps = speedKmh / 3.6

        // UserDefaults.bool returns false for unset keys, so check if key exists
        if defaults.object(forKey: Defaults.hapticFeedbackEnabledKey) != nil {
            hapticFeedbackEnabled = defaults.bool(forKey: Defaults.hapticFeedbackEnabledKey)
        } else {
            hapticFeedbackEnabled = true // default to enabled
        }
    }

    // MARK: - Lock / Unlock

    func lock() {
        guard !isLocked else { return }
        isLocked = true
        if hapticFeedbackEnabled {
            hapticTrigger.toggle()
        }
    }

    func unlock() {
        guard isLocked else { return }
        isLocked = false
        if hapticFeedbackEnabled {
            hapticTrigger.toggle()
        }
    }

    // MARK: - Speed-Based Auto Lock/Unlock

    /// Called with speed in meters per second from location updates.
    /// Auto-locks when speed >= threshold (if enabled and not already locked).
    /// Auto-unlocks when speed <= 0 (if locked).
    func handleSpeedUpdate(speedMps: Double) {
        guard autoLockEnabled else { return }

        // Negative speed values from CLLocation mean invalid reading
        let speed = max(0, speedMps)

        if !isLocked, speed >= autoLockSpeedThresholdMps {
            lock()
        } else if isLocked, speed <= 0 {
            unlock()
        }
    }

    // MARK: - Reload Settings

    /// Re-reads UserDefaults values. Call when returning from settings.
    func reloadSettings() {
        let defaults = UserDefaults.standard
        autoLockEnabled = defaults.bool(forKey: Defaults.autoLockEnabledKey)

        let storedSpeed = defaults.double(forKey: Defaults.autoLockSpeedThresholdKey)
        let speedKmh = storedSpeed > 0 ? storedSpeed : Defaults.defaultSpeedKmh
        autoLockSpeedThresholdMps = speedKmh / 3.6

        if defaults.object(forKey: Defaults.hapticFeedbackEnabledKey) != nil {
            hapticFeedbackEnabled = defaults.bool(forKey: Defaults.hapticFeedbackEnabledKey)
        } else {
            hapticFeedbackEnabled = true
        }
    }
}
