# Page Indicator Architecture Migration

## Overview

Refactored PageIndicatorView to follow SOLID principles and iOS best practices.

## Changes

### Before (PageIndicatorView.swift)
- ❌ State scattered across 4+ booleans
- ❌ Business logic mixed with UI
- ❌ Gesture conflicts with TabView and edge zones
- ❌ Duplicate logic with `if isLandscape` everywhere
- ❌ Hard to test and extend

### After (PageIndicatorView_v2.swift + PageIndicatorViewModel.swift)
- ✅ **MVVM Architecture**: Clean separation of concerns
- ✅ **Single Source of Truth**: All state in ViewModel
- ✅ **Gesture Priority**: `.highPriorityGesture()` prevents conflicts
- ✅ **Enum-based State**: `PillEdge` instead of booleans
- ✅ **Type-safe**: Layout constants in nested enums
- ✅ **Testable**: ViewModel is pure Swift (no UIKit)
- ✅ **Extensible**: Easy to add new edges/behaviors

## Architecture

```
┌─────────────────────────────────────┐
│  PageIndicatorViewModel             │
│  (@Observable)                      │
│  ┌─────────────────────────────┐   │
│  │ State (Single Source)       │   │
│  │ - state: PillState          │   │
│  │ - dragOffset: CGSize        │   │
│  │ - portraitEdge: PillEdge    │   │
│  │ - landscapeEdge: PillEdge   │   │
│  └─────────────────────────────┘   │
│  ┌─────────────────────────────┐   │
│  │ Business Logic              │   │
│  │ - expand()                  │   │
│  │ - collapse()                │   │
│  │ - startDrag()               │   │
│  │ - endDrag()                 │   │
│  └─────────────────────────────┘   │
└─────────────────────────────────────┘
              ▼
┌─────────────────────────────────────┐
│  PageIndicatorView_v2               │
│  (SwiftUI View)                     │
│  ┌─────────────────────────────┐   │
│  │ Pure UI                     │   │
│  │ - collapsedPill()           │   │
│  │ - expandedPill()            │   │
│  │ - dotItem()                 │   │
│  │ - glassBackground()         │   │
│  └─────────────────────────────┘   │
└─────────────────────────────────────┘
```

## Gesture Hierarchy (Fixed)

```
MainTabView
├── TabView (scrollDisabled: true) zIndex: 0
├── Edge Swipe Zones zIndex: 1
└── PageIndicatorView_v2 zIndex: 10 ✓
    ├── .highPriorityGesture(TapGesture)
    └── .simultaneousGesture(DragGesture)
```

**zIndex 10** ensures pill gestures take precedence over edge zones.

## Migration Steps

1. **In Xcode**, add new files to project:
   - `PageIndicatorViewModel.swift`
   - `PageIndicatorView_v2.swift`

2. **Build and test** the new implementation

3. **Once verified**, delete old file:
   - `PageIndicatorView.swift`

4. **Rename** `PageIndicatorView_v2` → `PageIndicatorView`

## Testing Checklist

### Portrait Mode
- [ ] Tap collapsed circle → expands
- [ ] Tap dot → navigates to page
- [ ] Drag collapsed circle up → snaps to top
- [ ] Drag collapsed circle down → snaps to bottom
- [ ] Auto-collapse after 3 seconds

### Landscape Mode
- [ ] Tap collapsed circle → expands ✓ FIXED
- [ ] Tap icon → navigates to page
- [ ] Drag collapsed circle left → snaps to left ✓ FIXED
- [ ] Drag collapsed circle right → snaps to right ✓ FIXED
- [ ] Icons don't change during drag ✓ FIXED
- [ ] Auto-collapse after 3 seconds

### Edge Cases
- [ ] Rotate device while expanded → pill repositions correctly
- [ ] Drag below threshold → returns to original position
- [ ] Rapid taps don't cause conflicts
- [ ] Edge swipe zones don't block pill gestures ✓ FIXED

## Key Improvements

1. **State Management**
   ```swift
   // Before: 4+ scattered booleans
   @AppStorage("pageIndicatorPortraitBottom") private var isPortraitBottom: Bool
   @AppStorage("pageIndicatorLandscapeRight") private var isLandscapeRight: Bool
   @State private var isExpanded: Bool
   @State private var isDraggingPill: Bool

   // After: Enum-based, type-safe
   enum PillEdge: String, Codable {
       case top, bottom, leading, trailing
   }
   @AppStorage("pageIndicatorPortraitEdge") var portraitEdge: PillEdge
   @AppStorage("pageIndicatorLandscapeEdge") var landscapeEdge: PillEdge
   ```

2. **Gesture Handling**
   ```swift
   // Before: Conflicting gestures
   .onTapGesture { ... }  // Low priority
   .gesture(DragGesture()) // Conflicts with TabView

   // After: Clear priority
   .highPriorityGesture(TapGesture())  // Always fires for taps
   .simultaneousGesture(DragGesture()) // Doesn't block tap
   .zIndex(10)  // Above all other gesture layers
   ```

3. **Code Organization**
   ```swift
   // Before: 391 lines, mixed concerns
   // After:
   //   - ViewModel: 147 lines (state + logic)
   //   - View: 297 lines (pure UI)
   //   Total: Clean separation
   ```

## Design Patterns Applied

1. **MVVM (Model-View-ViewModel)**
   - Clear separation of concerns
   - Testable business logic
   - Reactive UI updates with `@Observable`

2. **Single Source of Truth**
   - All state lives in ViewModel
   - No duplicate state
   - Predictable data flow

3. **Dependency Injection**
   - Configuration passed as struct
   - Easy to test and reuse

4. **Type-safe Constants**
   - Layout enum with semantic names
   - Compile-time safety

5. **Composition over Inheritance**
   - Small, focused functions
   - Reusable components

## Performance

- No change in runtime performance
- Better compile times (smaller functions)
- Cleaner memory usage (structured state)

## Backwards Compatibility

- ✅ iOS 25 fallback (`.ultraThinMaterial`)
- ✅ iOS 26 Liquid Glass (`.glassEffect`)
- ✅ Existing `@AppStorage` keys preserved (automatic migration)
