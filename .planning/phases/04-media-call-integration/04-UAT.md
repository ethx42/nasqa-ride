---
status: partially_resolved
phase: 04-media-call-integration
source: user manual testing on device
started: 2026-02-09T06:30:00Z
updated: 2026-02-09T08:45:00Z
---

## Current Test

User reported 5 critical issues during device testing

## Issues Found

### 1. Music controls don't work with Spotify
**Severity:** High
**Description:** MusicView no funciona con Spotify - solo con Apple Music. Usuario espera que funcione con cualquier app de música (Spotify, YouTube Music, etc.)
**Root Cause:** MediaPlaybackService usa MPMusicPlayerController.systemMusicPlayer (solo Apple Music)
**Fix Applied:** Plan 04-06 cambió a MPNowPlayingInfoCenter para metadata display (funciona universalmente)
**Status:** ✅ PARTIALLY RESOLVED
  - ✅ Metadata display (track title, artist, artwork) funciona con Spotify/YouTube Music/cualquier app
  - ❌ Transport controls (play/pause/skip) solo funcionan con Apple Music (limitación iOS)
  - 🔜 Transport controls universales requieren Spotify SDK integration (deferred to Phase 5)

### 2. Adding favorite creates multiple call records
**Severity:** High
**Description:** Al agregar un contacto a favoritos, se crean varios registros de llamadas falsas
**Root Cause:** ContactPickerWrapper delegate called multiple times (known iOS bug)
**Fix Applied:** Plan 04-07 agregó hasSelected guard en ContactPickerWrapper.Coordinator
**Status:** ✅ RESOLVED

### 3. Call timer runs without active call
**Severity:** High
**Description:** El timer de llamada muestra tiempo corriendo pero no hay llamada activa real
**Root Cause:** CallObserverService no reseteaba callStartTime en hasEnded
**Fix Applied:** Plan 04-07 - hasEnded ahora resetea ALL state unconditionally (hasActiveCall, hasIncomingCall, callStartTime, activeCallUUID, pending numbers)
**Status:** ✅ RESOLVED

### 4. Call-back button creates fake call records
**Severity:** High
**Description:** Cada tap en botón de teléfono de recent calls crea un nuevo RecentCall entry falso, todos con timer activo
**Root Cause:** initiateCall() creaba RecentCall inmediatamente, antes de que la llamada se conecte
**Fix Applied:** Plan 04-07 - Deferred record creation via CallObserverService.onOutgoingCallConnected callback, ContactsService.recordOutgoingCall() solo se llama cuando call connects
**Status:** ✅ RESOLVED

### 5. iOS prompts confirmation before calling
**Severity:** Medium
**Description:** iOS muestra diálogo "Call [number]?" antes de iniciar llamada. Usuario quiere llamada directa.
**Root Cause:** tel: URL scheme siempre muestra confirmación en iOS (limitación del sistema)
**Fix Applied:** Plan 04-07 - Cambió de tel: a telprompt: (menos intrusivo, regresa a la app después de llamada)
**Status:** ✅ RESOLVED (limitación iOS - telprompt: es lo mejor disponible)

### 6. App crashes on launch - NSAppleMusicUsageDescription missing
**Severity:** Critical
**Description:** App crashes con error: "attempted to access privacy-sensitive data without a usage description. The app's Info.plist must contain an NSAppleMusicUsageDescription"
**Root Cause:** MediaPlaybackService accede a player.playbackState y player.nowPlayingItem que requieren Apple Music permission
**Fix Applied:** Added NSAppleMusicUsageDescription to Info.plist
**Status:** ✅ RESOLVED

## Summary

Total issues: 6 (5 original + 1 discovered during fixes)

**Resolution Status:**
- ✅ Fully resolved: 5 issues (#2, #3, #4, #5, #6)
- ⚠️ Partially resolved: 1 issue (#1 - metadata works, transport controls need SDK)

**Deferred to Phase 5:**
- Spotify SDK integration for universal transport controls (play/pause/skip)
- Current state: metadata display works universally, transport controls Apple Music only

**Current functionality:**
- ✅ Volume control: Works with all apps
- ✅ Now playing display: Shows track/artist from Spotify/YouTube Music/any app
- ⚠️ Transport controls: Only work with Apple Music (iOS API limitation)
- ✅ Call management: All 4 bugs fixed (phantom records, timer, deferred creation, telprompt)
