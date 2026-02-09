---
status: issues_found
phase: 04-media-call-integration
source: user manual testing on device
started: 2026-02-09T06:30:00Z
updated: 2026-02-09T06:30:00Z
---

## Current Test

User reported 5 critical issues during device testing

## Issues Found

### 1. Music controls don't work with Spotify
**Severity:** High
**Description:** MusicView no funciona con Spotify - solo con Apple Music. Usuario espera que funcione con cualquier app de música (Spotify, YouTube Music, etc.)
**Root Cause:** MediaPlaybackService usa MPMusicPlayerController.systemMusicPlayer (solo Apple Music)
**Fix:** Cambiar a MPRemoteCommandCenter + MPNowPlayingInfoCenter (funciona universalmente)

### 2. Adding favorite creates multiple call records
**Severity:** High
**Description:** Al agregar un contacto a favoritos, se crean varios registros de llamadas falsas
**Root Cause:** Posible bug en ContactPickerWrapper o addFavorite llamando a initiateCall
**Fix:** Revisar flujo de addFavorite - no debería crear RecentCall entries

### 3. Call timer runs without active call
**Severity:** High  
**Description:** El timer de llamada muestra tiempo corriendo pero no hay llamada activa real
**Root Cause:** CallObserverService no detecta correctamente call.hasEnded o no resetea callStartTime
**Fix:** Mejorar detección de fin de llamada en callObserver(_:callChanged:)

### 4. Call-back button creates fake call records
**Severity:** High
**Description:** Cada tap en botón de teléfono de recent calls crea un nuevo RecentCall entry falso, todos con timer activo
**Root Cause:** initiateCall() crea RecentCall inmediatamente, antes de que la llamada se conecte
**Fix:** Solo crear RecentCall cuando la llamada se conecta (integrar con CallObserverService)

### 5. iOS prompts confirmation before calling
**Severity:** Medium
**Description:** iOS muestra diálogo "Call [number]?" antes de iniciar llamada. Usuario quiere llamada directa.
**Root Cause:** tel: URL scheme siempre muestra confirmación en iOS (limitación del sistema)
**Fix:** Cambiar a telprompt: (menos intrusivo) o documentar como limitación iOS

## Summary

Total issues: 5
- High severity: 4
- Medium severity: 1

All issues block hands-free riding experience. Must fix before Phase 4 can be considered complete.
