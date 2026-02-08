# Feature Research: Nasqa Ride

**Domain:** Glove-friendly motorcycle navigation app (iOS)
**Researched:** 2026-02-07
**Confidence:** MEDIUM (based on cross-referencing multiple competitor apps, rider forums, and product reviews; no single authoritative "motorcycle app standard" exists)

## V1 Scope Validation

The user's proposed v1 scope is **well-targeted but slightly under-scoped** on safety and slightly over-scoped on media controls.

**What the user got right:**
- Glove-friendly giant buttons (20mm+) -- this is THE differentiator. Scenic claims "glove-friendly" but no app truly prioritizes this above all else.
- Offline map caching -- absolute table stakes for riders. "Network coverage tends to suck in areas where it's fun to drive" is the universal rider complaint.
- GPS breadcrumb recording -- every serious competitor does this. Must have.
- 5-screen swipe architecture -- smart simplification. Competitors are cluttered.

**What's missing from v1 (riders expect these):**
- Turn-by-turn voice navigation via Bluetooth headset -- this is THE primary way riders consume navigation. Most riders cannot look at screen safely. Voice nav is more important than visual nav.
- Screen lock / rain lock mode -- user deferred this to v2 but riders need it from day one. Rain and vibration cause ghost touches constantly. This should be v1.
- Auto screen brightness / high-contrast mode -- sunlight readability is a dealbreaker on motorcycles.

**What could be trimmed from v1:**
- Music controls and call management are nice-to-have, not table stakes. Most riders handle this via their Bluetooth intercom (Cardo/Sena) hardware buttons. However, since the user specifically identified these as pain points, they may be core to the Nasqa value proposition. Recommend keeping but deprioritizing relative to navigation quality.

---

## Feature Landscape

### Table Stakes (Users Expect These)

Features users assume exist. Missing these = "why would I use this over Google Maps?"

| Feature | Why Expected | Complexity | In User's V1? | Notes |
|---------|--------------|------------|----------------|-------|
| Turn-by-turn voice navigation | Riders cannot safely look at screen while riding. Voice directions via Bluetooth headset are the primary navigation interface. Every competitor (Scenic, Calimoto, Kurviger) offers this. | MEDIUM | NOT EXPLICITLY | Critical gap in v1 spec. "Map with real-time route + rerouting" implies visual only. Must include voice guidance via connected Bluetooth headset. |
| Real-time map with route display | Visual confirmation of route, upcoming turns, and position. Standard in every nav app. | HIGH | YES | Core of the Map screen. User has this covered. |
| Automatic rerouting | When rider misses a turn or deviates, recalculate. Standard GPS behavior. | MEDIUM | YES | User specified "rerouting." Must work offline too. |
| Offline maps with pre-download | Cellular dead zones are where the best riding happens. Scenic, Calimoto, Kurviger, OsmAnd, REVER all offer offline maps. Riders traveling internationally need this to avoid roaming charges. | HIGH | YES | User identified this. Implementation complexity is high (tile caching, routing engine must work offline). |
| Glove-operable interface | Touch targets must work with leather/textile motorcycle gloves. Garmin Zumo, TomTom Rider, and Scenic all advertise this. Minimum touch target: 44pt (Apple HIG for accessibility), but 60pt+ recommended for gloves. | MEDIUM | YES | User's core differentiator (20mm+ buttons). Go further: 60-80pt touch targets, not just 20mm. |
| GPS ride recording / tracking | Record route taken, speed, elevation, distance, duration. Scenic, REVER, Calimoto, Motobit, GeoRide all do this. Riders want to relive and share rides. | LOW | YES | User specified "GPS breadcrumb recording." Straightforward CoreLocation recording. |
| Search for destination / POI | Ability to search for an address or point of interest. Basic nav functionality. | MEDIUM | NOT EXPLICIT | Implied but not stated in v1 spec. Needs offline geocoding solution. |
| Sunlight-readable display mode | Motorcycle screens bake in direct sun. High contrast, auto-brightness, bold route lines are essential. Dedicated GPS units offer 1000+ nit displays; apps must compensate with UI contrast. | LOW | NO | Missing from v1. Simple to implement: high-contrast color scheme, thick route lines, large turn indicators. |
| Screen lock / touch lock | Rain, vibration, and accidental glove contact cause ghost touches. Locus Maps, dedicated GPS units, and utility apps like Touch Lock address this. Riders report raindrops triggering zoom/pan actions. | LOW | DEFERRED (v2) | User put "rain-lock mode" in v2 but this is table stakes. A simple "lock touches, show nav only" mode is trivial and essential. Move to v1. |
| Avoid road types (highways, unpaved) | Motorcycle routing differs from car routing. Riders want to avoid highways (boring), or avoid unpaved (road bikes), or prefer unpaved (adventure bikes). Waze, Kurviger, Calimoto all offer this. | MEDIUM | NO | Not in v1 spec. At minimum, offer "avoid highways" and "avoid unpaved" toggles. Critical for motorcycle-specific routing. |

### Differentiators (Competitive Advantage)

Features that set Nasqa apart. Not expected by default, but highly valued.

| Feature | Value Proposition | Complexity | In User's V1? | Notes |
|---------|-------------------|------------|----------------|-------|
| Truly glove-first UI (not glove-friendly as afterthought) | No app today is BUILT for gloves. Scenic claims glove-friendly but still has small menu items. Nasqa's entire interaction model should assume gloved hands. Giant buttons, swipe-based navigation between screens, no pinch-to-zoom (use +/- buttons instead), no small tap targets anywhere. | MEDIUM | YES (core vision) | This is the #1 differentiator. Go extreme: minimum 60pt touch targets, swipe-only screen transitions, dedicated zoom buttons, no modals with small dismiss buttons. |
| Integrated music controls | No motorcycle nav app offers built-in music controls. Riders currently switch between nav app and Spotify/Apple Music, which is dangerous at speed. Combining these in one glove-friendly interface is genuinely novel. | MEDIUM | YES | User identified this. Good differentiator. Note: this is media session control (play/pause/skip), not a music player. Use MPNowPlayingInfoCenter / MPRemoteCommandCenter APIs. |
| Integrated call management | Same logic as music: riders fumble between apps to accept/reject calls. A glove-friendly accept/reject with Siri speed-dial is a real quality-of-life win. | MEDIUM | YES | User identified this. CallKit integration for accept/reject. Siri shortcut for speed dial. Simpler than music controls. |
| 5-screen swipe architecture | Radical simplification. Competitors have hamburger menus, tab bars, nested settings. A horizontal swipe between exactly 5 full-screen panels is operable with a single gloved thumb. | LOW | YES | Brilliant UX decision. Keep it. Each screen = one concern. No drilling into submenus while riding. |
| Background ride recording that survives app switches | Many apps stop recording when backgrounded or when phone locks. Reliable background GPS that survives switching to Spotify, phone calls, or screen lock is a real differentiator. | MEDIUM | YES | User specified this. Requires proper background location modes, significant location tracking, and careful battery management. |
| One-handed speed dial (Siri integration) | "Call Mom" or "Call riding buddy" without removing gloves or looking at screen. Voice-activated calling through Siri Shortcuts. | LOW | YES | User mentioned "Siri dial." Low complexity, high value. |
| No Face ID requirement during ride | User identified that Face ID fails with helmet. The app should use a PIN or skip auth entirely during active ride sessions. Start ride = stay unlocked until ride ends. | LOW | IMPLICIT | Not explicitly a "feature" but a critical UX decision. Implement a "riding session" concept where auth is suspended. |

### Anti-Features (Commonly Requested, Often Problematic)

Features that seem good but create complexity, maintenance burden, or UX problems for a v1 motorcycle app.

| Feature | Why Requested | Why Problematic | Alternative |
|---------|---------------|-----------------|-------------|
| Social community / route sharing / rider profiles | Calimoto, REVER, Scenic, RISER, Detecht all have this. Seems like a must-have. | Massive engineering investment (backend, moderation, profiles, feeds). Completely different product domain than navigation. REVER's community features make their core nav "clunky." Building a social network is a startup in itself. | For v1: export rides as GPX files. Let riders share via iMessage/email. Community can come in v3+ if there's demand. |
| Curvy/twisty road algorithm | Calimoto's entire brand is "no more straight roads." Kurviger lets you mathematically tune curviness. | Requires custom routing engine or significant modification of standard routing. Standard routing APIs (MapKit, OSRM) don't have a "curviness" parameter. Building this properly is a massive R&D effort. | For v1: use standard motorcycle routing (avoid highways). For v2+: investigate curviness scoring of road segments using OpenStreetMap geometry data. |
| Lean angle measurement | Calimoto Premium, GeoRide, Corner Speed offer this. Sounds cool. | Lean angle from phone sensors is inaccurate and misleading. Phone is not rigidly mounted to motorcycle frame -- handlebar vibration and mount flex corrupt gyroscope data. SpeedAngle sells a dedicated $300 device for accurate lean angles. Phone-based lean angle is a gimmick that experienced riders dismiss. | For v1: don't include. If added later, clearly label as "estimated" and don't gamify it (riders shouldn't chase lean angle numbers). |
| Crash detection with emergency SOS | REALRIDER, Detecht, GeoRide, and Apple's own Crash Detection offer this. Seems like a safety must-have. | False positives are a serious problem -- speed bumps, dropping phone, rough roads trigger false crashes. Government-certified crash detection (REALRIDER) required years of algorithm refinement. Getting this wrong means calling ambulances to non-events or, worse, NOT calling when needed. Liability implications are significant. Apple already has Crash Detection built into iPhone 14+. | For v1: rely on Apple's built-in Crash Detection (iPhone 14+) and/or recommend REALRIDER as a companion. Don't reinvent this. For v2+: implement a "buddy tracking" feature where riding partners can see each other's location -- simpler, no false positive risk. |
| Full trip planner with multi-day itinerary | Scenic and Calimoto offer multi-stop trip planning with waypoints, hotels, gas stops. | Trip planning UX is complex (reordering stops, optimizing routes, saving/loading trips). Better done on desktop. Mobile trip planning with gloves is torture. | For v1: support single destination with optional via-points (up to 3-5 waypoints). Do planning on a companion website or pre-ride on phone without gloves. Import complex routes via GPX (move GPX import to v1.5, not v2). |
| Built-in dashcam / video recording | Chigee AIO-5 and Carpuride combine nav with dashcam. Riders want evidence for insurance. | Massive battery drain combined with GPS. Phone camera position on handlebars is suboptimal. Storage fills up fast. Competing with dedicated dashcam hardware (GoPro, Insta360) on a phone is futile. | Not applicable to a phone app. Recommend dedicated action camera. |
| Real-time weather overlay on map | GeoRide shows weather at each point along route. Sounds useful. | Weather API calls require connectivity (defeats offline-first approach). Overlay clutters the map. Riders check weather before departing, not during ride. | For v1: show current temperature/conditions in Stats screen (simple widget). For v2: pre-ride weather along route (fetch before departure, cache). |
| Speed camera / radar warnings | Scenic, Beeline, Radarbot offer this. Riders want to avoid tickets. | Legal in some jurisdictions, illegal in others (France, Switzerland). Maintaining a speed camera database is an ongoing cost. Liability if database is wrong. | For v1: don't include. Recommend Waze as companion for this. For v2+: investigate partnerships with existing speed camera databases (if pursuing European market). |

---

## Feature Dependencies

```
[Offline Maps]
    |-- requires --> [Map Tile Download Manager]
    |-- requires --> [Offline Routing Engine]
    |-- requires --> [Offline POI/Geocoding Search]
    |
    +-- enables --> [Navigation in Dead Zones]
    +-- enables --> [Reliable Ride Recording]

[Turn-by-Turn Voice Navigation]
    |-- requires --> [Routing Engine (online or offline)]
    |-- requires --> [Bluetooth Audio Session Management]
    |-- enhances --> [Glove-First UI] (less need to look at screen)

[Music Controls]
    |-- requires --> [Bluetooth Audio Session Management]
    |-- conflicts with --> [Voice Navigation Audio] (must handle audio ducking/mixing)

[Call Management]
    |-- requires --> [CallKit Integration]
    |-- conflicts with --> [Music Controls] (audio session interruption)
    |-- conflicts with --> [Voice Navigation Audio] (audio session interruption)

[GPS Breadcrumb Recording]
    |-- requires --> [Background Location Permissions]
    |-- requires --> [Battery Optimization Strategy]
    |-- enables --> [Ride Stats Display]
    |-- enables --> [GPX Export]

[Screen Lock / Rain Mode]
    |-- requires --> [Gesture Recognizer Override]
    |-- enhances --> [Glove-First UI]
    |-- independent of other features (can implement anytime)

[Glove-First UI]
    |-- foundation for --> [All 5 Screens]
    |-- must be designed FIRST, not retrofitted
```

### Dependency Notes

- **Bluetooth Audio Session Management** is a shared dependency for voice nav, music, and calls. This is the most complex integration point -- iOS audio sessions are notoriously tricky when multiple audio sources compete. Must be designed holistically, not feature-by-feature.
- **Offline Maps** is the highest-complexity dependency chain. It gates navigation reliability, which gates the app's core promise. Start here.
- **Glove-First UI** is a design dependency, not a code dependency. The design system (touch targets, gesture model, color contrast) must be established before any screen is built. Retrofitting glove-friendly UI onto a standard mobile design will fail.

---

## MVP Recommendation

### Launch With (v1.0) -- "Ride with confidence, gloves on"

The minimum to validate that riders will switch from Google Maps / Scenic / Calimoto.

- [ ] **Map screen with real-time route display** -- core navigation visual
- [ ] **Turn-by-turn voice navigation via Bluetooth** -- THE primary nav interface for riders
- [ ] **Destination search (online, with offline fallback)** -- must be able to find where you're going
- [ ] **Offline map tile caching (region-based pre-download)** -- reliability promise
- [ ] **Automatic rerouting** -- standard GPS behavior, must work offline
- [ ] **Glove-first UI system** (60pt+ touch targets, swipe navigation, no small buttons anywhere) -- the differentiator
- [ ] **5-screen swipe architecture** (Map, Music, Calls, Stats, Settings) -- the UX innovation
- [ ] **Screen lock mode** -- tap a giant lock button, all touches disabled except unlock gesture. Essential for rain/vibration.
- [ ] **High-contrast sunlight mode** (auto or manual toggle) -- thick route lines, bold turn arrows, dark-on-light or light-on-dark
- [ ] **GPS breadcrumb recording in background** -- ride tracking that survives app switches
- [ ] **Basic ride stats** (distance, duration, avg/max speed, elevation) -- Stats screen content
- [ ] **Music playback controls** (play/pause, skip, source display) -- Music screen. MPRemoteCommandCenter integration.
- [ ] **Call accept/reject** -- Calls screen. CallKit integration.
- [ ] **Avoid road type preferences** (avoid highways, avoid unpaved) -- Settings screen, motorcycle-specific routing

### Add After Validation (v1.x) -- "Power rider features"

Features to add once core is working and riders are giving feedback.

- [ ] **GPX import** -- move from v2 to v1.x. Riders who plan routes on desktop (Kurviger web, Google My Maps) need this to transfer routes to phone. Low complexity, high value.
- [ ] **Siri speed dial shortcuts** -- user had this in v1, can slip to v1.1 if needed
- [ ] **Ride history with replay** -- view past rides on map, share via GPX export
- [ ] **Waypoint support (3-5 via-points)** -- multi-stop rides
- [ ] **Weather widget on Stats screen** -- current conditions, temperature
- [ ] **Fuel station POI overlay** -- show gas stations on map for range-anxious riders
- [ ] **Night mode (dark map theme)** -- important for dusk/dawn riding

### Future Consideration (v2+) -- "Ecosystem features"

Features to defer until product-market fit is established.

- [ ] **Custom wake-word** (user's v2) -- voice activation without Siri
- [ ] **SMS reading** (user's v2) -- text-to-speech for messages
- [ ] **Rain-lock mode with advanced gestures** (user's v2, but basic screen lock should be v1)
- [ ] **Thermal management** (user's v2) -- CPU throttling in sun
- [ ] **Curviness-aware routing** -- "find me twisty roads" algorithm
- [ ] **Buddy tracking / group ride** -- see riding partners' live location
- [ ] **Route community / sharing platform** -- social features
- [ ] **Hazard warnings (potholes, road construction)** -- crowd-sourced or data partner
- [ ] **CarPlay support** -- growing market of motorcycle CarPlay screens (Aoocci, Chigee, Carpuride), but CarPlay has strict UI constraints that conflict with glove-first design
- [ ] **Crash detection** -- only if Apple's built-in is insufficient; massive liability

---

## Feature Prioritization Matrix

| Feature | User Value | Implementation Cost | Priority | Rationale |
|---------|------------|---------------------|----------|-----------|
| Glove-first UI system | HIGH | MEDIUM | P1 | Core differentiator. Must be designed first, everything builds on this. |
| Map with real-time route | HIGH | HIGH | P1 | Core functionality. Cannot ship without it. |
| Turn-by-turn voice navigation | HIGH | MEDIUM | P1 | Primary rider interface. More important than visual map for safety. |
| Offline map caching | HIGH | HIGH | P1 | Core reliability promise. Dead zones are where riders go. |
| Automatic rerouting | HIGH | MEDIUM | P1 | Standard GPS expectation. Must work offline. |
| Screen lock mode | HIGH | LOW | P1 | Trivial to build, critical for usability. Rain/vibration ghost touches are universal. |
| Sunlight-readable display | HIGH | LOW | P1 | CSS/color scheme change. Massive usability impact on motorcycle. |
| GPS breadcrumb recording | MEDIUM | LOW | P1 | Simple background location recording. Enables stats and ride history. |
| 5-screen swipe architecture | HIGH | MEDIUM | P1 | Core UX innovation. Framework for all content. |
| Destination search | HIGH | MEDIUM | P1 | Cannot navigate without finding destination. |
| Music controls (play/pause/skip) | MEDIUM | MEDIUM | P1 | User's identified differentiator. MPRemoteCommandCenter. |
| Call accept/reject | MEDIUM | LOW | P1 | User's identified differentiator. CallKit. |
| Avoid road type routing | MEDIUM | MEDIUM | P1 | Motorcycle-specific routing is expected. |
| Basic ride stats | MEDIUM | LOW | P1 | Stats screen content. Derived from GPS breadcrumbs. |
| GPX import | MEDIUM | LOW | P2 | Power user feature. Enables desktop-planned routes. Move from v2 to v1.x. |
| Siri speed dial | MEDIUM | LOW | P2 | Quick win, but not launch-critical. |
| Waypoint support | MEDIUM | MEDIUM | P2 | Multi-stop rides. Important but adds routing complexity. |
| Ride history / replay | LOW | MEDIUM | P2 | Nice to have. Depends on ride recording working first. |
| Fuel station POI | MEDIUM | LOW | P2 | Useful overlay, low effort if using map POI data. |
| Night mode | MEDIUM | LOW | P2 | Important for evening riders. Dark theme for map + UI. |
| Weather widget | LOW | LOW | P2 | Simple API call, Stats screen content. |
| Curviness routing | MEDIUM | HIGH | P3 | Calimoto's domain. Massive R&D, not core to Nasqa's value prop. |
| Buddy tracking | MEDIUM | HIGH | P3 | Requires backend infrastructure. Group ride feature. |
| Community / sharing | LOW | HIGH | P3 | Social network is a separate product. GPX export covers sharing. |
| CarPlay support | MEDIUM | HIGH | P3 | Growing market but CarPlay UI constraints are severe. |
| Crash detection | MEDIUM | HIGH | P3 | Apple does this already. Liability concerns. |
| Custom wake-word | LOW | HIGH | P3 | Speech recognition is hard. Siri handles this. |

**Priority key:**
- P1: Must have for launch -- without these, riders won't switch from existing apps
- P2: Should have, add in v1.x -- make the app sticky and complete
- P3: Nice to have, v2+ -- ecosystem expansion after product-market fit

---

## Competitor Feature Analysis

| Feature | Scenic | Calimoto | REVER | Kurviger | Waze (Moto) | Nasqa (Planned) |
|---------|--------|----------|-------|----------|-------------|-----------------|
| Glove-friendly UI | Claimed, partial | No | No | No | No | **Core differentiator** |
| Turn-by-turn voice | Yes | Yes | No | Yes | Yes | Yes (P1) |
| Offline maps | Yes (premium) | Yes (premium) | Yes (PRO) | Yes | No | Yes (P1) |
| Ride recording | Yes | Yes | Yes | No | No | Yes (P1) |
| Lean angle | No | Yes (premium) | No | No | No | No (anti-feature) |
| Crash detection | No | No | No | No | No | No (rely on Apple) |
| Music control | No | No | No | No | No | **Yes (P1)** |
| Call management | No | No | No | No | No | **Yes (P1)** |
| Screen lock | No | No | No | No | No | **Yes (P1)** |
| GPX import | Yes | Yes | Yes (PRO) | Yes | No | Yes (P2) |
| Curvy routing | Yes | Yes (core) | Partial | Yes (core) | No | No (P3) |
| Community routes | Yes | Yes | Yes | No | Crowd-sourced | No (P3) |
| Hazard warnings | No | No | No | No | Yes | No (P3) |
| Speed cameras | Yes | No | No | No | Yes | No (deliberate) |
| CarPlay | Yes | No | No | No | Yes | No (P3) |
| **Pricing** | Free/$4/mo | $60-100/yr | Free/$40/yr | 15-30 EUR/yr | Free | TBD |

**Key takeaway from competitor analysis:** No app combines navigation + music + calls + screen lock in a glove-first interface. Every app is navigation-first with glove support as an afterthought. Nasqa's opportunity is being the **cockpit** for the entire riding experience, not just navigation.

---

## Critical Observations

### 1. Voice Navigation is More Important Than Visual Navigation

For motorcycle riders, the screen is secondary. The primary navigation interface is audio through Bluetooth headsets (Cardo, Sena, UClear). "Turn left in 200 meters" via earpiece matters more than the map display. The user's v1 spec emphasizes the visual Map screen but does not explicitly mention voice turn-by-turn. This must be a P1 feature.

### 2. The Bluetooth Audio Session Challenge

Music controls, voice navigation, and call management all compete for the same Bluetooth audio channel. iOS audio session management determines who "wins" when multiple audio sources conflict. This is the hardest technical challenge in the v1 spec:
- During navigation: voice directions must duck music (lower volume, play direction, restore)
- During calls: music stops, navigation voice pauses, call audio takes over
- After call: music resumes, navigation voice resumes

This must be designed holistically. Many apps fail here -- riders report losing navigation audio after a phone call, or music not resuming after a voice direction.

### 3. Screen Lock Should Be V1, Not V2

The user deferred "rain-lock mode" to v2. A basic screen lock (disable all touches except an unlock gesture like a deliberate long-press on a corner) should be v1. It is trivially simple to implement (override touch handling) and solves a problem every rider faces on every ride in any weather. Rain is just one trigger; vibration-induced ghost touches happen in dry weather too.

### 4. The "Cockpit" Positioning is Unique

By combining navigation + music + calls + stats in a glove-friendly swipe interface, Nasqa is not just another nav app. It is a **motorcycle cockpit app** -- the single app a rider opens before every ride and never leaves. This positioning has no direct competitor. Scenic is closest but lacks music/call integration. This "cockpit" framing should drive marketing and feature prioritization.

---

## Sources

**Competitor Apps (directly analyzed):**
- [Scenic Motorcycle Navigation](https://scenic.app/) -- glove-friendly design, offline maps, CarPlay, community routes
- [Calimoto](https://calimoto.com/en) -- curvy routing algorithm, lean angle, premium offline maps
- [REVER](https://apps.apple.com/us/app/rever-motorcycle-gps-rides/id975571447) -- community routes, satellite preview, GPX export
- [Kurviger](https://play.google.com/store/apps/details?id=com.kurviger.app) -- mathematical curviness tuning, offline maps
- [Motobit](https://www.getmotobit.com/) -- cornering analysis, road danger warnings
- [Detecht](https://www.detechtapp.com) -- crash detection, trip planning, community
- [RISER](https://riserapp.com/) -- community platform, GPX export
- [Beeline Moto II](https://stupiddope.com/2026/02/beeline-moto-ii-refines-motorcycle-navigation-into-a-purpose-built-riding-instrument/) -- minimalist hardware nav, glove-friendly physical controls

**Comparison and Review Sources:**
- [Motobit: 5 Best Motorcycle Apps 2025](https://www.getmotobit.com/the-5-best-motorcycle-apps/)
- [CarPlay Motorcycle: Best Apps 2025](https://carplaymotorcycle.com/blogs/all/best-motorcycle-navigation-apps-in-2025)
- [Riders Share: Map Apps Compared](https://www.riders-share.com/blog/article/is-there-an-app-for-motorcycle-routes)
- [Motorcycle Tourer: App Comparison](https://motorcycletourer.com/our-top-motorcycle-route-planning-app-comparison/)
- [Calimoto vs REVER](https://glennsaid.com/calimoto-vs-rever/)
- [FortNine: Top 10 Apps](https://fortnine.ca/en/top-10-apps-for-motorcycle-riders)

**Safety and Crash Detection:**
- [REALRIDER Crash Detection](https://realrider.com/) -- government-certified automatic crash detection
- [GeoRide Crash Detection](https://georide.com/pages/motorcycle-safety-app)

**Rider UX and Pain Points:**
- [Motorcycle.com: Why Your Phone Isn't Good Enough](https://www.motorcycle.com/products/motorcycle-gps-why-your-phone-isnt-good-enough)
- [Automoblog: Best Motorcycle GPS 2026](https://www.automoblog.com/reviews/products/motorcycle-gps/)
- [Waze Motorcycle Mode](https://www.revzilla.com/common-tread/waze-app-updates-with-motorcycle-features)
- [IMTBike: Offline GPS Apps](https://www.imtbike.com/blog/offline-gps-apss-for-motorcycle-touring/)

**Bluetooth and Audio:**
- [Mad or Nomad: Best Motorcycle Bluetooth Headsets 2026](https://www.madornomad.com/the-best-motorcycle-bluetooth-headsets/)
- [WebBikeWorld: Best Bluetooth Intercoms 2026](https://www.webbikeworld.com/best-bluetooth-intercoms/)

**CarPlay for Motorcycles:**
- [BGR: How to Use CarPlay on Motorcycle](https://www.bgr.com/2080648/how-to-use-apple-carplay-on-motorcycle-guide/)
- [Chigee AIO-5 Lite](https://www.chigee.com/products/aio5-lite)

---
*Feature research for: Nasqa Ride -- Glove-friendly motorcycle navigation*
*Researched: 2026-02-07*
