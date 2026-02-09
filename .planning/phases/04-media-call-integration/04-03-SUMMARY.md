---
phase: 04-media-call-integration
plan: 03
subsystem: ui
tags: [swiftui, contacts, callkit, cncontactpicker, glove-friendly]

# Dependency graph
requires:
  - phase: 04-media-call-integration plan 02
    provides: ContactsService, CallObserverService, FavoriteContact, RecentCall models
  - phase: 01-foundation
    provides: GloveButton, NasqaTheme, minimumTouchTarget constants
provides:
  - CallsView with favorites grid and recent calls list
  - CallsViewModel with permission flow and Settings redirect
  - IncomingCallOverlay with giant accept/reject circles
  - ActiveCallBanner with compact non-blocking call status
  - ContactPickerWrapper (UIViewControllerRepresentable for CNContactPicker)
affects: [04-media-call-integration plan 04 (app wiring), 05-polish]

# Tech tracking
tech-stack:
  added: [ContactsUI framework]
  patterns: [UIViewControllerRepresentable for system pickers, context menu for destructive actions]

key-files:
  created:
    - NasqaRide/Features/Calls/CallsViewModel.swift
    - NasqaRide/Features/Calls/CallsView.swift
    - NasqaRide/Features/Calls/IncomingCallOverlay.swift
    - NasqaRide/Features/Calls/ActiveCallBanner.swift
  modified:
    - NasqaRide.xcodeproj/project.pbxproj

key-decisions:
  - "ContactPickerWrapper nested in CallsView.swift (not separate file) -- single-use UIViewControllerRepresentable"
  - "Context menu for favorite removal instead of swipe -- more discoverable for glove users"
  - "Generic 'Incoming Call' text -- iOS CXCall cannot expose caller info for cellular calls"
  - "ActiveCallBanner uses UnevenRoundedRectangle for bottom-only corners -- extends into status bar area"
  - "Plain Button for accept/reject (not GloveButton) -- custom 100pt circular styling required"

patterns-established:
  - "UIViewControllerRepresentable pattern: Coordinator as nested class with delegate conformance"
  - "Overlay pattern: ZStack with Color.black.opacity(0.7) for semi-transparent map-preserving overlays"

# Metrics
duration: 4min
completed: 2026-02-09
---

# Phase 4 Plan 3: Calls UI Summary

**Glove-friendly calls screen with 2-column favorites grid, recent calls list, CNContactPicker integration, incoming call overlay with 100pt accept/reject circles, and compact active call banner**

## Performance

- **Duration:** 4 min
- **Started:** 2026-02-09T05:42:52Z
- **Completed:** 2026-02-09T05:46:27Z
- **Tasks:** 2
- **Files modified:** 5

## Accomplishments
- CallsView replaces CallsPlaceholderView with full favorites management and recent calls display
- IncomingCallOverlay provides giant glove-operable accept/reject buttons over semi-transparent background
- ActiveCallBanner provides compact 44pt non-blocking call status indicator
- ContactPickerWrapper properly wraps CNContactPickerViewController via UIViewControllerRepresentable
- Full contacts permission flow with Settings redirect on denial

## Task Commits

Each task was committed atomically:

1. **Task 1: CallsViewModel and CallsView** - `47c0556` (feat)
2. **Task 2: IncomingCallOverlay and ActiveCallBanner** - `46dc06f` (feat)

**Plan metadata:** [pending] (docs: complete plan)

## Files Created/Modified
- `NasqaRide/Features/Calls/CallsViewModel.swift` - @Observable ViewModel handling contacts permission flow and UI state
- `NasqaRide/Features/Calls/CallsView.swift` - Full calls screen with favorites grid, recent calls, contact picker, permission alert
- `NasqaRide/Features/Calls/IncomingCallOverlay.swift` - Full-screen overlay with 100pt accept/reject circles on semi-transparent backdrop
- `NasqaRide/Features/Calls/ActiveCallBanner.swift` - Compact 44pt green banner with elapsed timer for active calls
- `NasqaRide.xcodeproj/project.pbxproj` - Registered all 4 files in Calls group under Features

## Decisions Made
- ContactPickerWrapper nested in CallsView.swift as a single-use helper rather than a separate file
- Context menu used for favorite removal (more discoverable for glove users than swipe gestures)
- Generic "Incoming Call" text since iOS CXCall does not expose caller info for cellular calls
- UnevenRoundedRectangle for ActiveCallBanner bottom-only corners extending into status bar area
- Plain Button (not GloveButton) for accept/reject circles since custom 100pt circular styling was required

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered
None

## User Setup Required
None - no external service configuration required.

## Next Phase Readiness
- All 4 Calls UI files created and compiling: view model, main view, incoming overlay, active banner
- Ready for Plan 04 (App Wiring) to integrate CallsView into MainTabView and wire overlays
- CallObserverService.hasIncomingCall and hasActiveCall properties ready for overlay/banner binding

---
*Phase: 04-media-call-integration*
*Completed: 2026-02-09*
