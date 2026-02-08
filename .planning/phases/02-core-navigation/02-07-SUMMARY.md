---
phase: 02-core-navigation
plan: 07
subsystem: navigation
tags: [swiftui, gestures, tabview, page-indicator, liquid-glass, glove-friendly, ios26]

# Dependency graph
requires:
  - phase: 02-core-navigation (plan 03)
    provides: MapScreenView with SwiftUI Map
  - phase: 01-foundation (plan 03)
    provides: MainTabView with TabView and page indicators
provides:
  - Edge swipe gesture zones with priority over map gestures
  - Draggable page indicator pill with iOS 26 Liquid Glass
  - Dedicated drag handle (grabber pattern)
  - Glove-friendly 60pt touch targets
  - Position persistence for pill location
affects: [03-ride-recording]

# Tech tracking
tech-stack:
  added: ["iOS 26 Liquid Glass API", "@AppStorage for position persistence", "Dedicated drag handle UX pattern"]
  patterns:
    - "Color.white.opacity(0.001) for reliable touch interception over map"
    - "Separated gesture handlers: handle for drag, dots for tap"
    - "Orientation-adaptive layout with conditional @ViewBuilder"
    - "Handle always toward screen interior (UX best practice)"
    - "Spring animations for natural motion (.bouncy, .spring)"

key-files:
  created: []
  modified:
    - NasqaRide/Navigation/MainTabView.swift
    - NasqaRide/Navigation/PageIndicatorView.swift

key-decisions:
  - "Color.white.opacity(0.001) instead of Color.clear for edge zones to guarantee hit testing"
  - "TabView.scrollDisabled(true) to eliminate three-way gesture conflict"
  - "Dedicated drag handle (grabber) separate from page dots to prevent gesture interference"
  - "Handle always positioned toward screen interior (portrait: top handle when bottom, bottom handle when top; landscape: left handle when right, right handle when left)"
  - "60pt minimum touch targets for all interactive elements (glove-friendly design)"
  - "Dots tap-only (no drag) to prevent accidental page switches during pill repositioning"
  - "100pt drag threshold to trigger snap to opposite edge"
  - "iOS 26+ Liquid Glass with .glassEffect(.regular.interactive()) and fallback to .ultraThinMaterial"
  - "Orientation-adaptive pill layout: horizontal in portrait (snap top/bottom), vertical in landscape (snap left/right, narrower 100pt width)"
  - "Spring animations: .spring(response:0.35, dampingFraction:0.68) for drag, .bouncy(duration:0.5) for snap"
  - "Separate position persistence per orientation (@AppStorage for portrait top/bottom and landscape left/right)"

patterns-established:
  - "Separated gesture zones pattern: handle for DragGesture, dots for onTapGesture - no conflicts"
  - "Interior-facing handle pattern: control affordance always points toward usable screen area"
  - "Haptic differentiation: light for dot tap, medium for drag start, rigid for snap"
  - "Glove-friendly sizing: 60pt touch targets with generous 16pt spacing"
  - "Liquid Glass conditional API: #available(iOS 26.0, *) with material fallback"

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

### Task 2: Draggable Page Indicator Pill with Liquid Glass & Dedicated Handle
- **iOS 26 Liquid Glass implementation**:
  * `.glassEffect(.regular.interactive())` for iOS 26+ devices
  * Interactive glass responds to touch with highlighting
  * Automatic fallback to `.ultraThinMaterial` on iOS 25 and earlier
- **Dedicated drag handle (grabber pattern)**:
  * 60pt touch target separate from page dots
  * Visual indicator (rounded rectangle, 4pt thick, semi-transparent)
  * Handle always positioned toward screen interior (UX best practice)
  * Only handle is draggable - eliminates gesture conflicts
- **Glove-friendly design**:
  * All interactive elements: 60pt minimum touch targets
  * Dots: 12pt diameter (larger than before)
  * Generous 16pt spacing between elements
  * Landscape pill: 100pt wide (narrower but taller elements)
- **Orientation-adaptive layout**:
  * **Portrait**: Horizontal pill, centered horizontally, snap top/bottom
  * **Landscape**: Vertical pill (narrower 100pt width), snap left/right, centered vertically
- **Separated gesture system**:
  * Handle: DragGesture for pill repositioning (100pt threshold to snap)
  * Dots: onTapGesture for page selection (no drag interference)
- **@AppStorage position persistence**:
  * `pageIndicatorPortraitBottom`: remembers top/bottom preference in portrait
  * `pageIndicatorLandscapeRight`: remembers left/right preference in landscape
- **Restored animations**:
  * Drag: `.spring(response: 0.35, dampingFraction: 0.68)` - smooth following
  * Snap: `.bouncy(duration: 0.5)` - playful confirmation
  * Offset reset: `withAnimation(.bouncy)` - natural return to rest
- **Haptic feedback**:
  * Light haptic for dot tap (page selection)
  * Medium haptic when drag starts (mode indication)
  * Rigid haptic when pill snaps to new position (intensity 1.0, confirmation)
- Show labels for all pages with visual hierarchy (bold + primary color for active page)

## Task Commits

Each task was committed atomically with iterative improvements:

1. **Task 1: Fix edge swipe gesture priority** - `97bdf3d` (fix)
2. **Task 2 (initial): Draggable pill with Liquid Glass attempt** - `b539c9c` (feat)
3. **Fix: Remove non-existent glassEffect API** - `0a13d35` (fix)
4. **Fix: Remove animation errors** - `75a593f` (fix)
5. **Reimplementation: Orientation-adaptive layout** - `059a102` (feat)
6. **Fix: Syntax errors and encoding issues** - `41b1413` (fix)
7. **Final: Liquid Glass + dedicated handle UX** - `3cf0d67` (feat)
8. **Documentation update** - `6130b62` (docs)

## Files Created/Modified

- **NasqaRide/Navigation/MainTabView.swift** - Changed edge zones to `Color.white.opacity(0.001)`, added `.scrollDisabled(true)` to TabView, added `.zIndex(1)` to edge zone HStack
- **NasqaRide/Navigation/PageIndicatorView.swift** - Complete redesign with dual gesture system, @AppStorage persistence, Liquid Glass support, compact layout showing all labels

## Decisions Made

### Edge Swipe Gestures
- **Edge zone material**: Used `Color.white.opacity(0.001)` instead of `Color.clear` because Color.clear with `.contentShape(Rectangle())` is unreliable for touch interception in SwiftUI - the nearly-transparent white guarantees hit testing
- **TabView swipe disabled**: Added `.scrollDisabled(true)` to completely eliminate the three-way gesture conflict - now ONLY edge zones control navigation, removing ambiguity

### Page Indicator UX Design
- **Dedicated drag handle**: Implemented iOS-style grabber (rounded rectangle, 4pt thick, 60pt touch target) separate from page dots to prevent gesture conflicts. Handle is the ONLY draggable element.
- **Handle toward interior**: Following iOS design patterns (Control Center, sheets), handle always faces screen center for natural reach and visual affordance
  * Portrait + Bottom: handle on top (user drags up toward center)
  * Portrait + Top: handle on bottom (user drags down toward center)
  * Landscape + Right: handle on left (user drags left toward center)
  * Landscape + Left: handle on right (user drags right toward center)
- **Glove-friendly sizing**: All interactive elements use 60pt minimum touch targets (NasqaTheme.minimumTouchTarget). Dots are 12pt diameter (vs 8pt), font is 11pt (vs 9pt), spacing is 16pt between elements.
- **Separated gestures**: Handle uses DragGesture for repositioning (5pt minimum distance), dots use onTapGesture for page selection. No gesture ambiguity or interference.
- **Snap threshold**: 100pt drag distance required to trigger snap to opposite edge - prevents accidental repositioning from exploratory drags or small adjustments

### Liquid Glass Implementation
- **iOS 26 API**: `.glassEffect(.regular.interactive())` provides dynamic glass material with touch responsiveness, specular highlights, and background reflection/refraction
- **Graceful degradation**: `#available(iOS 26.0, *)` check with fallback to `.ultraThinMaterial` for iOS 25 and earlier devices
- **Interactive glass**: Touch highlights and animations enhance tactile feedback beyond haptics

### Layout & Orientation
- **Orientation-adaptive layout**: Portrait mode uses horizontal pill (HStack) centered horizontally with top/bottom snap; landscape mode uses vertical pill (VStack, 100pt width) with left/right snap and vertical centering. This maximizes screen real estate in each orientation.
- **Separate position persistence**: Two @AppStorage keys track preferences independently for portrait (top/bottom) and landscape (left/right), so user's preferred positions are remembered per orientation
- **Label visibility**: Show all page labels (not just current) with visual hierarchy (bold + primary color for active) - improves navigation awareness

### Animations & Feedback
- **Spring animations**: `.spring(response: 0.35, dampingFraction: 0.68)` for smooth drag following, `.bouncy(duration: 0.5)` for playful snap confirmation
- **Haptic differentiation**: Light for dot tap (selection), medium for drag start (mode indication), rigid for snap (intensity 1.0, position confirmation)
- **Natural motion**: Spring physics create organic feel, bouncy snap provides satisfying conclusion

## Deviations from Plan

**Scope expansion (user-requested):**
- Plan 02-07 originally only covered gesture conflict fix
- User identified page indicator UX issues after testing (too large, blocking search button, not centered)
- User requested complete draggable pill feature with Liquid Glass support
- Implemented full redesign as part of this plan rather than creating separate plan

**Technical deviations:**
- Plan suggested 60pt edge zones might be too narrow - kept at 60pt as user testing confirmed it works well with gloves
- Initial Liquid Glass research insufficient - required deeper investigation to find correct API
- **Removed page swipe functionality**: Original design had dual-gesture system (swipe within pill to change pages, drag pill to reposition). User feedback revealed dots interfered with dragging. Final design uses dedicated handle for drag, dots for tap only - cleaner separation of concerns.
- **Added dedicated handle**: Not in original plan but essential for UX - follows iOS design patterns (Control Center grabber, sheet indicators)
- **Handle toward interior**: Discovered through user feedback about UX best practices - handle should always point toward usable screen area

## Issues Encountered

### Iteration 1: Oversized Initial Design
- Initial implementation used 60pt touch targets per page indicator dot, creating a pill ~180pt wide that blocked the search button
- Resolved by reducing to compact 40pt width per dot (~8pt circles + 9pt font labels)

### Iteration 2: Liquid Glass API Research Gap
- Initially assumed `.glassEffect()` didn't exist based on surface-level research
- User correctly identified this as insufficient investigation
- Deep research revealed iOS 26 Liquid Glass API with `.glassEffect(.regular.interactive())` modifier
- Properly implemented with iOS 26+ availability check and material fallback

### Iteration 3: Animation Conflicts
- `withAnimation` on CGSize caused "Invalid sample AnimatablePair" errors in SwiftUI
- Temporarily removed all animations to fix crashes
- Later restored with proper `.animation()` view modifiers and `.bouncy` spring animations

### Iteration 4: Gesture Interference
- Dual-gesture system (short drag = page swipe, long drag = pill move) caused confusion
- Dots were both tappable AND swipeable, leading to accidental triggers
- User feedback: "los dots interfieren al arrastrar la pill"
- **Solution**: Separated concerns with dedicated drag handle (grabber pattern)

### Iteration 5: Not Glove-Friendly
- Landscape pill too narrow (70pt) and elements too small (8pt dots, 9pt font)
- User feedback: "la pill del modo landscape es muy ancha. y muy pequeña recuerda que es glove friendly"
- **Solution**: Increased to 100pt width, 60pt touch targets, 12pt dots, 11pt font

### Iteration 6: Handle Position UX
- User requested handle "always toward interior" following iOS design patterns
- Implemented conditional handle placement based on pill position
- Portrait bottom → handle on top, Portrait top → handle on bottom
- Landscape right → handle on left, Landscape left → handle on right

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
