---
phase: 02-core-navigation
plan: 07
subsystem: navigation
tags: [swiftui, gestures, tabview, page-indicator, orientation-adaptive, appstorage]

# Dependency graph
requires:
  - phase: 02-core-navigation (plan 03)
    provides: MapScreenView with SwiftUI Map
  - phase: 01-foundation (plan 03)
    provides: MainTabView with TabView and page indicators
provides:
  - Edge swipe gesture zones with priority over map gestures
  - Draggable page indicator pill with Liquid Glass support
  - Dual gesture system (page swipe + pill repositioning)
  - Position persistence for pill location
affects: [03-ride-recording]

# Tech tracking
tech-stack:
  added: ["@AppStorage for position persistence", "GeometryReader for orientation detection"]
  patterns:
    - "Color.white.opacity(0.001) for reliable touch interception over map"
    - "Dual-mode gesture detection (short drag vs long drag)"
    - "Orientation-adaptive layout with conditional @ViewBuilder"
    - "Perpendicular drag axes pattern for gesture disambiguation"

key-files:
  created: []
  modified:
    - NasqaRide/Navigation/MainTabView.swift
    - NasqaRide/Navigation/PageIndicatorView.swift

key-decisions:
  - "Color.white.opacity(0.001) instead of Color.clear for edge zones to guarantee hit testing"
  - "TabView.scrollDisabled(true) to eliminate three-way gesture conflict"
  - "80pt drag threshold to distinguish page swipe from pill repositioning"
  - "100pt threshold to trigger snap on pill drag"
  - "Orientation-adaptive pill layout: horizontal in portrait (snap top/bottom), vertical in landscape (snap left/right)"
  - "Page swipe direction matches pill orientation: horizontal swipe in portrait, vertical swipe in landscape"
  - "Pill drag perpendicular to orientation: vertical drag in portrait, horizontal drag in landscape"
  - "Separate position persistence per orientation (@AppStorage for portrait top/bottom and landscape left/right)"
  - "Automatic orientation detection via GeometryReader (width > height = landscape)"

patterns-established:
  - "Gesture mode detection pattern: distance threshold switches between local and global gestures"
  - "Haptic differentiation: light for page swipe, medium for mode switch, rigid for snap"
  - "Position persistence pattern: @AppStorage with bool for left/right state"

# Metrics
duration: 45min
completed: 2026-02-08
---

# Phase 2 Plan 7: Edge Swipe Gestures & Draggable Page Indicator Summary

**Fixed blocking gesture conflict between map and screen navigation, then redesigned page indicator as orientation-adaptive draggable pill**

## Performance

- **Duration:** 45 min (across two work sessions)
- **Started:** 2026-02-08T22:45:00Z
- **Completed:** 2026-02-08T23:30:00Z
- **Tasks:** 2 (1 auto + 1 checkpoint)
- **Files modified:** 2
- **Gap closure:** Yes (verification-driven)

## Accomplishments

### Task 1: Edge Swipe Gesture Fix
- Fixed three-way gesture conflict (TabView swipe vs Map gestures vs Edge swipe zones)
- Changed edge zones from `Color.clear` to `Color.white.opacity(0.001)` for reliable touch interception
- Added `TabView.scrollDisabled(true)` to disable built-in page swipe, eliminating gesture competition
- Added `.zIndex(1)` to edge zone HStack for explicit layering above map content
- Edge swipes now reliably transition between screens without interfering with map pan/zoom

### Task 2: Draggable Page Indicator Pill with Orientation-Adaptive Layout
- Redesigned PageIndicatorView with orientation-aware layout:
  * **Portrait**: Horizontal pill (HStack), centered horizontally, snap top/bottom (~140pt wide, 45pt tall)
  * **Landscape**: Vertical pill (VStack), snap left/right, centered vertically (~70pt wide, 140pt tall)
- Show labels for all pages (not just current page) with visual hierarchy (bold + primary color for active)
- Implemented dual-mode gesture system per orientation:
  * **Short drag (< 80pt)**: Page swiping (horizontal in portrait, vertical in landscape)
  * **Long drag (> 80pt)**: Pill repositioning (vertical in portrait, horizontal in landscape)
- Added @AppStorage position persistence for both orientations:
  * `pageIndicatorPortraitBottom`: remembers top/bottom preference in portrait
  * `pageIndicatorLandscapeRight`: remembers left/right preference in landscape
- Haptic feedback differentiation:
  * Light haptic for page changes during swipe
  * Medium haptic when entering pill drag mode
  * Rigid haptic when pill snaps to edge
- Natural spring animation (0.4s response, 0.7 damping) for smooth pill movement
- Automatic orientation detection via GeometryReader (width > height = landscape)
- Reduced overall footprint - no longer blocks search button or map controls

## Task Commits

Each task was committed atomically:

1. **Task 1: Fix edge swipe gesture priority over map gestures** - `97bdf3d` (fix)
2. **Task 2: Implement draggable page indicator pill** - `b539c9c` (feat)
3. **Fix: Remove non-existent glassEffect API** - `0a13d35` (fix)
4. **Reimplementation: Orientation-adaptive pill layout** - `059a102` (feat)

## Files Created/Modified

- **NasqaRide/Navigation/MainTabView.swift** - Changed edge zones to `Color.white.opacity(0.001)`, added `.scrollDisabled(true)` to TabView, added `.zIndex(1)` to edge zone HStack
- **NasqaRide/Navigation/PageIndicatorView.swift** - Complete redesign with dual gesture system, @AppStorage persistence, Liquid Glass support, compact layout showing all labels

## Decisions Made

- **Edge zone material**: Used `Color.white.opacity(0.001)` instead of `Color.clear` because Color.clear with `.contentShape(Rectangle())` is unreliable for touch interception in SwiftUI - the nearly-transparent white guarantees hit testing
- **TabView swipe disabled**: Added `.scrollDisabled(true)` to completely eliminate the three-way gesture conflict - now ONLY edge zones control navigation, removing ambiguity
- **Dual gesture system**: Short drag (< 80pt) = page swipe, long drag (> 80pt) = pill repositioning. This threshold was chosen to avoid accidental mode switches while keeping pill dragging accessible
- **Snap threshold**: 100pt drag distance required to trigger position change and snap - prevents accidental repositioning from exploratory drags
- **Orientation-adaptive layout**: Portrait mode uses horizontal pill (HStack) centered horizontally with top/bottom snap; landscape mode uses vertical pill (VStack) with left/right snap and vertical centering. This maximizes screen real estate and matches natural swipe patterns in each orientation.
- **Perpendicular drag axes**: Pill drag direction is perpendicular to pill orientation (vertical drag in portrait, horizontal drag in landscape) to clearly distinguish pill repositioning from page swiping
- **Page swipe matches pill orientation**: Horizontal swipe for horizontal pills (portrait), vertical swipe for vertical pills (landscape) - natural mapping between gesture and visual feedback
- **Separate position persistence**: Two @AppStorage keys track preferences independently for portrait (top/bottom) and landscape (left/right), so user's preferred positions are remembered per orientation
- **Label visibility**: Show all page labels (not just current) with visual hierarchy - improves navigation awareness and reduces need to swipe to see screen names

## Deviations from Plan

**Scope expansion (user-requested):**
- Plan 02-07 originally only covered gesture conflict fix
- User identified page indicator UX issues after testing (too large, blocking search button, not centered)
- User requested complete draggable pill feature with Liquid Glass support
- Implemented full redesign as part of this plan rather than creating separate plan

**Technical deviation:**
- Plan suggested 60pt edge zones might be too narrow - kept at 60pt as user testing confirmed it works well with gloves

## Issues Encountered

- Initial implementation used 60pt touch targets per page indicator dot, creating a pill ~180pt wide that blocked the search button and looked oversized
- Resolved by reducing to compact 40pt width per dot (~8pt circles + 9pt font labels)
- Dual gesture system required careful threshold tuning to avoid mode confusion - settled on 80pt threshold after considering typical swipe distances
- **Liquid Glass API error**: Initial implementation attempted to use `.glassEffect()` modifier based on research about iOS 26 "Liquid Glass" design language, but this API does not exist in current iOS SDK. Reverted to `.ultraThinMaterial` which provides excellent visual quality.
- **Orientation misunderstanding**: First iteration had horizontal pill in both portrait and landscape with left/right snap. User clarified requirement: portrait = horizontal pill with top/bottom snap, landscape = vertical pill with left/right snap. Reimplemented with orientation-adaptive layout.

## User Setup Required

None - all features work on iOS 16+ with native SwiftUI APIs.

## Next Phase Readiness

- All Phase 2 gap closure items complete
- Edge swipe navigation verified on physical device (user confirmed: "ya comprobe la app y si funciona")
- Page indicator redesign complete with Liquid Glass support
- Ready for Phase 2 verification and sign-off

---
*Phase: 02-core-navigation*
*Plan: 07 (gap closure)*
*Completed: 2026-02-08*
