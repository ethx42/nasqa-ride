---
phase: 04-media-call-integration
plan: 07
subsystem: calls
tags: [callkit, cxcallobserver, telprompt, contacts, lifecycle]

# Dependency graph
requires:
  - phase: 04-media-call-integration
    provides: "CallObserverService, ContactsService, CallsView, call models"
provides:
  - "Clean call lifecycle with deferred RecentCall creation on actual connection"
  - "telprompt: URL scheme for smoother iOS dialing"
  - "CallObserverService -> ContactsService wiring for outgoing call records"
  - "Duplicate contact picker selection guard"
affects: []

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "Deferred record creation via observer callback instead of immediate side-effect"
    - "telprompt: URL scheme for iOS phone calls"

key-files:
  created: []
  modified:
    - "NasqaRide/Services/CallObserverService.swift"
    - "NasqaRide/Services/ContactsService.swift"
    - "NasqaRide/Features/Calls/CallsView.swift"
    - "NasqaRide/App/NasqaRideApp.swift"

key-decisions:
  - "onOutgoingCallConnected closure wired in NasqaRideApp.task block for deferred record creation"
  - "telprompt: URL scheme replaces tel: for smoother dialing and automatic return to app"
  - "hasSelected guard in ContactPickerWrapper prevents iOS duplicate-callback bug"
  - "hasEnded unconditionally resets ALL call state including activeCallUUID and pending data"

patterns-established:
  - "Deferred record creation: UI action sets pending state, observer callback creates record on actual event"
  - "activeCallUUID tracking prevents cross-talk between multiple CXCall callbacks"

# Metrics
duration: 3min
completed: 2026-02-09
---

# Phase 4 Plan 7: Call Management Bug Fixes Summary

**Deferred RecentCall creation via CallObserverService callback, telprompt: URL scheme, and full call state reset on end**

## Performance

- **Duration:** 3 min
- **Started:** 2026-02-09T06:36:13Z
- **Completed:** 2026-02-09T06:38:52Z
- **Tasks:** 2
- **Files modified:** 4

## Accomplishments
- CallObserverService properly resets ALL state (hasActiveCall, hasIncomingCall, callStartTime, activeCallUUID, pending data) when any call ends -- no orphan timers
- RecentCall entries are only created when calls actually connect, not when the user taps a call button
- Phone calls use telprompt: URL scheme for smoother iOS dialing experience
- ContactPickerWrapper guards against duplicate didSelect callbacks (known iOS bug)
- NasqaRideApp wires CallObserverService -> ContactsService callback for deferred record creation

## Task Commits

Each task was committed atomically:

1. **Task 1: Fix CallObserverService call end detection and add outgoing call tracking** - `c12a754` (fix)
2. **Task 2: Fix ContactsService call record creation and URL scheme** - `36a15ad` (fix)

## Files Created/Modified
- `NasqaRide/Services/CallObserverService.swift` - Added activeCallUUID tracking, pendingOutgoingNumber/Name, onOutgoingCallConnected callback, unconditional state reset on hasEnded
- `NasqaRide/Services/ContactsService.swift` - Removed inline RecentCall creation from initiateCall(), added recordOutgoingCall(), switched to telprompt: URL scheme
- `NasqaRide/Features/Calls/CallsView.swift` - Added CallObserverService environment, passes callObserver to initiateCall, hasSelected guard in ContactPickerWrapper
- `NasqaRide/App/NasqaRideApp.swift` - Wired onOutgoingCallConnected callback to ContactsService.recordOutgoingCall

## Decisions Made
- onOutgoingCallConnected closure captures contactsService and dispatches to MainActor for thread safety
- telprompt: chosen over tel: despite being undocumented by Apple -- widely used, App Store accepted, returns user to app after call
- hasSelected guard is per-Coordinator-instance (reset naturally when picker is re-presented via new Coordinator)
- hasEnded resets ALL state unconditionally (not just tracked UUID) as safety measure against missed callbacks

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered
None.

## User Setup Required
None - no external service configuration required.

## Next Phase Readiness
- All 4 call management bugs fixed: ghost records from favorites, orphan timers, premature call records, confirmation dialogs
- Call feature is production-ready with clean lifecycle management
- Ready for Phase 5 (Polish & Refinement)

---
*Phase: 04-media-call-integration*
*Completed: 2026-02-09*
