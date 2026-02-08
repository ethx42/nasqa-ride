# Phase 1: Foundation & Location - Context

**Gathered:** 2026-02-08
**Status:** Ready for planning

<domain>
## Phase Boundary

Build the app skeleton with location services, live map display, and swipeable 5-screen navigation structure (Map, Music, Calls, Stats, Settings). Everything else in future phases builds on this foundation.

Delivers:
- Location permission flow and GPS tracking
- Live map with standard/satellite/hybrid views
- Glove-friendly UI foundation (20mm+ touch targets)
- Swipeable screen navigation
- Background location without battery drain

</domain>

<decisions>
## Implementation Decisions

### Full Discretion Granted

User has delegated all implementation decisions to Claude as principal engineer. Make decisions based on:

1. **Phase requirements** (LOC-01 through UI-10)
2. **Research findings** from `.planning/research/` (iOS 17+ patterns, MapKit best practices, battery management, permission flows)
3. **First-time iOS developer context** (clear patterns, well-documented approaches)
4. **Motorcycle riding context** (glove-friendly, sunlight-readable, minimal distraction)

### Key Constraints to Honor

- iOS 17+ minimum target
- MapKit for maps (not custom engine)
- SwiftUI + @Observable pattern
- CLLocationManager delegate (not async API per research)
- 20mm minimum touch targets
- No Face ID dependency
- Battery-efficient background GPS

### Areas Requiring Principal Engineer Decisions

- Permission flow: When to ask, messaging, denial handling, vibration warning placement
- Map defaults: View style, rotation behavior, zoom/centering logic
- Screen navigation: Swipe gestures, indicators, screen order/skipping
- Glove-first design system: Visual language, button styles, contrast, spacing
- Empty screen handling: Music/Calls/Stats have no content in Phase 1
- Settings structure: What initial settings vs placeholders
- Onboarding flow: Steps, screens, first-run experience

</decisions>

<specifics>
## Specific Ideas

No specific requirements provided - user trusts engineering judgment to implement based on research and best practices for motorcycle navigation context.

</specifics>

<deferred>
## Deferred Ideas

None - discussion stayed within phase scope.

</deferred>

---

*Phase: 01-foundation-location*
*Context gathered: 2026-02-08*
