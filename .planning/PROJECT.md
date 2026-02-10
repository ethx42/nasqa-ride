# Nasqa Ride

## What This Is

Nasqa Ride is a ruggedized, glove-friendly navigation app for motorcyclists. It solves the core problem that existing navigation apps (Google Maps, Apple Maps) have tiny UI elements requiring precision touch, and fail completely in areas without cellular connectivity. Nasqa Ride provides giant, glove-operable controls for essential riding functions (navigation, music, calls) with full offline capability, ensuring riders never lose their route or ability to control their device safely.

## Core Value

Glove-friendly control of essential riding functions without losing map visibility. If everything else fails, a rider must be able to see their route and control music/calls with thick gloves at highway speeds.

## Current Milestone: v1.1 UI Refactor & Internationalization

**Goal:** Transform NasqaRide with a minimalist, 8-bit inspired interface that's themeable, localized (EN+ES), and perfectly responsive across all iPhone sizes and orientations.

**Target features:**
- Theming system with user-selectable themes and auto-brightness detection
- Full internationalization (English + Spanish) with language override
- 8-bit design language: minimalist, flat, high-contrast visuals with no gradients
- Responsive layouts across iPhone SE (3rd gen) → iPhone 17 Pro Max; every view responsive in portrait and landscape
- Design system: all visuals and layout via tokens (NasqaTheme + ThemePalette); no hardcoded colors, spacing, or sizes in views
- Configurable page indicator visibility
- Music screen redesign with full-bleed album art and vertical volume control
- Expanded settings UI with theme preview and language controls

## Requirements

### Validated (v1.0)

**Location & Permissions:**
- ✓ Location permission with clear rationale — v1.0
- ✓ Background location tracking — v1.0
- ✓ Heading-following rotation — v1.0

**Navigation & Routing:**
- ✓ MapKit routing with off-route detection (50m threshold) and automatic rerouting — v1.0
- ✓ Turn-by-turn voice navigation via AVSpeechSynthesizer with speed-based timing — v1.0
- ✓ Audio ducking (music volume reduces during voice prompts) — v1.0
- ✓ Offline map tiles (Stadia Maps, 500m corridor, zoom 10-15) — v1.0

**Ride Recording:**
- ✓ GPS breadcrumb recording with 60s crash-recovery flush — v1.0
- ✓ GPX import/export — v1.0
- ✓ Ride history with stats (distance, duration, speed) — v1.0

**Music & Call Controls:**
- ✓ Universal music controls (Spotify SDK + Apple Music) with 60pt glove-friendly buttons — v1.0
- ✓ Incoming call overlay with giant Accept/Reject buttons — v1.0
- ✓ CXCallObserver integration with Bluetooth audio routing — v1.0

**Screen Lock & Theming:**
- ✓ Screen lock with speed-based auto-lock/unlock (default 30 km/h) — v1.0
- ✓ High-contrast mode (sunlight readability) — v1.0
- ✓ Night mode (red tint filter) — v1.0

**User Interface:**
- ✓ 5-screen swipe navigation with drag-repositionable page indicator — v1.0
- ✓ 60pt minimum touch targets throughout — v1.0
- ✓ Comprehensive settings UI (voice volume, map style, auto-lock, about, reset) — v1.0

### Active (v1.1 Milestone)

**Theming:**
- [ ] User-selectable themes with real-time inline preview
- [ ] Initial themes: standard, high-contrast, night-vision, monochrome
- [ ] Theme palette structure with solid colors (no gradients)
- [ ] Auto-brightness detection with theme mapping
- [ ] User theme override capability
- [ ] Contrast validation for all themes (≥ 4.5:1)

**Internationalization:**
- [ ] String catalog or Localizable.strings (en.lproj, es.lproj)
- [ ] Type-safe L10n enum with feature.section.key naming
- [ ] All user-facing strings localized (all screens + errors)
- [ ] Language override in Settings (System, English, Spanish)
- [ ] Locale-aware formatting for numbers, dates, distances
- [ ] Layout accommodation for longer strings

**Layout & Responsiveness:**
- [ ] Responsive portrait and landscape on iPhone SE → iPhone 15 Pro Max
- [ ] Safe area respected (Dynamic Island, notch, home indicator)
- [ ] Consistent bottom padding (screenEdgeMargin + 16pt)
- [ ] Per-view layout refinement (impeccable, well-distributed)
- [ ] Map controls positioning (bottom-left cluster, bottom-right cluster)

**8-bit Design Language:**
- [ ] Minimalist, flat aesthetics with sharp corners
- [ ] No gradients (solid colors only)
- [ ] Large, well-defined controls (60pt minimum, 80-88pt primary actions)
- [ ] High contrast enforcement (≥ 4.5:1 text, ≥ 3:1 large text)
- [ ] SF Symbols only (no custom icon packages)
- [ ] Design token consolidation in NasqaTheme

**Page Indicator:**
- [ ] Configurable visibility (show/hide toggle)
- [ ] UserDefaults storage (default: enabled)
- [ ] Settings integration (Display & Appearance section)
- [ ] Maintained navigation via edge swipes when hidden

**Music Screen Redesign:**
- [ ] Full-bleed album art background
- [ ] Marquee text for title/artist overflow
- [ ] Song progress bar (current/total duration)
- [ ] Vertical volume bar on right edge (60pt touch width)
- [ ] 80-100pt transport controls with dominant play/pause
- [ ] Conditional Spotify connect button visibility

**Settings Expansion:**
- [ ] Display & Appearance section grouping
- [ ] Theme picker with inline preview
- [ ] Language override selector
- [ ] Page indicator visibility toggle
- [ ] All settings strings localized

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

## Shipped Milestones

**v1.0 MVP** (2026-02-09) — Glove-friendly navigation with offline maps, ride recording, universal music controls, and screen lock. 99/99 requirements satisfied. See `.planning/milestones/v1.0-ROADMAP.md` for complete details.

---
*Last updated: 2026-02-09 after v1.0 milestone completion*
