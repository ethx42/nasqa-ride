---
phase: quick-001
plan: 01
subsystem: navigation-ui
tags: [swiftui, sf-symbols, page-indicator, glove-friendly]
dependency-graph:
  requires: [02-07]
  provides: [icon-based-page-indicator]
  affects: []
tech-stack:
  patterns: [sf-symbol-icons-in-navigation]
key-files:
  modified:
    - NasqaRide/Navigation/PageIndicatorView.swift
    - NasqaRide/Navigation/MainTabView.swift
metrics:
  duration: 3min
  completed: 2026-02-09
---

# Quick Task 001: SF Symbol Icons in Page Indicator

**One-liner:** Replaced Circle() dot indicators with SF Symbol icons (map.fill, music.note, phone.fill, chart.bar.fill, gearshape.fill) for distinct screen identity in glove-friendly page indicator.

## What Changed

### PageIndicatorView.swift
- Added `icons: [String]` parameter (non-optional, after `labels`)
- **Collapsed state:** `Circle().fill(Color.accentColor)` replaced with `Image(systemName: icons[currentPage])` at 18pt semibold -- shows active screen's icon
- **Expanded state (dotItem):** `Circle().fill(...)` replaced with `Image(systemName: icons[index])` at 16pt -- shows each screen's icon next to its label
- Both iOS 26 (Liquid Glass `.glassEffect`) and iOS 25 (`.ultraThinMaterial`) branches updated
- Background Circle() shapes in `collapsedBackground` left untouched (they are decorative, not indicators)
- All `NasqaTheme.minimumTouchTarget` (60pt) frames preserved

### MainTabView.swift
- Added `screenIcons` array: `["map.fill", "music.note", "phone.fill", "chart.bar.fill", "gearshape.fill"]`
- Passed as `icons: screenIcons` to PageIndicatorView

## Commits

| Hash | Message |
|------|---------|
| 51d4f86 | feat(quick-001): replace Circle() dots with SF Symbol icons in page indicator |

## Verification Results

- `Image(systemName:)` appears 4+ times in PageIndicatorView (collapsed iOS26, collapsed fallback, dotItem landscape, dotItem portrait)
- Zero `Circle().fill(` patterns remain for dot indicators
- `icons:` parameter passed from MainTabView with 5 icon names matching 5 screens
- `minimumTouchTarget` (60pt) frame preserved on all dot items
- `.glassEffect` and `.ultraThinMaterial` patterns unchanged

## Deviations from Plan

None -- plan executed exactly as written.
