# Roadmap: Nasqa Ride

## Overview

Nasqa Ride delivers a ruggedized motorcycle cockpit app in five phases, starting from the location and map foundation that everything depends on, layering navigation and offline capability, adding ride recording, integrating media and call controls, and finishing with screen lock, settings, and visual polish. Each phase delivers a coherent, testable capability -- by the end of Phase 1 you have a working map app, by Phase 2 you can navigate, by Phase 3 rides are recorded, by Phase 4 music and calls work glove-free, and Phase 5 hardens everything for real-world riding conditions.

## Phases

**Phase Numbering:**
- Integer phases (1, 2, 3): Planned milestone work
- Decimal phases (2.1, 2.2): Urgent insertions (marked with INSERTED)

Decimal phases appear between their surrounding integers in numeric order.

- [x] **Phase 1: Foundation & Location** - App skeleton with glove-first UI, location services, and live map display
- [x] **Phase 2: Core Navigation** - Route calculation, turn-by-turn voice directions, and offline map capability
- [x] **Phase 3: Ride Recording** - GPS breadcrumb recording, ride stats, GPX export and import
- [x] **Phase 4: Media & Call Integration** - Glove-friendly music controls and call management with Bluetooth audio
- [ ] **Phase 4.1: Spotify SDK Integration** - Universal music controls via Spotify SDK (INSERTED - urgent fix for Phase 4 limitation)
- [x] **Phase 5: Polish & Hardening** - Screen lock mode, settings screen, sunlight readability, and battery optimization

## Phase Details

### Phase 1: Foundation & Location
**Goal**: User can open the app, see their live location on a map, and navigate between five glove-friendly screens with swipe gestures
**Depends on**: Nothing (first phase)
**Requirements**: LOC-01, LOC-02, LOC-03, LOC-04, LOC-05, LOC-06, MAP-01, MAP-02, MAP-03, MAP-04, MAP-05, MAP-06, MAP-07, UI-01, UI-02, UI-03, UI-04, UI-05, UI-06, UI-07, UI-08, UI-09, UI-10
**Success Criteria** (what must be TRUE):
  1. User can launch the app, grant location permission through a clear explanation screen, and see their live GPS position on the map
  2. User can swipe horizontally between five distinct screens (Map, Music, Calls, Stats, Settings) with smooth transitions and a visible screen indicator
  3. All buttons and interactive elements are operable with thick motorcycle gloves (minimum 20mm touch targets throughout)
  4. Map displays in standard, satellite, and hybrid views with heading-following rotation, and remains visible during all overlays
  5. App continues tracking location in the background without excessive battery drain, and handles permission denial gracefully
**Plans**: 3 plans

Plans:
- [x] 01-01-PLAN.md -- Xcode project scaffold, design system, LocationService, and 5-screen TabView navigation shell
- [x] 01-02-PLAN.md -- Onboarding flow with permission UX (Welcome, Vibration Warning, Location Permission)
- [x] 01-03-PLAN.md -- Full map screen with heading/styles/controls and settings screen

### Phase 2: Core Navigation
**Goal**: User can search for a destination, follow a calculated route with voice turn-by-turn directions, and navigate offline in areas without cellular connectivity
**Depends on**: Phase 1
**Requirements**: NAV-01, NAV-02, NAV-03, NAV-04, NAV-05, NAV-06, NAV-07, NAV-08, NAV-09, VOX-01, VOX-02, VOX-03, VOX-04, VOX-05, VOX-06, VOX-07, VOX-08, OFF-01, OFF-02, OFF-03, OFF-04, OFF-05, OFF-06, OFF-07
**Success Criteria** (what must be TRUE):
  1. User can search for a destination, see a calculated route displayed as a colored line on the map, and view distance/ETA continuously during navigation
  2. App delivers voice turn-by-turn directions through Bluetooth audio (AirPods or helmet intercom) with correctly timed prompts that duck music volume and restore it after
  3. App detects when rider goes off-route and automatically recalculates a new route without rider intervention
  4. User can pre-download map tiles along a planned route, and the map and route display continue working when cellular connectivity is lost
  5. Navigation persists when app is backgrounded and can be cancelled at any time
**Plans**: 7 plans

Plans:
- [ ] 02-01-PLAN.md -- Navigation data foundation: state machine, route model, RouteService with calculation/step-tracking/off-route
- [ ] 02-02-PLAN.md -- Search and voice services: MKLocalSearchCompleter UI and AVSpeechSynthesizer with audio ducking
- [ ] 02-03-PLAN.md -- Map integration: route polyline display, NavigationHUD, RoutePreview, service wiring
- [ ] 02-04-PLAN.md -- Voice navigation loop, off-route rerouting, background navigation with LocationService upgrade
- [ ] 02-05-PLAN.md -- Offline maps: Stadia Maps tile caching, UIViewRepresentable MKMapView, route persistence
- [ ] 02-06-PLAN.md -- Gap closure: Wire offline maps UI (TileDownloadView sheet, OfflineMapView switching, offline indicator)
- [ ] 02-07-PLAN.md -- Gap closure: Fix map swipe gesture conflict with edge zone priority and TabView scroll disable

### Phase 3: Ride Recording
**Goal**: User can record rides as GPS breadcrumb trails, review ride history with statistics, and export/import routes as GPX files
**Depends on**: Phase 1
**Requirements**: REC-01, REC-02, REC-03, REC-04, REC-05, REC-06, REC-07, REC-08, REC-09, REC-10, GPX-01, GPX-02, GPX-03, GPX-04, GPX-05, GPX-06, GPX-07
**Success Criteria** (what must be TRUE):
  1. User can start/stop ride recording manually, and breadcrumb GPS data records automatically in the background surviving app backgrounding and crashes
  2. User can view a list of recorded rides in the Stats screen with distance, duration, and average speed for each ride
  3. User can tap a recorded ride to see its breadcrumb trail displayed on the map
  4. User can export any recorded ride as a GPX file and import GPX files from the Files app to view and follow as routes on the map
  5. User can delete recorded rides and imported GPX routes, and the app handles malformed GPX files gracefully with error messages
**Plans**: 3 plans

Plans:
- [ ] 03-01-PLAN.md -- Data foundation: models (BreadcrumbPoint, RecordedRide, ImportedGPXRoute, GPXDocument), services (RideRecordingService, GPXService), LocationService recording mode, GPX UTType and Info.plist
- [ ] 03-02-PLAN.md -- Stats screen UI: ride list with stats, GPX route list, ride detail map view, GPX route detail map view, import/export/delete
- [ ] 03-03-PLAN.md -- App wiring: service environment injection, crash recovery on launch, recording button on map, breadcrumb collection, MainTabView StatsView swap

### Phase 4: Media & Call Integration
**Goal**: User can control music playback and manage phone calls entirely through giant glove-friendly controls without leaving the app
**Depends on**: Phase 1
**Requirements**: MUS-01, MUS-02, MUS-03, MUS-04, MUS-05, MUS-06, MUS-07, MUS-08, MUS-09, MUS-10, CALL-01, CALL-02, CALL-03, CALL-04, CALL-05, CALL-06, CALL-07, CALL-08, CALL-09, CALL-10
**Success Criteria** (what must be TRUE):
  1. User can play/pause, skip forward/back, and adjust volume on the Music screen using giant glove-friendly controls that work with Apple Music, Spotify, and any system media app
  2. Currently playing track info (title, artist) displays on the Music screen, and the screen is accessible via swipe from any other screen
  3. Incoming calls display a giant Accept/Reject popup that overlays any screen without hiding the map, and call audio routes to Bluetooth devices
  4. User can view favorite contacts and recent calls on the Calls Management screen and initiate calls via Siri voice command or by tapping a contact
  5. Active call status displays without blocking map visibility
**Plans**: 7 plans

Plans:
- [x] 04-01-PLAN.md -- Music vertical slice: MediaPlaybackService, VolumeSliderView, MusicViewModel, MusicView with glove-friendly transport controls
- [x] 04-02-PLAN.md -- Calls data foundation: FavoriteContact/RecentCall models, CallObserverService, ContactsService with favorites persistence
- [x] 04-03-PLAN.md -- Calls UI: CallsView with favorites grid and recents, IncomingCallOverlay with giant accept/reject, ActiveCallBanner
- [x] 04-04-PLAN.md -- App wiring: service environment injection, MainTabView screen swap and call overlays
- [x] 04-05-PLAN.md -- Gap closure: Add NSContactsUsageDescription to Info.plist for Contacts permission
- [x] 04-06-PLAN.md -- Gap closure: Universal music control (MPNowPlayingInfoCenter) replacing Apple Music-only MPMusicPlayerController
- [x] 04-07-PLAN.md -- Gap closure: Fix call record lifecycle (deferred creation, timer reset, telprompt: URL)

### Phase 4.1: Spotify SDK Integration (INSERTED)
**Goal**: User can control Spotify playback (play/pause/skip/seek) through glove-friendly controls using native Spotify SDK
**Depends on**: Phase 4
**Requirements**: MUS-01, MUS-02, MUS-03 (transport controls enhancement)
**Success Criteria** (what must be TRUE):
  1. User can authenticate with Spotify account through OAuth flow
  2. Transport controls (play/pause/skip forward/back) work with Spotify when it's the active audio source
  3. App seamlessly switches between Apple Music controls (MPMusicPlayerController) and Spotify controls (SpotifySDK) based on which app is playing
  4. Spotify playback state (playing/paused) reflects accurately in UI
  5. Seek functionality works for Spotify tracks (bonus: not required for MVP)
**Plans**: 3 plans

Plans:
- [x] 04.1-01-PLAN.md -- SPM dependency setup, Info.plist configuration, SpotifyService with OAuth auth, connection lifecycle, transport controls, and player state
- [x] 04.1-02-PLAN.md -- MediaPlaybackService facade refactor with AudioSource routing, NasqaRideApp Spotify wiring, MusicView Spotify status UI
- [x] 04.1-03-PLAN.md -- Physical device verification checkpoint (Spotify SDK requires real device)

**Details:**
This phase addresses the iOS limitation discovered during Phase 4 UAT where MPMusicPlayerController transport controls only work with Apple Music. Spotify requires its native SDK for programmatic control from third-party apps.

**Context from Phase 4 UAT:**
- Issue #1: Music controls don't work with Spotify
- Current state: Metadata display works universally (MPNowPlayingInfoCenter), but transport controls are Apple Music only
- User confirmed this as priority 2 (high priority insertion)

**Implementation approach:**
- Integrate Spotify iOS SDK
- OAuth authentication flow
- Dual-mode music service: detect active player and route commands appropriately
- Fallback gracefully when Spotify not installed or not authenticated

### Phase 5: Polish & Hardening
**Goal**: User can lock the screen against accidental touches, configure all app preferences, and ride confidently in bright sunlight and at night
**Depends on**: Phase 1, Phase 2, Phase 4
**Requirements**: LOCK-01, LOCK-02, LOCK-03, LOCK-04, LOCK-05, LOCK-06, LOCK-07, SET-01, SET-02, SET-03, SET-04, SET-05, SET-06, SET-07, SET-08
**Success Criteria** (what must be TRUE):
  1. User can enable screen lock mode that disables all tap inputs, displays a large LOCKED indicator, and requires a specific swipe gesture to unlock -- with optional auto-lock based on configurable speed threshold
  2. User can configure voice navigation toggle and volume, map style preference, notification speed threshold, and auto-lock speed threshold in the Settings screen
  3. App displays a high-contrast color scheme readable in direct sunlight and supports dark mode for night riding
  4. User can view app version info, access privacy policy, and reset all settings to defaults
**Plans**: 6 plans

Plans:
- [x] 05-01-PLAN.md -- Screen lock mode: ScreenLockService, ScreenLockOverlay, lock button, auto-lock/unlock by speed
- [x] 05-02-PLAN.md -- Theme system: ThemeManager, NasqaColors, night mode filter, high-contrast mode, app root wiring
- [x] 05-03-PLAN.md -- Settings expansion: all grouped sections, About/Privacy/Feedback views, voice volume wiring, reset all
- [x] 05-04-PLAN.md -- Physical device verification checkpoint (UAT found 4 gaps)
- [x] 05-05-PLAN.md -- Gap closure: Adopt NasqaColors in all overlay views for high-contrast mode
- [x] 05-06-PLAN.md -- Gap closure: Fix Settings navigation back-swipe, confirmation dialog, and reset-to-onboarding

## Progress

**Execution Order:**
Phases execute in numeric order: 1 -> 2 -> 3 -> 4 -> 5
Note: Phases 2, 3, and 4 all depend on Phase 1 but are otherwise independent. Phase 5 depends on 1, 2, and 4 (settings configure features from those phases).

| Phase | Plans Complete | Status | Completed |
|-------|---------------|--------|-----------|
| 1. Foundation & Location | 3/3 | Complete | 2026-02-08 |
| 2. Core Navigation | 7/7 | Complete | 2026-02-09 |
| 3. Ride Recording | 3/3 | Complete | 2026-02-09 |
| 4. Media & Call Integration | 7/7 | Complete | 2026-02-09 |
| 4.1. Spotify SDK Integration | 3/3 | Complete | 2026-02-09 |
| 5. Polish & Hardening | 6/6 | Complete | 2026-02-09 |
