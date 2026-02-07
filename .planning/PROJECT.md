# Nasqa Ride

## What This Is

Nasqa Ride is a ruggedized, glove-friendly navigation app for motorcyclists. It solves the core problem that existing navigation apps (Google Maps, Apple Maps) have tiny UI elements requiring precision touch, and fail completely in areas without cellular connectivity. Nasqa Ride provides giant, glove-operable controls for essential riding functions (navigation, music, calls) with full offline capability, ensuring riders never lose their route or ability to control their device safely.

## Core Value

Glove-friendly control of essential riding functions without losing map visibility. If everything else fails, a rider must be able to see their route and control music/calls with thick gloves at highway speeds.

## Requirements

### Validated

(None yet — ship to validate)

### Active

**Map & Navigation:**
- [ ] Display real-time map with route visualization
- [ ] Live GPS position tracking on map
- [ ] Automatic rerouting when rider goes off-course
- [ ] Auto-download offline maps along planned route
- [ ] Route input via destination search (type-in)

**Music Control:**
- [ ] Giant button controls for media playback (play/pause/skip)
- [ ] Support for Spotify integration
- [ ] Support for Apple Music integration
- [ ] System media controls compatibility

**Call Management:**
- [ ] Incoming call popup with giant Accept/Reject buttons (overlays any screen)
- [ ] System Siri integration for outgoing calls
- [ ] Calls Management screen with favorites/recents for quick access
- [ ] Audio routing to Bluetooth devices (AirPods, helmet intercoms)

**Breadcrumb Recording:**
- [ ] Background GPS tracking during rides
- [ ] Save breadcrumb trails to local storage
- [ ] Breadcrumb visualization and playback

**UI/UX:**
- [ ] Swipeable horizontal screen navigation
- [ ] Giant glove-friendly button sizing (20mm minimum touch targets)
- [ ] Five main screens: Map, Music, Calls Management, Stats, Settings
- [ ] Works without Face ID dependency (helmet compatibility)

**Stats & Settings:**
- [ ] Stats screen displaying riding data and breadcrumb history
- [ ] Settings screen for user customization
- [ ] Configurable notification display speed threshold (default 20km/h)

### Out of Scope

- Custom voice wake-word ("Hey Nasqa") — System Siri sufficient for v1, defer custom wake-word to v2
- GPX/KML file import — Manual route input sufficient for v1, advanced route planning deferred
- SMS/notification text-to-speech — Audio complexity, safety concerns, defer to v2+
- Rain-lock gesture mode — Nice-to-have safety feature, not core to glove usability
- Thermal throttling management — Edge case optimization, address if becomes real issue
- Dead reckoning positioning — GPS sufficient for v1, advanced fallback deferred
- Audio ducking for navigation prompts — Media control is manual, no voice prompts needed in v1
- Multi-device sync — Local-only for v1, cloud features deferred

## Context

**User Profile:**
- Experienced motorcyclist building for personal use + community
- Uses Quad Lock phone mount on handlebars
- Currently rides with phone in pocket (no navigation) due to unusable mobile UIs
- Bluetooth audio setup (AirPods or helmet intercom systems like Sena/Cardo)
- Critical pain points: Face ID blocked by helmet, tiny UI buttons unusable with gloves, connectivity loss in remote areas

**Technical Environment:**
- iOS platform (iPhone 6s / 2015 models and newer)
- MapKit for mapping engine (native offline support available iOS 17+)
- System Siri for voice commands (no custom wake-word needed)
- System media controls for music integration (works across apps)

**Development Context:**
- Solo developer
- Seasoned software engineer, first iOS project
- Learning Swift/SwiftUI/MapKit during development
- Iterative approach: Build incrementally (v0.1, v0.2...) toward full v1 MVP

**Problem Statement:**
Current navigation apps fail motorcyclists on two critical fronts:
1. **Interaction Risk:** Small UI elements require high-precision touch, impossible with riding gloves and dangerous at speed
2. **Connectivity Reliance:** Apps lose all utility in cellular dead zones, common in adventure touring and remote areas

## Constraints

- **Platform**: iOS first — targeting iPhone 6s and newer (iOS 13+ realistically for modern APIs)
- **Solo Development**: Single developer with iOS learning curve, requires realistic scope and incremental delivery
- **No Custom Backend**: Local-only for v1, no server infrastructure or cloud sync
- **MapKit Dependency**: Use native MapKit + offline maps, not custom vector tile engine
- **Bluetooth Audio**: Must work with standard Bluetooth audio routing (AirPods, helmet intercoms)
- **Glove Usability**: Minimum 20mm touch target size for all primary controls
- **Helmet Compatibility**: Cannot rely on Face ID for authentication
- **Safety First**: All interactions must be completable in <2 seconds without looking away from road

## Key Decisions

| Decision | Rationale | Outcome |
|----------|-----------|---------|
| MapKit over custom engine | First iOS project; MapKit provides offline maps, routing, and standard UI patterns vs. 6+ months building custom tile engine | — Pending |
| System Siri vs custom wake-word | Wake-word detection requires ML model training, always-on mic processing, and significant battery optimization; System Siri works today | — Pending |
| Swipe navigation vs tabs | Tabs require precision tap on small targets; full-screen swipe gestures work with gloves and don't conflict with map panning | — Pending |
| Popup calls vs dedicated screen | Incoming calls require immediate response; popup overlay ensures visibility regardless of current screen | — Pending |
| Incremental v0.x releases | Solo dev + first iOS project + ambitious scope = build and validate features iteratively rather than big-bang launch | — Pending |

---
*Last updated: 2026-02-07 after initialization*
