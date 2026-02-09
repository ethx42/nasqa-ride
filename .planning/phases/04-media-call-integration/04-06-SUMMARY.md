---
phase: 04-media-call-integration
plan: 06
subsystem: media
tags: [MPNowPlayingInfoCenter, MPMusicPlayerController, MediaPlayer, universal-media, polling]

# Dependency graph
requires:
  - phase: 04-media-call-integration
    provides: MediaPlaybackService with Apple Music-only implementation
provides:
  - Universal media metadata via MPNowPlayingInfoCenter
  - Cross-app transport controls via systemMusicPlayer
  - 2-second polling for non-Apple Music metadata updates
  - Updated MusicView with universal music app branding
affects: [05-polish-refinement]

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "MPNowPlayingInfoCenter polling for cross-app metadata"
    - "nonisolated(unsafe) + @ObservationIgnored for timer in @Observable @MainActor class"

key-files:
  created: []
  modified:
    - NasqaRide/Services/MediaPlaybackService.swift
    - NasqaRide/Features/Music/MusicView.swift
    - NasqaRide/Features/Music/MusicViewModel.swift

key-decisions:
  - "MPNowPlayingInfoCenter polled every 2s for cross-app metadata (no notification API available)"
  - "systemMusicPlayer transport controls kept for play/pause/skip (cross-app dispatch built-in)"
  - "@ObservationIgnored nonisolated(unsafe) for pollTimer to satisfy deinit isolation and @Observable macro"

patterns-established:
  - "Universal metadata: MPNowPlayingInfoCenter first, MPMusicPlayerController fallback"
  - "Timer lifecycle: nonisolated(unsafe) + @ObservationIgnored for cleanup in deinit"

# Metrics
duration: 2min
completed: 2026-02-09
---

# Phase 4 Plan 6: Universal Media Control Summary

**MediaPlaybackService rewritten with MPNowPlayingInfoCenter polling for Spotify/YouTube Music/any-app metadata, plus universal MusicView branding**

## Performance

- **Duration:** 2 min
- **Started:** 2026-02-09T06:33:26Z
- **Completed:** 2026-02-09T06:35:44Z
- **Tasks:** 2
- **Files modified:** 3

## Accomplishments
- MediaPlaybackService reads now-playing metadata from MPNowPlayingInfoCenter (universal) with MPMusicPlayerController fallback
- 2-second polling timer ensures metadata updates from any audio source (Spotify, YouTube Music, etc.)
- MusicView and MusicViewModel updated to reflect universal music control without Apple Music-only branding
- Info sheet now describes support for all music apps

## Task Commits

Each task was committed atomically:

1. **Task 1: Rewrite MediaPlaybackService for universal media control** - `9ac3e2e` (feat)
2. **Task 2: Update MusicView to reflect universal music control** - `eef2271` (feat)

## Files Created/Modified
- `NasqaRide/Services/MediaPlaybackService.swift` - Universal media playback with MPNowPlayingInfoCenter polling + systemMusicPlayer transport
- `NasqaRide/Features/Music/MusicView.swift` - Updated UI text and info sheet for universal music app support
- `NasqaRide/Features/Music/MusicViewModel.swift` - Renamed showingAppleMusicInfo to showingMusicInfo

## Decisions Made
- **MPNowPlayingInfoCenter polling at 2s interval:** MPNowPlayingInfoCenter does not post notifications to other apps, so polling is required. 2 seconds balances responsiveness with battery impact.
- **Keep systemMusicPlayer for transport:** systemMusicPlayer.play()/pause()/skip() dispatch to whatever app owns the audio session -- this is the correct cross-app transport mechanism on iOS.
- **@ObservationIgnored nonisolated(unsafe) for pollTimer:** The @Observable macro expands var properties with @ObservationTracked which conflicts with nonisolated. Using @ObservationIgnored bypasses the macro expansion, and nonisolated(unsafe) allows deinit access for cleanup.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Fixed @MainActor isolation in deinit for pollTimer**
- **Found during:** Task 1 (MediaPlaybackService rewrite)
- **Issue:** `deinit` is nonisolated and cannot access `@MainActor`-isolated stored properties. The @Observable macro further complicates with @ObservationTracked expansion.
- **Fix:** Marked pollTimer as `@ObservationIgnored private nonisolated(unsafe) var` to allow deinit access while bypassing macro expansion conflict.
- **Files modified:** NasqaRide/Services/MediaPlaybackService.swift
- **Verification:** swiftc -typecheck passes with zero errors and zero warnings
- **Committed in:** 9ac3e2e (Task 1 commit)

---

**Total deviations:** 1 auto-fixed (1 bug)
**Impact on plan:** Swift concurrency isolation fix required for correct compilation. No scope creep.

## Issues Encountered
None beyond the deviation documented above.

## User Setup Required
None - no external service configuration required.

## Next Phase Readiness
- Universal media control complete, ready for Phase 5 polish
- All Phase 4 gap closure plans (04-05, 04-06) now finished

---
*Phase: 04-media-call-integration*
*Completed: 2026-02-09*
