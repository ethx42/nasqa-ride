# Stack Research — UI Refactor (Theming + i18n + 8-Bit Design)

**Domain:** iOS SwiftUI theming, internationalization, design system  
**Researched:** 2026-02-10  
**Confidence:** HIGH

## Executive Summary

This stack research addresses **only** the new capabilities needed for the v1.1 UI refactor milestone: user-selectable themes, internationalization (English + Spanish), and 8-bit design language. The existing validated stack (SwiftUI, MapKit, Combine, @Observable architecture) remains unchanged.

**Key recommendation:** Use native iOS/SwiftUI capabilities exclusively. No third-party dependencies required. String Catalog (.xcstrings) for localization, Environment-based theming with asset catalog colors, and built-in SF Symbols for iconography provide everything needed for this milestone.

---

## Recommended Stack

### Core Technologies

| Technology | Version | Purpose | Why Recommended |
|------------|---------|---------|-----------------|
| **String Catalog (.xcstrings)** | Xcode 15+ | Modern localization format | Replaces legacy Localizable.strings; automatic string detection during build, visual editor in Xcode, better organization, pluralization support, device-specific variations. **Backward compatible** — compiles to .strings/.stringsdict at build time. Industry standard as of 2024+. |
| **SwiftUI Environment** | iOS 17+ (existing) | Theme distribution & locale override | Native SwiftUI mechanism for propagating theme state and locale throughout view hierarchy without prop drilling. Works seamlessly with existing @Observable architecture. |
| **Asset Catalog (Colors)** | Xcode 15+ | Design token management | Native way to define colors with automatic light/dark mode support. Xcode provides visual editor, supports runtime theme switching, integrates with SwiftUI Color API. No third-party token tools needed. |
| **SF Symbols** | iOS 17+ (existing) | Icon system | Apple's comprehensive symbol library (5000+ icons). No custom icon packages needed (per PRD requirement). Supports theming via `.foregroundStyle()`, multiple rendering modes (monochrome, hierarchical, palette), and variable values for state indicators. |

### Supporting Patterns (No Additional Libraries)

| Pattern | Implementation | Purpose | When to Use |
|---------|---------------|---------|-------------|
| **@Observable ThemeManager** | Custom class with `@Observable` macro | Centralized theme state management | Existing pattern in codebase; extend to support `selectedTheme: AppTheme` instead of binary flags |
| **Color Extension Pattern** | `extension Color { static let theme = ThemeColors() }` | Type-safe access to theme colors | Provides `Color.theme.accent` syntax; centralizes color token access |
| **L10n Enum** | Type-safe string key wrapper | Localization helper | Wraps `String(localized:)` to avoid magic strings; compile-time safety for keys |
| **Locale Environment Override** | `.environment(\.locale, .init(identifier:))` | In-app language switching | Enables runtime language switching without app restart; overrides system locale |

### Development Tools

| Tool | Purpose | Notes |
|------|---------|-------|
| **Xcode String Catalog Editor** | Manage translations visually | Built into Xcode 15+; shows localization coverage %, detects unused strings |
| **Ratio (macOS app)** | Contrast ratio validation | Free native app for validating WCAG compliance; supports WCAG and APCA algorithms; use during theme design phase |
| **Accessibility Inspector** | Runtime accessibility testing | Built into Xcode; validates touch targets, contrast ratios, dynamic type scaling |

---

## Installation

**No package dependencies required.** All technologies are native to iOS 17+ and Xcode 15+.

### Setup Steps

1. **String Catalog:**
   ```bash
   # In Xcode: File → New → File → String Catalog
   # Name: Localizable.xcstrings
   # Add languages: English (base), Spanish
   ```

2. **Asset Catalog Colors:**
   ```bash
   # In Xcode: Assets.xcassets → + → Color Set
   # Define colors: AccentColor, BackgroundColor, ForegroundColor, etc.
   # Add light/dark variants (Appearances → Any, Light, Dark)
   ```

3. **Build Settings (verify enabled):**
   - "Use Compiler to Extract Swift Strings": YES
   - "Localized String SwiftUI Support": YES

---

## Alternatives Considered

| Recommended | Alternative | When to Use Alternative |
|-------------|-------------|-------------------------|
| **String Catalog (.xcstrings)** | Localizable.strings | Never for new projects. Legacy projects can migrate via right-click → "Migrate to String Catalog." String Catalogs are superior in every way (organization, tooling, pluralization). |
| **Asset Catalog Colors** | SwiftGen or Design Tokens CLI | Only if design team uses Figma Tokens or similar external source of truth. For this project, asset catalog is simpler and sufficient. |
| **Environment-based theming** | ThemeService with Combine publishers | Only if supporting iOS 16 or earlier (no @Observable). Current codebase uses iOS 17+ and @Observable architecture. |
| **SF Symbols** | Custom icon package (Lucide, Phosphor) | Never per PRD requirement. SF Symbols provides 5000+ icons, native rendering modes, and zero dependencies. |
| **Locale override via Environment** | Bundle swizzling or AppleLanguages UserDefaults | Avoid. Environment approach is cleaner, more SwiftUI-native, and doesn't require runtime hacks. Works for all SwiftUI Text views and String(localized:) calls. |

---

## What NOT to Use

| Avoid | Why | Use Instead |
|-------|-----|-------------|
| **Third-party localization libraries** (SwiftGen, R.swift for strings) | String Catalog provides same benefits (type safety, autocomplete) natively. Adds unnecessary dependency. | String Catalog + L10n enum wrapper |
| **Styled Components or CSS-in-Swift libraries** | SwiftUI doesn't need CSS abstractions. Theme management via Environment + asset catalog is native and performant. | Environment-based theming pattern |
| **Third-party theme libraries** (ThemeKit, SwiftTheme) | Built for UIKit or pre-@Observable SwiftUI. Don't leverage modern SwiftUI architecture. | Custom @Observable ThemeManager + Environment |
| **NSLocalizedString macro** | Legacy API. `String(localized:)` is modern SwiftUI approach with better ergonomics. | `String(localized: "key", defaultValue: "fallback")` |
| **@AppStorage for theme state** | Known issue: `@AppStorage` doesn't instantly update `preferredColorScheme` environment variable. Causes delayed theme updates in sheets/modals. | `@Observable` ThemeManager + manual UserDefaults persistence |
| **Custom icon fonts** (Font Awesome, Material Icons) | Adds bundle size, maintenance burden. SF Symbols covers 99% of use cases natively. | SF Symbols with `.symbolRenderingMode()` |

---

## Stack Patterns by Requirements

### Theming System

**Requirements:**
- User-selectable themes (standard, high-contrast, night-vision, monochrome)
- Real-time preview
- Auto-brightness detection with manual override
- 8-bit design (flat colors, no gradients)
- High contrast (≥4.5:1 WCAG AA for text)

**Pattern:**
```swift
// 1. Define theme model
struct AppTheme: Identifiable {
    let id: String
    let nameKey: String  // Localized key
    let palette: ThemePalette
}

struct ThemePalette {
    let background: Color
    let foreground: Color
    let accent: Color
    // ... other semantic tokens
}

// 2. Observable manager
@Observable
class ThemeManager {
    var selectedTheme: AppTheme
    var autoBrightnessEnabled: Bool
    // Persists to UserDefaults on change
}

// 3. Inject via Environment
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

// 4. Access in views
struct SomeView: View {
    @Environment(ThemeManager.self) var themeManager
    
    var body: some View {
        Text("Hello")
            .foregroundStyle(themeManager.selectedTheme.palette.foreground)
    }
}
```

**Asset Catalog Integration:**
Define colors in asset catalog, then extend Color:
```swift
extension Color {
    static let theme = ThemeColors()
}

struct ThemeColors {
    let accent = Color("AccentColor")
    let background = Color("BackgroundColor")
    // Asset catalog automatically handles light/dark variants
}
```

### Internationalization (i18n)

**Requirements:**
- English + Spanish localization
- Language override (user can select language independently of system setting)
- All user-facing strings localized
- Numbers, dates, distances use effective locale

**Pattern:**
```swift
// 1. Create String Catalog: Localizable.xcstrings
// Add languages: en (base), es

// 2. Define type-safe keys (optional but recommended)
enum L10n {
    enum Settings {
        static let title = String(localized: "settings.title")
        static let displaySection = String(localized: "settings.display.section")
    }
    enum Navigation {
        static let cancel = String(localized: "navigation.cancel")
    }
}

// 3. Language override manager
@Observable
class LocalizationManager {
    var selectedLanguage: String? = nil  // nil = system default, "en", "es"
    
    var effectiveLocale: Locale {
        if let lang = selectedLanguage {
            return Locale(identifier: lang)
        }
        return Locale.current
    }
}

// 4. Apply locale override
@main
struct NasqaRideApp: App {
    @State private var localizationManager = LocalizationManager()
    
    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environment(\.locale, localizationManager.effectiveLocale)
                .environment(localizationManager)
        }
    }
}

// 5. Use in views
Text(L10n.Settings.title)  // Automatically localized based on effective locale

// 6. Format numbers/dates with locale
MeasurementFormatter().locale = localizationManager.effectiveLocale
```

**Important Limitation:**
The `.environment(\.locale)` modifier affects SwiftUI `Text` views and `String(localized:)` calls. It does **not** affect:
- Localized Image Sets in asset catalog
- `Bundle.main.localizedString()` calls
- `NSLocalizedString()` (legacy API)

For this project, all UI is SwiftUI with `String(localized:)`, so this limitation doesn't apply.

### 8-Bit Design Language

**Requirements:**
- Flat colors, no gradients
- SF Symbols only (no custom icons)
- High contrast
- Sharp corners (0-8pt radius) or solid blocks

**Pattern:**
```swift
// NO gradients — prohibited
LinearGradient(...)  // ❌ Never use
RadialGradient(...)  // ❌ Never use

// YES solid colors
Color.theme.accent   // ✅
Color.theme.background.opacity(0.9)  // ✅ Opacity OK

// SF Symbols with theme colors
Image(systemName: "magnifyingglass")
    .symbolRenderingMode(.monochrome)  // Single color
    .foregroundStyle(themeManager.selectedTheme.palette.accent)

// Sharp corners for 8-bit aesthetic
RoundedRectangle(cornerRadius: 4)  // Subtle rounding
Rectangle()  // Pure 8-bit blocky
```

### Contrast Validation

**Requirements:**
- WCAG AA minimum: 4.5:1 for normal text, 3:1 for large text (≥18pt)
- Each theme must be validated before release

**Pattern:**
Use **Ratio app** (free macOS app) during design phase:
1. Extract hex/RGB values from asset catalog
2. Test foreground/background pairs in Ratio
3. Iterate until all pairs meet WCAG AA
4. Document contrast ratios in theme definition comments

**Runtime validation (optional):**
```swift
func contrastRatio(_ color1: Color, _ color2: Color) -> Double {
    // Calculate relative luminance for each color
    // Formula: (L1 + 0.05) / (L2 + 0.05) where L1 > L2
    // Return ratio
}

func validateTheme(_ theme: AppTheme) -> Bool {
    let textContrast = contrastRatio(theme.palette.foreground, theme.palette.background)
    guard textContrast >= 4.5 else { return false }
    // ... validate other pairs
    return true
}
```

---

## Integration with Existing Architecture

### Existing: @Observable Services

Current architecture uses `@Observable` for:
- `LocationService`
- `RouteService`
- `SpotifyService`
- `MediaPlaybackService`
- `ThemeManager` (current binary high-contrast/standard)

**Integration:** Extend `ThemeManager` to use `AppTheme` model instead of boolean flags. No architecture change required.

### Existing: SwiftUI Environment for DI

Current pattern:
```swift
@main
struct NasqaRideApp: App {
    @State private var locationService = LocationService()
    @State private var routeService = RouteService()
    // ...
    
    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environment(locationService)
                .environment(routeService)
        }
    }
}
```

**Integration:** Add `themeManager` and `localizationManager` to same environment chain. No conflicts; each service remains independent SSOT for its domain.

### Existing: NasqaTheme Constants

Current `NasqaTheme` enum provides:
- `minimumTouchTarget: CGFloat = 60`
- `screenEdgeMargin: CGFloat = 16`
- `minimumInterElementSpacing: CGFloat = 16`

**Integration:** Keep `NasqaTheme` for **layout constants** (spacing, touch targets). New `AppTheme` handles **color/typography** only. No overlap; complementary concerns.

---

## Version Compatibility

| Technology | Minimum iOS | Notes |
|------------|-------------|-------|
| String Catalog (.xcstrings) | iOS 15+ | Backward compatible — compiles to .strings at build time |
| @Observable macro | iOS 17+ | Already required by existing codebase |
| SwiftUI Environment | iOS 17+ | Already in use |
| SF Symbols 5.0 | iOS 17+ | 5000+ symbols available |
| Asset Catalog Colors | iOS 11+ | Light/dark variants require iOS 13+ (already met) |

**No compatibility concerns.** All stack choices align with existing codebase minimum iOS 17 requirement.

---

## Migration Strategy

### From Current State to Target

| Current | Target | Migration Steps |
|---------|--------|----------------|
| Hardcoded strings | String Catalog | 1. Create Localizable.xcstrings<br>2. Build project → Xcode extracts strings<br>3. Add Spanish translations<br>4. Wrap in L10n enum (optional) |
| `ThemeManager` (binary flags) | `ThemeManager` (AppTheme model) | 1. Define `AppTheme`, `ThemePalette` structs<br>2. Migrate existing high-contrast/standard to theme instances<br>3. Update `ThemeManager.selectedTheme`<br>4. Preserve user preference via UserDefaults mapping |
| Hardcoded colors | Asset catalog + theme tokens | 1. Define color sets in Assets.xcassets<br>2. Create `ThemePalette` instances referencing colors<br>3. Replace hardcoded `Color.blue` with `theme.palette.accent` |
| Binary theme toggle | User-selectable themes | Add theme picker in Settings → Display & Appearance |

### Backward Compatibility

**String Catalog:** Xcode automatically generates `.strings` files at build time. Apps targeting iOS 15+ can use String Catalog source files, but the compiled app bundle contains traditional `.strings` for runtime compatibility.

**Theme persistence:** Map old UserDefaults keys to new model:
```swift
// Old: "isHighContrastEnabled", "isNightModeEnabled"
// New: "selectedThemeId"

if UserDefaults.standard.bool(forKey: "isHighContrastEnabled") {
    selectedTheme = AppTheme.highContrast
} else {
    selectedTheme = AppTheme.standard
}
```

---

## Sources

### HIGH Confidence (Official Documentation & Context7)

- **String Catalog Overview** — Apple Developer Documentation, WWDC23: Discover String Catalogs
  - Verified: String Catalog introduced Xcode 15, backward compatible, JSON-based .xcstrings format
  - Source: [WWDC23 Video](https://www.youtube.com/watch?v=7xxUopPqjyI), [Stackademic article](https://blog.stackademic.com/string-catalogs-in-xcode-15-elevating-swiftui-localization-fcb8a38d0e35)

- **SwiftUI Environment for Theming** — Apple Developer Documentation, community best practices
  - Verified: Environment values propagate theme state, custom environment keys via `EnvironmentKey` protocol
  - Source: [Upland Jupiter blog](https://www.uplandjupiter.com/blog/adding-themes-to-my-app-using-environmentvalues), [jsloop.net](https://jsloop.net/2024/12/14/theming-with-swiftui)

- **SF Symbols Rendering Modes** — Apple Developer Documentation, WWDC21: SF Symbols in SwiftUI
  - Verified: Monochrome, hierarchical, palette, multicolor modes; variable values for progress indicators
  - Source: [Hacking with Swift](https://hackingwithswift.com/quick-start/swiftui/how-to-get-custom-colors-and-transparency-with-sf-symbols), [Create with Swift](https://createwithswift.com/using-sf-symbols-in-swiftui)

### MEDIUM Confidence (Multiple Sources Agree)

- **Locale Override Pattern** — Community-verified approach
  - Verified: `.environment(\.locale, .init(identifier:))` enables runtime language switching for SwiftUI views
  - Limitation: Does not affect Image Sets or Bundle.main.localizedString()
  - Source: [AppCoda tutorial](https://www.appcoda.com/swiftui-language-switch/), [Stack Overflow](https://stackoverflow.com/questions/61480680/)

- **@AppStorage Theme Limitation** — Reported issue with delayed updates
  - Verified: Multiple developers report `@AppStorage` doesn't instantly update `preferredColorScheme` in sheets/modals
  - Workaround: Use `@Observable` ThemeManager with manual UserDefaults persistence
  - Source: [Apple Developer Forums](https://developer.apple.com/forums/thread/735175), [Hacking with Swift Forums](https://www.hackingwithswift.com/forums/swiftui/atappstorage-is-not-updating-colorscheme-environment-variable-instantly/23260)

- **WCAG Contrast Requirements** — W3C/WCAG 2.1 standards
  - Verified: AA standard requires 4.5:1 normal text, 3:1 large text (≥18pt or 14pt bold)
  - AAA standard: 7:1 normal, 4.5:1 large
  - Source: [WebAIM Contrast Checker](https://webaim.org/resources/contrastchecker), [Apple Developer Accessibility Docs](https://developer.apple.com/help/app-store-connect/)

### Tools Referenced

- **Ratio (macOS)** — Native contrast validation app
  - Supports WCAG and APCA algorithms
  - Free, built with SwiftUI
  - Source: [Ratio official site](https://ratioapp.markwyner.com/)

---

## Open Questions & Gaps

1. **Theme preview implementation:** Real-time preview requires temporary environment override. Need to validate that `@Environment(ThemeManager.self)` can be overridden in a child view without affecting parent.
   - **Mitigation:** Prototype in Phase C to confirm pattern works.

2. **String length overflow:** Spanish/German strings often 30% longer than English. Need to test layouts with longest locale to ensure no truncation.
   - **Mitigation:** Phase A includes Spanish translations; QA on all screens with Spanish selected.

3. **Liquid Glass (.glassEffect()) availability:** PRD mentions iOS 26 `.glassEffect()`. Need to confirm iOS 26 beta status and fallback pattern.
   - **Mitigation:** Use `if #available(iOS 26.0, *)` with `.ultraThinMaterial` fallback (already validated pattern).

---

*Stack research for: NasqaRide v1.1 UI Refactor*  
*Researched: 2026-02-10*  
*Next: Use this stack to inform phase-specific implementation plans.*
