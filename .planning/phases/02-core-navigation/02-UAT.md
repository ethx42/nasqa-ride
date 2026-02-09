# Phase 2: Core Navigation - User Acceptance Testing

**Goal**: User can search for a destination, follow a calculated route with voice turn-by-turn directions, and navigate offline in areas without cellular connectivity

**Started**: 2026-02-09
**Status**: In Progress

---

## Test Results

### Test 1: Search for Destination ⏳ PENDING
**Feature**: Destination search with autocomplete (Plan 02-02, 02-03)
**Expected**: User can tap search button, type a destination, see autocomplete suggestions with 60pt+ rows, tap a result to select it, and see the search modal dismiss automatically

**Result**:

---

### Test 2: Route Display ⏳ PENDING
**Feature**: Route polyline on map (Plan 02-03)
**Expected**: After selecting a destination, user sees a colored route line drawn on the map from current location to destination, with a marker at the destination

**Result**:

---

### Test 3: Route Preview ⏳ PENDING
**Feature**: Route preview with distance/ETA (Plan 02-03)
**Expected**: User sees a route preview overlay showing destination name, total distance, estimated arrival time, and two buttons (Cancel and Start Navigation)

**Result**:

---

### Test 4: Start Navigation ⏳ PENDING
**Feature**: Navigation HUD with turn-by-turn display (Plan 02-03, 02-04)
**Expected**: When user taps "Start Navigation" button, preview disappears and navigation HUD appears showing next turn direction icon, distance to turn, remaining distance, and ETA

**Result**:

---

### Test 5: Voice Turn-by-Turn Directions ⏳ PENDING
**Feature**: AVSpeechSynthesizer voice prompts (Plan 02-02, 02-04)
**Expected**: App announces "Navigation started" followed by first instruction when navigation starts. As user moves along route, app announces turn directions at appropriate distances before each maneuver.

**Result**:

---

### Test 6: Music Audio Ducking ⏳ PENDING
**Feature**: System-managed audio ducking (Plan 02-02)
**Expected**: If music is playing when navigation voice prompt occurs, music volume lowers automatically during the announcement and restores after

**Result**:

---

### Test 7: Off-Route Detection & Rerouting ⏳ PENDING
**Feature**: Automatic rerouting when going off-route (Plan 02-04)
**Expected**: If user deliberately goes off the calculated route (50m+ from polyline for 10+ seconds), app announces "Recalculating route" and displays a new route from current location to destination

**Result**:

---

### Test 8: Arrival Announcement ⏳ PENDING
**Feature**: Destination arrival detection (Plan 02-04)
**Expected**: When user reaches destination (within 50m of final waypoint), app announces "You have arrived at your destination" and navigation HUD disappears

**Result**:

---

### Test 9: Cancel Navigation ⏳ PENDING
**Feature**: Manual navigation cancellation (Plan 02-03, 02-04)
**Expected**: User can tap Cancel button at any time during navigation or route preview, and navigation stops, route polyline disappears, voice prompts stop, and map returns to idle state

**Result**:

---

### Test 10: Background Navigation ⏳ PENDING
**Feature**: Audio background mode for voice prompts (Plan 02-04)
**Expected**: When user backgrounds the app during active navigation (swipe up to home screen), voice prompts continue announcing turn directions without interruption

**Result**:

---

### Test 11: Download Route Tiles ⏳ PENDING
**Feature**: Offline map tile caching (Plan 02-05, 02-06)
**Expected**: In route preview screen, user sees a Download button. When tapped, a sheet appears showing download progress for map tiles along the route corridor. After download completes, cache size displays.

**Result**:

---

### Test 12: Offline Mode Toggle ⏳ PENDING
**Feature**: Switch between online/offline map rendering (Plan 02-06)
**Expected**: After downloading tiles, user sees an Offline toggle button in bottom-right corner. When toggled on, a yellow "Offline Mode" badge appears at top of screen and map switches to cached tile rendering

**Result**:

---

### Test 13: Offline Map Display ⏳ PENDING
**Feature**: MKMapView with cached tile overlay (Plan 02-05, 02-06)
**Expected**: With offline mode enabled, user can pan and zoom the map around downloaded route corridor and see cached tiles render without network requests

**Result**:

---

### Test 14: Offline Navigation ⏳ PENDING
**Feature**: Navigation with cached route data (Plan 02-05)
**Expected**: User can start navigation in offline mode (or lose cellular connectivity during navigation), and turn-by-turn directions, route display, and HUD continue working from cached route data

**Result**:

---

### Test 15: Edge Swipe Navigation ⏳ PENDING
**Feature**: Screen switching via edge gestures (Plan 02-07)
**Expected**: User can swipe from left edge (60pt zone) to navigate backward through screens (Music → Map), and swipe from right edge to navigate forward (Map → Music), without interfering with map pan/zoom

**Result**:

---

### Test 16: Draggable Page Indicator (Portrait) ⏳ PENDING
**Feature**: Repositionable page indicator pill (Plan 02-07)
**Expected**: In portrait orientation, user sees a collapsed pill indicator at bottom of screen. Tapping it expands to show all 5 screens with icons and labels. User can drag the handle 100+ pixels upward to snap pill to top of screen, or downward to snap back to bottom.

**Result**:

---

### Test 17: Draggable Page Indicator (Landscape) ⏳ PENDING
**Feature**: Orientation-adaptive page indicator (Plan 02-07)
**Expected**: When device rotates to landscape, pill appears on right edge (or left if previously repositioned). User can expand it, drag handle 100+ pixels to snap to opposite edge. Pill shows icons only (no text labels) in landscape for compact design.

**Result**:

---

### Test 18: Page Indicator Navigation ⏳ PENDING
**Feature**: Direct page selection via indicator (Plan 02-07)
**Expected**: When pill is expanded, user can tap any of the 5 screen icons to jump directly to that screen with smooth animation

**Result**:

---

### Test 19: Page Indicator iOS 26 Liquid Glass ⏳ PENDING
**Feature**: Liquid Glass visual effect (Plan 02-07)
**Expected**: On iOS 26+ devices, pill uses translucent glass effect with interactive touch highlighting. On iOS 25 and earlier, pill uses ultraThinMaterial fallback.

**Result**:

---

### Test 20: Page Indicator Glove-Friendly Sizing ⏳ PENDING
**Feature**: 60pt minimum touch targets (Plan 02-07)
**Expected**: All pill interactive elements (icons, handle) are easily tappable with thick motorcycle gloves without precision aiming

**Result**:

---

## Summary

**Tests Passed**: 0/20
**Tests Failed**: 0/20
**Tests Pending**: 20/20

**Issues Found**: None yet

---

## Issue Log

*Issues discovered during testing will be logged here with severity and root cause analysis*

---

*This UAT validates Phase 2 success criteria:*
1. ✓ Route calculation and display
2. ✓ Voice turn-by-turn directions with audio ducking
3. ✓ Off-route detection and automatic rerouting
4. ✓ Offline map tile caching and offline navigation
5. ✓ Background navigation persistence
