# Phase 5: Polish & Hardening - Research

**Researched:** 2026-02-09
**Domain:** SwiftUI screen lock, settings management, high-contrast theming, dark/night mode, app information
**Confidence:** HIGH

## Summary

Phase 5 polishes the existing Nasqa Ride app for real-world motorcycle riding conditions. The research covers four distinct domains: (1) screen lock mode using SwiftUI gesture interception and `allowsHitTesting`, (2) a comprehensive settings screen using `@AppStorage` with grouped sections, (3) high-contrast and sunlight-readable theming using iOS accessibility APIs and custom color palettes, and (4) an About section with embedded legal text and email feedback via `MFMailComposeViewController`.

All four domains use native Apple frameworks exclusively -- no third-party libraries are needed. The existing codebase already has the foundation pieces: `SettingsView`/`SettingsViewModel` (scaffolded with basic map style and version info), `NasqaTheme` (design constants), `LocationService` (speed data for auto-lock), and `VoiceNavigationService` (volume control hookup point). The work is primarily UI and state management, which are the project's strongest areas.

**Primary recommendation:** Build screen lock as a full-screen overlay in `MainTabView` with `allowsHitTesting(false)` on underlying content; expand the existing `SettingsView` into grouped sections; use SwiftUI's native `colorScheme`/`colorSchemeContrast` environment values plus a custom `ThemeManager` for high-contrast and night modes; and wrap `MFMailComposeViewController` in `UIViewControllerRepresentable` for feedback email.

## Standard Stack

### Core

| Library/Framework | Version | Purpose | Why Standard |
|-------------------|---------|---------|--------------|
| SwiftUI | iOS 17+ | All UI (settings forms, lock overlay, theme switching) | Already the project's UI framework; List/Form/Section native support for settings |
| `@AppStorage` | iOS 17+ | Persisting all user preferences | Native SwiftUI property wrapper for UserDefaults with automatic view updates |
| `UIImpactFeedbackGenerator` / `.sensoryFeedback()` | iOS 17+ | Haptic feedback on lock/unlock | `.sensoryFeedback()` is iOS 17 native SwiftUI modifier; cleaner than UIKit generators |
| `MessageUI` (MFMailComposeViewController) | iOS 3+ | Feedback email composer | Only way to present native mail composer on iOS; requires `UIViewControllerRepresentable` wrapper |
| `UIScreen.brightnessDidChangeNotification` | iOS 5+ | Auto high-contrast brightness detection | Standard notification for observing screen brightness changes |
| `@Environment(\.colorScheme)` | iOS 17+ | Detecting system dark mode | Native SwiftUI environment value; no custom code needed |
| `@Environment(\.colorSchemeContrast)` | iOS 17+ | Detecting iOS "Increase Contrast" accessibility setting | Native SwiftUI; returns `.standard` or `.increased` |

### Supporting

| Library/Framework | Version | Purpose | When to Use |
|-------------------|---------|---------|-------------|
| `.blendMode(.color)` + `.colorMultiply()` | iOS 13+ | Red-tinted night mode overlay | When night mode is active; overlay entire view hierarchy |
| `LongPressGesture` | iOS 13+ | Unlock gesture detection | On the lock overlay to detect and time the unlock hold |
| `Timer.publish()` | iOS 13+ | Circular progress animation during unlock | Drives the progress indicator while user holds to unlock |
| `NotificationCenter` | iOS 2+ | Brightness change observation | For auto high-contrast mode based on screen brightness |

### Alternatives Considered

| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| `@AppStorage` for all settings | Custom `SettingsManager` with Codable | More type-safe for complex types, but `@AppStorage` is simpler and already used in codebase; adequate for primitive types (Bool, String, Double, Int) |
| `UIScreen.brightness` for auto-contrast | `SensorKit` ambient light sensor | SensorKit requires Apple research study approval and entitlement -- NOT available for consumer apps; brightness is the only viable proxy |
| `MFMailComposeViewController` | `mailto:` URL scheme | `mailto:` cannot pre-fill body with diagnostic info; MFMailComposeViewController allows programmatic body, subject, recipients |
| Custom red overlay for night mode | `preferredColorScheme(.dark)` only | Dark mode alone does not reduce blue light or preserve night vision; red tint overlay is the standard aviation/military approach |

**Installation:** No new dependencies needed. All frameworks are built into iOS.

## Architecture Patterns

### Recommended File Structure

```
NasqaRide/
├── Services/
│   ├── ScreenLockService.swift       # Lock state, auto-lock/unlock logic, speed monitoring
│   └── ThemeManager.swift            # High-contrast, night mode, brightness monitoring
├── Features/
│   └── Settings/
│       ├── SettingsView.swift         # (existing - expand with all sections)
│       ├── SettingsViewModel.swift    # (existing - expand with all settings logic)
│       ├── AboutView.swift            # Version, credits, licenses, legal
│       ├── PrivacyPolicyView.swift    # Full-text embedded privacy policy
│       └── FeedbackEmailView.swift    # MFMailComposeViewController wrapper
├── UI/
│   ├── Components/
│   │   └── ScreenLockOverlay.swift   # Lock overlay with unlock gesture
│   └── Theme/
│       ├── NasqaTheme.swift           # (existing - add high-contrast color definitions)
│       ├── Typography.swift           # (existing - unchanged)
│       └── NasqaColors.swift          # Color definitions with light/dark/high-contrast variants
```

### Pattern 1: Screen Lock as Full-Screen Overlay with Gesture Interception

**What:** A transparent-to-dimmed overlay in `MainTabView` that intercepts ALL touch events when locked, except for the long-press unlock gesture. Uses `allowsHitTesting(false)` on the underlying content and `allowsHitTesting(true)` on the lock overlay.

**When to use:** When the user activates lock mode (manual button or auto-lock by speed).

**Architecture decision:** The lock overlay must be placed at the `MainTabView` level (above all screens, edge zones, page indicator) to intercept all touches. This means it needs the highest zIndex in the ZStack.

**Example:**
```swift
// In MainTabView.swift
ZStack {
    // All existing content (screens, edge zones, page indicator, call overlays)
    // ...

    // Screen lock overlay (highest zIndex)
    if screenLockService.isLocked {
        ScreenLockOverlay(
            onUnlock: { screenLockService.unlock() }
        )
        .zIndex(200) // Above everything including incoming call overlay (100)
    }
}
// Disable hit testing on content below when locked
.allowsHitTesting(!screenLockService.isLocked || /* is unlock gesture area */)
```

**Confidence:** HIGH -- `allowsHitTesting` is the standard SwiftUI mechanism for disabling touch events. Placing the lock overlay at the highest zIndex in MainTabView ensures complete coverage. Verified via Hacking with Swift documentation and Apple Developer Forums.

### Pattern 2: ScreenLockService as @Observable with Speed Monitoring

**What:** A service that manages lock state, monitors speed for auto-lock/auto-unlock, and exposes observable properties for the UI. Follows the same pattern as all other services in the codebase (`@Observable` class injected via `.environment()`).

**When to use:** Lock state management, auto-lock threshold monitoring.

**Example:**
```swift
@Observable
@MainActor
class ScreenLockService {
    var isLocked: Bool = false

    // Read from @AppStorage via SettingsViewModel or directly
    private var autoLockEnabled: Bool = false
    private var autoLockSpeedThreshold: Double = 0 // m/s

    func lock() {
        isLocked = true
        // Haptic feedback if enabled
    }

    func unlock() {
        isLocked = false
        // Haptic feedback if enabled
    }

    /// Called on every location update from LocationService
    func handleSpeedUpdate(speedMps: Double) {
        guard autoLockEnabled else { return }

        if !isLocked && speedMps >= autoLockSpeedThreshold {
            lock()
        } else if isLocked && speedMps <= 0 {
            unlock() // Auto-unlock when stopped
        }
    }
}
```

**Confidence:** HIGH -- Follows the exact same pattern as `CallObserverService`, `RideRecordingService`, etc. Speed comes from `LocationService.currentLocation?.speed`.

### Pattern 3: ThemeManager for High-Contrast and Night Mode

**What:** An `@Observable` service that manages the current theme state (standard, high-contrast, night mode) and monitors screen brightness for auto high-contrast activation. Applied at the app root level.

**When to use:** Theme state management across the entire app.

**Example:**
```swift
@Observable
@MainActor
class ThemeManager {
    var isHighContrastEnabled: Bool = false
    var isNightModeEnabled: Bool = false
    var autoBrightnessDetection: Bool = false

    private var brightnessObserver: NSObjectProtocol?

    func startMonitoring() {
        brightnessObserver = NotificationCenter.default.addObserver(
            forName: UIScreen.brightnessDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.handleBrightnessChange()
            }
        }
    }

    private func handleBrightnessChange() {
        guard autoBrightnessDetection else { return }
        let brightness = UIScreen.main.brightness
        // High brightness (>0.8) suggests outdoor/sunlight conditions
        isHighContrastEnabled = brightness > 0.8
    }
}
```

**Confidence:** HIGH -- `UIScreen.brightnessDidChangeNotification` is a documented Apple API. Screen brightness is the only practical proxy for ambient light in consumer apps (SensorKit requires research study approval).

### Pattern 4: @AppStorage for All User Settings with Centralized Reset

**What:** Use `@AppStorage` property wrappers for each setting with string key constants defined in an enum. Reset function iterates all keys and calls `UserDefaults.standard.removeObject(forKey:)`.

**When to use:** All user-facing settings that persist across app launches.

**Example:**
```swift
enum SettingsKey: String, CaseIterable {
    case voiceNavigationEnabled = "voiceNavigationEnabled"
    case voiceVolume = "voiceVolume"
    case defaultMapStyle = "defaultMapStyle"
    case autoLockSpeedThreshold = "autoLockSpeedThreshold"
    case autoLockEnabled = "autoLockEnabled"
    case highContrastEnabled = "highContrastEnabled"
    case autoBrightnessDetection = "autoBrightnessDetection"
    case nightModeEnabled = "nightModeEnabled"
    case hapticFeedbackEnabled = "hapticFeedbackEnabled"
    // ... more keys

    static func resetAll() {
        for key in Self.allCases {
            UserDefaults.standard.removeObject(forKey: key.rawValue)
        }
    }
}
```

**Confidence:** HIGH -- `@AppStorage` with `UserDefaults.standard.removeObject(forKey:)` is the documented Apple pattern. CaseIterable enum ensures all keys are reset without missing any.

### Pattern 5: Night Mode via Color Blend Overlay

**What:** Apply a red-tinted monochrome filter to the entire app using SwiftUI blend modes. The pattern combines `.preferredColorScheme(.dark)`, a red overlay with `.blendMode(.color)`, and `.colorMultiply(.red)` to create an aviation/military-style night display.

**When to use:** When the user enables night mode in settings.

**Example:**
```swift
// View modifier for night mode
extension View {
    func nightModeFilter(isEnabled: Bool) -> some View {
        Group {
            if isEnabled {
                self
                    .preferredColorScheme(.dark)
                    .tint(.red)
                    .overlay {
                        Color.red
                            .blendMode(.color)
                            .opacity(0.5)
                            .allowsHitTesting(false)
                            .ignoresSafeArea()
                    }
                    .colorMultiply(.red)
            } else {
                self
            }
        }
    }
}

// Applied in NasqaRideApp.swift at the root level
Group {
    if hasCompletedOnboarding {
        MainTabView()
    } else {
        OnboardingView(...)
    }
}
.nightModeFilter(isEnabled: themeManager.isNightModeEnabled)
```

**Confidence:** HIGH -- This pattern is documented by Daniel Lyons (dandylyons.net) and uses standard SwiftUI blend modes. The `.color` blend mode preserves luminance while applying red hue, and `.colorMultiply` ensures black pixels remain truly black.

### Anti-Patterns to Avoid

- **Blocking touches with `.disabled(true)` instead of `allowsHitTesting(false)`:** `.disabled(true)` grays out UI elements visually, which is not what we want for the lock screen (content should be dimmed but recognizable, not grayed out). Use `allowsHitTesting(false)` for touch blocking without visual disabling.
- **Putting lock overlay inside individual screens:** The lock must be at `MainTabView` level to cover edge swipe zones, page indicator, and call overlays. Placing it per-screen would leave navigation gestures active.
- **Using SensorKit for ambient light:** SensorKit requires Apple research study approval and a special entitlement. It is NOT available for consumer App Store apps. Use `UIScreen.brightness` as a proxy instead.
- **Implementing custom UserDefaults wrapper when @AppStorage suffices:** The settings in this phase are all primitive types (Bool, String, Double, Int). `@AppStorage` handles these directly. A custom wrapper adds unnecessary complexity.
- **Applying night mode per-view instead of at app root:** Night mode must be consistent across all screens. Apply the blend overlay at the `NasqaRideApp` or `MainTabView` level, not per-feature.

## Don't Hand-Roll

Problems that look simple but have existing solutions:

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Haptic feedback | Custom Core Haptics patterns | `.sensoryFeedback(.impact, trigger:)` | SwiftUI native modifier (iOS 17+); handles device capability checks automatically |
| Settings persistence | Custom file-based settings store | `@AppStorage` | Native SwiftUI integration with automatic view updates; already used in codebase |
| Dark mode detection | Manual `UITraitCollection` observation | `@Environment(\.colorScheme)` | SwiftUI environment auto-updates; zero boilerplate |
| Increased contrast detection | Manual accessibility notification observation | `@Environment(\.colorSchemeContrast)` | Native SwiftUI environment value; returns `.standard` or `.increased` |
| Email composer | Custom email sending via SMTP | `MFMailComposeViewController` via `UIViewControllerRepresentable` | System handles accounts, sending, cancellation; pre-fills subject/body/recipients |
| Screen brightness monitoring | KVO on UIScreen.brightness | `NotificationCenter` + `UIScreen.brightnessDidChangeNotification` | Standard notification pattern; cleaner than KVO |
| Settings form layout | Custom grouped list UI | SwiftUI `List` with `Section` headers | Native iOS Settings app appearance out of the box |
| Long press timing | Manual touch event tracking | `LongPressGesture(minimumDuration:)` | SwiftUI built-in gesture; handles timing, cancellation, state |
| Color scheme management | Manual light/dark color dictionaries | Xcode Asset Catalog with "Any Appearance" + "Dark" + "High Contrast" variants | Xcode natively supports all four color variants per color set |

**Key insight:** This phase is almost entirely about composing existing SwiftUI and UIKit primitives. The only custom logic is the auto-lock speed threshold monitoring and the night mode blend overlay. Everything else has a native solution.

## Common Pitfalls

### Pitfall 1: Lock Overlay Not Blocking Edge Swipe Gestures

**What goes wrong:** Lock overlay is placed inside a screen view, but edge swipe zones (left/right DragGesture in MainTabView) are separate ZStack layers with their own gesture recognizers. The lock overlay does not cover them, so users can still swipe between screens while locked.

**Why it happens:** The current MainTabView has a specific ZStack layering: screens (base) -> edge zones (zIndex 1) -> page indicator (zIndex 10) -> call banner (zIndex 50) -> incoming call overlay (zIndex 100). A lock overlay must be ABOVE all of these.

**How to avoid:** Place the lock overlay at zIndex 200 in the MainTabView ZStack. When locked, disable `allowsHitTesting` on ALL lower-zIndex layers, or use a conditional approach that wraps all lower layers in a container with `.allowsHitTesting(!isLocked)`.

**Warning signs:** User can swipe between screens while locked; page indicator responds to taps while locked.

### Pitfall 2: Night Mode Blend Not Covering SafeArea and System UI

**What goes wrong:** The red overlay with `.blendMode(.color)` does not extend to safe area insets (status bar, home indicator area), creating visible unfiltered strips at top and bottom.

**Why it happens:** SwiftUI views respect safe area by default. The blend overlay needs `.ignoresSafeArea()` to cover the entire screen.

**How to avoid:** Apply `.ignoresSafeArea()` to the night mode overlay. Also apply `colorMultiply` to the root view which naturally extends to edges.

**Warning signs:** Status bar area remains white/unfiltered in night mode; home indicator area is bright.

### Pitfall 3: @AppStorage Race Condition on Reset

**What goes wrong:** After calling `resetAll()` which removes all UserDefaults keys, views using `@AppStorage` for those keys might not immediately reflect the default values, causing a brief flash of incorrect state.

**Why it happens:** `@AppStorage` reads from UserDefaults at the property wrapper level. When the key is removed, it falls back to the default value specified in the `@AppStorage` initializer. If different views specify different defaults for the same key, they can show inconsistent values.

**How to avoid:** Define default values as constants in a single location (e.g., in the `SettingsKey` enum or a `SettingsDefaults` struct). Every `@AppStorage` declaration for the same key must use the same default value.

**Warning signs:** After reset, one view shows a different default than another for the same setting.

### Pitfall 4: Mail Composer Unavailable on Simulator or Devices Without Mail

**What goes wrong:** `MFMailComposeViewController.canSendMail()` returns false on simulator and devices without a configured mail account. Presenting the composer crashes the app.

**Why it happens:** The mail composer requires a configured mail account in the system Mail app.

**How to avoid:** Always check `MFMailComposeViewController.canSendMail()` before presenting. If unavailable, fall back to `mailto:` URL scheme (which opens the default mail app) or show an alert explaining the situation.

**Warning signs:** App crashes when tapping "Send Feedback" on simulator or new device without mail setup.

### Pitfall 5: Voice Volume Setting Not Applied to AVSpeechSynthesizer

**What goes wrong:** The voice volume slider in settings changes the `@AppStorage` value, but the `VoiceNavigationService` does not read the new value because it uses a hardcoded `utterance.volume = 1.0`.

**Why it happens:** The existing `VoiceNavigationService.speak()` method hardcodes the volume. The settings value and the service are not connected.

**How to avoid:** The `VoiceNavigationService` must read the voice volume from UserDefaults (or be passed the current volume) and apply it to each `AVSpeechUtterance.volume`. Since the service is `@Observable` and injected via environment, it can read `UserDefaults.standard.double(forKey: "voiceVolume")` or the value can be set on the service directly.

**Warning signs:** Changing voice volume in settings has no effect on actual voice prompt volume.

### Pitfall 6: High-Contrast Colors Not Applied to Map Overlays

**What goes wrong:** High-contrast theme colors are applied to app UI elements (buttons, HUD, text) but the map overlay materials (`.ultraThinMaterial`) and route polyline colors remain unchanged, creating inconsistent contrast.

**Why it happens:** SwiftUI materials and MapKit polylines do not automatically respond to custom high-contrast color changes. They use system defaults.

**How to avoid:** When high-contrast mode is active: (a) replace `.ultraThinMaterial` backgrounds with opaque, high-contrast backgrounds, (b) increase polyline stroke width, (c) add stronger borders/shadows to floating UI elements over the map.

**Warning signs:** Navigation HUD is readable in sunlight but has a semi-transparent background that washes out over a bright map.

## Code Examples

### Long Press Unlock with Circular Progress

```swift
// Source: SwiftUI LongPressGesture + Timer.publish pattern
struct ScreenLockOverlay: View {
    let onUnlock: () -> Void
    @State private var isHolding = false
    @State private var progress: CGFloat = 0
    @State private var timer: Timer?

    private let unlockDuration: CGFloat = 2.5 // seconds
    private let timerInterval: CGFloat = 0.05

    var body: some View {
        ZStack {
            // Dimmed background
            Color.black.opacity(0.4)
                .ignoresSafeArea()

            // Lock indicator
            VStack(spacing: 16) {
                ZStack {
                    // Background circle
                    Circle()
                        .stroke(Color.white.opacity(0.3), lineWidth: 6)
                        .frame(width: 100, height: 100)

                    // Progress circle
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(Color.white, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                        .frame(width: 100, height: 100)
                        .rotationEffect(.degrees(-90))
                        .animation(.linear(duration: timerInterval), value: progress)

                    Image(systemName: "lock.fill")
                        .font(.system(size: 36))
                        .foregroundStyle(.white)
                }

                Text("LOCKED")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)

                Text("Hold anywhere to unlock")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.7))
            }
        }
        .gesture(
            LongPressGesture(minimumDuration: unlockDuration)
                .onChanged { isPressing in
                    if isPressing {
                        startUnlockTimer()
                    }
                }
                .onEnded { _ in
                    onUnlock()
                    resetProgress()
                }
        )
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if !isHolding {
                        isHolding = true
                        startUnlockTimer()
                    }
                }
                .onEnded { _ in
                    resetProgress()
                }
        )
        .sensoryFeedback(.success, trigger: progress >= 1.0)
    }

    private func startUnlockTimer() {
        isHolding = true
        timer = Timer.scheduledTimer(withTimeInterval: timerInterval, repeats: true) { _ in
            Task { @MainActor in
                progress += timerInterval / unlockDuration
                if progress >= 1.0 {
                    timer?.invalidate()
                    onUnlock()
                }
            }
        }
    }

    private func resetProgress() {
        isHolding = false
        timer?.invalidate()
        timer = nil
        progress = 0
    }
}
```

### Settings Reset with Centralized Defaults

```swift
// Source: @AppStorage + UserDefaults.standard.removeObject pattern
enum SettingsKey: String, CaseIterable {
    case voiceNavigationEnabled
    case voiceVolume
    case defaultMapStyle
    case autoLockEnabled
    case autoLockSpeedThreshold
    case highContrastEnabled
    case autoBrightnessDetection
    case nightModeEnabled
    case hapticFeedbackEnabled
    case hasCompletedOnboarding
}

enum SettingsDefaults {
    static let voiceNavigationEnabled = true
    static let voiceVolume: Double = 1.0
    static let defaultMapStyle = "standard"
    static let autoLockEnabled = false
    static let autoLockSpeedThreshold: Double = 30.0 // km/h
    static let highContrastEnabled = false
    static let autoBrightnessDetection = false
    static let nightModeEnabled = false
    static let hapticFeedbackEnabled = true
}

// In SettingsViewModel:
func resetAllSettings() {
    for key in SettingsKey.allCases {
        UserDefaults.standard.removeObject(forKey: key.rawValue)
    }
    // @AppStorage properties auto-update to their declared defaults
}
```

### MFMailComposeViewController Wrapper

```swift
// Source: Standard UIViewControllerRepresentable pattern for MessageUI
import MessageUI
import SwiftUI

struct FeedbackEmailView: UIViewControllerRepresentable {
    @Environment(\.dismiss) private var dismiss
    let appVersion: String
    let buildNumber: String

    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let composer = MFMailComposeViewController()
        composer.mailComposeDelegate = context.coordinator
        composer.setToRecipients(["feedback@nasqaride.app"])
        composer.setSubject("Nasqa Ride Feedback v\(appVersion)")

        let body = """

        ---
        App: Nasqa Ride v\(appVersion) (\(buildNumber))
        iOS: \(UIDevice.current.systemVersion)
        Device: \(UIDevice.current.model)
        """
        composer.setMessageBody(body, isHTML: false)
        return composer
    }

    func updateUIViewController(_ uiViewController: MFMailComposeViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(dismiss: dismiss)
    }

    class Coordinator: NSObject, MFMailComposeViewControllerDelegate {
        let dismiss: DismissAction

        init(dismiss: DismissAction) {
            self.dismiss = dismiss
        }

        func mailComposeController(_ controller: MFMailComposeViewController,
                                    didFinishWith result: MFMailComposeResult,
                                    error: Error?) {
            dismiss()
        }
    }
}
```

### High-Contrast Color Definitions

```swift
// Source: Xcode Asset Catalog pattern + programmatic fallback
extension NasqaTheme {
    /// Colors that adapt to high-contrast mode
    enum Colors {
        // Primary text: black in light, white in dark, extra bold in high-contrast
        static func primaryText(isHighContrast: Bool) -> Color {
            isHighContrast ? .primary : .primary
        }

        // HUD background: replaces .ultraThinMaterial with opaque in high-contrast
        static func hudBackground(isHighContrast: Bool) -> some ShapeStyle {
            if isHighContrast {
                return AnyShapeStyle(Color.black.opacity(0.9))
            } else {
                return AnyShapeStyle(.ultraThinMaterial)
            }
        }

        // Button background for sunlight readability
        static func buttonBackground(isHighContrast: Bool) -> Color {
            isHighContrast ? Color.black : Color(.systemGray5)
        }

        // Button foreground
        static func buttonForeground(isHighContrast: Bool) -> Color {
            isHighContrast ? Color.white : .primary
        }
    }
}
```

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| `UIImpactFeedbackGenerator().impactOccurred()` | `.sensoryFeedback(.impact, trigger:)` | iOS 17 (2023) | Declarative haptics; no UIKit import needed; auto-handles device capabilities |
| Manual `UITraitCollection.userInterfaceStyle` observation | `@Environment(\.colorScheme)` | iOS 14 (2020) | Automatic SwiftUI updates; zero observation code |
| `ObservableObject` + `@Published` | `@Observable` macro + `@State` | iOS 17 (2023) | Already used throughout codebase; finer-grained view updates |
| `presentViewController` for mail | `UIViewControllerRepresentable` | SwiftUI 1.0 (2019) | Standard bridge pattern; already used for `CNContactPickerViewController` in Calls |
| Manual `NSUserDefaults` registration | `@AppStorage` with default values | iOS 14 (2020) | Already used in codebase; simpler, reactive |
| `UIAccessibility.isInvertColorsEnabled` | `@Environment(\.colorSchemeContrast)` | iOS 17 (2023) | More precise; detects "Increase Contrast" setting specifically |

**Deprecated/outdated:**
- `UIScreen.main` is deprecated as of iOS 16; use `UIApplication.shared.connectedScenes` to get the current window scene's screen. However, `UIScreen.main.brightness` and `UIScreen.brightnessDidChangeNotification` still work and are the only practical API for brightness monitoring.

## Open Questions

1. **Exact brightness threshold for auto high-contrast**
   - What we know: `UIScreen.main.brightness` returns 0.0-1.0 where 1.0 is maximum brightness. When iOS auto-brightness is enabled, this value reflects the actual screen brightness set by the system.
   - What's unclear: The optimal threshold value (0.7? 0.8? 0.9?) for activating high-contrast mode. This depends on the device, screen technology, and ambient conditions.
   - Recommendation: Start with 0.8 as the threshold (bright enough to suggest outdoor use). Make it adjustable if needed during testing. The user can always use the manual toggle.

2. **Night mode interaction with dark mode**
   - What we know: Night mode forces `.preferredColorScheme(.dark)` and applies a red overlay. Dark mode follows the system setting.
   - What's unclear: When both are active (system dark mode ON + night mode ON), the red overlay should work correctly because night mode forces dark mode anyway. But the interaction needs testing.
   - Recommendation: When night mode is active, always force dark mode regardless of system setting. When night mode is off, follow system setting (per CONTEXT.md decision).

3. **Lock overlay zIndex vs incoming call overlay**
   - What we know: The lock overlay needs zIndex 200 (above incoming call overlay at 100). But incoming calls should still be visible when locked.
   - What's unclear: Should the incoming call overlay appear ABOVE the lock overlay? The user needs to see incoming calls even while locked, but they cannot interact with them (locked).
   - Recommendation: Show incoming call overlay ABOVE the lock overlay (zIndex 300 when locked). The system handles actual call acceptance via the Lock Screen anyway. The in-app accept/reject buttons are no-ops for cellular calls (per Phase 4 decision [04-04]).

4. **Open source licenses section content**
   - What we know: The app uses SpotifyiOS (SPM) and potentially Stadia Maps tiles.
   - What's unclear: Which licenses need to be attributed and the exact text required.
   - Recommendation: Include Spotify iOS SDK license and Stadia Maps attribution. Read the actual license files from the SPM packages at build time or embed manually.

## Sources

### Primary (HIGH confidence)
- [Apple Developer: allowsHitTesting](https://developer.apple.com/documentation/swiftui/view/allowshittesting(_:)) -- Touch event blocking mechanism
- [Apple Developer: ColorSchemeContrast](https://developer.apple.com/documentation/swiftui/colorschemecontrast) -- Detecting iOS Increase Contrast accessibility setting
- [Apple Developer: UIScreen.brightnessDidChangeNotification](https://developer.apple.com/documentation/uikit/uiscreen/brightnessdidchangenotification) -- Screen brightness change observation
- [Apple Developer: sensoryFeedback](https://developer.apple.com/documentation/swiftui/view/sensoryfeedback(_:trigger:)) -- SwiftUI native haptic feedback (iOS 17+)
- [Apple Developer: preferredColorScheme](https://developer.apple.com/documentation/swiftui/view/preferredcolorscheme(_:)) -- Setting light/dark mode preference
- [Apple Developer: AppStorage](https://developer.apple.com/documentation/swiftui/appstorage) -- UserDefaults property wrapper
- [Hacking with Swift: allowsHitTesting](https://www.hackingwithswift.com/quick-start/swiftui/how-to-disable-taps-for-a-view-using-allowshittesting) -- Practical examples of touch blocking
- [Hacking with Swift: sensoryFeedback](https://www.hackingwithswift.com/quick-start/swiftui/how-to-add-haptic-effects-using-sensory-feedback) -- Haptic feedback patterns

### Secondary (MEDIUM confidence)
- [Daniel Lyons: Night Mode in SwiftUI](https://dandylyons.net/posts/implement-swiftui-night-mode/) -- Red-tinted night mode implementation using blend modes
- [Create with Swift: Supporting Increase Contrast](https://www.createwithswift.com/supporting-increase-contrast-in-your-app-to-enhance-accessibility/) -- High contrast color set configuration in Xcode
- [Cocoacasts: Reset UserDefaults](https://cocoacasts.com/ud-8-how-to-clear-or-reset-user-defaults-in-swift) -- UserDefaults reset patterns
- [CodeWithChris: Sending Email in SwiftUI](https://codewithchris.com/sending-email-in-swiftui/) -- MFMailComposeViewController wrapper
- [Sarunw: Circular Progress Bar](https://sarunw.com/posts/swiftui-circular-progress-bar/) -- SwiftUI circular progress using Circle.trim

### Tertiary (LOW confidence)
- [Apple Developer Forums: SensorKit](https://developer.apple.com/forums/tags/sensorkit) -- Confirmed SensorKit requires research study approval (not available for consumer apps)
- [Medium: Brightness Level in iOS](https://medium.com/@nayananp/brightness-level-in-the-application-using-swift-ios-9f4f527a0bd4) -- UIScreen.brightness usage patterns

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH -- All native Apple frameworks; no third-party dependencies needed; all APIs verified via Apple documentation
- Architecture: HIGH -- Patterns follow existing codebase conventions (@Observable services, environment injection, UIViewControllerRepresentable for UIKit bridges)
- Pitfalls: HIGH -- Touch blocking, safe area coverage, settings reset race conditions, and mail composer availability are well-documented SwiftUI issues
- Night mode: MEDIUM -- Blend mode approach is documented but interaction with MapKit map views needs testing (map content may not respond to blend overlays)

**Research date:** 2026-02-09
**Valid until:** 2026-03-09 (stable -- all APIs are mature and unlikely to change)
