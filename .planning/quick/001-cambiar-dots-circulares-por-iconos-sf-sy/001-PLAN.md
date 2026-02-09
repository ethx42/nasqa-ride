---
phase: quick-001
plan: 01
type: execute
wave: 1
depends_on: []
files_modified:
  - NasqaRide/Navigation/PageIndicatorView.swift
  - NasqaRide/Navigation/MainTabView.swift
autonomous: true

must_haves:
  truths:
    - "Page indicator shows SF Symbol icons instead of plain circles for each screen"
    - "Collapsed state shows the current screen's SF Symbol icon instead of a generic circle"
    - "Expanded state shows SF Symbol icons next to each screen label"
    - "Icons maintain 60pt minimum touch targets (glove-friendly)"
    - "Works with iOS 26 Liquid Glass and iOS 25 fallback"
  artifacts:
    - path: "NasqaRide/Navigation/PageIndicatorView.swift"
      provides: "Icon-based page indicator replacing Circle() shapes"
      contains: "Image(systemName:"
    - path: "NasqaRide/Navigation/MainTabView.swift"
      provides: "Icon names passed to PageIndicatorView"
      contains: "icons:"
  key_links:
    - from: "MainTabView.swift"
      to: "PageIndicatorView"
      via: "icons parameter"
      pattern: "icons:.*screenIcons"
---

<objective>
Replace plain Circle() dot indicators with SF Symbol icons in PageIndicatorView so each screen (Map, Music, Calls, Stats, Settings) has a recognizable icon instead of a generic dot.

Purpose: Improve glove-friendly navigation by giving each screen a distinct visual identity -- riders can identify screens by icon shape, not just position.
Output: Updated PageIndicatorView with SF Symbol icons and MainTabView passing icon names.
</objective>

<context>
@NasqaRide/Navigation/PageIndicatorView.swift
@NasqaRide/Navigation/MainTabView.swift
</context>

<tasks>

<task type="auto">
  <name>Task 1: Replace Circle() dots with SF Symbol icons in PageIndicatorView</name>
  <files>
    NasqaRide/Navigation/PageIndicatorView.swift
    NasqaRide/Navigation/MainTabView.swift
  </files>
  <action>
1. Add an `icons: [String]` parameter to `PageIndicatorView` (after `labels`), expecting SF Symbol system names.

2. In `collapsedCircle` (lines ~60-70): Replace the `Circle().fill(Color.accentColor).frame(width: 16, height: 16)` with `Image(systemName: icons[currentPage]).font(.system(size: 18, weight: .semibold)).foregroundStyle(Color.accentColor)`. Apply this in BOTH the iOS 26 branch (with .glassEffect) and the fallback branch. Remove the Circle() entirely.

3. In `dotItem` (lines ~192-217): Replace each `Circle().fill(...).frame(width: 12, height: 12)` with `Image(systemName: icons[index]).font(.system(size: 16, weight: index == currentPage ? .bold : .regular)).foregroundStyle(index == currentPage ? Color.accentColor : Color.white.opacity(0.5))`. This applies in BOTH the landscape HStack and portrait VStack branches.

4. In `MainTabView.swift`: Add a `screenIcons` array alongside the existing `screenLabels`:
   ```swift
   private let screenIcons = ["map.fill", "music.note", "phone.fill", "chart.bar.fill", "gearshape.fill"]
   ```
   Pass it to PageIndicatorView: `icons: screenIcons`

5. Keep all existing touch target sizing (minWidth/minHeight of NasqaTheme.minimumTouchTarget = 60pt). Do NOT reduce any frame sizes. The icon replaces only the Circle() shape, not the overall touch target layout.

6. Keep existing .glassEffect and .ultraThinMaterial patterns unchanged -- icons work inside both glass and material backgrounds.
  </action>
  <verify>
    Run `swiftc -typecheck` on both modified files to confirm no compilation errors.
    Visually confirm in code: no remaining `Circle().fill(` patterns used for page dots (Circle is still fine for backgrounds like `collapsedBackground`).
    Grep for `Image(systemName:` in PageIndicatorView.swift -- should find at least 3 occurrences (collapsed + 2 in dotItem).
  </verify>
  <done>
    - PageIndicatorView accepts `icons: [String]` parameter
    - Collapsed state shows current screen's SF Symbol icon (not a generic circle)
    - Expanded state shows each screen's SF Symbol icon next to its label
    - MainTabView passes ["map.fill", "music.note", "phone.fill", "chart.bar.fill", "gearshape.fill"]
    - All touch targets remain 60pt minimum
    - iOS 26 Liquid Glass and iOS 25 fallback both work
  </done>
</task>

</tasks>

<verification>
- `swiftc -typecheck` passes for both PageIndicatorView.swift and MainTabView.swift
- No Circle() shapes remain for page dot indicators (backgrounds still use Circle, that's fine)
- icons parameter is non-optional and always provided
- Icon sizes are readable but not oversized (16-18pt for the SF Symbols)
</verification>

<success_criteria>
PageIndicatorView displays SF Symbol icons matching each screen's purpose instead of generic circular dots. The collapsed state shows the active screen's icon, and the expanded state shows all five screen icons with labels. Glove-friendly 60pt touch targets preserved.
</success_criteria>

<output>
After completion, create `.planning/quick/001-cambiar-dots-circulares-por-iconos-sf-sy/001-SUMMARY.md`
</output>
