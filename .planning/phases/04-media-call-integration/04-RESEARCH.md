# Phase 4: Media & Call Integration - Research

**Researched:** 2026-02-09
**Domain:** System media playback control, now playing metadata, phone call detection/management, Bluetooth audio routing, glove-friendly UI
**Confidence:** MEDIUM

## Summary

Phase 4 adds two major features: (1) a Music screen with giant glove-friendly controls for play/pause, skip, volume, and now-playing display, and (2) a Calls Management screen with incoming call overlay, favorites/recents, and Siri-initiated calling. The codebase already has placeholder views (`MusicPlaceholderView`, `CallsPlaceholderView`), the `GloveButton` component with 60pt touch targets, and the `@Observable` service + environment injection pattern.

The primary technical challenge is that **iOS has no public API to control arbitrary third-party media apps (Spotify, YouTube Music, etc.) from within your own app**. `MPMusicPlayerController.systemMusicPlayer` only controls Apple Music. `MPRemoteCommandCenter` is for *receiving* commands, not sending them. The private `MediaRemote.framework` is not App Store safe. The proven approach used by Scenic (the leading motorcycle nav app) is to use `MPMusicPlayerController.systemMusicPlayer` for Apple Music control and metadata, while providing Apple Shortcuts integration for controlling other media apps. For call management, **iOS does not expose the system call log or favorite contacts** to third-party apps. `CXCallObserver` *can* detect cellular call state changes (incoming, connected, ended), but the app must maintain its own favorites list and cannot read system call history.

**Primary recommendation:** Use `MPMusicPlayerController.systemMusicPlayer` for Apple Music playback control and `nowPlayingItem` metadata. Wrap `MPVolumeView` via `UIViewRepresentable` for system volume control. Use `CXCallObserver` for call state detection and overlay display. Use `CNContactStore` for contact access with an in-app favorites system. Initiate calls via `tel:` URL scheme with `openURL`. Do NOT attempt to read system call history or system favorites -- these APIs do not exist.

## Standard Stack

The established libraries/tools for this domain:

### Core
| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| MediaPlayer (MPMusicPlayerController) | Built-in | Control Apple Music playback (play/pause/skip), get now playing item | Only public API for system music player control; provides title, artist, artwork |
| MediaPlayer (MPVolumeView) | Built-in | System volume slider control | Only sanctioned way to adjust system volume; renders native volume slider |
| CallKit (CXCallObserver) | Built-in | Detect incoming/outgoing/ended phone calls | Observes all call state changes including cellular calls; no entitlement needed |
| Contacts (CNContactStore) | Built-in | Fetch user contacts for favorites/quick-dial | Standard framework for contact access; replaces deprecated AddressBook |
| MusicKit (SystemMusicPlayer) | Built-in, iOS 15+ | Modern alternative to MPMusicPlayerController for Apple Music | Provides @Observable-friendly state, queue management; requires Apple Music subscription authorization |

### Supporting
| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| AVFoundation (AVAudioSession) | Built-in | Monitor audio route changes (Bluetooth connected/disconnected) | Detecting Bluetooth helmet headset availability for call audio routing |
| UIKit (UIApplication.openURL) | Built-in | Initiate phone calls via `tel:` URL scheme | When user taps a contact to call; shows system confirmation dialog |

### Alternatives Considered
| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| MPMusicPlayerController | MusicKit SystemMusicPlayer | MusicKit is newer (iOS 15+) with better Swift API, but requires Apple Music subscription authorization prompt. MPMusicPlayerController works without subscription for basic playback control. Recommend MPMusicPlayerController for simplicity since we only need play/pause/skip/nowPlaying. |
| In-app favorites | System favorites API | System favorites are NOT accessible via public API. Favorites are stored in the Phone app, not in the Contacts framework. Must implement custom favorites. |
| CXCallObserver | CTCallCenter (deprecated) | CTCallCenter deprecated in iOS 10. CXCallObserver is the replacement. |
| Apple Shortcuts for multi-app media | Direct Spotify/YouTube SDK | Each SDK adds complexity and dependencies. Shortcuts approach works with ANY media app universally. However, Shortcuts integration adds user setup friction. |

**Installation:**
```bash
# No new dependencies required. All functionality uses built-in frameworks.
# Required frameworks: MediaPlayer, CallKit, Contacts, AVFoundation
```

## Architecture Patterns

### Recommended Project Structure
```
NasqaRide/
  Features/
    Music/                         # Replaces Placeholder/MusicPlaceholderView.swift
      MusicView.swift              # Main music screen with glove-friendly controls
      MusicViewModel.swift         # Drives music screen state, wraps MPMusicPlayerController
      VolumeSliderView.swift       # UIViewRepresentable wrapper for MPVolumeView
    Calls/                         # Replaces Placeholder/CallsPlaceholderView.swift
      CallsView.swift              # Contacts list with favorites and recent calls
      CallsViewModel.swift         # Drives calls screen state, manages favorites
      IncomingCallOverlay.swift    # Full-screen overlay for incoming calls
  Models/
    FavoriteContact.swift          # Codable model for user-favorited contacts
    RecentCall.swift               # Codable model for app-tracked call history
  Services/
    MediaPlaybackService.swift     # @Observable wrapper around MPMusicPlayerController.systemMusicPlayer
    CallObserverService.swift      # @Observable wrapper around CXCallObserver
    ContactsService.swift          # @Observable wrapper around CNContactStore
```

### Pattern 1: MediaPlaybackService as @Observable Wrapper
**What:** Wrap `MPMusicPlayerController.systemMusicPlayer` in an `@Observable` service that exposes reactive state for now-playing info, playback state, and control methods.
**When to use:** Music screen needs reactive UI updates when track changes or playback state changes.
**Example:**
```swift
// Source: MPMusicPlayerController documentation + existing @Observable service pattern
import MediaPlayer

@Observable
@MainActor
class MediaPlaybackService {
    // Now playing state
    var trackTitle: String = ""
    var artistName: String = ""
    var artworkImage: UIImage?
    var isPlaying: Bool = false

    private let player = MPMusicPlayerController.systemMusicPlayer

    init() {
        // Register for now playing item change notifications
        NotificationCenter.default.addObserver(
            forName: .MPMusicPlayerControllerNowPlayingItemDidChange,
            object: player,
            queue: .main
        ) { [weak self] _ in
            self?.updateNowPlaying()
        }

        NotificationCenter.default.addObserver(
            forName: .MPMusicPlayerControllerPlaybackStateDidChange,
            object: player,
            queue: .main
        ) { [weak self] _ in
            self?.updatePlaybackState()
        }

        player.beginGeneratingPlaybackNotifications()
        updateNowPlaying()
        updatePlaybackState()
    }

    deinit {
        player.endGeneratingPlaybackNotifications()
    }

    // MARK: - Controls

    func togglePlayPause() {
        if player.playbackState == .playing {
            player.pause()
        } else {
            player.play()
        }
    }

    func skipToNext() {
        player.skipToNextItem()
    }

    func skipToPrevious() {
        player.skipToPreviousItem()
    }

    // MARK: - State Updates

    private func updateNowPlaying() {
        guard let item = player.nowPlayingItem else {
            trackTitle = "No Music Playing"
            artistName = ""
            artworkImage = nil
            return
        }
        trackTitle = item.title ?? "Unknown"
        artistName = item.artist ?? "Unknown Artist"
        artworkImage = item.artwork?.image(at: CGSize(width: 200, height: 200))
    }

    private func updatePlaybackState() {
        isPlaying = player.playbackState == .playing
    }
}
```

### Pattern 2: MPVolumeView in SwiftUI via UIViewRepresentable
**What:** Wrap the system `MPVolumeView` volume slider in a SwiftUI-compatible view.
**When to use:** Volume control on the Music screen.
**Example:**
```swift
// Source: MPVolumeView documentation + UIViewRepresentable pattern
import MediaPlayer
import SwiftUI

struct SystemVolumeSlider: UIViewRepresentable {
    func makeUIView(context: Context) -> MPVolumeView {
        let volumeView = MPVolumeView(frame: .zero)
        volumeView.showsVolumeSlider = true
        volumeView.showsRouteButton = false
        // Style the slider for glove-friendly interaction
        volumeView.tintColor = .systemBlue
        return volumeView
    }

    func updateUIView(_ uiView: MPVolumeView, context: Context) {}
}
```

### Pattern 3: CXCallObserver for Call State Detection
**What:** Use `CXCallObserver` to detect incoming, connected, and ended phone calls (including cellular).
**When to use:** Displaying the incoming call overlay and tracking active call state.
**Example:**
```swift
// Source: CallKit CXCallObserver documentation
import CallKit

@Observable
@MainActor
class CallObserverService: NSObject, CXCallObserverDelegate {
    var hasActiveCall: Bool = false
    var hasIncomingCall: Bool = false
    var callerInfo: String = ""

    private let callObserver = CXCallObserver()

    override init() {
        super.init()
        callObserver.setDelegate(self, queue: .main)
    }

    // MARK: - CXCallObserverDelegate

    nonisolated func callObserver(_ callObserver: CXCallObserver, callChanged call: CXCall) {
        Task { @MainActor in
            if call.hasEnded {
                hasActiveCall = false
                hasIncomingCall = false
                callerInfo = ""
            } else if !call.isOutgoing && !call.hasConnected && !call.hasEnded {
                // Incoming call ringing
                hasIncomingCall = true
            } else if call.hasConnected {
                hasActiveCall = true
                hasIncomingCall = false
            }
        }
    }
}
```

### Pattern 4: In-App Favorites with CNContactStore
**What:** Use the Contacts framework to fetch contacts and maintain an app-local favorites list persisted as JSON.
**When to use:** Calls Management screen favorites and contact display.
**Example:**
```swift
// Source: Contacts framework documentation
import Contacts

@Observable
@MainActor
class ContactsService {
    var favoriteContactIDs: [String] = [] // CNContact.identifier values
    var favoriteContacts: [CNContact] = []

    private let store = CNContactStore()

    func requestAccess() async -> Bool {
        do {
            return try await store.requestAccess(for: .contacts)
        } catch {
            return false
        }
    }

    func fetchContact(identifier: String) -> CNContact? {
        let keys: [CNKeyDescriptor] = [
            CNContactGivenNameKey as CNKeyDescriptor,
            CNContactFamilyNameKey as CNKeyDescriptor,
            CNContactPhoneNumbersKey as CNKeyDescriptor,
            CNContactThumbnailImageDataKey as CNKeyDescriptor,
        ]
        return try? store.unifiedContact(withIdentifier: identifier, keysToFetch: keys)
    }

    func initiateCall(phoneNumber: String) {
        let cleaned = phoneNumber.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()
        guard let url = URL(string: "tel:\(cleaned)") else { return }
        UIApplication.shared.open(url)
    }
}
```

### Pattern 5: Incoming Call Overlay
**What:** A full-screen overlay that appears on ANY screen when an incoming call is detected, with giant Accept/Reject buttons.
**When to use:** When `CallObserverService.hasIncomingCall` becomes true.
**Example:**
```swift
// Source: Existing ZStack overlay pattern from MainTabView + GloveButton pattern
struct IncomingCallOverlay: View {
    let callerName: String
    let onAccept: () -> Void
    let onReject: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.7)
                .ignoresSafeArea()

            VStack(spacing: 32) {
                Text(callerName)
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundStyle(.white)

                Text("Incoming Call")
                    .font(.title2)
                    .foregroundStyle(.white.opacity(0.8))

                HStack(spacing: 48) {
                    // Reject button
                    GloveButton(action: onReject) {
                        Image(systemName: "phone.down.fill")
                            .font(.system(size: 40))
                            .foregroundStyle(.white)
                    }
                    .frame(width: 100, height: 100)
                    .background(Color.red, in: Circle())

                    // Accept button
                    GloveButton(action: onAccept) {
                        Image(systemName: "phone.fill")
                            .font(.system(size: 40))
                            .foregroundStyle(.white)
                    }
                    .frame(width: 100, height: 100)
                    .background(Color.green, in: Circle())
                }
            }
        }
    }
}
```

### Anti-Patterns to Avoid
- **Using private MediaRemote.framework:** Will get app rejected from App Store. There is no public API to control arbitrary third-party media apps.
- **Trying to read system call history:** No public API exists. iOS does not expose the call log to third-party apps.
- **Trying to read system favorite contacts:** Favorites are stored in the Phone app, not the Contacts framework. Implement your own favorites.
- **Setting up your own AVAudioSession for media control:** The app uses `usesApplicationAudioSession = false` for voice navigation. Do NOT activate a `.playback` audio session, as it would interfere with the currently playing media app. The `systemMusicPlayer` handles audio sessions automatically.
- **Using MusicKit without understanding the subscription gate:** MusicKit's `SystemMusicPlayer` requires Apple Music authorization, which prompts the user. `MPMusicPlayerController.systemMusicPlayer` does not require this for basic play/pause/skip.
- **Blocking the main thread during contact fetches:** CNContactStore operations can be slow with large contact lists. Always fetch on a background task.

## Don't Hand-Roll

Problems that look simple but have existing solutions:

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| System volume control | Custom volume slider with AVAudioSession | `MPVolumeView` via UIViewRepresentable | Only Apple-sanctioned way to control system volume; custom approaches may cause App Store rejection |
| Now playing metadata for Apple Music | Polling or timer-based checks | `MPMusicPlayerControllerNowPlayingItemDidChange` notification | Notification-based is efficient and immediate; polling wastes CPU |
| Phone call initiation | Custom VoIP/SIP implementation | `tel:` URL scheme via `UIApplication.shared.open()` | System handles the call UI, confirmation dialog, and Bluetooth routing |
| Contact picker UI | Custom contact list from scratch | `CNContactPickerViewController` (for initial setup) | System contact picker handles permissions, search, groups |
| Call state detection | Background polling or timer | `CXCallObserver` with delegate | Event-driven, battery efficient, works in background |
| Bluetooth audio route management | Manual AVAudioSession route configuration | System handles automatically | When `usesApplicationAudioSession = false`, the system manages audio routing including Bluetooth for both voice nav and calls |

**Key insight:** The app should NOT manage its own audio session for media control. With `usesApplicationAudioSession = false` already set for voice navigation, the system handles all audio routing. The `systemMusicPlayer` operates independently of the app's audio session. Phone calls automatically route through the system's audio handling including Bluetooth.

## Common Pitfalls

### Pitfall 1: MPMusicPlayerController Only Works with Apple Music
**What goes wrong:** Developer assumes `systemMusicPlayer.play()` / `.pause()` controls whatever is currently playing (Spotify, YouTube Music, etc.), but it only controls Apple Music.
**Why it happens:** The API name "systemMusicPlayer" suggests system-wide control, but it specifically means "the system's Music app player."
**How to avoid:** Clearly document in the UI that built-in controls work with Apple Music. For other apps, provide guidance on using Control Center or integrate Apple Shortcuts for multi-app support as a future enhancement.
**Warning signs:** Controls work when Apple Music is playing but do nothing when Spotify is active.

### Pitfall 2: nowPlayingItem Returns nil When No Apple Music Playing
**What goes wrong:** The app shows "No Music Playing" even though Spotify/Podcasts are actively playing audio.
**Why it happens:** `MPMusicPlayerController.systemMusicPlayer.nowPlayingItem` only returns data for the Apple Music player, not for third-party apps. There is no public API to read now-playing metadata from other apps on iOS.
**How to avoid:** Design the UI to gracefully handle nil nowPlayingItem. Show "Apple Music not active" or similar messaging. Consider showing a "Now Playing" widget that links to Control Center for metadata from other apps.
**Warning signs:** Now playing display is always empty for users who use Spotify.

### Pitfall 3: Forgetting beginGeneratingPlaybackNotifications()
**What goes wrong:** Notifications for now-playing item changes and playback state changes never fire.
**Why it happens:** `MPMusicPlayerController` requires explicit opt-in to notification generation via `beginGeneratingPlaybackNotifications()`.
**How to avoid:** Call `beginGeneratingPlaybackNotifications()` in service init, `endGeneratingPlaybackNotifications()` in deinit.
**Warning signs:** Now playing info only updates on manual refresh, not automatically.

### Pitfall 4: CXCallObserver Delegate Not Called
**What goes wrong:** Call state changes are not detected.
**Why it happens:** The `CXCallObserver` instance is deallocated because nothing holds a strong reference to it, or the delegate is not set correctly.
**How to avoid:** Store the `CXCallObserver` as a property of a long-lived service (injected via environment). Set the delegate immediately in init.
**Warning signs:** Incoming calls are never detected despite CXCallObserver being configured.

### Pitfall 5: Contact Access Denied Without Graceful Fallback
**What goes wrong:** App crashes or shows empty contact list without explanation.
**Why it happens:** User denies contacts permission, and the app doesn't handle the denial.
**How to avoid:** Check `CNContactStore.authorizationStatus(for: .contacts)` before fetching. Show a clear message with a button to open Settings if denied. The Calls screen should still function (manual number entry, Siri) even without contact access.
**Warning signs:** Works in development (permissions granted) but fails for users who deny access.

### Pitfall 6: MPVolumeView Not Responding to Touches in SwiftUI
**What goes wrong:** The volume slider renders but doesn't respond to touch gestures.
**Why it happens:** SwiftUI's gesture system can intercept touches before they reach the UIKit MPVolumeView. Also, the view may have zero frame size.
**How to avoid:** Give the MPVolumeView explicit frame dimensions. Ensure it's not behind any SwiftUI gesture recognizers. Test on a real device (volume slider does nothing in Simulator).
**Warning signs:** Volume slider visible but non-interactive.

### Pitfall 7: Incoming Call Overlay Blocks Map Interaction
**What goes wrong:** The incoming call overlay covers the entire screen including the map, and the user cannot see navigation while deciding to accept/reject.
**Why it happens:** Overlay uses full-screen opaque background.
**How to avoid:** Use semi-transparent background (e.g., `Color.black.opacity(0.7)`) so the map remains partially visible behind the overlay. Keep the overlay compact -- caller info and two large buttons at the bottom half of the screen.
**Warning signs:** User complaints about losing navigation context during incoming calls.

### Pitfall 8: Audio Session Conflict with Voice Navigation
**What goes wrong:** Playing music or controlling media interrupts voice navigation prompts, or voice prompts stop music permanently.
**Why it happens:** App tries to manage its own audio session for media control.
**How to avoid:** The app already uses `usesApplicationAudioSession = false` for AVSpeechSynthesizer, which means the system manages audio ducking automatically. Do NOT create or activate any AVAudioSession for media control. The `systemMusicPlayer` handles its own audio session. Voice prompts will automatically duck music and restore it.
**Warning signs:** Music stops when a navigation prompt plays and never resumes.

## Code Examples

Verified patterns from official sources and existing codebase:

### Music Screen Layout with Glove-Friendly Controls
```swift
// Source: Existing GloveButton pattern + NasqaTheme constants
struct MusicView: View {
    @Environment(MediaPlaybackService.self) private var mediaService

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            // Now Playing Info
            VStack(spacing: 8) {
                if let artwork = mediaService.artworkImage {
                    Image(uiImage: artwork)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 200, height: 200)
                        .cornerRadius(16)
                }

                Text(mediaService.trackTitle)
                    .font(.title)
                    .fontWeight(.bold)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)

                Text(mediaService.artistName)
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            // Transport Controls - extra large for gloves
            HStack(spacing: 32) {
                GloveButton(action: { mediaService.skipToPrevious() }) {
                    Image(systemName: "backward.fill")
                        .font(.system(size: 36))
                }

                GloveButton(action: { mediaService.togglePlayPause() }) {
                    Image(systemName: mediaService.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 48))
                }

                GloveButton(action: { mediaService.skipToNext() }) {
                    Image(systemName: "forward.fill")
                        .font(.system(size: 36))
                }
            }

            // Volume Slider - tall for glove interaction
            SystemVolumeSlider()
                .frame(height: 60)
                .padding(.horizontal, NasqaTheme.screenEdgeMargin)

            Spacer()
        }
        .padding(NasqaTheme.screenEdgeMargin)
    }
}
```

### Initiating a Phone Call
```swift
// Source: Apple URL Scheme documentation
@Environment(\.openURL) private var openURL

func callContact(_ contact: CNContact) {
    guard let phoneNumber = contact.phoneNumbers.first?.value.stringValue else { return }
    let cleaned = phoneNumber.components(
        separatedBy: CharacterSet.decimalDigits.inverted
    ).joined()
    if let url = URL(string: "tel:\(cleaned)") {
        openURL(url)
    }
}
```

### Favorite Contacts Persistence
```swift
// Source: Existing JSON persistence pattern from CachedRoute/RecordedRide
struct FavoriteContact: Codable, Identifiable {
    let id: String // CNContact.identifier
    var displayName: String
    var phoneNumber: String
}

// Persist favorites to documents directory
private var favoritesURL: URL {
    FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("favorite_contacts.json")
}

func saveFavorites(_ favorites: [FavoriteContact]) {
    guard let data = try? JSONEncoder().encode(favorites) else { return }
    try? data.write(to: favoritesURL, options: .atomic)
}

func loadFavorites() -> [FavoriteContact] {
    guard let data = try? Data(contentsOf: favoritesURL),
          let favorites = try? JSONDecoder().decode([FavoriteContact].self, from: data) else {
        return []
    }
    return favorites
}
```

### Registering the Incoming Call Overlay in MainTabView
```swift
// Source: Existing ZStack overlay pattern from MainTabView
// In MainTabView.swift, add overlay at the highest z-index:
ZStack {
    // ... existing screen switching and edge swipe zones ...

    // Incoming call overlay (highest priority, all screens)
    if callObserverService.hasIncomingCall {
        IncomingCallOverlay(
            callerName: callObserverService.callerInfo,
            onAccept: { /* System handles call acceptance */ },
            onReject: { /* System handles call rejection */ }
        )
        .zIndex(100)
    }

    // Active call status indicator (non-blocking)
    if callObserverService.hasActiveCall {
        VStack {
            ActiveCallBanner()
            Spacer()
        }
        .zIndex(50)
    }
}
```

### Audio Route Change Monitoring
```swift
// Source: AVAudioSession documentation
import AVFoundation

// Monitor for Bluetooth connection/disconnection
NotificationCenter.default.addObserver(
    forName: AVAudioSession.routeChangeNotification,
    object: nil,
    queue: .main
) { notification in
    guard let reason = notification.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt,
          let routeChangeReason = AVAudioSession.RouteChangeReason(rawValue: reason) else { return }

    switch routeChangeReason {
    case .newDeviceAvailable:
        // Bluetooth headset connected
        let currentRoute = AVAudioSession.sharedInstance().currentRoute
        let hasBluetoothOutput = currentRoute.outputs.contains {
            $0.portType == .bluetoothA2DP || $0.portType == .bluetoothHFP
        }
        // Update UI to show Bluetooth status
    case .oldDeviceUnavailable:
        // Bluetooth headset disconnected
        break
    default:
        break
    }
}
```

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| CTCallCenter (CoreTelephony) | CXCallObserver (CallKit) | iOS 10 (2016) | CTCallCenter deprecated; CXCallObserver detects all call types |
| MPMusicPlayerController only | MusicKit SystemMusicPlayer | iOS 15 (2021) | MusicKit provides Swift-native API with @Published state; but requires Apple Music authorization |
| UIApplication.beginReceivingRemoteControlEvents | MPRemoteCommandCenter | iOS 7.1 (2014) | Command center approach is more granular and doesn't require first responder chain |
| Manual AVAudioSession management for media | usesApplicationAudioSession = false | Ongoing | System manages audio routing; app doesn't need to activate/deactivate sessions |
| AddressBook framework | Contacts framework (CNContactStore) | iOS 9 (2015) | Modern Contacts framework with predicates, key-based fetching, unified contacts |
| iPodMusicPlayer | systemMusicPlayer | iOS 8 (2014) | iPodMusicPlayer deprecated; systemMusicPlayer is the replacement |

**Deprecated/outdated:**
- `CTCallCenter` (CoreTelephony): Deprecated iOS 10. Use `CXCallObserver` from CallKit.
- `iPodMusicPlayer`: Deprecated. Use `systemMusicPlayer`.
- `ABAddressBookRef` (AddressBook): Deprecated iOS 9. Use `CNContactStore`.
- `UIApplication.beginReceivingRemoteControlEvents()`: Superseded by `MPRemoteCommandCenter` for iOS 7.1+.

## Open Questions

Things that couldn't be fully resolved:

1. **CXCallObserver and Incoming Call Caller ID**
   - What we know: `CXCallObserver` reports call state changes (incoming, connected, ended) via `CXCall` objects. The `CXCall` object has `isOutgoing`, `hasConnected`, `hasEnded`, `isOnHold` properties.
   - What's unclear: `CXCall` does NOT expose the caller's phone number or name for cellular calls. This information is only available for VoIP calls using `CXProvider`. For cellular calls, the system shows the native incoming call UI. The app cannot programmatically know WHO is calling.
   - Recommendation: The incoming call overlay should display "Incoming Call" without caller identification for cellular calls. The overlay's primary value is the giant glove-friendly accept/reject buttons, not caller ID. If the system's native call UI appears (which it will for cellular calls), the overlay may be redundant. Consider: the overlay is most useful as a complementary UI that appears when the app is in the foreground, providing glove-friendly controls alongside the system call UI.

2. **System Call UI vs. App Overlay Conflict**
   - What we know: iOS shows its own incoming call UI (full-screen or banner depending on settings). The app cannot suppress this.
   - What's unclear: Whether the app's overlay will be visible alongside or underneath the system's call UI. If the user has "Banner" style notifications for calls, the app remains visible and the overlay would work. If "Full Screen" style, the system UI takes over.
   - Recommendation: Design the overlay to work as a complement, not a replacement. When a call is detected, the overlay appears. If the system's UI takes over the screen, the overlay is hidden naturally. Focus the overlay on call-in-progress status (showing "On Call" banner) rather than accept/reject, since the system handles that.

3. **Controlling Non-Apple-Music Media Apps**
   - What we know: No public API exists. Scenic uses Apple Shortcuts. The private MediaRemote framework is not App Store safe.
   - What's unclear: Whether Apple will ever provide a public API for this (Feedback Assistant request FB17228659 exists).
   - Recommendation: Phase 4 should implement Apple Music controls via `MPMusicPlayerController.systemMusicPlayer`. Document clearly in the UI that controls work with Apple Music. Consider a Phase 5 enhancement for Apple Shortcuts integration for other media apps, following Scenic's approach.

4. **MPMusicPlayerController.systemMusicPlayer and Apple Music Subscription**
   - What we know: `systemMusicPlayer` controls the Music app's state. Basic playback control (play/pause/skip on existing queue) works without a subscription. Queuing new songs requires Apple Music subscription.
   - What's unclear: Whether `nowPlayingItem` returns data for locally-stored music (not Apple Music subscription content).
   - Recommendation: Test with both Apple Music subscriber and non-subscriber accounts. `nowPlayingItem` should work for any music in the Music app library (including purchased/local files). Controls should work regardless of subscription status.

5. **Recent Calls List**
   - What we know: iOS does not expose the system call log to third-party apps. There is no public API to read call history.
   - What's unclear: N/A -- this is a confirmed limitation.
   - Recommendation: Implement an app-local recent calls list. Track calls initiated from within the app (using the tel: URL scheme) and calls detected by CXCallObserver. Store these in JSON, following the existing persistence pattern. This won't include calls made from outside the app, but it provides useful context for the user's riding-related calls.

## Sources

### Primary (HIGH confidence)
- [MPMusicPlayerController documentation](https://developer.apple.com/documentation/mediaplayer/mpmusicplayercontroller) -- systemMusicPlayer, nowPlayingItem, playback control methods
- [CXCallObserver documentation](https://developer.apple.com/documentation/callkit/cxcallobserver) -- call detection, CXCallObserverDelegate
- [CNContactStore documentation](https://developer.apple.com/documentation/contacts/cncontactstore) -- contact fetching, permission handling
- [MPVolumeView documentation](https://developer.apple.com/documentation/mediaplayer/mpvolumeview) -- system volume control
- [AVAudioSession.routeChangeNotification](https://developer.apple.com/documentation/avfoundation/avaudiosession/responding_to_audio_session_route_changes) -- Bluetooth audio route monitoring
- [WWDC22: Explore media metadata publishing and playback interactions](https://developer.apple.com/videos/play/wwdc2022/110338/) -- MPNowPlayingSession, MPRemoteCommandCenter patterns
- [Apple URL Schemes: Phone Links](https://developer.apple.com/library/archive/featuredarticles/iPhoneURLScheme_Reference/PhoneLinks/PhoneLinks.html) -- tel: URL scheme for phone calls

### Secondary (MEDIUM confidence)
- [Scenic: Control Music Playback for all media apps](https://scenic.app/help/control-music-playback-for-all-media-apps-not-just-apple-music/) -- Apple Shortcuts approach for multi-app media control
- [OnePage CRM: Detecting a call with CallKit](https://developer.onepagecrm.com/blog/ios-detect-call/) -- CXCallObserver detects cellular calls, practical implementation
- [Manikanta Sirumalla: Native Volume Controls in SwiftUI](https://medium.com/@manikantasirumalla5/how-to-implement-native-volume-controls-and-airplay-button-in-swiftui-eaa04000b76f) -- MPVolumeView UIViewRepresentable pattern
- [Apple Developer Forums: Favorite contacts](https://developer.apple.com/forums/thread/70968) -- Confirms favorites not accessible via Contacts framework
- [Mehdi Samadi: Understanding AVAudioSession Routes](https://medium.com/@mehsamadi/understanding-avaudiosession-routes-on-ios-7718d934d0c0) -- A2DP vs HFP Bluetooth profiles

### Tertiary (LOW confidence)
- [FB17228659: Public API request for now playing information](https://github.com/feedback-assistant/reports/issues/637) -- Community requesting public API for cross-app now-playing; confirms no public API exists
- [iOS-Media-Control-Observing](https://github.com/chrszlz/iOS-Media-Control-Observing) -- Shows private API patterns for media control observing; NOT recommended for production
- Existing codebase patterns: VoiceNavigationService (usesApplicationAudioSession = false), GloveButton, MainTabView overlay architecture

## Metadata

**Confidence breakdown:**
- Music playback control (Apple Music): HIGH -- MPMusicPlayerController.systemMusicPlayer is well-documented, mature API
- Music playback control (third-party apps): LOW -- No public API exists; confirmed limitation
- Now playing metadata (Apple Music): HIGH -- nowPlayingItem and notifications are well-documented
- Now playing metadata (third-party apps): LOW -- Cannot read other apps' now playing info via public API
- Volume control: HIGH -- MPVolumeView is the standard, well-documented approach
- Call detection: MEDIUM -- CXCallObserver works for cellular calls (confirmed by multiple sources), but caller ID is not available for cellular calls
- Contact access: HIGH -- CNContactStore is well-documented, mature framework
- Favorite contacts (system): HIGH (negative finding) -- Confirmed not accessible via public API
- Call history (system): HIGH (negative finding) -- Confirmed not accessible via public API
- Incoming call overlay: MEDIUM -- Architectural pattern is straightforward, but interaction with system call UI needs on-device testing
- Audio session coexistence: HIGH -- usesApplicationAudioSession = false pattern already working in codebase

**Research date:** 2026-02-09
**Valid until:** 2026-03-09 (stable domain; MediaPlayer and CallKit APIs are mature)
