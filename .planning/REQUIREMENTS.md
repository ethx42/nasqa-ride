# Requirements: Nasqa Ride

**Defined:** 2026-02-07
**Core Value:** Glove-friendly control of essential riding functions without losing map visibility

## v1 Requirements

Requirements for initial release. Each maps to roadmap phases.

### Location & Permissions

- [ ] **LOC-01**: User can grant location permission with clear explanation of usage
- [ ] **LOC-02**: App requests "Always" location authorization for background tracking
- [ ] **LOC-03**: App handles permission denial gracefully with explanation
- [ ] **LOC-04**: Live GPS position updates display on map in real-time
- [ ] **LOC-05**: Background location tracking continues when app is backgrounded
- [ ] **LOC-06**: Battery-efficient location updates (smart accuracy adjustment)

### Map Display

- [ ] **MAP-01**: User can view current location on map
- [ ] **MAP-02**: Map displays with standard/satellite/hybrid view options
- [ ] **MAP-03**: User can switch map views with swipe gesture
- [ ] **MAP-04**: Map centers on user's current location
- [ ] **MAP-05**: Map orientation follows heading (rotating map mode)
- [ ] **MAP-06**: User can pan and zoom map with gestures
- [ ] **MAP-07**: Map remains visible during all overlays (calls, controls)

### Navigation & Routing

- [ ] **NAV-01**: User can enter destination address or search for location
- [ ] **NAV-02**: App calculates route from current location to destination
- [ ] **NAV-03**: Route displays as colored line overlay on map
- [ ] **NAV-04**: App detects when user goes off-route
- [ ] **NAV-05**: App automatically recalculates route when off-course
- [ ] **NAV-06**: Turn-by-turn instructions display on map screen
- [ ] **NAV-07**: Distance and ETA to destination display continuously
- [ ] **NAV-08**: User can cancel active navigation
- [ ] **NAV-09**: Navigation persists across app backgrounding

### Voice Navigation

- [ ] **VOX-01**: App delivers voice turn-by-turn directions through Bluetooth audio
- [ ] **VOX-02**: Voice prompts include distance and direction (e.g., "In 500 meters, turn right")
- [ ] **VOX-03**: Voice prompts time correctly before maneuvers
- [ ] **VOX-04**: App ducks music volume during voice prompts (70% reduction)
- [ ] **VOX-05**: App restores music volume after voice prompt completes
- [ ] **VOX-06**: Voice prompts work with AirPods
- [ ] **VOX-07**: Voice prompts work with Bluetooth helmet intercoms
- [ ] **VOX-08**: User can enable/disable voice navigation in settings

### Offline Capability

- [ ] **OFF-01**: App auto-downloads map tiles along planned route
- [ ] **OFF-02**: Downloaded map tiles persist for offline use
- [ ] **OFF-03**: User can view offline maps when network unavailable
- [ ] **OFF-04**: Route display works offline with cached tiles
- [ ] **OFF-05**: App indicates when offline mode is active
- [ ] **OFF-06**: User can clear cached map tiles to free storage
- [ ] **OFF-07**: App shows storage used by offline maps

### Music Control

- [ ] **MUS-01**: Music control screen displays with giant buttons (20mm minimum)
- [ ] **MUS-02**: User can play/pause music with single tap
- [ ] **MUS-03**: User can skip to next track
- [ ] **MUS-04**: User can skip to previous track
- [ ] **MUS-05**: Currently playing track info displays (title, artist)
- [ ] **MUS-06**: Music controls work with Apple Music
- [ ] **MUS-07**: Music controls work with Spotify
- [ ] **MUS-08**: Music controls work with any app using system media controls
- [ ] **MUS-09**: User can adjust volume with giant slider control
- [ ] **MUS-10**: Music screen accessible via swipe from any screen

### Call Management

- [ ] **CALL-01**: Incoming call displays with giant Accept/Reject buttons
- [ ] **CALL-02**: Incoming call popup overlays any screen without hiding map
- [ ] **CALL-03**: User can accept incoming call with single tap
- [ ] **CALL-04**: User can reject incoming call with single tap
- [ ] **CALL-05**: Call audio routes to Bluetooth device (AirPods/intercom)
- [ ] **CALL-06**: User can initiate call via Siri voice command
- [ ] **CALL-07**: Calls Management screen displays favorite contacts
- [ ] **CALL-08**: Calls Management screen displays recent calls
- [ ] **CALL-09**: User can tap contact to initiate call via Siri
- [ ] **CALL-10**: Active call status displays without blocking map

### Ride Recording & Breadcrumbs

- [ ] **REC-01**: App records GPS breadcrumb trail during rides
- [ ] **REC-02**: Breadcrumb recording happens in background automatically
- [ ] **REC-03**: Breadcrumb data saves to local storage every 60 seconds
- [ ] **REC-04**: Breadcrumb recording survives app termination/crash
- [ ] **REC-05**: User can view list of recorded rides in Stats screen
- [ ] **REC-06**: User can view individual ride breadcrumb on map
- [ ] **REC-07**: Ride statistics display (distance, duration, avg speed)
- [ ] **REC-08**: User can delete recorded rides
- [ ] **REC-09**: User can export ride as GPX file
- [ ] **REC-10**: Breadcrumb recording can be manually started/stopped

### Screen Lock (Rain-Lock)

- [ ] **LOCK-01**: User can enable screen lock mode with gesture
- [ ] **LOCK-02**: Screen lock disables all tap inputs
- [ ] **LOCK-03**: Screen lock requires swipe gesture to unlock
- [ ] **LOCK-04**: Screen lock displays large "LOCKED" indicator
- [ ] **LOCK-05**: Screen lock remains active during navigation
- [ ] **LOCK-06**: Emergency unlock pattern available (force-slide gesture)
- [ ] **LOCK-07**: Screen lock auto-enables based on speed threshold (configurable)

### GPX Import

- [ ] **GPX-01**: User can import GPX file from Files app
- [ ] **GPX-02**: Imported GPX route displays on map as colored line
- [ ] **GPX-03**: User can start navigation following imported GPX route
- [ ] **GPX-04**: App handles malformed GPX files gracefully with error message
- [ ] **GPX-05**: User can view list of imported GPX routes
- [ ] **GPX-06**: User can delete imported GPX routes
- [ ] **GPX-07**: GPX import supports multi-track files

### User Interface & UX

- [ ] **UI-01**: All primary action buttons are minimum 20mm touch targets
- [ ] **UI-02**: User can swipe horizontally to navigate between screens
- [ ] **UI-03**: Five main screens accessible: Map, Music, Calls, Stats, Settings
- [ ] **UI-04**: Screen transitions are smooth and responsive (<100ms)
- [ ] **UI-05**: Current screen indicator displays at bottom
- [ ] **UI-06**: App works without Face ID (Touch ID/passcode only)
- [ ] **UI-07**: UI remains usable with thick gloves
- [ ] **UI-08**: High-contrast color scheme for sunlight visibility
- [ ] **UI-09**: Dark mode support for night riding
- [ ] **UI-10**: Status bar shows critical info (battery, signal, GPS)

### Settings & Configuration

- [ ] **SET-01**: User can configure notification speed threshold (5-40 km/h)
- [ ] **SET-02**: User can toggle voice navigation on/off
- [ ] **SET-03**: User can adjust voice volume level
- [ ] **SET-04**: User can select map style preference (standard/satellite/hybrid)
- [ ] **SET-05**: User can configure auto-lock speed threshold
- [ ] **SET-06**: User can view app version and build info
- [ ] **SET-07**: User can access privacy policy and terms
- [ ] **SET-08**: User can reset all settings to defaults

## v2 Requirements

Deferred to future release. Tracked but not in current roadmap.

### Advanced Features

- **ADV-01**: Custom voice wake-word ("Hey Nasqa") for hands-free control
- **ADV-02**: SMS and notification text-to-speech readout
- **ADV-03**: Thermal throttling UI (reduced GPU load at high temps)
- **ADV-04**: Dead reckoning positioning in GPS-denied areas
- **ADV-05**: Audio ducking for navigation prompts (automatic media volume control)
- **ADV-06**: Multi-device sync (cloud backup of rides, routes, settings)
- **ADV-07**: Route planning with waypoints in-app
- **ADV-08**: Community route sharing

### Integration Features

- **INT-01**: CarPlay support for motorcycle displays
- **INT-02**: Apple Watch companion app with basic controls
- **INT-03**: Integration with motorcycle-specific Bluetooth systems (Cardo, Sena)
- **INT-04**: Live traffic data integration
- **INT-05**: Weather overlay on map

## Out of Scope

Explicitly excluded. Documented to prevent scope creep.

| Feature | Reason |
|---------|--------|
| Social features (ride sharing, groups) | Not core to navigation value; adds backend complexity |
| In-app music playback | System integration sufficient; licensing complexity |
| Video recording during rides | Storage/battery intensive; not navigation-focused |
| Motorcycle-specific data (lean angle, throttle) | Requires hardware sensors; complexity vs. value |
| Crash detection | Liability concerns; defer to OS-level features |
| Commercial/business features (fleet tracking) | Consumer-focused v1; different market |
| Android version | iOS-first to validate market; platform porting is v2+ |
| Custom map styling | MapKit sufficient; customization adds complexity |
| Real-time friend location sharing | Privacy complexity; not core value |

## Traceability

Which phases cover which requirements. Updated during roadmap creation.

| Requirement | Phase | Status |
|-------------|-------|--------|
| LOC-01 | Phase 1: Foundation & Location | Pending |
| LOC-02 | Phase 1: Foundation & Location | Pending |
| LOC-03 | Phase 1: Foundation & Location | Pending |
| LOC-04 | Phase 1: Foundation & Location | Pending |
| LOC-05 | Phase 1: Foundation & Location | Pending |
| LOC-06 | Phase 1: Foundation & Location | Pending |
| MAP-01 | Phase 1: Foundation & Location | Pending |
| MAP-02 | Phase 1: Foundation & Location | Pending |
| MAP-03 | Phase 1: Foundation & Location | Pending |
| MAP-04 | Phase 1: Foundation & Location | Pending |
| MAP-05 | Phase 1: Foundation & Location | Pending |
| MAP-06 | Phase 1: Foundation & Location | Pending |
| MAP-07 | Phase 1: Foundation & Location | Pending |
| UI-01 | Phase 1: Foundation & Location | Pending |
| UI-02 | Phase 1: Foundation & Location | Pending |
| UI-03 | Phase 1: Foundation & Location | Pending |
| UI-04 | Phase 1: Foundation & Location | Pending |
| UI-05 | Phase 1: Foundation & Location | Pending |
| UI-06 | Phase 1: Foundation & Location | Pending |
| UI-07 | Phase 1: Foundation & Location | Pending |
| UI-08 | Phase 1: Foundation & Location | Pending |
| UI-09 | Phase 1: Foundation & Location | Pending |
| UI-10 | Phase 1: Foundation & Location | Pending |
| NAV-01 | Phase 2: Core Navigation | Pending |
| NAV-02 | Phase 2: Core Navigation | Pending |
| NAV-03 | Phase 2: Core Navigation | Pending |
| NAV-04 | Phase 2: Core Navigation | Pending |
| NAV-05 | Phase 2: Core Navigation | Pending |
| NAV-06 | Phase 2: Core Navigation | Pending |
| NAV-07 | Phase 2: Core Navigation | Pending |
| NAV-08 | Phase 2: Core Navigation | Pending |
| NAV-09 | Phase 2: Core Navigation | Pending |
| VOX-01 | Phase 2: Core Navigation | Pending |
| VOX-02 | Phase 2: Core Navigation | Pending |
| VOX-03 | Phase 2: Core Navigation | Pending |
| VOX-04 | Phase 2: Core Navigation | Pending |
| VOX-05 | Phase 2: Core Navigation | Pending |
| VOX-06 | Phase 2: Core Navigation | Pending |
| VOX-07 | Phase 2: Core Navigation | Pending |
| VOX-08 | Phase 2: Core Navigation | Pending |
| OFF-01 | Phase 2: Core Navigation | Pending |
| OFF-02 | Phase 2: Core Navigation | Pending |
| OFF-03 | Phase 2: Core Navigation | Pending |
| OFF-04 | Phase 2: Core Navigation | Pending |
| OFF-05 | Phase 2: Core Navigation | Pending |
| OFF-06 | Phase 2: Core Navigation | Pending |
| OFF-07 | Phase 2: Core Navigation | Pending |
| REC-01 | Phase 3: Ride Recording | Pending |
| REC-02 | Phase 3: Ride Recording | Pending |
| REC-03 | Phase 3: Ride Recording | Pending |
| REC-04 | Phase 3: Ride Recording | Pending |
| REC-05 | Phase 3: Ride Recording | Pending |
| REC-06 | Phase 3: Ride Recording | Pending |
| REC-07 | Phase 3: Ride Recording | Pending |
| REC-08 | Phase 3: Ride Recording | Pending |
| REC-09 | Phase 3: Ride Recording | Pending |
| REC-10 | Phase 3: Ride Recording | Pending |
| GPX-01 | Phase 3: Ride Recording | Pending |
| GPX-02 | Phase 3: Ride Recording | Pending |
| GPX-03 | Phase 3: Ride Recording | Pending |
| GPX-04 | Phase 3: Ride Recording | Pending |
| GPX-05 | Phase 3: Ride Recording | Pending |
| GPX-06 | Phase 3: Ride Recording | Pending |
| GPX-07 | Phase 3: Ride Recording | Pending |
| MUS-01 | Phase 4: Media & Call Integration | Pending |
| MUS-02 | Phase 4: Media & Call Integration | Pending |
| MUS-03 | Phase 4: Media & Call Integration | Pending |
| MUS-04 | Phase 4: Media & Call Integration | Pending |
| MUS-05 | Phase 4: Media & Call Integration | Pending |
| MUS-06 | Phase 4: Media & Call Integration | Pending |
| MUS-07 | Phase 4: Media & Call Integration | Pending |
| MUS-08 | Phase 4: Media & Call Integration | Pending |
| MUS-09 | Phase 4: Media & Call Integration | Pending |
| MUS-10 | Phase 4: Media & Call Integration | Pending |
| CALL-01 | Phase 4: Media & Call Integration | Pending |
| CALL-02 | Phase 4: Media & Call Integration | Pending |
| CALL-03 | Phase 4: Media & Call Integration | Pending |
| CALL-04 | Phase 4: Media & Call Integration | Pending |
| CALL-05 | Phase 4: Media & Call Integration | Pending |
| CALL-06 | Phase 4: Media & Call Integration | Pending |
| CALL-07 | Phase 4: Media & Call Integration | Pending |
| CALL-08 | Phase 4: Media & Call Integration | Pending |
| CALL-09 | Phase 4: Media & Call Integration | Pending |
| CALL-10 | Phase 4: Media & Call Integration | Pending |
| LOCK-01 | Phase 5: Polish & Hardening | Pending |
| LOCK-02 | Phase 5: Polish & Hardening | Pending |
| LOCK-03 | Phase 5: Polish & Hardening | Pending |
| LOCK-04 | Phase 5: Polish & Hardening | Pending |
| LOCK-05 | Phase 5: Polish & Hardening | Pending |
| LOCK-06 | Phase 5: Polish & Hardening | Pending |
| LOCK-07 | Phase 5: Polish & Hardening | Pending |
| SET-01 | Phase 5: Polish & Hardening | Pending |
| SET-02 | Phase 5: Polish & Hardening | Pending |
| SET-03 | Phase 5: Polish & Hardening | Pending |
| SET-04 | Phase 5: Polish & Hardening | Pending |
| SET-05 | Phase 5: Polish & Hardening | Pending |
| SET-06 | Phase 5: Polish & Hardening | Pending |
| SET-07 | Phase 5: Polish & Hardening | Pending |
| SET-08 | Phase 5: Polish & Hardening | Pending |

**Coverage:**
- v1 requirements: 99 total
- Mapped to phases: 99
- Unmapped: 0

---
*Requirements defined: 2026-02-07*
*Last updated: 2026-02-08 after roadmap creation*
