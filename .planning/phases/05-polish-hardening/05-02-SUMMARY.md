---
phase: 05-polish-hardening
plan: 02
subsystem: ui
tags: [theme, high-contrast, night-mode, brightness, accessibility]

# Dependency graph
requires:
  - phase: 01-foundation
    provides: NasqaTheme constants, GloveButton components
provides:
  - ThemeManager service with high-contrast, night mode, and auto-brightness states
  - NasqaColors enum with high-contrast color variants
  - nightModeFilter View extension for red-tinted night vision overlay
  - ThemeManager environment injection at app root
affects: [05-03-settings-ui, 05-04-final-polish]

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "UserDefaults-backed @Observable service with syncFromDefaults() for @AppStorage compatibility"
    - "UIScreen.brightnessDidChangeNotification for runtime brightness monitoring"
    - ".blendMode(.color) + .colorMultiply() for full-screen color tinting"

key-files:
  created:
    - NasqaRide/Services/ThemeManager.swift
    - NasqaRide/UI/Theme/NasqaColors.swift
  modified:
    - NasqaRide/UI/Theme/NasqaTheme.swift
    - NasqaRide/App/NasqaRideApp.swift

key-decisions:
  - "ThemeManager state backed by UserDefaults (not @AppStorage) for service-level access with syncFromDefaults() bridge"
  - "Night mode uses .blendMode(.color) red overlay + .colorMultiply for dual-layer red tint"
  - "Auto high-contrast threshold at UIScreen brightness > 0.8"
  - "Night mode forces .preferredColorScheme(.dark) regardless of system setting"
  - "nightModeFilter applied BEFORE .environment() calls to wrap entire view tree"

patterns-established:
  - "NasqaColors static functions with isHighContrast parameter for theme-adaptive colors"
  - "nightModeFilter view modifier at app root for global color tinting"

# Metrics
duration: 7min
completed: 2026-02-09
---

# Phase 5 Plan 2: Theme System Summary

**ThemeManager with auto-brightness high-contrast mode, red-tinted night mode filter via .blendMode(.color), and NasqaColors adaptive color definitions wired at app root**

## Performance

- **Duration:** 7 min
- **Started:** 2026-02-09T19:46:37Z
- **Completed:** 2026-02-09T19:53:45Z
- **Tasks:** 2
- **Files modified:** 4

## Accomplishments
- ThemeManager service with high-contrast, night mode, and auto-brightness detection states backed by UserDefaults
- NasqaColors enum providing 7 adaptive color/sizing functions (hudBackground, hudText, buttonBackground, buttonForeground, navigationHUDBackground, routePolylineWidth, borderColor)
- Night mode filter View extension applying red-tinted monochrome overlay with .blendMode(.color) + .colorMultiply
- ThemeManager injected via @Environment at app root, accessible from all views
- Brightness monitoring auto-enables high-contrast when screen brightness exceeds 0.8

## Task Commits

Each task was committed atomically:

1. **Task 1: ThemeManager service and NasqaColors** - `d6081da` (feat, from plan 05-01 which created identical files)
2. **Task 2: Wire ThemeManager into app root** - `dc952f9` (feat)

**Blocking fix:** `b7095d0` (fix: complete 05-01 screen lock wiring and pbxproj registration)

## Files Created/Modified
- `NasqaRide/Services/ThemeManager.swift` - @Observable service managing high-contrast, night mode, auto-brightness states with UIScreen brightness monitoring
- `NasqaRide/UI/Theme/NasqaColors.swift` - Static color functions adapting to high-contrast mode + nightModeFilter View extension
- `NasqaRide/UI/Theme/NasqaTheme.swift` - Added lockButtonSize constant (60pt)
- `NasqaRide/App/NasqaRideApp.swift` - ThemeManager @State, .nightModeFilter at root, .environment injection, startMonitoring in .task

## Decisions Made
- ThemeManager state backed by UserDefaults.standard (not @AppStorage) since services cannot use property wrappers; syncFromDefaults() bridges SettingsView changes
- Night mode uses dual-layer approach: .blendMode(.color) red overlay at 0.5 opacity for color channel replacement, plus .colorMultiply(red:1.0, green:0.3, blue:0.3) for luminance tinting
- Auto high-contrast threshold set at brightness > 0.8 (typical outdoor/sunlight level)
- nightModeFilter applied before .environment() calls on root Group to ensure full visual coverage including safe area
- Brightness observer uses NotificationCenter.addObserver(forName:) with .main queue + Task @MainActor dispatch (matches project's delegate callback pattern)

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] Completed 05-01 screen lock wiring and pbxproj registration**
- **Found during:** Task 1 (build verification)
- **Issue:** Plan 05-01 committed ScreenLockService.swift and ScreenLockOverlay.swift source files but did not add them to pbxproj, and left MapScreenView/MainTabView/NasqaRideApp wiring changes uncommitted. External linter reverted pbxproj to pre-05-01 state. Build failed with "cannot find 'ScreenLockService' in scope".
- **Fix:** Added ScreenLockService.swift and ScreenLockOverlay.swift to pbxproj (PBXBuildFile, PBXFileReference, PBXGroup, PBXSourcesBuildPhase). Committed the 05-01 wiring changes to NasqaRideApp.swift, MapScreenView.swift, and MainTabView.swift.
- **Files modified:** NasqaRide.xcodeproj/project.pbxproj, NasqaRide/App/NasqaRideApp.swift, NasqaRide/Features/Map/MapScreenView.swift, NasqaRide/Navigation/MainTabView.swift
- **Verification:** Build succeeded after fix
- **Committed in:** b7095d0

---

**Total deviations:** 1 auto-fixed (1 blocking)
**Impact on plan:** Necessary to unblock compilation. No scope creep -- fix completed work from prior plan that was left uncommitted due to external linter interference.

## Issues Encountered
- Task 1 files (ThemeManager.swift, NasqaColors.swift, NasqaTheme.swift) were already created and committed by plan 05-01 with identical content. No new commit needed for Task 1; the existing d6081da commit satisfies all Task 1 criteria.
- iPhone 16 simulator not available; used iPhone 17 Pro for build verification.

## User Setup Required
None - no external service configuration required.

## Next Phase Readiness
- ThemeManager is accessible from all views via @Environment for high-contrast color adoption
- NasqaColors functions ready for adoption in NavigationHUDView, MapScreenView, and other views
- Night mode filter active at root level -- toggling isNightModeEnabled will immediately apply red tint
- Settings UI (plan 05-03) can add toggles for nightModeEnabled, highContrastEnabled, autoBrightnessDetection

---
*Phase: 05-polish-hardening*
*Completed: 2026-02-09*
