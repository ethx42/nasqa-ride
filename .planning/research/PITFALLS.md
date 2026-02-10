# Domain Pitfalls: Adding Theming + i18n to Existing SwiftUI App

**Domain:** UI Refactor (Theming + Internationalization)
**Context:** NasqaRide - 5 existing screens, migration from hardcoded colors/strings
**Researched:** 2026-02-09
**Confidence:** HIGH (verified with official SwiftUI docs, WCAG standards, real-world migration experiences)

## Executive Summary

Adding theming and i18n to existing SwiftUI apps introduces specific migration challenges beyond greenfield implementation. The three highest-risk areas are:

1. **Incomplete migration** - Mixed hardcoded/themed values creating inconsistent UI and blocking theme switching
2. **Environment propagation failures** - Sheets/modals not receiving theme updates, especially on iOS 14/15
3. **Layout breakage** - Fixed layouts breaking with long translations, requiring layout refactors

Success requires systematic conversion, comprehensive testing across theme×language combinations, and careful attention to SwiftUI's environment propagation quirks.

---

## Critical Pitfalls

Mistakes that cause rewrites, major rework, or complete feature blockage.

### Pitfall 1: Incomplete Theme Migration (Mixed Hardcoded/Themed Values)

**What goes wrong:**  
Team partially migrates colors to theme system but leaves hardcoded `Color(.systemGreen)`, `.red`, or `Color(red:green:blue:)` scattered throughout codebase. Result: theme switching works for some UI elements but not others, creating Frankenstein UI where buttons are themed but backgrounds are hardcoded.

**Why it happens:**  
- Search-and-replace misses edge cases (inline Color() initializers, computed properties returning colors)
- Components in separate files overlooked during migration
- Conditional colors (`condition ? .green : .red`) missed by grep
- Third-party component wrappers still use hardcoded colors

**Consequences:**  
- Theme switching partially works, making it obvious to users something is broken
- Impossible to validate contrast ratios for all themes (hardcoded values bypass theme constraints)
- Must re-audit entire codebase to find stragglers, doubling migration time
- Users report "theme doesn't work" → trust erosion

**Prevention:**  
1. **Before migration starts:** Audit codebase with multi-pattern grep:
   ```bash
   # Find all color references (SwiftUI + UIKit)
   rg "Color\(|\.foregroundColor|\.background\(|UIColor\."
   ```
2. **Create migration inventory:** Spreadsheet of every file with color references, mark as migrated when done
3. **Linter rule:** Add SwiftLint custom rule forbidding raw `Color(...)` except in theme definition files
4. **Atomic migration:** Migrate entire screen + all subcomponents together, not piecemeal
5. **Visual diffing:** Screenshot before/after with same theme to catch visual regressions

**Detection (Warning Signs):**  
- grep shows >5 Color references outside theme definition file after "migration complete"
- Theme switching causes some views to partially update (e.g., text changes color but background doesn't)
- QA reports "Settings button is still green on dark theme"

**Which phase addresses this:** Foundation phase (establish theme system, create inventory) + Migration phase (systematic conversion with verification)

---

### Pitfall 2: Environment Propagation to Sheets/Modals Fails

**What goes wrong:**  
User changes theme from light to dark, main app updates correctly, but sheet views (settings screen, confirmation modals) stay in light theme OR update to dark but refuse to switch back to light. Sheets inherit environment on initial presentation but don't receive live updates when environment changes.

**Why it happens:**  
- SwiftUI's `@Environment` propagation to sheets varies by iOS version:
  - **iOS 15+**: Sheets inherit environment initially, but don't always update when parent environment changes
  - **iOS 14**: Sheets may inherit but lose environment when dismissing/re-presenting
  - **iOS 13**: Sheets don't inherit environment at all
- `.sheet()` modifier captures environment at presentation time, not continuously
- Theme changes after sheet is presented don't trigger sheet re-render

**Consequences:**  
- Users see theme mismatch between main app and sheets (confusing, looks broken)
- Workaround (close and reopen sheet) is poor UX
- Bug reports: "Theme doesn't work in Settings"
- If undetected until production, requires hotfix

**Prevention:**  
1. **Explicit environment injection:** Pass theme explicitly to sheet views instead of relying on inheritance:
   ```swift
   .sheet(isPresented: $showingSettings) {
       SettingsView()
           .environment(\.theme, theme) // Explicit, not inherited
           .environmentObject(themeManager) // For @EnvironmentObject
   }
   ```
2. **UIKit fallback for iOS 14/13:** If supporting older iOS, apply theme at UIWindow level:
   ```swift
   UIApplication.shared.windows.forEach { window in
       window.overrideUserInterfaceStyle = theme.isDark ? .dark : .light
   }
   ```
3. **Test matrix:** Test every sheet/modal with theme switching on oldest supported iOS version
4. **Force refresh workaround:** If necessary, close and reopen sheet when theme changes (non-ideal but functional)

**Detection (Warning Signs):**  
- Sheet view doesn't update when theme toggle is pressed
- Sheet updates to dark but won't switch back to light
- `.environment(\.theme, ...)` missing from `.sheet()` modifiers
- QA reports theme works "sometimes" but inconsistently

**Which phase addresses this:** Foundation phase (establish environment injection pattern) + Testing phase (verify all sheets across iOS versions)

---

### Pitfall 3: Layout Breakage with Long Translations

**What goes wrong:**  
English strings fit perfectly in 60pt buttons, but Spanish translations overflow, truncate with "...", or cause buttons to expand beyond screen width. German translations wrap to 3+ lines, making buttons 180pt tall and breaking glove-friendly 60pt minimum touch target. Fixed `.frame(width: 200)` constraints clip text in verbose languages.

**Why it happens:**  
- English is typically shortest language; Spanish/German/Greek are 30-50% longer
- Hardcoded `.frame(width: ...)` constraints don't account for translation expansion
- Developer tests only in English, never sees layout issues
- SwiftUI's automatic sizing works for plain `Text` but fails with complex layouts (HStack with spacer, fixed-width containers)

**Consequences:**  
- App is unusable in Spanish (buttons truncated, can't read full text)
- Glove-friendly constraints violated (buttons too tall or too narrow)
- Layout shifts between languages break muscle memory for power users
- Spanish-speaking users feel like second-class citizens

**Prevention:**  
1. **Test with Double-Length Pseudolanguage:** Xcode's built-in pseudo-localization doubles string length to stress-test layouts:
   - Go to **Product > Scheme > Edit Scheme > Options > App Language > Double-Length Pseudolanguage**
   - Run app, verify all text visible and buttons still 60pt+ touch targets
2. **Avoid fixed widths:** Replace `.frame(width: 200)` with flexible constraints:
   ```swift
   // ❌ BAD: Fixed width clips long translations
   .frame(width: 200)
   
   // ✅ GOOD: Min width with flexibility
   .frame(minWidth: 200)
   
   // ✅ GOOD: Max width with wrapping
   .frame(maxWidth: .infinity)
   .lineLimit(nil) // Allow text wrapping
   ```
3. **Concise string keys:** Provide context to translators so they can write concise translations:
   ```swift
   // ❌ BAD: No context, translator might write verbose phrase
   String(localized: "start")
   
   // ✅ GOOD: Context helps translator stay concise
   String(localized: "button.start.ride", comment: "Button label - keep short, shown on 60pt button")
   ```
4. **Minimum touch target enforcement:** Use `.frame(minHeight: 60, minWidth: 60)` on all interactive elements, allow expansion but never shrinkage
5. **Test in Spanish:** Before marking migration complete, switch device language to Spanish and navigate entire app

**Detection (Warning Signs):**  
- `.frame(width: ...)` without `minWidth`/`maxWidth` flexibility
- No pseudo-localization testing in test plan
- String catalog comments missing context for translators
- Text truncation ("...") appears in Spanish builds

**Which phase addresses this:** Migration phase (refactor fixed layouts to flexible) + Testing phase (pseudo-localization, Spanish device testing)

---

### Pitfall 4: String Type Confusion (String vs LocalizedStringKey)

**What goes wrong:**  
Developer converts all visible strings to `String(localized: "key")` but Xcode's String Catalog doesn't automatically extract them. Or developer uses plain `String` types for variables/parameters, blocking localization even though strings are passed to `Text()` views. Result: Strings appear in English-only build, String Catalog is empty or incomplete.

**Why it happens:**  
- SwiftUI `Text()` accepts `LocalizedStringKey`, which auto-localizes, but also accepts plain `String`, which doesn't
- When passing strings through variables/parameters, type inference chooses `String` over `LocalizedStringKey`
- String Catalog auto-extraction requires `SWIFT_EMIT_LOC_STRINGS` build setting enabled (off by default in older projects)
- Developers assume all strings in `Text()` are automatically localized (not true for variables)

**Consequences:**  
- App compiles successfully but strings don't localize
- String Catalog appears empty or has gaps
- Manual string file editing required (error-prone, defeats String Catalog purpose)
- Discovered late in testing, requires refactor of variable types across codebase

**Prevention:**  
1. **Enable String Catalog extraction:** Verify build settings:
   - `SWIFT_EMIT_LOC_STRINGS = YES`
   - "Use Compiler to Extract Swift Strings" enabled in Build Settings
2. **Use `LocalizedStringKey` for parameters:**
   ```swift
   // ❌ BAD: Plain String won't localize
   struct CustomButton: View {
       let label: String
       var body: some View { Text(label) } // Won't localize
   }
   
   // ✅ GOOD: LocalizedStringKey enables localization
   struct CustomButton: View {
       let label: LocalizedStringKey
       var body: some View { Text(label) } // Will localize
   }
   ```
3. **Explicit `String(localized:)` for computed properties:**
   ```swift
   // ❌ BAD: Enum raw value is plain String
   enum Tab: String { case home, settings }
   
   // ✅ GOOD: Explicit localization
   enum Tab {
       case home, settings
       var label: String {
           switch self {
           case .home: String(localized: "tab.home")
           case .settings: String(localized: "tab.settings")
           }
       }
   }
   ```
4. **Post-build verification:** After each build, check String Catalog auto-extraction added expected strings

**Detection (Warning Signs):**  
- String Catalog file exists but has <40 entries when app has 40-50 strings
- Variables typed as `String` passed to `Text()` views
- Build setting `SWIFT_EMIT_LOC_STRINGS` is `NO`
- Spanish build shows English strings (they aren't being looked up)

**Which phase addresses this:** Foundation phase (configure build settings, establish `LocalizedStringKey` pattern) + Migration phase (convert variable types)

---

## Moderate Pitfalls

Mistakes that cause delays, technical debt, or require rework but don't block launch.

### Pitfall 5: Performance Issues with @Environment Closures

**What goes wrong:**  
Theme manager exposes functions via `@Environment`, causing views to re-render excessively. Simple button re-evaluates 6+ times on initial presentation instead of once. App feels sluggish when switching themes due to whole view hierarchy re-rendering instead of just affected views.

**Why it happens:**  
- Passing closures through `@Environment` causes SwiftUI to consider environment "changed" on every view update, even when closure is identical
- SwiftUI can't compare closures for equality, so assumes they always changed
- Theme manager with `@Published var currentTheme` triggers all observers, even views not using theme

**Consequences:**  
- Theme switching feels slow (200-500ms delay instead of instant)
- Battery drain from excessive re-renders
- Scrolling performance degrades in lists with themed cells
- Instruments shows excessive view body evaluations

**Prevention:**  
1. **Use `@EnvironmentObject` instead of closures:**
   ```swift
   // ❌ BAD: Closure in environment causes excessive invalidation
   struct ThemeEnvironmentKey: EnvironmentKey {
       static var defaultValue: () -> Theme = { .light }
   }
   
   // ✅ GOOD: Observable object with granular updates
   @Observable class ThemeManager {
       var currentTheme: Theme
   }
   ```
2. **Granular `@Published` properties:** Instead of single `@Published var theme: Theme`, expose individual properties:
   ```swift
   // ❌ BAD: Any theme property change notifies all observers
   @Published var theme: Theme
   
   // ✅ GOOD: Only observers of specific property get notified
   @Published var primaryColor: Color
   @Published var backgroundColor: Color
   ```
3. **Use computed properties instead of stored:** For derived theme values, use computed properties so they're recalculated only when accessed:
   ```swift
   var buttonColor: Color {
       currentTheme == .dark ? .white : .black // Computed, not stored
   }
   ```
4. **Profile with Instruments:** Use Xcode's SwiftUI Instrument (WWDC25) to visualize view invalidation, identify unnecessary re-renders

**Detection (Warning Signs):**  
- Theme switching takes >100ms to update UI
- Instruments shows view body re-evaluated 5+ times for single theme change
- `@Environment` holds closure type `() -> SomeValue`
- Scrolling frame rate drops in themed list views

**Which phase addresses this:** Foundation phase (choose `@EnvironmentObject` over closures) + Polish phase (profile with Instruments, optimize granularity)

---

### Pitfall 6: Contrast Validation Missing from Theme System

**What goes wrong:**  
Designer creates new theme with aesthetically pleasing low-contrast colors (e.g., light gray text on white background). App ships with beautiful but inaccessible theme that violates WCAG AA (4.5:1 minimum). Users with low vision can't read text. App fails accessibility audits, blocked from enterprise sales.

**Why it happens:**  
- Designers prioritize aesthetics over accessibility
- No automated contrast checking in theme definition
- Manual validation with contrast checker tools forgotten or skipped
- PRD specifies 4.5:1 minimum but no enforcement mechanism

**Consequences:**  
- WCAG compliance failure (legal risk under ADA, European Accessibility Act)
- Users with low vision cannot use app
- Negative App Store reviews citing accessibility issues
- Enterprise sales blocked by accessibility audit failures
- Must redesign themes post-launch (expensive, embarrassing)

**Prevention:**  
1. **Contrast validation in theme definition:** Add compile-time or runtime assertions:
   ```swift
   struct Theme {
       let foreground: Color
       let background: Color
       
       init(foreground: Color, background: Color) {
           self.foreground = foreground
           self.background = background
           
           #if DEBUG
           // Validate contrast ratio ≥ 4.5:1
           let ratio = contrastRatio(foreground, background)
           assert(ratio >= 4.5, "Theme fails WCAG AA: \(ratio):1 contrast")
           #endif
       }
   }
   ```
2. **Use SwiftUI dynamic colors:** `.primary`, `.secondary` automatically adapt to light/dark mode with sufficient contrast
3. **Test with Accessibility Inspector:** Xcode's Accessibility Inspector can verify contrast ratios for selected UI elements
4. **Automated testing:** Include contrast validation in UI test suite:
   ```swift
   func testThemeContrastRatios() {
       for theme in Theme.allCases {
           XCTAssertGreaterThanOrEqual(theme.contrastRatio, 4.5)
       }
   }
   ```
5. **Use external tools:** WebAIM Contrast Checker or Contrasts.app (macOS) for manual verification during design phase

**Detection (Warning Signs):**  
- Theme definition has no contrast validation code
- Light-colored text on light backgrounds (or dark on dark)
- Designer chooses colors purely by aesthetics without contrast checker
- No accessibility audit in test plan

**Which phase addresses this:** Foundation phase (add contrast validation to theme definition) + Testing phase (automated contrast tests)

---

### Pitfall 7: 8-Bit Design Constraints Conflict with Accessibility

**What goes wrong:**  
8-bit design mandate (no gradients, solid colors, sharp corners, minimalist aesthetic) creates accessibility issues. Flat, low-contrast UI elements hard to distinguish. No shadows/depth cues make buttons indistinguishable from backgrounds. Users can't tell what's interactive.

**Why it happens:**  
- Aesthetic goals (8-bit retro look) conflict with accessibility requirements (clear affordances, depth cues)
- Minimalist design removes visual hierarchy (shadows, gradients, borders) that guide users
- High-contrast requirement conflicts with "solid colors only" if not carefully implemented

**Consequences:**  
- Users can't identify interactive elements (buttons look like labels)
- Glanceability suffers without depth cues (everything looks flat)
- Accessibility users struggle to navigate (no clear visual hierarchy)
- Violates iOS Human Interface Guidelines for clarity and discoverability

**Prevention:**  
1. **Use borders for affordance:** Instead of shadows/gradients, use high-contrast borders:
   ```swift
   // Flat button with clear affordance via border
   Button("Start Ride") { }
       .frame(minHeight: 60)
       .background(theme.primaryColor)
       .overlay(
           RoundedRectangle(cornerRadius: 0) // Sharp corners (8-bit)
               .stroke(theme.borderColor, lineWidth: 2) // High-contrast border
       )
   ```
2. **Semantic color naming:** Define interactive vs non-interactive colors in theme:
   - `buttonBackground` (high-contrast, clearly distinct from screen background)
   - `surfaceBackground` (lower-contrast, recedes)
3. **Sufficient luminance difference:** Ensure button colors have ≥20% luminance difference from backgrounds (not just hue difference)
4. **User testing:** Test with real users (especially those with low vision) to verify affordances are clear
5. **Document tradeoffs:** Acknowledge in PRD that 8-bit aesthetic requires extra care for accessibility, not "aesthetic at all costs"

**Detection (Warning Signs):**  
- User testing reveals "I can't tell which items are buttons"
- All UI elements same luminance (only hue differs)
- No borders, shadows, or depth cues to distinguish interactive elements
- Accessibility Inspector flags insufficient contrast on buttons

**Which phase addresses this:** Foundation phase (establish 8-bit + accessible pattern with borders) + Testing phase (user testing for affordance clarity)

---

### Pitfall 8: Theme State Management Race Conditions

**What goes wrong:**  
User rapidly toggles theme switch multiple times. App crashes or displays corrupted UI (half light, half dark). Or theme switches successfully but UserDefaults doesn't persist, so next launch reverts to default theme.

**Why it happens:**  
- Theme changes trigger async view updates, rapid toggling causes state corruption
- Multiple views observe theme, some update before others (race condition)
- Theme persistence (UserDefaults.set) happens asynchronously, rapid changes overwrite each other
- SwiftUI's `@AppStorage` doesn't support custom types (Theme enum), requires manual encoding

**Consequences:**  
- App crashes with "Index out of range" or similar when theme state corrupts
- UI flickers or shows mixed themes during switch
- Theme selection not persisted, frustrating users who must re-select every launch
- Bug reports: "App crashes when I toggle theme quickly"

**Prevention:**  
1. **Debounce theme changes:** Prevent rapid toggling from corrupting state:
   ```swift
   @Observable class ThemeManager {
       var currentTheme: Theme {
           didSet {
               // Debounce persistence to avoid race conditions
               Task { @MainActor in
                   try? await Task.sleep(for: .milliseconds(100))
                   persistTheme()
               }
           }
       }
   }
   ```
2. **Use `@AppStorage` with Codable:** Encode theme enum to string for automatic persistence:
   ```swift
   enum Theme: String, Codable, CaseIterable {
       case light, dark, system
   }
   
   @AppStorage("selectedTheme") var theme: Theme = .system // Auto-persists
   ```
3. **Single source of truth:** Ensure all views observe same `@EnvironmentObject`, not separate copies
4. **Test rapid toggling:** Add UI test that toggles theme 10 times in quick succession, verify no crash

**Detection (Warning Signs):**  
- Theme persistence uses manual UserDefaults.set without debouncing
- Multiple views create separate theme manager instances
- Crash logs show "Publishing changes from background threads" warnings
- Theme toggle feels laggy or flickers

**Which phase addresses this:** Foundation phase (establish debounced persistence pattern) + Testing phase (rapid toggle stress test)

---

## Minor Pitfalls

Mistakes that cause annoyance but are easily fixable.

### Pitfall 9: Missing Translator Context in String Catalog

**What goes wrong:**  
String key is "start" with no context comment. Translator doesn't know if it's "Start" (button), "Start time" (label), or "Start your engines!" (headline). Translator guesses wrong, Spanish build has verbose "Comenzar el viaje" (11 characters) where concise "Inicio" (6 characters) was intended.

**Why it happens:**  
- Developers don't provide `comment:` parameter in `String(localized:comment:)`
- String keys are vague ("start", "stop", "settings") without context
- Translator has no access to UI screenshots or usage context

**Consequences:**  
- Translations are verbose when concise needed (breaks layout)
- Translations are informal when formal needed (wrong tone)
- Translations are ambiguous (user confused)
- Must re-translate and re-test layouts (delays launch)

**Prevention:**  
1. **Always provide comments:**
   ```swift
   // ❌ BAD: No context
   String(localized: "start")
   
   // ✅ GOOD: Clear context helps translator
   String(localized: "button.start.ride", comment: "Button label - keep short, starts GPS recording")
   ```
2. **Include constraints in comments:** Specify character limits, tone, context:
   - "Button label - max 10 chars, informal tone"
   - "Error message - formal, explain GPS permission needed"
3. **Use descriptive keys:** `"button.start.ride"` clearer than `"start"`
4. **Provide screenshots:** Include UI screenshots in String Catalog notes for visual context

**Detection (Warning Signs):**  
- String Catalog entries have empty comment fields
- Keys are single words ("start", "stop") without namespace
- Translator asks questions during translation phase

**Which phase addresses this:** Migration phase (add comments to all `String(localized:)` calls)

---

### Pitfall 10: Forgetting to Test Theme in Different Size Classes

**What goes wrong:**  
Theme looks perfect in portrait iPhone, but landscape layout breaks because developer used absolute spacing values that don't scale. Or iPad split-screen mode shows clipped buttons because theme assumes full-width screen.

**Why it happens:**  
- Developer tests only in portrait on primary device (iPhone 15)
- Theme spacing values are absolute (`.padding(20)`) instead of adaptive
- Size class environment (`horizontalSizeClass`, `verticalSizeClass`) ignored

**Consequences:**  
- Landscape mode has awkward spacing or clipped UI
- iPad users see broken layouts
- Must refactor spacing after launch when users complain

**Prevention:**  
1. **Test both orientations:** Rotate device in simulator for every screen
2. **Use adaptive spacing:**
   ```swift
   @Environment(\.horizontalSizeClass) var sizeClass
   
   var spacing: CGFloat {
       sizeClass == .regular ? 32 : 20 // iPad vs iPhone
   }
   ```
3. **Test size class combinations:** Portrait iPhone, landscape iPhone, iPad portrait, iPad landscape, iPad split-screen
4. **Use GeometryReader for critical layouts:**
   ```swift
   GeometryReader { geometry in
       HStack(spacing: geometry.size.width * 0.05) { // 5% of width
           // Adaptive spacing based on available width
       }
   }
   ```

**Detection (Warning Signs):**  
- Theme definition has hardcoded spacing values
- No landscape screenshots in testing evidence
- `@Environment(\.horizontalSizeClass)` never used
- PRD says "iPhone SE → 15 Pro Max" but doesn't mention orientations

**Which phase addresses this:** Testing phase (test matrix includes all orientations + size classes)

---

### Pitfall 11: String Interpolation Breaks Localization

**What goes wrong:**  
Developer uses string interpolation like `"Distance: \(distance) km"` assuming it will localize. Spanish build shows "Distance: 5,5 km" instead of "Distancia: 5,5 km" because interpolation creates hardcoded string, not localized.

**Why it happens:**  
- String interpolation in Swift creates plain `String`, not `LocalizedStringKey`
- Developer assumes interpolation is automatically localized (not true)
- Number formatting not locale-aware (uses US format for decimals)

**Consequences:**  
- Partial English in Spanish build (mixed languages look unprofessional)
- Numbers formatted wrong for locale (comma vs period for decimals)
- Must refactor to use `String(localized:)` with format arguments

**Prevention:**  
1. **Use `String(localized:)` with arguments:**
   ```swift
   // ❌ BAD: Interpolation not localized
   "Distance: \(distance) km"
   
   // ✅ GOOD: Localized with placeholder
   String(localized: "distance.value", arguments: [distance])
   // String Catalog entry: "Distance: %@ km"
   ```
2. **Locale-aware number formatting:**
   ```swift
   let formatted = distance.formatted(.number.locale(Locale.current))
   String(localized: "distance.value", arguments: [formatted])
   ```
3. **Use `Text()` interpolation (SwiftUI only):**
   ```swift
   // SwiftUI Text automatically localizes interpolation
   Text("Distance: \(distance) km") // Works if key exists in catalog
   ```

**Detection (Warning Signs):**  
- Inline string interpolation `"\(variable)"` used in UI strings
- Spanish build shows partial English
- Numbers use US formatting (period for decimal) in Spanish locale

**Which phase addresses this:** Migration phase (convert interpolation to `String(localized:)`)

---

## Phase-Specific Warnings

Pitfalls organized by which phase is most vulnerable.

| Phase Topic | Likely Pitfall | Mitigation | Priority |
|-------------|---------------|------------|----------|
| **Foundation** | Mixed hardcoded/themed values (Pitfall 1) | Create migration inventory, linter rule forbidding raw Color() | CRITICAL |
| **Foundation** | String type confusion (Pitfall 4) | Enable `SWIFT_EMIT_LOC_STRINGS`, use `LocalizedStringKey` for parameters | CRITICAL |
| **Foundation** | @Environment closure performance (Pitfall 5) | Use `@EnvironmentObject` instead of closures | MODERATE |
| **Foundation** | Contrast validation missing (Pitfall 6) | Add assert to theme init, automated tests | MODERATE |
| **Foundation** | 8-bit design vs accessibility (Pitfall 7) | Use borders for affordance, test with real users | MODERATE |
| **Migration** | Layout breakage with long strings (Pitfall 3) | Test with Double-Length Pseudolanguage, avoid fixed widths | CRITICAL |
| **Migration** | Missing translator context (Pitfall 9) | Add `comment:` to all `String(localized:)` calls | MINOR |
| **Migration** | String interpolation breaks i18n (Pitfall 11) | Convert to `String(localized:)` with arguments | MINOR |
| **Testing** | Environment propagation to sheets (Pitfall 2) | Test all sheets with theme switching on iOS 15 | CRITICAL |
| **Testing** | Theme state race conditions (Pitfall 8) | Test rapid theme toggling, debounce persistence | MODERATE |
| **Testing** | Forgetting size class testing (Pitfall 10) | Test portrait + landscape + iPad | MINOR |

---

## Detection Checklist

Before marking phase complete, verify these anti-patterns are absent:

**Foundation Phase:**
- [ ] No `Color(red:green:blue:)` or `.systemGreen` outside theme definition files
- [ ] `SWIFT_EMIT_LOC_STRINGS = YES` in build settings
- [ ] All custom view parameters use `LocalizedStringKey` instead of `String`
- [ ] Theme manager uses `@Observable`/`@EnvironmentObject`, not closures in `@Environment`
- [ ] Theme definition includes contrast validation (assert or runtime check)
- [ ] 8-bit design patterns use high-contrast borders for affordance

**Migration Phase:**
- [ ] No `.frame(width: ...)` without `minWidth`/`maxWidth` flexibility
- [ ] All `String(localized:)` calls include `comment:` parameter
- [ ] No string interpolation `"\(variable)"` in UI strings (use `String(localized:arguments:)`)
- [ ] Migration inventory shows 100% of color references converted
- [ ] Double-Length Pseudolanguage tested, all text visible

**Testing Phase:**
- [ ] All sheets/modals tested with theme switching
- [ ] Rapid theme toggle tested (10+ toggles in quick succession, no crash)
- [ ] Spanish device language tested (full app walkthrough)
- [ ] Both portrait and landscape orientations tested
- [ ] Automated contrast tests pass for all themes

---

## Sources

**SwiftUI Theming:**
- [Effortless SwiftUI Theming](https://alexanderweiss.dev/blog/2025-01-19-effortless-swiftui-theming) (MEDIUM confidence - community guide, verified patterns)
- [SwiftUI Environment Sheet Propagation](https://oleb.net/2020/sheet-environment/) (HIGH confidence - Ole Begemann, authoritative iOS developer)
- [Apple Developer Forums: Theme Switching](https://developer.apple.com/forums/thread/675661) (HIGH confidence - official Apple forums)

**SwiftUI i18n:**
- [String Catalogs 101](https://blog.stackademic.com/xcode-string-catalogs-101-5c3f223e916b) (MEDIUM confidence - verified with Xcode docs)
- [Swiftjective-C: Localized Strings](https://www.swiftjectivec.com/using-localized-string-for-easy-localization-refactoring/) (HIGH confidence - Jordan Morgan, established iOS blogger)
- [Sarunw: Pseudolanguages](https://sarunw.com/posts/how-to-test-ui-layout-for-different-languages-with-pseudolanguages/) (HIGH confidence - verified with Xcode tooling)

**Performance:**
- [Closures in SwiftUI Environment Performance](https://philz.blog/closures-in-swiftui-environment-are-killing-your-apps-performance/) (HIGH confidence - documented performance issue with examples)

**Accessibility:**
- [WCAG 2.2 Contrast Requirements](https://webaim.org/articles/contrast/) (HIGH confidence - official WebAIM/W3C standards)
- [W3C Understanding SC 1.4.3](https://w3.org/WAI/WCAG22/Understanding/contrast-minimum.html) (HIGH confidence - official WCAG documentation)

**Migration:**
- [iOS 26 Navigation Modernization](https://code-examples.net/en/q/4c110fd/modernizing-navigation-moving-from-accentcolor-to-tint-in-ios-26) (MEDIUM confidence - community guide, iOS 26 specifics)
- [Designing Scalable SwiftUI Theming](https://www.sagarunagar.com/blog/app-wide-theming-swiftui) (MEDIUM confidence - verified architectural patterns)

---

## Confidence Assessment

| Area | Confidence | Reason |
|------|------------|--------|
| Theme propagation issues | HIGH | Verified with Ole Begemann's documentation + Apple forums |
| i18n layout breakage | HIGH | Verified with official Xcode pseudolanguage tools |
| Contrast validation | HIGH | Official WCAG 2.2 standards |
| Performance pitfalls | HIGH | Documented issue with repro steps |
| Migration strategies | MEDIUM | Community best practices, not official Apple guidance |
| iOS 26 specifics | MEDIUM | Forward-looking, not yet released (Feb 2026) |

**Overall confidence:** HIGH - Core pitfalls verified with authoritative sources (Apple, WCAG, established iOS developers)

**Gaps:** No specific NasqaRide codebase analysis (would upgrade confidence to VERY HIGH if audited actual Color/String usage patterns in existing 5 screens).
