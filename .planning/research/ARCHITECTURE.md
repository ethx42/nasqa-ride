# Architecture Research: Theming + i18n Integration

**Domain:** SwiftUI theming and internationalization with @Observable architecture
**Researched:** 2026-02-09
**Confidence:** HIGH

## Executive Summary

Theming and i18n integration with SwiftUI's @Observable architecture follows well-established patterns that align perfectly with NasqaRide's existing service-based environment injection. The recommended approach uses:

- **ThemeManager** as @Observable service (SSOT for theme state)
- **String Catalogs** (.xcstrings) for type-safe localization
- **Environment injection** for app-wide theme and locale access
- **@AppStorage** for persistent user preferences (theme, language)
- **Incremental migration** to avoid big-bang rewrites

This architecture maintains the existing SSOT principle while adding minimal complexity.

## Standard Architecture

### System Overview

```
┌─────────────────────────────────────────────────────────────────┐
│                      Presentation Layer                          │
├─────────────────────────────────────────────────────────────────┤
│  ┌────────────┐  ┌──────────────┐  ┌────────────────────────┐   │
│  │  MainTab   │  │  MapView     │  │  RecordingView         │   │
│  │  View      │  │              │  │                        │   │
│  └─────┬──────┘  └──────┬───────┘  └──────────┬─────────────┘   │
│        │                │                     │                 │
│        └────────────────┴─────────────────────┘                 │
│                         │                                       │
│              @Environment(ThemeManager.self)                    │
│              @Environment(\.locale)                             │
│                         │                                       │
├─────────────────────────┴───────────────────────────────────────┤
│                      Service Layer                               │
├─────────────────────────────────────────────────────────────────┤
│  ┌──────────────────┐  ┌────────────────────────────────────┐   │
│  │  ThemeManager    │  │  Existing Services                 │   │
│  │  @Observable     │  │  (Location, Navigation, Media)     │   │
│  │                  │  │  @Observable                       │   │
│  │  - activeTheme   │  │                                    │   │
│  │  - @AppStorage   │  │                                    │   │
│  └──────────────────┘  └────────────────────────────────────┘   │
│                                                                  │
├──────────────────────────────────────────────────────────────────┤
│                      Data Layer                                  │
├──────────────────────────────────────────────────────────────────┤
│  ┌────────────────┐  ┌────────────────┐  ┌──────────────────┐   │
│  │  Theme         │  │  String        │  │  UserDefaults    │   │
│  │  Protocol      │  │  Catalog       │  │                  │   │
│  │                │  │  (.xcstrings)  │  │  - theme ID      │   │
│  │  - colors      │  │                │  │  - language      │   │
│  │  - spacing     │  │  LocalizedKey  │  │                  │   │
│  └────────────────┘  └────────────────┘  └──────────────────┘   │
└──────────────────────────────────────────────────────────────────┘
```

### Component Responsibilities

| Component | Responsibility | Integration Point |
|-----------|----------------|-------------------|
| **ThemeManager** | SSOT for active theme, persistence, theme switching | Injected via `.environment(themeManager)` at app root |
| **Theme Protocol** | Defines color palettes, spacing constants | Implemented by concrete theme structs (NasqaClassicTheme, etc.) |
| **String Catalog** | Stores all localized strings (EN, ES) | Accessed via `Text("key")` or `String(localized:)` |
| **LocalizationManager** | SSOT for language override, locale state | Injected via `.environment(localizationManager)` at app root |
| **L10n Enum** | Type-safe string keys | Generated from String Catalog (optional but recommended) |
| **Themed Components** | UI components accepting theme colors | Modified GloveButton, PageIndicatorView, new ThemePicker |

## Recommended Project Structure

```
NasqaRide/
├── Services/
│   ├── ThemeManager.swift          # @Observable theme service (NEW)
│   ├── LocalizationManager.swift   # @Observable locale service (NEW)
│   ├── LocationService.swift       # (existing)
│   ├── NavigationService.swift     # (existing)
│   └── MediaPlaybackService.swift  # (existing)
├── Models/
│   ├── Theme.swift                 # Theme protocol + concrete themes (NEW)
│   └── L10n.swift                  # Type-safe localization enum (NEW, optional)
├── Theme/
│   ├── NasqaClassicTheme.swift     # Default 8-bit theme (NEW)
│   ├── NasqaDarkTheme.swift        # Dark variant (NEW, future)
│   └── NasqaTheme.swift            # Constants (EXISTING, modified)
├── Components/
│   ├── GloveButton.swift           # Modified to accept theme colors
│   ├── PageIndicatorView.swift     # Modified to accept theme colors
│   └── ThemePicker.swift           # New component for Settings (NEW)
├── Views/
│   ├── Settings/
│   │   ├── SettingsView.swift      # Modified to add theme/language settings
│   │   ├── ThemePreviewView.swift  # Theme preview cards (NEW)
│   │   └── LanguagePickerView.swift # Language selector (NEW)
│   ├── MainTabView.swift           # Modified to use theme colors
│   └── [other views]               # Incrementally migrated
├── Resources/
│   └── Localizable.xcstrings       # String Catalog (NEW)
└── Supporting Files/
    └── NasqaRideApp.swift          # App root with environment injection
```

### Structure Rationale

- **Services/**: ThemeManager and LocalizationManager colocated with existing services, follows established pattern
- **Models/**: Theme protocol and L10n enum are domain models, not services (stateless contracts)
- **Theme/**: Dedicated folder for theme implementations (keeps concrete themes organized)
- **Components/**: Reusable UI components modified to accept theme parameters
- **Resources/**: String Catalog lives here (Xcode convention)

## Architectural Patterns

### Pattern 1: Environment Injection with @Observable

**What:** ThemeManager and LocalizationManager are @Observable classes injected at app root via `.environment()`, accessible to all descendant views via `@Environment` property wrapper.

**When to use:** For app-wide shared state that multiple views need to observe (theme, locale, location, etc.)

**Trade-offs:**
- ✅ Eliminates prop drilling (no passing theme through 5 view layers)
- ✅ Automatic UI updates when observable properties change
- ✅ Maintains SSOT principle (one ThemeManager instance)
- ❌ Less explicit than passing dependencies (can't see environment dependencies from function signature)
- ❌ Requires iOS 17+ for @Observable macro (acceptable for NasqaRide)

**Example:**

```swift
// Services/ThemeManager.swift
import SwiftUI
import Observation

@Observable
final class ThemeManager {
    // SSOT for active theme
    var activeTheme: any Theme
    
    // Persistence via @AppStorage (UserDefaults bridge)
    @AppStorage("selectedThemeID") private var themeID: String = "classic"
    
    init() {
        self.activeTheme = Self.theme(for: themeID)
    }
    
    func setTheme(_ theme: any Theme) {
        activeTheme = theme
        themeID = theme.id
    }
    
    private static func theme(for id: String) -> any Theme {
        switch id {
        case "classic": return NasqaClassicTheme()
        default: return NasqaClassicTheme()
        }
    }
}

// NasqaRideApp.swift
@main
struct NasqaRideApp: App {
    @State private var themeManager = ThemeManager()
    @State private var localizationManager = LocalizationManager()
    
    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environment(themeManager)
                .environment(localizationManager)
                .environment(\.locale, localizationManager.currentLocale)
        }
    }
}

// Views/MapView.swift
struct MapView: View {
    @Environment(ThemeManager.self) private var themeManager
    
    var body: some View {
        ZStack {
            // Use theme colors
            Color(themeManager.activeTheme.colors.background)
                .ignoresSafeArea()
            
            GloveButton(
                title: L10n.startRecording,
                backgroundColor: themeManager.activeTheme.colors.primary,
                foregroundColor: themeManager.activeTheme.colors.onPrimary,
                action: { /* ... */ }
            )
        }
    }
}
```

### Pattern 2: Protocol-Based Theme Abstraction

**What:** Define `Theme` protocol with required color/spacing properties. Concrete theme structs (NasqaClassicTheme, NasqaDarkTheme) conform to protocol.

**When to use:** When supporting multiple themes (classic, dark, high-contrast) or when design system may evolve

**Trade-offs:**
- ✅ Easy to add new themes (just conform to protocol)
- ✅ Type-safe access to theme properties
- ✅ Protocol extensions can provide shared functionality
- ❌ Slight indirection (accessing `theme.colors.primary` vs `Color.primary`)

**Example:**

```swift
// Models/Theme.swift
protocol Theme {
    var id: String { get }
    var displayName: String { get }
    var colors: ThemeColors { get }
    var spacing: ThemeSpacing { get }
}

struct ThemeColors {
    let primary: Color
    let onPrimary: Color
    let background: Color
    let surface: Color
    let onSurface: Color
    let error: Color
    let onError: Color
    // Semantic, not raw colors
}

struct ThemeSpacing {
    let small: CGFloat = 8
    let medium: CGFloat = 16
    let large: CGFloat = 24
    let minimumTouchTarget: CGFloat = 60 // From NasqaTheme
}

// Theme/NasqaClassicTheme.swift
struct NasqaClassicTheme: Theme {
    let id = "classic"
    let displayName = "Nasqa Classic"
    
    let colors = ThemeColors(
        primary: Color(hex: "#FF6B35"),
        onPrimary: Color.white,
        background: Color(hex: "#FFF8F0"),
        surface: Color.white,
        onSurface: Color.black,
        error: Color(hex: "#D32F2F"),
        onError: Color.white
    )
    
    let spacing = ThemeSpacing()
}
```

### Pattern 3: String Catalog with Type-Safe L10n Enum

**What:** Store localized strings in String Catalog (.xcstrings), generate type-safe L10n enum for compile-time safety.

**When to use:** Always for modern SwiftUI apps (Xcode 15+). String Catalogs are the current standard.

**Trade-offs:**
- ✅ Type-safe localization (autocomplete, compile errors for missing keys)
- ✅ Automatic string extraction by Xcode (no manual NSLocalizedString calls)
- ✅ Single file for all languages (EN, ES in one .xcstrings)
- ✅ Visual editor in Xcode
- ❌ Requires Xcode 15+ (acceptable for NasqaRide)
- ❌ L10n enum generation requires build script or manual maintenance

**Example:**

```swift
// Models/L10n.swift (type-safe wrapper, optional but recommended)
enum L10n {
    // Map view
    static let startRecording = String(localized: "map.start_recording")
    static let stopRecording = String(localized: "map.stop_recording")
    
    // Settings view
    static let settingsTitle = String(localized: "settings.title")
    static let themeSection = String(localized: "settings.theme_section")
    static let languageSection = String(localized: "settings.language_section")
    
    // Themes
    static let themeClassic = String(localized: "theme.classic")
    static let themeDark = String(localized: "theme.dark")
    
    // Languages
    static let languageEnglish = String(localized: "language.english")
    static let languageSpanish = String(localized: "language.spanish")
}

// Resources/Localizable.xcstrings (JSON structure, edited via Xcode UI)
// {
//   "sourceLanguage": "en",
//   "strings": {
//     "map.start_recording": {
//       "extractionState": "manual",
//       "localizations": {
//         "en": { "stringUnit": { "value": "Start Recording" }},
//         "es": { "stringUnit": { "value": "Iniciar Grabación" }}
//       }
//     }
//   }
// }

// Usage in views
Text(L10n.startRecording)  // Type-safe, autocomplete
```

### Pattern 4: Locale Override with LocalizationManager

**What:** LocalizationManager maintains SSOT for user's selected language, independent of system locale. Uses @AppStorage for persistence and injects `.environment(\.locale)` at app root.

**When to use:** When app needs language switching without requiring user to change device settings.

**Trade-offs:**
- ✅ User can switch language in-app
- ✅ Persists across app launches
- ✅ Doesn't affect system language
- ❌ Requires manual locale injection at app root
- ❌ Some system-provided strings (alerts, share sheets) still use system language

**Example:**

```swift
// Services/LocalizationManager.swift
import SwiftUI
import Observation

@Observable
final class LocalizationManager {
    var currentLocale: Locale {
        Locale(identifier: languageCode)
    }
    
    @AppStorage("selectedLanguage") private var languageCode: String = "en"
    
    func setLanguage(_ code: String) {
        languageCode = code
    }
    
    var availableLanguages: [(code: String, name: String)] {
        [
            ("en", "English"),
            ("es", "Español")
        ]
    }
}

// NasqaRideApp.swift
@main
struct NasqaRideApp: App {
    @State private var localizationManager = LocalizationManager()
    
    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environment(localizationManager)
                .environment(\.locale, localizationManager.currentLocale)
        }
    }
}

// Views/Settings/LanguagePickerView.swift
struct LanguagePickerView: View {
    @Environment(LocalizationManager.self) private var localizationManager
    
    var body: some View {
        List(localizationManager.availableLanguages, id: \.code) { language in
            Button(language.name) {
                localizationManager.setLanguage(language.code)
            }
        }
    }
}
```

### Pattern 5: Incremental Component Migration

**What:** Refactor existing components to accept theme parameters instead of hardcoded colors. Migrate views incrementally, starting with Settings UI, then high-traffic screens.

**When to use:** When adding theming to an existing app with many views.

**Trade-offs:**
- ✅ Avoids big-bang rewrite (lower risk)
- ✅ Can ship features during migration
- ✅ Allows testing theme system on small surface area first
- ❌ Mixed state during migration (some views themed, some hardcoded)
- ❌ Requires discipline to complete migration

**Example:**

```swift
// BEFORE: Components/GloveButton.swift (hardcoded colors)
struct GloveButton: View {
    let title: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .foregroundColor(.white)  // HARDCODED
        }
        .frame(minHeight: NasqaTheme.minimumTouchTarget)
        .background(Color.blue)  // HARDCODED
    }
}

// AFTER: Components/GloveButton.swift (theme-aware)
struct GloveButton: View {
    let title: String
    let backgroundColor: Color
    let foregroundColor: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .foregroundColor(foregroundColor)  // Injected
        }
        .frame(minHeight: NasqaTheme.minimumTouchTarget)
        .background(backgroundColor)  // Injected
    }
}

// Usage (old views can still hardcode, new views use theme)
struct MapView: View {
    @Environment(ThemeManager.self) private var themeManager
    
    var body: some View {
        GloveButton(
            title: L10n.startRecording,
            backgroundColor: themeManager.activeTheme.colors.primary,
            foregroundColor: themeManager.activeTheme.colors.onPrimary,
            action: { /* ... */ }
        )
    }
}
```

## Data Flow

### Theme Selection Flow

```
User taps theme in Settings
    ↓
ThemePreviewView.onTapGesture
    ↓
ThemeManager.setTheme(newTheme)
    ↓
ThemeManager.activeTheme = newTheme
ThemeManager.themeID = newTheme.id  (@AppStorage writes to UserDefaults)
    ↓
@Observable triggers view invalidation
    ↓
All views observing ThemeManager re-render with new colors
```

### Localization Flow

```
User selects language in Settings
    ↓
LanguagePickerView button action
    ↓
LocalizationManager.setLanguage(code)
    ↓
LocalizationManager.languageCode = code  (@AppStorage writes to UserDefaults)
LocalizationManager.currentLocale updates
    ↓
App root .environment(\.locale, currentLocale) propagates
    ↓
All Text() views re-render with new localized strings
```

### Persistence Flow

```
App Launch
    ↓
ThemeManager.init() reads @AppStorage("selectedThemeID")
LocalizationManager.init() reads @AppStorage("selectedLanguage")
    ↓
Managers injected into environment at app root
    ↓
Views observe managers and render with persisted preferences
```

### Key Data Flows

1. **Theme state propagation:** ThemeManager (SSOT) → @Environment → Views (derived state)
2. **Locale state propagation:** LocalizationManager (SSOT) → @Environment → SwiftUI locale → Text() views
3. **Persistence:** @AppStorage (UserDefaults) ↔ ThemeManager/LocalizationManager (bidirectional sync)
4. **Component theming:** ThemeManager.activeTheme → View extracts colors → Passes to GloveButton/PageIndicatorView

## Integration Points

### New Components

| Component | Purpose | Environment Dependencies |
|-----------|---------|-------------------------|
| ThemeManager | SSOT for active theme, theme switching | None (injected into environment) |
| LocalizationManager | SSOT for locale override | None (injected into environment) |
| Theme Protocol | Contract for theme implementations | None (stateless data) |
| L10n Enum | Type-safe localization keys | None (wraps String Catalog) |
| ThemePicker | Settings UI for theme selection | ThemeManager |
| LanguagePickerView | Settings UI for language selection | LocalizationManager |

### Modified Components

| Component | Change Required | Migration Effort |
|-----------|----------------|------------------|
| GloveButton | Accept `backgroundColor`, `foregroundColor` parameters | Low (add 2 parameters) |
| PageIndicatorView | Accept `activeColor`, `inactiveColor` parameters | Low (add 2 parameters) |
| MainTabView | Replace hardcoded colors with theme colors | Medium (5 tabs, multiple color references) |
| SettingsView | Add theme/language sections | Medium (new sections, navigation) |
| MapView | Replace hardcoded colors with theme colors | Medium (multiple UI elements) |
| RecordingView | Replace hardcoded colors with theme colors | Medium (multiple UI elements) |

### Existing Services (No Changes)

| Service | Why Unchanged |
|---------|---------------|
| LocationService | Theme/i18n don't affect location logic |
| NavigationService | Theme/i18n don't affect navigation logic |
| MediaPlaybackService | Theme/i18n don't affect media logic |

**Rationale:** Services own domain state. ThemeManager is a new domain (UI preferences), so it's a new service. Existing services maintain their responsibilities (SSOT principle, separation of concerns).

## Build Order & Dependencies

### Phase 1: Foundation (No View Changes)

**Tasks:**
1. Create `Theme.swift` protocol and `ThemeColors`/`ThemeSpacing` structs
2. Implement `NasqaClassicTheme.swift`
3. Create `ThemeManager.swift` (@Observable service)
4. Create `LocalizationManager.swift` (@Observable service)
5. Create `Localizable.xcstrings` String Catalog
6. Create `L10n.swift` enum (optional but recommended)
7. Inject managers into environment at app root (`NasqaRideApp.swift`)

**Dependencies:** None (pure additive work)

**Validation:** Build succeeds, no runtime changes (managers injected but not used yet)

### Phase 2: Settings UI (First Themed UI)

**Tasks:**
1. Create `ThemePreviewView.swift` (shows theme with sample colors)
2. Create `ThemePicker.swift` (grid of theme preview cards)
3. Create `LanguagePickerView.swift` (list of languages)
4. Modify `SettingsView.swift` to add theme/language sections
5. Localize all Settings strings to String Catalog

**Dependencies:** Phase 1 complete (requires ThemeManager, LocalizationManager, L10n)

**Validation:** Settings screen shows theme picker and language picker, selections persist, UI updates on change

### Phase 3: Component Refactoring

**Tasks:**
1. Modify `GloveButton.swift` to accept color parameters
2. Modify `PageIndicatorView.swift` to accept color parameters
3. Update existing callsites to pass colors (can use hardcoded colors temporarily)

**Dependencies:** Phase 1 complete (no dependency on Phase 2)

**Validation:** Build succeeds, no visual regressions (components accept colors but callsites still hardcode)

### Phase 4: View Migration (Incremental)

**Tasks:**
1. Migrate `MainTabView.swift` to use `themeManager.activeTheme.colors`
2. Migrate `MapView.swift` to use theme colors and L10n strings
3. Migrate `RecordingView.swift` to use theme colors and L10n strings
4. Migrate remaining views (MusicView, SettingsView details, etc.)

**Dependencies:** Phases 1, 2, 3 complete (requires ThemeManager, refactored components)

**Validation:** All views render with theme colors, switching theme in Settings updates all views

### Phase 5: Polish & Cleanup

**Tasks:**
1. Remove hardcoded colors from `NasqaTheme.swift` (migrate to theme protocol)
2. Search codebase for `.foregroundColor(.blue)`, `Color.red`, etc. (ensure none remain)
3. Search codebase for `Text("Hardcoded String")` (ensure all use L10n)
4. Add theme preview screenshots to Settings
5. Test on all devices (iPhone SE to Pro Max, iPad)
6. Test in both languages (EN, ES)

**Dependencies:** Phase 4 complete (all views migrated)

**Validation:** No hardcoded colors/strings found, app fully themed and localized

### Dependency Graph

```
Phase 1 (Foundation)
    ↓
    ├─→ Phase 2 (Settings UI)
    │       ↓
    └─→ Phase 3 (Component Refactoring)
            ↓
Phase 4 (View Migration)
    ↓
Phase 5 (Polish)
```

**Critical Path:** Phase 1 blocks everything. Phases 2 and 3 can run in parallel. Phase 4 requires both 2 and 3. Phase 5 is final cleanup.

## Anti-Patterns

### Anti-Pattern 1: Duplicating Theme State

**What people do:** Store active theme in both ThemeManager and UserDefaults separately, manually sync them.

```swift
// ❌ BAD: Duplicated state
@Observable
class ThemeManager {
    var activeTheme: Theme  // SSOT?
}

class SettingsViewModel {
    @AppStorage("themeID") var themeID: String  // Also SSOT?
    
    func saveTheme(_ theme: Theme) {
        // Manual sync nightmare
        UserDefaults.standard.set(theme.id, forKey: "themeID")
    }
}
```

**Why it's wrong:** Violates SSOT principle. Two sources of truth for theme state means sync bugs (theme changes but ID doesn't update, or vice versa). This creates race conditions and inconsistent UI.

**Do this instead:** Use `@AppStorage` inside ThemeManager to bridge UserDefaults automatically.

```swift
// ✅ GOOD: Single source of truth
@Observable
final class ThemeManager {
    var activeTheme: any Theme {
        didSet {
            themeID = activeTheme.id  // Auto-sync to UserDefaults
        }
    }
    
    @AppStorage("selectedThemeID") private var themeID: String = "classic"
    
    init() {
        self.activeTheme = Self.theme(for: themeID)
    }
}
```

### Anti-Pattern 2: Hardcoding Colors in Components

**What people do:** Create themed components that hardcode theme color keys internally.

```swift
// ❌ BAD: Component couples to specific theme structure
struct ThemedButton: View {
    @Environment(ThemeManager.self) private var themeManager
    
    var body: some View {
        Button("Action") { }
            .foregroundColor(themeManager.activeTheme.colors.primary)  // Hardcoded semantic
    }
}
```

**Why it's wrong:** Component can only ever use `primary` color. Can't reuse for secondary actions, errors, etc. Forces creation of `ThemedSecondaryButton`, `ThemedErrorButton`, etc. (explosion of components).

**Do this instead:** Accept color parameters, let caller decide semantics.

```swift
// ✅ GOOD: Component accepts color as parameter
struct GloveButton: View {
    let backgroundColor: Color
    let foregroundColor: Color
    
    var body: some View {
        Button("Action") { }
            .foregroundColor(foregroundColor)
            .background(backgroundColor)
    }
}

// Caller provides semantic mapping
GloveButton(
    backgroundColor: themeManager.activeTheme.colors.primary,
    foregroundColor: themeManager.activeTheme.colors.onPrimary
)
```

### Anti-Pattern 3: Using NSLocalizedString in SwiftUI

**What people do:** Mix legacy `NSLocalizedString` with SwiftUI localization.

```swift
// ❌ BAD: Mixing localization APIs
Text(NSLocalizedString("settings.title", comment: "Settings title"))
```

**Why it's wrong:** NSLocalizedString requires manual string extraction, doesn't integrate with String Catalogs, and adds boilerplate (`comment` parameter). SwiftUI's `Text()` handles localization automatically with String Catalogs.

**Do this instead:** Use `String(localized:)` or `Text()` directly.

```swift
// ✅ GOOD: SwiftUI-native localization
Text(L10n.settingsTitle)  // L10n wraps String(localized:)

// Or direct string literal (auto-localized via String Catalog)
Text("Settings")  // Xcode extracts to String Catalog automatically
```

### Anti-Pattern 4: Conditional View Modifiers for Theming

**What people do:** Use conditional logic to apply different modifiers based on theme.

```swift
// ❌ BAD: Conditional modifiers
Text("Hello")
    .if(themeManager.activeTheme.id == "dark") { view in
        view.foregroundColor(.white)
    } else: { view in
        view.foregroundColor(.black)
    }
```

**Why it's wrong:** Creates `_ConditionalContent` wrappers that SwiftUI must manage, hurts performance, obfuscates view hierarchy. Hard to reason about which branch is active.

**Do this instead:** Compute the value, apply modifier once.

```swift
// ✅ GOOD: Compute value, apply modifier unconditionally
Text("Hello")
    .foregroundColor(themeManager.activeTheme.colors.onBackground)
```

### Anti-Pattern 5: Global Singleton ThemeManager

**What people do:** Create ThemeManager as global singleton instead of environment injection.

```swift
// ❌ BAD: Global singleton
class ThemeManager {
    static let shared = ThemeManager()  // Singleton
}

// Usage
Text("Hello")
    .foregroundColor(ThemeManager.shared.activeTheme.colors.primary)
```

**Why it's wrong:** Hard to test (can't inject mock), violates SwiftUI's declarative philosophy, doesn't integrate with environment system (no automatic view invalidation).

**Do this instead:** Use environment injection.

```swift
// ✅ GOOD: Environment injection
@main
struct NasqaRideApp: App {
    @State private var themeManager = ThemeManager()
    
    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environment(themeManager)
        }
    }
}

// Usage
struct MapView: View {
    @Environment(ThemeManager.self) private var themeManager
    
    var body: some View {
        Text("Hello")
            .foregroundColor(themeManager.activeTheme.colors.primary)
    }
}
```

## Scaling Considerations

| Scale | Architecture Adjustments |
|-------|--------------------------|
| 1-3 themes | Current architecture sufficient. Protocol-based themes scale easily. |
| 4-10 themes | Consider theme categories (light, dark, high-contrast). Add `ThemeCategory` enum. |
| 10+ themes | Add theme marketplace/download capability. Store themes as JSON, load dynamically. |

| Scale | Localization Adjustments |
|-------|--------------------------|
| 2-5 languages | String Catalog handles this natively. Current architecture sufficient. |
| 6-15 languages | Consider professional translation service integration (export/import workflows). |
| 15+ languages | Add RTL language support (Arabic, Hebrew). Audit layouts for `.leading`/`.trailing`. |

### Scaling Priorities

1. **First bottleneck:** Too many theme variants bloat app bundle. **Fix:** Dynamic theme loading from remote JSON (only download user's selected theme).
2. **Second bottleneck:** String Catalog becomes unwieldy with 50+ languages. **Fix:** Split by feature domain (`Settings.xcstrings`, `Map.xcstrings`, etc.).

## Testing Strategy

### Unit Tests

**ThemeManager:**
- `testThemeSelection_persistsToUserDefaults`
- `testThemeInitialization_loadsFromUserDefaults`
- `testActiveTheme_notifiesObservers`

**LocalizationManager:**
- `testLanguageSelection_persistsToUserDefaults`
- `testCurrentLocale_reflectsSelectedLanguage`

### UI Tests

**Theme Switching:**
- Open Settings → Select new theme → Verify all screens update colors
- Restart app → Verify theme persists

**Language Switching:**
- Open Settings → Select Spanish → Verify all strings update to ES
- Restart app → Verify language persists

**Component Theming:**
- Verify GloveButton renders with theme colors
- Verify PageIndicatorView renders with theme colors
- Test on smallest device (iPhone SE) and largest (iPhone Pro Max)

## Sources

**Theming:**
- [Designing a Scalable App-Wide Theming System in SwiftUI](https://www.sagarunagar.com/blog/app-wide-theming-swiftui) - MEDIUM confidence (comprehensive pattern, verified with multiple sources)
- [Effortless SwiftUI Theming](https://alexanderweiss.dev/blog/2025-01-19-effortless-swiftui-theming) - MEDIUM confidence (recent, aligns with @Observable pattern)
- [Dynamic Theming in SwiftUI Apps](https://blog.lukeroberts.co/posts/dynamic-theming/) - MEDIUM confidence (@Observable integration)

**Localization:**
- [Localize your SwiftUI app - WWDC21](https://developer.apple.com/videos/play/wwdc2021/10220/) - HIGH confidence (official Apple documentation)
- [String Catalogs in Xcode 15](https://blog.stackademic.com/string-catalogs-in-xcode-15-elevating-swiftui-localization-fcb8a38d0e35) - MEDIUM confidence (Xcode 15+ standard)
- [Migrate to String Catalog](https://stringcatalog.com/articles/migrate-strings-file-to-string-catalog-xcode) - MEDIUM confidence (migration guide)

**@Observable & Environment:**
- [Sharing @Observable objects through SwiftUI's environment](https://hackingwithswift.com/books/ios-swiftui/sharing-observable-objects-through-swiftuis-environment) - HIGH confidence (Hacking with Swift, verified pattern)
- [@Entry macro](https://swiftwithmajid.com/2024/07/09/introducing-entry-macro-in-swiftui/) - MEDIUM confidence (Xcode 16+ feature)

**Persistence:**
- [@AppStorage best practices](https://swift-pal.com/swiftui-data-persistence-in-2025-swiftdata-core-data-appstorage-scenestorage-explained-f10a012c7c00) - MEDIUM confidence (2025 guide)
- [Saving User Preferences with @AppStorage](https://azamsharp.com/2025/03/25/saving-user-preferences-in-swiftui) - MEDIUM confidence (Codable/RawRepresentable pattern)

---
*Architecture research for: NasqaRide theming + i18n integration*
*Researched: 2026-02-09*
