# Phase 5: Polish & Hardening - Context

**Gathered:** 2026-02-09
**Status:** Ready for planning

<domain>
## Phase Boundary

Final polish for real-world motorcycle riding conditions. This phase delivers:
- **Screen lock mode** to prevent accidental touches while riding
- **Settings screen** for configuring all app preferences
- **High-contrast themes** optimized for sunlight readability
- **Dark mode** + **red-tinted night mode** for night riding
- **App information** section with version, legal, and feedback

**Scope:** Polish and harden existing features (Phases 1-4.1). No new capabilities.

</domain>

<decisions>
## Implementation Decisions

### Screen Lock Behavior

**Activation:**
- Both manual lock button + optional auto-lock by speed threshold
- Manual lock button located in bottom corner (with map style picker and recording button)
- Auto-lock disabled by default (user must configure threshold in settings)

**Unlock Gesture:**
- Long press anywhere on screen to unlock
- Show circular progress indicator while holding (visual feedback for duration)
- Haptic feedback on successful unlock (configurable in settings)

**Locked Screen Appearance:**
- Lock icon + dimmed screen (content still visible but dimmed)
- Disable ALL touch inputs except unlock gesture (maximum protection)

**Auto-lock/Auto-unlock:**
- Auto-unlock when speed drops to 0 (stopped at traffic lights)
- Lock state does NOT persist across app restarts (always start unlocked)

### Settings Organization

**Structure:**
- Grouped sections with headers (iOS Settings style)
- Groups: Navigation, Audio & Media, Display & Appearance, Screen Lock, Recording, Calls & Contacts, About

**Key Settings (User-Configurable):**
- Voice navigation volume (slider 0-100%, independent from system volume)
- Map style default (picker: Standard, Satellite, Hybrid, Offline)
- Auto-lock speed threshold (number input in km/h or mph)
- Dark mode (follows iOS system setting always)
- High-contrast mode (manual toggle + auto-detect brightness option)
- Haptic feedback for lock/unlock (on/off toggle)

**Reset Behavior:**
- "Reset All Settings" with confirmation dialog + immediate reset (no app restart required)

### Theme & Visibility

**High-Contrast Mode:**
- Manual toggle in settings (user can enable/disable)
- Auto-detect brightness option (activates when bright ambient light detected)
- Both manual + auto can coexist (user chooses behavior)

**Dark Mode:**
- Always follow iOS system dark mode setting (no independent toggle)
- Standard dark theme for dark mode

**Night Mode:**
- Separate red-tinted night mode (preserves night vision)
- Likely toggle in settings, separate from dark mode

**Sunlight Optimization:**
- Text on map (labels, POIs) must be crisp and high-contrast
- Navigation HUD (turn-by-turn, ETA) needs maximum readability
- Button borders and icons need clear definition
- Claude has discretion on exact colors/contrast ratios (optimize all elements)

### App Information & Policies

**Privacy Policy:**
- Embedded in app as full text (long scrollable view, not external link)

**About Section Displays:**
- App version (e.g., 1.0.0) with build number
- Developer credits (name/company info)
- Open source licenses (third-party SPM package attributions)
- Copyright notice (© year, rights reserved)

**Legal/Compliance:**
- Terms of Service (embedded or linked)
- Data collection notice (what data is collected: location, etc.)
- Privacy policy (full text)

**Feedback:**
- "Send Feedback" feature via email composer
- Pre-fill email with diagnostic info and logs
- Make it easy for users to report issues

### Claude's Discretion

- Lock button visibility when locked (show disabled vs hide completely)
- Exact long press duration for unlock (2-3 seconds reasonable)
- Loading skeleton design for settings screen
- Exact colors and contrast ratios for high-contrast mode (optimize for outdoor visibility)
- Night mode activation (auto-detect sunset/sunrise vs manual toggle)
- How to display Terms of Service (embedded vs external link)

</decisions>

<specifics>
## Specific Ideas

**Screen Lock:**
- "Lock icon + dimmed screen keeps map visible but unusable - important for glance information at stops"
- "Auto-unlock when stopped makes sense - at traffic lights I'll want to interact with the app"

**Settings:**
- "Group settings like iOS Settings app - familiar pattern for users"
- "Voice volume separate from system volume - critical for helmet audio"

**Themes:**
- "Red-tinted night mode like aviation/military displays - preserves night vision on dark roads"
- "High-contrast isn't just about colors, it's about being able to see the screen in direct Arizona summer sun with gloves on"

**About:**
- "Email with logs for feedback - easier to diagnose issues with real device data"

</specifics>

<deferred>
## Deferred Ideas

None — discussion stayed within phase scope.

</deferred>

---

*Phase: 05-polish-hardening*
*Context gathered: 2026-02-09*
