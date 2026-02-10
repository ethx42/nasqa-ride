# Project State

## Project Reference

See: .planning/PROJECT.md (updated 2026-02-07)

**Core value:** Glove-friendly control of essential riding functions without losing map visibility
**Current focus:** Phase 5 (Polish & Hardening) -- UAT gap closure: settings navigation and reset fixes complete

## Current Position

Phase: 5 of 5 (Polish & Hardening)
Plan: 6 of 7 (Settings navigation and reset fixes complete)
Status: In progress
Last activity: 2026-02-09 -- Completed 05-06-PLAN.md (Settings back-navigation, dialog placement, reset-to-onboarding)

Progress: [█████████████████████████████░] 28/29 (97%) + 1 quick task

## Performance Metrics

**Velocity:**
- Total plans completed: 28
- Average duration: 5min
- Total execution time: 2.45 hours (code execution only, excludes user verification)

**By Phase:**

| Phase | Plans | Total | Avg/Plan |
|-------|-------|-------|----------|
| 1. Foundation & Location | 3/3 | 18min | 6min |
| 2. Core Navigation | 7/7 | 63min | 9min |
| 3. Ride Recording | 3/3 | 11min | 4min |
| 4. Media & Call Integration | 7/7 | 21min | 3min |
| 4.1. Spotify SDK Integration | 3/3 | 8min | 3min |
| 5. Polish & Hardening | 6/7 | 29min | 5min |

**Recent Trend:**
- Last 5 plans: 05-01 (6min), 05-02 (7min), 05-03 (4min), 05-05 (8min), 05-06 (4min)
- Trend: Consistent execution speed maintained through Phase 5 gap closure

*Updated after each plan completion*

## Accumulated Context

### Roadmap Evolution

- **Phase 4.1 inserted after Phase 4** (2026-02-09): Spotify SDK Integration (URGENT)
  - Reason: iOS API limitation discovered during Phase 4 UAT - MPMusicPlayerController transport controls only work with Apple Music
  - Impact: Enables universal music control as originally intended in Phase 4 success criteria
  - User priority: High (confirmed priority 2 - plan immediately)
  - Blocks: Phase 5 can proceed independently, but music feature incomplete without this

### Decisions

Decisions are logged in PROJECT.md Key Decisions table.
Recent decisions affecting current work:

- [Roadmap]: 5 phases derived from 12 requirement categories -- Foundation, Navigation, Recording, Media, Polish
- [Roadmap]: Phases 2/3/4 are independent after Phase 1; Phase 5 depends on 1/2/4
- [01-01]: Build verification via swiftc -typecheck (iOS Simulator runtime not installed; xcodebuild unavailable for full builds)
- [01-01]: GloveButton uses NasqaTheme.minimumTouchTarget constant (60pt) rather than hardcoded literal
- [01-02]: Used Color.accentColor instead of .accent shorthand for ShapeStyle compatibility with iOS 17 SDK
- [01-02]: OnboardingViewModel kept minimal (step tracking only); main logic stays in view for permission callback access
- [01-03]: Used followsUserLocation property instead of MapCameraPosition pattern matching for detecting user pan
- [01-03]: Used onMapCameraChange instead of onChange(of: cameraPosition) for camera change detection
- [01-03]: MapScreenView body decomposed into computed properties to help Swift compiler type inference
- [01-03]: loadDefaultMapStyle() bridges @AppStorage string to ViewModel MapStyleOption enum
- [02-01]: NavigationState is NOT Equatable because MKRoute is not Equatable
- [02-01]: Off-route threshold 50m, step advance threshold 30m, arrival threshold 50m (industry standard starting values)
- [02-01]: Lat/lng dot-product projection for perpendicular distance (sufficient for 50m threshold at non-polar latitudes)
- [02-01]: CodableCoordinate as top-level struct for reusability across models
- [02-02]: usesApplicationAudioSession=false for system-managed audio ducking instead of manual AVAudioSession management
- [02-02]: Speed-based prompt timing: preparatory at 15s travel distance, final at 5s travel distance with clamped ranges
- [02-03]: NavigationState checked via if-case pattern matching (computed Bool properties) since MKRoute prevents Equatable conformance
- [02-03]: Search presented as .sheet(isPresented:) for standard iOS modal dismissal behavior
- [02-03]: Start Navigation button uses green background for visual prominence
- [02-04]: Off-route debounce: 5 consecutive readings (~10s) before triggering reroute to prevent GPS jitter false positives
- [02-04]: MKError.loadingThrottled handled by logging + natural retry on next update cycle (no aggressive retry)
- [02-04]: Navigation mode methods separate from Phase 3 background updates (more aggressive: never pauses, higher accuracy)
- [02-04]: Cancel teardown order: stopNavigationMode -> stopSpeaking -> cancelNavigation for clean state
- [02-05]: UIViewRepresentable MKMapView for offline maps because SwiftUI Map does not support MKTileOverlay
- [02-05]: Stadia Maps outdoors style tiles for motorcycle navigation readability
- [02-05]: 500m buffer around route corridor for tile download coverage
- [02-05]: Zoom levels 10-15 default for route corridor tile download (balance of detail vs storage)
- [02-05]: CachedRoute persisted to documents directory as JSON for offline navigation fallback
- [02-06]: Download button in RoutePreviewView (not NavigationHUD) -- user downloads before starting navigation
- [02-06]: Download button hidden during active download to prevent double-trigger
- [02-06]: Offline toggle in bottom-right VStack with recenter button for thumb-reachable placement
- [02-07]: Color.white.opacity(0.001) instead of Color.clear for edge zones -- guarantees hit testing over map gestures
- [02-07]: TabView.scrollDisabled(true) to eliminate three-way gesture conflict (TabView swipe, map gestures, edge zones)
- [02-07]: Dedicated drag handle (grabber) separate from page dots to prevent gesture interference
- [02-07]: Handle always toward screen interior following iOS design patterns (Control Center, sheets)
- [02-07]: 60pt minimum touch targets for all interactive elements (glove-friendly design)
- [02-07]: iOS 26 Liquid Glass API .glassEffect(.regular.interactive()) with .ultraThinMaterial fallback
- [02-07]: Separated gestures: handle DragGesture for repositioning, dots onTapGesture for selection
- [02-07]: 100pt drag threshold to trigger snap prevents accidental repositioning
- [02-07]: Spring animations (.spring response:0.35, .bouncy duration:0.5) for natural motion
- [quick-001]: SF Symbol icons replace Circle() dots in PageIndicatorView for distinct screen identity
- [02-07-refactor]: MVVM architecture for PageIndicatorView -- PageIndicatorViewModel handles state/logic, View is pure UI
- [02-07-refactor]: Enum-based state (PillEdge, PillState) instead of 4+ scattered booleans for type safety
- [02-07-refactor]: .highPriorityGesture(TapGesture) + .simultaneousGesture(DragGesture) prevents gesture conflicts
- [02-07-refactor]: PageIndicatorView zIndex:10 above edge zones (zIndex:1) to prevent gesture blocking
- [02-07-refactor]: Layout constants extracted to nested enums for maintainability
- [02-07-refactor]: Landscape pill shows icons only (no text labels) for compact design
- [03-01]: BreadcrumbPoint horizontalAccuracy filter at 50m threshold for GPS jitter protection
- [03-01]: RecordedRide totalDistance filters points with accuracy > 50m before calculation
- [03-01]: ImportedGPXRoute reuses CodableCoordinate from CachedRoute for cross-model consistency
- [03-01]: GPXXMLParser is plain NSObject+XMLParserDelegate, not @Observable (parsing helper only)
- [03-01]: GPX parsing on Task.detached to avoid blocking main actor
- [03-01]: ActiveRecording flushed to current_recording.json every 60s with atomic write for crash recovery
- [03-01]: Recording mode pausesLocationUpdatesAutomatically=false prevents gaps in breadcrumb trails
- [03-01]: Navigation mode takes priority over recording mode; UI layer orchestrates mode switching
- [03-02]: Services injected via method params (not stored) in StatsViewModel for testability
- [03-02]: Orange polyline for recorded rides, purple for imported GPX routes (distinct from blue navigation)
- [03-02]: GPXService.importGPXFile handles security-scoped access internally; ViewModel delegates without duplication
- [03-02]: RideRecordingService and GPXService added to environment in NasqaRideApp.swift
- [03-03]: Consolidated environment injection using Group wrapper (DRY, single set of .environment() calls)
- [03-03]: Breadcrumb collection placed before navigation guard so recording works independently of navigation
- [03-03]: toggleRecording() only calls stopRecordingMode when idle/previewing (navigation mode stays if navigating)
- [03-03]: Navigation arrival and cancel handlers switch to recording mode if recording still active
- [03-03]: Recording button in bottom-left VStack above map style picker for thumb reachability
- [04-02]: FavoriteContact uses CNContact.identifier (String) as id for stability across app launches
- [04-02]: RecentCall uses UUID for id (generated at creation time)
- [04-02]: ContactsService inserts recent calls at index 0 (newest first)
- [04-02]: Duplicate favorite prevention via id check before append
- [04-02]: CXCallObserver stored as property to prevent deallocation
- [04-02]: CXCallObserverDelegate: nonisolated func + Task @MainActor for thread-safe state updates
- [04-03]: ContactPickerWrapper nested in CallsView.swift (single-use UIViewControllerRepresentable)
- [04-03]: Context menu for favorite removal instead of swipe -- more discoverable for glove users
- [04-03]: Generic "Incoming Call" text -- iOS CXCall cannot expose caller info for cellular calls
- [04-03]: Plain Button for accept/reject (not GloveButton) -- custom 100pt circular styling required
- [04-03]: UnevenRoundedRectangle for ActiveCallBanner bottom-only corners extending into status bar
- [04-04]: MediaPlaybackService already injected by 04-01; only CallObserverService and ContactsService added in wiring
- [04-04]: IncomingCallOverlay accept/reject closures are no-ops -- system handles cellular call accept/reject
- [04-04]: zIndex hierarchy: edge-zones(1) < page-indicator(10) < active-call-banner(50) < incoming-call-overlay(100)
- [04-05]: NSContactsUsageDescription placed after location permissions, before UIBackgroundModes, to group all privacy keys together
- [04-06]: MPNowPlayingInfoCenter polled every 2s for cross-app metadata (no notification API available)
- [04-06]: systemMusicPlayer transport controls kept for play/pause/skip (cross-app dispatch built-in)
- [04-06]: @ObservationIgnored nonisolated(unsafe) for pollTimer to satisfy deinit isolation and @Observable macro
- [04-07]: onOutgoingCallConnected closure wired in NasqaRideApp.task block for deferred RecentCall creation
- [04-07]: telprompt: URL scheme replaces tel: for smoother dialing and automatic return to app
- [04-07]: hasSelected guard in ContactPickerWrapper prevents iOS duplicate-callback bug
- [04-07]: hasEnded unconditionally resets ALL call state including activeCallUUID and pending data
- [04.1-01]: SpotifyiOS v5.0.1 added via SPM (first external dependency); package reference added directly to pbxproj
- [04.1-01]: Spotify Client ID sourced from gitignored Secrets.swift (same pattern as Stadia Maps API key)
- [04.1-01]: authorizeAndPlayURI("") with empty URI to avoid replacing user's current Spotify playback
- [04.1-01]: Keychain (Security framework) for Spotify token storage instead of UserDefaults
- [04.1-01]: SPTAppRemote delegate methods follow nonisolated + Task @MainActor pattern (matches CallObserverService)
- [04.1-01]: Artwork fetch cached by track URI to prevent redundant imageAPI calls on every state update
- [04.1-02]: 4-tier source detection: Spotify playing > Apple Music playing > Spotify paused > MPNowPlayingInfoCenter
- [04.1-02]: SpotifyService injected via configureSpotify() not constructor (optional dependency, nil until configured)
- [04.1-02]: MusicViewModel unchanged; SpotifyService state read directly via @Environment in MusicView
- [04.1-02]: Connect button is secondary action (one-time setup) -- standard sizing, not 60pt glove minimum
- [05-01]: DragGesture(minimumDistance: 0) for unlock progress tracking (more reliable than LongPressGesture for progress animation)
- [05-01]: 2.5s unlock duration -- balances accidental-touch prevention with deliberate unlock speed
- [05-01]: Auto-lock default 30 km/h threshold stored in UserDefaults (configurable via future settings UI)
- [05-01]: zIndex hierarchy updated: lock-button(15) < lock-overlay(200), incoming-call dynamic (100/300 based on lock state)
- [05-01]: Group wrapping all interactive content with .allowsHitTesting(!isLocked) for blanket touch blocking
- [05-01]: Speed forwarded to ScreenLockService in MapScreenView.handleLocationUpdate before navigation guard
- [05-02]: ThemeManager state backed by UserDefaults (not @AppStorage) with syncFromDefaults() bridge for service-level access
- [05-02]: Night mode uses .blendMode(.color) red overlay + .colorMultiply for dual-layer red tint
- [05-02]: Auto high-contrast threshold at UIScreen brightness > 0.8
- [05-02]: Night mode forces .preferredColorScheme(.dark) regardless of system setting
- [05-02]: nightModeFilter applied before .environment() calls on root Group for full visual coverage
- [05-03]: @AppStorage declarations use SettingsDefaults constants (not hardcoded literals) for consistent defaults
- [05-03]: VoiceNavigationService reads voiceVolume and voiceNavigationEnabled from UserDefaults on each speak() call
- [05-03]: SettingsDidReset notification posted after resetAllSettings for service re-sync
- [05-03]: Slider for auto-lock speed threshold (0-120 km/h, step 5) instead of TextField for glove-friendliness
- [05-03]: mailto: URL fallback when MFMailComposeViewController.canSendMail() returns false
- [05-03]: Privacy policy embedded as String constants for offline access
- [05-05]: GloveButtonStyle receives isHighContrast as property (not @Environment) because ButtonStyle cannot use @Environment
- [05-05]: NavigationHUDView uses navigationHUDBackground; RoutePreviewView uses hudBackground for visual hierarchy
- [05-05]: Semantic action colors preserved unchanged (red cancel icon, green Start button)
- [05-06]: Edge zones .allowsHitTesting(selectedScreen != 4) -- disables both edge zones on Settings to allow NavigationStack back-swipe
- [05-06]: confirmationDialog and sheet moved to NavigationStack level for correct bottom-sheet positioning
- [05-06]: defaults.set(false, forKey: hasCompletedOnboarding) after removeObject loop -- removeObject does not reliably trigger @AppStorage KVO

### Quick Tasks Completed

| # | Description | Date | Commit | Directory |
|---|-------------|------|--------|-----------|
| 001 | Replace Circle() dots with SF Symbol icons in PageIndicatorView | 2026-02-08 | 51d4f86 | [001-cambiar-dots-circulares-por-iconos-sf-sy](./quick/001-cambiar-dots-circulares-por-iconos-sf-sy/) |

### Pending Todos

| Priority | Item | Phase | Details |
|----------|------|-------|---------|
| ~~Low~~ | ~~Settings UI for screen lock config~~ | ~~05~~ | ~~RESOLVED in 05-03: autoLockEnabled, autoLockSpeedThreshold, hapticFeedbackEnabled toggles~~ |
| ~~Low~~ | ~~Settings UI for theme config~~ | ~~05~~ | ~~RESOLVED in 05-03: nightModeEnabled, highContrastEnabled, autoBrightnessDetection toggles~~ |

### Blockers/Concerns

- [Research]: Offline routing limitation -- MapKit requires network for MKDirections. Strategy decided: pre-cache routes while online. Offline rerouting deferred.
- [RESOLVED - 04.1]: iOS API limitation with MPMusicPlayerController resolved via Spotify SDK integration. Universal music controls now work with both Apple Music and Spotify.
- [01-01]: iOS Simulator runtime not installed -- user needs to download iOS runtime in Xcode (Settings > Platforms) before running in Simulator.
- [Environment]: External linter interferes with pbxproj and Swift source files during builds -- reverts files to git state. Requires immediate staging/committing after writes.
- [02-05]: Stadia Maps API key required for offline tile downloads -- user must create account at stadiamaps.com and configure key.

## Session Continuity

Last session: 2026-02-09
Stopped at: Completed 05-06-PLAN.md (Settings navigation and reset fixes)
Next step: 05-07 (UI Refactor & i18n) if planned, or UAT re-verification
Resume file: None
