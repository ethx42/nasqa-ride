# Pitfalls Research

**Domain:** iOS Motorcycle Navigation App (Nasqa Ride)
**Researched:** 2026-02-07
**Confidence:** HIGH (majority verified with Apple documentation and multiple credible sources)

---

## Critical Pitfalls

Mistakes that cause rewrites, App Store rejection, or fundamental product failure.

### Pitfall 1: Background GPS Draining Battery in Hours, Not Days

**What goes wrong:**
The app uses continuous high-accuracy GPS updates (`kCLLocationAccuracyBest` or `kCLLocationAccuracyBestForNavigation`) in the background without any power management strategy. Users report battery going from 100% to dead in 4-6 hours. Negative App Store reviews pile up. Users uninstall.

**Why it happens:**
First-time iOS developers set `desiredAccuracy = kCLLocationAccuracyBestForNavigation` and `allowsBackgroundLocationUpdates = true` and never adjust these during the ride lifecycle. They treat GPS as binary (on/off) rather than as a spectrum of accuracy/power tradeoffs. The developer tests with the phone plugged in during development and never notices the drain.

**How to avoid:**
1. Use `CLLocationUpdate.liveUpdates()` (the modern async/await API from WWDC 2023) which handles automatic pause/resume when stationary via the `isStationary` property.
2. Dynamically adjust `desiredAccuracy` based on ride state: use `kCLLocationAccuracyBestForNavigation` only during active turn-by-turn approach (within ~500m of a maneuver), downgrade to `kCLLocationAccuracyHundredMeters` on long straight stretches.
3. Set `pausesLocationUpdatesAutomatically = true` and configure `activityType = .automotiveNavigation` so iOS can intelligently pause updates.
4. Set `allowsBackgroundLocationUpdates = true` ONLY when actively navigating, set it back to `false` when navigation ends.
5. Test battery impact on a real device while riding (not plugged in, not in simulator).

**Warning signs:**
- Energy gauge in Xcode Organizer shows "High" location energy impact
- `CLLocationUpdate.isStationary` never returns `true` during testing (indicates pause logic is not configured)
- Battery usage in Settings shows your app using >30% for a 1-hour session
- Users report hot phone in pocket or on mount

**Phase to address:**
Early (Architecture) -- The location manager abstraction layer must be designed from the start with power states in mind. Retrofitting power management into a naive "always on best accuracy" architecture requires significant refactoring.

**Confidence:** HIGH -- Verified with Apple Energy Efficiency Guide, Apple `allowsBackgroundLocationUpdates` documentation, WWDC 2023 CLLocationUpdate session, and multiple developer experience reports.

---

### Pitfall 2: Location Permission Denial Cascade

**What goes wrong:**
The app requests "Always Allow" location permission on first launch with no context. The user sees a scary system dialog, selects "Don't Allow" or "Allow Once." The app is now permanently stuck without location access. The developer doesn't handle the denied state gracefully, leading to crashes, blank map screens, or confused users who don't know how to fix it.

**Why it happens:**
iOS has a progressive permission model that first-time developers don't understand. Since iOS 13, you cannot request "Always" permission directly -- the system shows "When In Use" first. If the user denies, you cannot re-prompt; the only path is sending them to Settings. Many developers also don't realize that requesting "Always" upfront shows a stripped-down prompt without the "Always" option visible. The user must first grant "When In Use," then the app can request upgrade to "Always," and even then the user gets a second system prompt or a Settings redirect.

**How to avoid:**
1. Show a custom pre-permission screen explaining WHY location is needed ("We need your precise location to navigate you on your motorcycle ride") BEFORE calling `requestWhenInUseAuthorization()`.
2. Start with `requestWhenInUseAuthorization()` only. Get the app working with "When In Use" first.
3. Request upgrade to `requestAlwaysAuthorization()` only AFTER the user has experienced value from navigation (e.g., after they start their first ride), not on first launch.
4. Handle ALL authorization states gracefully: `.notDetermined`, `.restricted`, `.denied`, `.authorizedWhenInUse`, `.authorizedAlways`.
5. If denied, show a clear in-app screen with a button that opens Settings via `UIApplication.openSettingsURLString`.
6. Handle "approximate location" (reduced accuracy) with `requestTemporaryFullAccuracyAuthorization(withPurposeKey:)` -- a navigation app is non-functional with approximate location (accurate only to 1-20km, updated ~4 times/hour).
7. Include a `NSLocationTemporaryUsageDescriptionDictionary` in Info.plist with a clear purpose key explaining why precise location is needed for navigation.

**Warning signs:**
- No custom pre-permission screen in the design
- Location permission requested in `AppDelegate` / `App.init` before user sees any UI
- No handling for `.denied` or `.authorizedWhenInUse` states
- Crash logs from force-unwrapping `CLLocation` that is `nil`

**Phase to address:**
Early (Architecture) -- Permission flow is part of onboarding UX and must be designed into the navigation state machine from the beginning. The app must function in a degraded mode (show map without navigation) until permissions are granted.

**Confidence:** HIGH -- Verified with Apple CLLocationManager documentation, WWDC 2020/2024 location authorization sessions, and iOS 14+ approximate location documentation.

---

### Pitfall 3: MapKit Cannot Do Offline Routing

**What goes wrong:**
The developer assumes MapKit's `MKDirections` API works offline because Apple Maps on iPhone supports offline maps. They build the entire navigation stack on `MKDirections`, then discover it requires a network connection for every route calculation. When the rider enters a dead zone (mountain pass, tunnel, rural area), navigation silently fails -- no rerouting, no ETA updates, potentially no route display at all.

**Why it happens:**
Apple Maps (the consumer app) added offline maps in iOS 17, but the MapKit developer framework does NOT expose this capability to third-party apps. `MKDirections.calculate()` makes a server request. There is no local routing engine in MapKit. Apple's developer forums confirm this limitation, and it has NOT changed as of WWDC 2025 (which added geocoding integration and cycling directions, but not offline routing for third-party apps).

**How to avoid:**
1. Accept that MapKit is for map display only in offline scenarios. Use `MKTileOverlay` for custom offline tile rendering if needed.
2. For offline routing, use a dedicated routing engine: consider OSRM (Open Source Routing Machine) compiled for iOS, or Mapbox Navigation SDK which bundles offline routing.
3. Pre-calculate and cache the full route polyline and maneuver list before the ride starts (while still online). Store this as structured data (waypoints, turn instructions, distances) not just as a rendered polyline.
4. Implement "route following" logic that tracks the rider's GPS position against the cached route, rather than repeatedly calling `MKDirections` for re-routing.
5. If using MapKit for display, pre-cache map tiles for the route corridor before the ride begins (within the corridor of the planned route, plus a buffer for detours).
6. Design the route pre-caching UX: show download progress, estimated storage, and allow the user to trigger download over WiFi before a ride.

**Warning signs:**
- Architecture has no concept of "offline mode" or "cached route"
- `MKDirections.calculate()` calls happen during active navigation (not just route planning)
- No error handling for `MKError.Code.loadingThrottled` or network failures during routing
- App tested only in areas with strong cellular coverage

**Phase to address:**
Early (Architecture) -- This is a FOUNDATIONAL decision. The entire navigation data layer depends on whether you use MapKit routing (online only) or bring your own routing engine. This cannot be deferred. The route caching strategy must be designed before any navigation UI work begins.

**Confidence:** HIGH -- Verified via Apple Developer Forums threads confirming MapKit has no offline routing API, Apple MapKit documentation (MKDirections requires network), and WWDC 2025 MapKit session notes which did not mention offline routing for third-party apps.

---

### Pitfall 4: App Store Rejection for Background Mode Abuse

**What goes wrong:**
The app declares `UIBackgroundModes` for `location` and `audio` in Info.plist but the reviewer determines the app doesn't justify persistent use of these modes. The app is rejected with a message like: "Your app declares support for audio in the UIBackgroundModes key in your Info.plist, but we were unable to find features that require persistent audio." Same rejection pattern for location background mode if the app doesn't demonstrate active navigation requiring background location.

**Why it happens:**
Apple App Review enforces that every declared background mode must have a visible, justified feature. First-time developers add background modes "just in case" or for convenience. They don't realize the reviewer will actively test whether background audio plays audible content and whether background location is used for real-time navigation. Apple rejected 12% of submissions in Q1 2025 for privacy-related issues, and background mode abuse is a common trigger.

**How to avoid:**
1. Only declare `UIBackgroundModes: location` if the app performs active turn-by-turn navigation in the background. The reviewer will verify this.
2. Only declare `UIBackgroundModes: audio` if the app plays audible content (voice directions) in the background. Silent audio sessions don't count.
3. Write detailed Review Notes explaining: "This app provides turn-by-turn motorcycle navigation. Background location is required to track the rider's position and provide upcoming turn alerts while the screen is off or the app is backgrounded. Background audio is required to speak turn-by-turn directions via the device speaker or Bluetooth headset."
4. Include a demo video or step-by-step instructions showing the reviewer exactly how to trigger background navigation.
5. Every `NSLocation*UsageDescription` string must specifically explain the motorcycle navigation use case. Generic strings like "This app uses your location" will be flagged.
6. Include `NSLocationWhenInUseUsageDescription` AND `NSLocationAlwaysAndWhenInUseUsageDescription` (the old `NSLocationAlwaysUsageDescription` is deprecated).
7. Ensure your Privacy Manifest (`PrivacyInfo.xcprivacy`) is complete and accurate -- Apple mandated this starting 2024 and enforces it strictly.

**Warning signs:**
- Background modes declared but no code path that actually uses them in background
- Usage description strings are generic or copied from a template
- No Review Notes prepared for submission
- No Privacy Manifest file in the project
- App doesn't actually function when backgrounded (crashes or stops)

**Phase to address:**
Middle (Feature Implementation) -- You need working background navigation before you can justify the background modes. But plan the Info.plist entries and usage descriptions early so you don't forget them at submission time.

**Confidence:** HIGH -- Verified with Apple App Store Review Guidelines (section 2.5.4 on background modes), Apple Developer Forums rejection threads, and multiple App Store review checklist articles from 2025-2026.

---

### Pitfall 5: Audio Session Conflicts Killing User's Music

**What goes wrong:**
The navigation app activates its `AVAudioSession` with `.playback` category and no mixing options. This immediately interrupts and silences the user's music (Spotify, Apple Music, podcasts). When the navigation voice prompt finishes, the user's music does not resume. The rider is now riding in silence. Alternatively, the app uses `.mixWithOthers` incorrectly, causing the lock screen Now Playing controls to break or permanently stopping the other app's audio stream.

**Why it happens:**
`AVAudioSession` categories are non-mixable by default. If you set category `.playback` without options, your session interrupts all other audio. The correct approach for navigation is nuanced: you need to duck music (lower its volume) during voice prompts, interrupt spoken audio (pause podcasts), and then deactivate your session so music resumes. Most developers don't understand the difference between `.duckOthers`, `.mixWithOthers`, and `.interruptSpokenAudioAndMixWithOthers`, or they leave the session active between prompts.

**How to avoid:**
1. Use `AVAudioSession` category `.playback` with options: `.duckOthers` AND `.interruptSpokenAudioAndMixWithOthers`. This is Apple's official recommendation for navigation apps.
2. Do NOT activate the audio session until a voice prompt needs to play. Keep it inactive between prompts.
3. After each voice prompt finishes playing, deactivate the session with `setActive(false, options: .notifyOthersOnDeactivation)`. The `.notifyOthersOnDeactivation` flag tells the music app it can resume.
4. Do NOT register for `MPRemoteCommandCenter` or set `MPNowPlayingInfoCenter` -- navigation prompts are transient, not "now playing" content. Registering these will make your app the "now playing" app and can permanently silence other apps.
5. Test with Spotify, Apple Music, and a podcast app simultaneously. Verify: music ducks during prompts, podcasts pause during prompts, both resume after prompts finish.

**Warning signs:**
- Audio session is activated in `viewDidLoad` or app launch and never deactivated
- Using `.mixWithOthers` alone (breaks lock screen controls for other apps)
- Music app shows as paused after navigation prompt plays
- No call to `setActive(false, options: .notifyOthersOnDeactivation)` anywhere in codebase
- Lock screen shows your app as "Now Playing" instead of the user's music app

**Phase to address:**
Middle (Feature Implementation) -- Audio session management must be implemented when voice directions are added. But the architecture should plan for transient audio sessions from the start.

**Confidence:** HIGH -- Verified with Apple's official "Audio Guidelines By App Type" documentation (navigation/transit app section), Apple `interruptSpokenAudioAndMixWithOthers` documentation, and multiple developer forum threads.

---

### Pitfall 6: iPhone Camera Damage from Motorcycle Vibration

**What goes wrong:**
This is a product/UX pitfall, not a code pitfall. Users mount their iPhone on motorcycle handlebars for navigation. High-frequency vibrations from the engine permanently damage the iPhone's optical image stabilization (OIS) and closed-loop autofocus (AF) camera systems. Users blame your app for encouraging them to mount their phone. Apple has published an official support article warning about this.

**Why it happens:**
Motorcycle engines (especially high-power/high-volume engines) transmit vibrations through the chassis and handlebars at frequencies that degrade the camera's gyroscopic stabilization hardware. This is physical damage that cannot be fixed with software. Apple's official recommendation is to NOT attach iPhones to motorcycles with high-power engines, and to use a vibration-dampening mount for lower-power vehicles (mopeds, scooters), noting that even dampening mounts reduce but don't eliminate risk.

**How to avoid:**
1. Include an in-app warning during onboarding about mounting risks, citing Apple's support article (https://support.apple.com/en-us/102175).
2. Recommend vibration-dampening mounts specifically. Consider partnering with or recommending specific mount brands.
3. Design the app to work primarily via audio directions and Bluetooth headset, reducing reliance on screen viewing while riding.
4. Consider a "pocket mode" where the screen stays off and all navigation is audio-only, minimizing the incentive to mount the phone.
5. Include this warning in App Store description and support documentation to limit liability.

**Warning signs:**
- App marketing shows iPhone mounted directly on motorcycle handlebars without a dampening mount
- No in-app warning about vibration risk
- UI design assumes the rider is constantly looking at the screen (encourages mounting)

**Phase to address:**
Early (Architecture/UX Design) -- The fundamental UX decision of "audio-first vs. screen-first" navigation affects the entire UI architecture. If the app is designed audio-first (which it should be for safety AND hardware protection), the UI architecture is fundamentally different from a screen-first design.

**Confidence:** HIGH -- Verified with Apple Support article (https://support.apple.com/en-us/102175), iFixit investigation, and multiple motorcycle forum discussions confirming real-world camera damage.

---

## Technical Debt Patterns

Shortcuts that seem reasonable but create long-term problems.

| Shortcut | Immediate Benefit | Long-term Cost | When Acceptable |
|----------|-------------------|----------------|-----------------|
| Using `CLLocationManager` delegate pattern instead of `CLLocationUpdate` async API | Familiar pattern, more tutorials available | Misses automatic pause/resume, harder to integrate with Swift concurrency, more boilerplate code | Never for new iOS 17+ projects. The async API is simpler and more power-efficient. |
| Storing cached routes as JSON files instead of structured database | Quick to implement, easy to debug | No query capability, no partial updates, no storage management, slow for large route collections | MVP only. Migrate to SwiftData before v1.0 release. |
| Hardcoding map tile URLs instead of using a configuration system | Faster initial setup | Cannot switch tile providers, cannot update URLs without app update, breaks if provider changes endpoints | Never. Use a configuration file or remote config from day one. |
| Skipping the pre-permission screen | Fewer screens to build, faster to first navigation | 25% lower permission grant rate (industry data), users deny and can't easily recover | Never. The 10 minutes to build this screen pays for itself in user retention. |
| Using `Timer` for periodic location checks instead of native location services | Simple mental model | Terrible battery life, doesn't work reliably in background, fights iOS power management | Never. iOS has purpose-built APIs for every location monitoring pattern. |
| Testing only in simulator for GPS features | Faster iteration, no physical device needed | Simulator GPS is fake -- no battery impact, no real accuracy variation, no background suspension behavior, no thermal throttling | Development iteration only. Must test on real device weekly minimum. |

## Integration Gotchas

Common mistakes when connecting to external services and iOS subsystems.

| Integration | Common Mistake | Correct Approach |
|-------------|----------------|------------------|
| Bluetooth Audio (HFP/A2DP) | Assuming Bluetooth audio is always stereo A2DP. When ANY audio input is active, Bluetooth switches to mono HFP (~8kHz). If you use `.playAndRecord` category, all Bluetooth audio drops to phone-call quality. | Use `.playback` category (output only). Navigation apps speak directions -- they don't record. Only use `.playAndRecord` if you add a voice-command feature, and document the audio quality tradeoff. |
| MapKit Tile Server | Making rapid successive `MKDirections.calculate()` calls (e.g., re-routing every GPS update). Apple throttles requests and returns `MKError.loadingThrottled`. No published rate limit -- Apple says "user speed." | Cache the last calculated route. Only re-route when the rider deviates beyond a threshold (e.g., >200m from route). Implement exponential backoff on throttle errors. Practical limit appears to be ~50 rapid calculations. |
| `MKMapView` Overlays | Adding/removing overlays on every location update, causing map flicker and CPU spikes. | Batch overlay updates. Use `MKPolylineRenderer` for the route and update the rendered portion, not the overlay itself. Only recreate overlays when the route actually changes. |
| `AVSpeechSynthesizer` | Creating a new synthesizer instance for each direction prompt. The synthesizer has startup latency and may clip the first syllable. | Create ONE `AVSpeechSynthesizer` instance at navigation start. Reuse it for all prompts. Pre-warm it with a silent utterance if needed. |
| CarPlay | Assuming you can just add CarPlay support later. CarPlay requires a special entitlement from Apple, uses a separate UI framework (`CPTemplate`), and has strict UX requirements for navigation apps (must show turn-by-turn maneuvers). | Apply for the CarPlay navigation entitlement early (Apple approval takes days to weeks). Design the navigation data model to be UI-agnostic from the start so the same route/maneuver data can drive both the phone UI and CarPlay templates. |
| `ProcessInfo.ThermalState` | Ignoring thermal state entirely. iPhone mounted in direct sunlight on a motorcycle gets extremely hot. iOS throttles GPS accuracy and CPU when thermal state reaches `.serious` or `.critical`. | Monitor `ProcessInfo.processInfo.thermalState` via `ProcessInfo.thermalStateDidChangeNotification`. When thermal state is `.serious`, reduce location accuracy, dim the screen, and warn the user. When `.critical`, consider switching to audio-only mode. |

## Performance Traps

Patterns that work during development but fail during real rides.

| Trap | Symptoms | Prevention | When It Breaks |
|------|----------|------------|----------------|
| Rendering full route polyline with thousands of points on every frame | Map scrolling becomes jerky, CPU spikes during zoom, battery drains faster | Use Douglas-Peucker line simplification. Render only the visible portion of the route. Use `MKPolyline` with reduced point count for zoomed-out views. | Routes >50km with detailed waypoints |
| Storing all cached map tiles in memory (no disk cache eviction) | App memory grows continuously, iOS kills the app in background, re-launch loses navigation state | Implement LRU disk cache with a configurable size cap (e.g., 500MB). Use `NSCache` for in-memory layer with automatic eviction. Monitor memory warnings via `didReceiveMemoryWarning`. | After caching tiles for 3-4 routes (~200MB+ of tiles) |
| Geocoding every GPS coordinate for display ("You are on Main Street") | API throttled after rapid calls, UI shows stale street names, unnecessary network usage | Geocode only at significant position changes (>100m) or when the rider requests it. Cache recent geocoding results. Use the new MapKit geocoding API (WWDC 2025) which replaced `CLGeocoder`. | Continuous navigation at highway speeds |
| Re-calculating ETA on every GPS update | Server requests pile up, MKDirections throttled, ETA display flickers | Calculate ETA at route start, then estimate remaining time locally based on distance remaining and current speed. Re-calculate via server only on re-route events. | Any ride longer than 10 minutes |
| `MKMapView` not reusing annotation views | Scroll performance degrades with many POIs, memory grows unbounded | Use `MKMapView.dequeueReusableAnnotationView(withIdentifier:)`. Register annotation view classes with `register(_:forAnnotationViewWithReuseIdentifier:)`. | Map view with >50 visible annotations |

## Security Mistakes

Domain-specific security issues beyond general iOS security.

| Mistake | Risk | Prevention |
|---------|------|------------|
| Storing full ride history with GPS coordinates in plaintext on device | If device is stolen or backup is accessed, reveals rider's home address, workplace, and daily patterns. Motorcycle riders are high-value theft targets. | Encrypt ride history at rest using iOS Data Protection (file protection level `.completeUnlessOpen` at minimum). Consider not storing start/end points at full precision. Offer a "delete ride history" feature. |
| Transmitting GPS coordinates to a server without TLS certificate pinning | Man-in-the-middle attacks can track rider location in real time. Relevant for riders in high-risk areas. | Use App Transport Security (ATS) defaults. If connecting to your own backend, implement certificate pinning. Minimize server-side location data retention. |
| Caching map tiles from authenticated tile servers without securing the cache | Tile cache could reveal which areas the user has navigated to, even after ride history is deleted. | Store tile cache in the app's `Caches` directory (automatically excluded from backups). Implement cache expiry. Offer "clear map cache" in settings. |
| Not implementing App Tracking Transparency (ATT) when using analytics | App Store rejection and potential fine. Apple requires ATT prompt for any form of user tracking, including analytics that link to advertising identifiers. | If using any analytics beyond Apple's own frameworks, implement `ATTrackingManager.requestTrackingAuthorization()`. If you only use Apple's analytics, you may not need ATT -- but verify with current guidelines. |

## UX Pitfalls

Common user experience mistakes in motorcycle navigation apps.

| Pitfall | User Impact | Better Approach |
|---------|-------------|-----------------|
| Small touch targets that require precise taps | Rider wearing gloves cannot operate the app. This is THE core differentiator of Nasqa Ride -- getting this wrong defeats the purpose. | Minimum touch target: 1cm x 1cm (44x44 points is Apple minimum; go larger: 60x60 or 80x80 points). Use swipe gestures instead of button taps where possible. Test with actual motorcycle gloves on a real device. |
| Requiring text input for destination entry while riding | Dangerous and impossible with gloves. Rider must stop, remove gloves, type, re-glove, continue. | Voice-based destination entry (Siri Shortcuts integration), pre-planned routes (set up before riding), and recent/favorite destinations with one-tap access. |
| Bright white UI in daytime or dark UI at night without auto-switching | Screen unreadable in direct sunlight, or blinding at night. Motorcycle riders are outdoors in varying conditions constantly. | Implement automatic day/night mode based on ambient light sensor AND time of day. Use high-contrast colors visible in direct sunlight. Support system Dynamic Type for readability. |
| Showing detailed map information while riding | Rider looks at screen for too long trying to read details. Safety hazard. | Simplified "ride mode" with only essential info: next turn direction, distance to turn, current speed. Large, glanceable graphics. Voice guidance as primary navigation channel. |
| No haptic/audio confirmation for button presses | Rider wearing gloves can't feel if they successfully tapped a button. | Use `UIImpactFeedbackGenerator` (heavy style) for button confirmations. Add short audio feedback tones. Note: haptic feedback may be reduced by a phone case or mount. |
| Asking rider to interact with the app while moving | Dangerous distraction. Potential legal liability. | Lock the UI during active navigation. Only show essential info. All interactions happen before ride starts or after it ends. Emergency stop/cancel via single large button or physical button (volume button via `MPRemoteCommandCenter`). |

## "Looks Done But Isn't" Checklist

Things that appear complete but are missing critical pieces.

- [ ] **Background Location:** Works in simulator but not on real device -- verify background location works when the app is actually backgrounded on a physical device (not just "simulated" background in Xcode). Test by locking the phone for 5 minutes during a drive.
- [ ] **Voice Directions:** Play through the device speaker but not through Bluetooth -- verify `AVAudioSession` route is correctly configured for Bluetooth output. Test with AirPods, motorcycle Bluetooth headset (e.g., Cardo/Sena), and car Bluetooth.
- [ ] **Offline Maps:** Tiles cached but route not cached -- verify the actual turn-by-turn maneuver list and route polyline are stored locally, not just the visual map tiles. Put the phone in Airplane Mode and try to navigate a cached route.
- [ ] **Permission Handling:** Works when permissions are granted but crashes when denied -- test every combination: no permission, When In Use only, Always, approximate location, denied after previously allowed. Use Settings to revoke permissions mid-ride.
- [ ] **Re-routing:** Works online but fails silently offline -- verify the app detects route deviation and either re-routes locally or clearly tells the rider it cannot re-route without connectivity.
- [ ] **Audio Ducking:** Works with Apple Music but not with Spotify -- test with at least 3 audio apps. Third-party apps may handle interruptions differently.
- [ ] **Screen Keep-Alive:** `isIdleTimerDisabled` set but not working after iOS 13 scene support -- if using `UIScene`, set `isIdleTimerDisabled` on BOTH `UIApplication.shared` and the scene's connected `UIWindow`. Test by not touching the screen for 2 minutes during navigation.
- [ ] **Night Mode:** Auto-switches theme but doesn't dim the map -- `MKMapView` has separate styling. Use `overrideUserInterfaceStyle` on the map view or switch to a dark map style at night.
- [ ] **Memory Under Pressure:** App works for short rides but crashes on long ones -- test a 2+ hour simulated ride. Monitor memory in Instruments. Verify tile cache eviction works under memory pressure.
- [ ] **Thermal Handling:** App works in cool weather but fails in summer heat with mounted phone in direct sunlight -- test with phone in a warm environment. Monitor `ProcessInfo.thermalState` changes.

## Recovery Strategies

When pitfalls occur despite prevention, how to recover.

| Pitfall | Recovery Cost | Recovery Steps |
|---------|---------------|----------------|
| Battery drain architecture (always-on GPS) | MEDIUM | Introduce a location manager abstraction layer that wraps CLLocationManager/CLLocationUpdate. Implement power states. Does not require UI changes but requires touching every call site. |
| Permission denial (no graceful handling) | LOW | Add permission state checks and recovery UI. Can be patched without architectural changes. |
| MapKit offline routing dependency | HIGH | Fundamental data layer rewrite. Must introduce a separate routing engine (OSRM/Mapbox), route caching system, and offline detection. This is why getting it right initially matters. |
| App Store rejection for background modes | LOW | Fix usage descriptions, add Review Notes, resubmit. Typically resolved in 1-2 resubmission cycles. |
| Audio session killing user's music | MEDIUM | Refactor audio session lifecycle to activate/deactivate per prompt. Requires understanding the nuanced options but the code changes are localized to the audio manager. |
| Camera damage complaints | LOW (technical) / HIGH (reputation) | Add in-app warning, update marketing materials. No code fix exists for physical damage. Reputation damage from angry users is harder to recover from. |

## Pitfall-to-Phase Mapping

How roadmap phases should address these pitfalls.

| Pitfall | Prevention Phase | Verification |
|---------|------------------|--------------|
| Battery drain from GPS | Phase 1 (Core Architecture) | Instrument a 1-hour ride on real device. Battery usage must be <15% per hour with screen off. |
| Location permission cascade | Phase 1 (Core Architecture) | Test all 6 permission states manually. App must be functional (show map, allow route planning) even with only "When In Use" permission. |
| MapKit offline routing gap | Phase 1 (Core Architecture) | Navigate a previously cached route in Airplane Mode. All turns and maneuvers must still display/speak. |
| App Store rejection risk | Phase 2-3 (Feature Implementation) | Pre-review checklist: all Info.plist keys present, usage descriptions specific to motorcycle navigation, Privacy Manifest complete, Review Notes drafted. |
| Audio session conflicts | Phase 2 (Voice Directions) | Play Spotify, start navigation, hear voice prompt duck music, music resumes at full volume after prompt. Test with podcast app (should pause, not duck). |
| Camera vibration damage | Phase 1 (Onboarding/UX) | Onboarding flow includes vibration warning screen. App defaults to audio-first navigation mode. |
| Bluetooth audio quality drop | Phase 2 (Audio Integration) | Voice direction plays at full quality through Bluetooth headset while music is also playing. Verify `.playback` category (not `.playAndRecord`) is used. |
| OLED screen burn-in | Phase 3 (Polish) | Screen dims after 30 seconds of no interaction. Map elements shift periodically. Dark mode uses true black background. |
| Thermal throttling on mount | Phase 3 (Polish) | Monitor thermal state during 1-hour summer ride test. App reduces power consumption when thermal state reaches `.serious`. |
| Memory leaks during long rides | Phase 2-3 (Integration Testing) | Run Instruments Leaks tool during a 2-hour simulated ride. Zero growth in retained objects over time. Tile cache stays within bounds. |
| SwiftUI re-render performance | Phase 2 (UI Implementation) | Profile map view with Instruments. No unnecessary SwiftUI body re-evaluations during steady-state navigation. Use `@Observable` (not `ObservableObject`) for iOS 17+. |
| MKDirections rate throttling | Phase 2 (Route Calculation) | Simulate rapid route deviation. App handles `MKError.loadingThrottled` gracefully with exponential backoff. No error shown to user unless re-route fails 3 times. |

## First-Time iOS Developer Specific Warnings

These pitfalls are especially relevant for an experienced engineer new to iOS.

### Swift/SwiftUI Gotchas

1. **Retain cycles with closures:** Every closure that captures `self` in a class-based context must use `[weak self]`. CLLocationManager delegates, NotificationCenter observers, and Timer callbacks are common leak sources. Use Xcode's Memory Graph debugger regularly.

2. **`@State` vs `@Binding` vs `@Observable`:** For iOS 17+, prefer the new `@Observable` macro over `ObservableObject`/`@Published`. It's more performant and causes fewer unnecessary re-renders. `@State` is for view-local state only.

3. **Main thread violations:** All UI updates must happen on `@MainActor`. CLLocationManager delegate callbacks are NOT guaranteed to be on the main thread (the new `CLLocationUpdate` async API delivers on the calling task's executor, which is better). Use `@MainActor` on your view models.

4. **Xcode build settings maze:** Capabilities (Background Modes, Push Notifications) are configured in Xcode's Signing & Capabilities tab, NOT just in Info.plist. Missing the Xcode capability setting is a common first-timer mistake that causes silent failures.

5. **Simulator limitations:** The iOS Simulator does not simulate: real GPS hardware, battery drain, Bluetooth connections, thermal states, actual background app suspension, or camera hardware. Test on a real device for ALL of these.

### iOS Platform Gotchas

1. **Background execution is not guaranteed:** iOS can and will suspend or terminate your app in the background at any time, even with background modes declared. Save navigation state frequently so you can restore it if the app is killed and relaunched.

2. **`UserDefaults` is not for large data:** Do not store cached routes or tile data in `UserDefaults`. It's loaded entirely into memory at launch. Use the file system or SwiftData for anything over a few KB.

3. **App lifecycle is complex:** iOS 13+ has both `UIApplicationDelegate` and `UISceneDelegate` lifecycles. SwiftUI's `@main` App protocol adds another layer. Understand which lifecycle callbacks fire when (especially for `sceneDidEnterBackground` vs `applicationDidEnterBackground`).

4. **Provisioning profiles and signing:** The most frustrating part of iOS development for newcomers. Use automatic signing in Xcode. For CarPlay entitlements, you'll need manual provisioning profiles -- get the entitlement approved BEFORE you need it.

5. **iOS version targeting:** Target iOS 17 minimum to get `CLLocationUpdate` async API, `@Observable` macro, and modern SwiftUI Map APIs. Targeting lower versions forces you into older, more complex APIs. As of Feb 2026, iOS 17+ covers the vast majority of active iPhones.

## Sources

### Apple Official Documentation
- [Apple Energy Efficiency Guide - Location Best Practices](https://developer.apple.com/library/archive/documentation/Performance/Conceptual/EnergyGuide-iOS/LocationBestPractices.html)
- [Apple: Handling Location Updates in the Background](https://developer.apple.com/documentation/corelocation/handling-location-updates-in-the-background)
- [Apple: allowsBackgroundLocationUpdates](https://developer.apple.com/documentation/corelocation/cllocationmanager/allowsbackgroundlocationupdates)
- [Apple: Audio Guidelines By App Type](https://developer.apple.com/library/archive/documentation/Audio/Conceptual/AudioSessionProgrammingGuide/AudioGuidelinesByAppType/AudioGuidelinesByAppType.html)
- [Apple: interruptSpokenAudioAndMixWithOthers](https://developer.apple.com/documentation/avfoundation/avaudiosession/categoryoptions/1616534-interruptspokenaudioandmixwithot)
- [Apple: Responding to Audio Route Changes](https://developer.apple.com/documentation/avfoundation/avaudiosession/responding_to_audio_session_route_changes)
- [Apple: isIdleTimerDisabled](https://developer.apple.com/documentation/uikit/uiapplication/isidletimerdisabled)
- [Apple: UIBackgroundModes](https://developer.apple.com/documentation/bundleresources/information-property-list/uibackgroundmodes)
- [Apple: NSLocationAlwaysAndWhenInUseUsageDescription](https://developer.apple.com/documentation/bundleresources/information-property-list/nslocationalwaysandwheninuseusagedescription)
- [Apple: App Store Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- [Apple: iPhone Vibration Camera Damage Warning](https://support.apple.com/en-us/102175)
- [Apple: Requesting CarPlay Entitlements](https://developer.apple.com/documentation/carplay/requesting-carplay-entitlements)
- [Apple: MKDirections](https://developer.apple.com/documentation/mapkit/mkdirections)
- [Apple: Discover Streamlined Location Updates - WWDC23](https://developer.apple.com/videos/play/wwdc2023/10180/)
- [Apple: What's New in Location Authorization - WWDC24](https://developer.apple.com/videos/play/wwdc2024/10212/)
- [Apple: Go Further with MapKit - WWDC25](https://developer.apple.com/videos/play/wwdc2025/204/)

### Community and Developer Resources
- [Bumble Tech: iOS Location Tracking Caveats](https://medium.com/bumble-tech/ios-location-tracking-aac4e2323629)
- [Atomic Object: Handling Audio Sessions with Bluetooth in Swift](https://spin.atomicobject.com/bluetooth-audio-sessions-swift/)
- [Mehdi Samadi: Understanding AVAudioSession Routes](https://medium.com/@mehsamadi/understanding-avaudiosession-routes-on-ios-7718d934d0c0)
- [Notificare: Deep Dive into iOS Location Permission](https://notificare.com/blog/2023/05/19/deep-dive-into-ios-location-permission/)
- [Rangle: Optimizing iOS Location Services](https://rangle.io/blog/optimizing-ios-location-services)
- [Hacking with Swift: Common SwiftUI Mistakes](https://www.hackingwithswift.com/articles/224/common-swiftui-mistakes-and-how-to-fix-them)
- [iFixit: iPhone Camera Motorcycle Damage Investigation](https://www.ifixit.com/News/55673/iphone-smartphone-motorcycle-cameras-ois-focus-damage)
- [Scenic Motorcycle Navigation App](https://scenic.app/)
- [Apple Developer Forums: Offline Maps via MapKit](https://developer.apple.com/forums/thread/765857)
- [Apple Developer Forums: MKDirections Rate Limits](https://forums.developer.apple.com/thread/90152)
- [Apple Developer Forums: App Rejected for UIBackgroundModes](https://developer.apple.com/forums/thread/658732)
- [Apple Developer Forums: App Review - Background Audio Rejection](https://developer.apple.com/forums/thread/91872)
- [Google Developers: Optimize Power Consumption for Navigation SDK](https://developers.google.com/maps/documentation/navigation/ios-sdk/optimize-power)

---
*Pitfalls research for: iOS Motorcycle Navigation App (Nasqa Ride)*
*Researched: 2026-02-07*
