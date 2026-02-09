# Claude Code - NasqaRide Project Guide

## Project Overview
iOS application built with Swift and Xcode.

## Build Commands

### Build the project
```bash
xcodebuild -project NasqaRide.xcodeproj -scheme NasqaRide -destination 'platform=iOS Simulator,name=iPhone 15' build
```

### Run tests
```bash
xcodebuild test -project NasqaRide.xcodeproj -scheme NasqaRide -destination 'platform=iOS Simulator,name=iPhone 15'
```

### Clean build
```bash
xcodebuild clean -project NasqaRide.xcodeproj -scheme NasqaRide
```

## Code Style Guidelines

- **Swift Concurrency**: Use `async/await` instead of closures whenever possible
- **Code Formatting**: SwiftFormat is automatically applied after edits
- **Naming Conventions**: Follow Swift API Design Guidelines
- **Error Handling**: Prefer throwing functions over Result types for clarity

## Architecture

- Follow MVVM pattern where applicable
- Keep ViewModels testable and independent of UIKit/SwiftUI
- Use dependency injection for better testability

## Enterprise-Grade Code Standards

All code written by Claude and GSD agents must follow these standards:

### SOLID Principles

**Single Responsibility Principle (SRP)**
- Each class/struct should have one clear purpose
- Services handle one domain (e.g., LocationService only handles location)
- ViewModels manage state for one screen
- Split large files into focused, cohesive units

**Open/Closed Principle (OCP)**
- Design for extension without modification
- Use protocols to define contracts
- Leverage Swift extensions for adding functionality
- Use enums with associated values for extensible state

**Liskov Substitution Principle (LSP)**
- Protocol conformances must honor documented contracts
- Subtypes must be substitutable for base types
- Avoid violating expectations in overridden methods

**Interface Segregation Principle (ISP)**
- Keep protocols focused and minimal
- Clients should not depend on methods they don't use
- Prefer multiple small protocols over one large protocol

**Dependency Inversion Principle (DIP)**
- Depend on abstractions (protocols), not concrete types
- Use dependency injection via initializers or SwiftUI environment
- High-level modules should not depend on low-level modules

### Design Patterns

**Pattern Selection**
- **Evaluate appropriate design patterns** for each feature before implementation
- Choose patterns that solve the actual problem, not patterns for their own sake
- Document pattern choice and rationale in code comments or architecture decisions

**Common Patterns in This Project:**

**Observer Pattern**
- SwiftUI's `@Observable` for reactive state management
- Combine publishers for event streams
- Use for: Services broadcasting state changes to multiple observers

**Strategy Pattern**
- Protocol-based strategies for swappable algorithms
- Use for: Different audio sources (Spotify, Apple Music), navigation providers

**Singleton Pattern**
- Use sparingly, only for true app-wide shared state
- Prefer dependency injection over global singletons
- Current singlesters: None (all services injected via environment)

**Factory Pattern**
- Use for complex object creation with multiple variants
- Example: Route calculation with different providers

**Repository Pattern**
- Abstracts data access (persistence, network, cache)
- Use for: Ride recording storage, GPX import/export

**Coordinator/Router Pattern**
- For complex navigation flows
- Evaluate if navigation grows beyond simple TabView/NavigationStack

**Adapter Pattern**
- Wrapping external SDKs (SpotifyService wraps SPTAppRemote)
- Isolates third-party dependencies from app code

**Facade Pattern**
- Simplifying complex subsystems (MediaPlaybackService as facade for Spotify + Apple Music)
- Provides unified interface to multiple services

**When to Apply Patterns:**
- During planning phase, identify which patterns fit the feature
- Don't force patterns - simple problems need simple solutions
- Document pattern usage in PLAN.md or code comments

### Single Source of Truth (SSOT)

**Critical Principle: Never duplicate state**

**State Management:**
- Each piece of data has **exactly one authoritative source**
- All other references are derived or observed from that source
- Never sync state between multiple locations

**Implementation:**
```swift
// ✅ GOOD: Single source of truth
@Observable class LocationService {
    var currentLocation: CLLocation? // SSOT for location
}

class MapViewModel {
    @Environment(LocationService.self) var locationService
    // Reads from SSOT, doesn't copy
    var location: CLLocation? { locationService.currentLocation }
}

// ❌ BAD: Duplicated state
@Observable class MapViewModel {
    var currentLocation: CLLocation? // Duplicate!

    func updateLocation(_ location: CLLocation) {
        self.currentLocation = location // Sync nightmare
    }
}
```

**Rules:**
- Services own domain state (LocationService owns location, SpotifyService owns Spotify state)
- ViewModels derive display state from services, never store copies
- Use computed properties to transform SSOT data for display
- SwiftUI `@Environment` enables SSOT access without copying

**Data Flow:**
```
Service (SSOT) → ViewModel (derived) → View (displayed)
     ↑                                        ↓
     └────────── User actions ────────────────┘
```

**Reusability:**
- Extract reusable components into separate files
- Share via `NasqaTheme` for constants (colors, spacing, touch targets)
- Use protocol extensions for shared behavior across types
- Leverage Swift's `ViewBuilder` for reusable view compositions

### Software Architecture Principles

**Separation of Concerns**
- UI layer knows nothing about data persistence
- Business logic independent of UI framework
- Services handle one domain, don't mix responsibilities

**Dependency Rule**
- Dependencies point inward: View → ViewModel → Service → Model
- Inner layers don't know about outer layers
- Use protocols to invert dependencies when needed

**Layers:**
```
┌─────────────────────────────────────────┐
│  Presentation Layer (Views, ViewModels) │ ← User interaction
├─────────────────────────────────────────┤
│  Business Logic Layer (Services)        │ ← Domain logic
├─────────────────────────────────────────┤
│  Data Layer (Models, Repositories)      │ ← Persistence
└─────────────────────────────────────────┘
```

**Modularity**
- Features should be self-contained modules
- Clear boundaries between modules
- Minimal coupling between features
- High cohesion within features

**Scalability**
- Design for growth: new features shouldn't require rewriting existing code
- Use protocols to add capabilities without modifying existing types
- Keep services focused and composable

**Testability**
- Every component must be unit testable in isolation
- Use dependency injection to provide test doubles
- Pure functions (input → output, no side effects) preferred
- ViewModels should be testable without SwiftUI

**Information Hiding**
- Expose minimal public API surface
- Use `private`, `fileprivate`, `internal` appropriately
- Mark types as `final` unless inheritance is intended
- Hide implementation details behind protocols

**Principle of Least Knowledge (Law of Demeter)**
- Components should only interact with immediate dependencies
- Avoid chaining: `service.manager.provider.data` ❌
- Each layer talks to adjacent layer only

**Immutability**
- Prefer `let` over `var` wherever possible
- Use value types (struct, enum) over reference types (class) when appropriate
- Immutable data structures prevent bugs and enable concurrency

**Fail Fast**
- Validate inputs at boundaries
- Use assertions for programmer errors
- Throw errors for recoverable failures
- Crash loudly in development, gracefully in production

### Composition Over Inheritance

**Swift Approach:**
- **Prefer protocols + extensions** over class inheritance
- Use **protocol-oriented programming (POP)** as the default approach
- Composition via **property injection** and **protocol conformance**
- Class inheritance only when UIKit/Foundation require it (NSObject, UIViewController)

**Implementation Patterns:**
```swift
// ✅ GOOD: Composition with protocols
protocol Connectable {
    func connect()
    func disconnect()
}

protocol Authenticatable {
    func authorize()
}

class SpotifyService: Connectable, Authenticatable {
    // Compose behaviors via protocol conformance
}

// ❌ AVOID: Deep inheritance hierarchies
class BaseService {
    func setup() {}
}
class NetworkService: BaseService {
    override func setup() {}
}
class SpotifyService: NetworkService {
    override func setup() {}
}
```

### Clean Code Principles

**Naming**
- Use descriptive, intention-revealing names
- Avoid abbreviations unless universally understood
- Functions should be verbs, classes/structs should be nouns
- Booleans should read as assertions: `isConnected`, `hasPermission`

**Functions**
- Keep functions small (< 20 lines as guideline)
- One level of abstraction per function
- Minimize parameters (prefer 0-2, max 3)
- No side effects - function name should describe what it does

**Comments**
- Code should be self-documenting
- Use comments to explain **why**, not **what**
- Document public APIs with Swift DocC format
- Remove commented-out code - use git history instead

**Error Handling**
- Use Swift's native error handling (`throws`, `try/catch`)
- Define custom error types with descriptive cases
- Provide context in error messages
- Never use empty catch blocks

**DRY (Don't Repeat Yourself)**
- Extract repeated logic into reusable functions/extensions
- Use computed properties for repeated calculations
- Leverage Swift's protocol extensions for shared behavior

### Maintainability & Extensibility

**File Organization**
- Group related code using `// MARK: -` sections
- Keep files focused (< 300 lines as guideline)
- Use extensions to organize protocol conformances
- Separate data models, services, views, and view models

**Testability**
- All services must support dependency injection
- Use protocols to enable mocking
- ViewModels should be framework-agnostic (no SwiftUI imports)
- Pure functions wherever possible

**Extensibility**
- Design for future requirements without over-engineering
- Use configuration objects for complex initializers
- Leverage Swift enums for type-safe extensible state
- Keep business logic separate from UI logic

### UI/UX Requirements

**Device & Orientation Support**
- **All UI must adapt to any device** (iPhone SE to iPhone 16 Pro Max, iPad)
- **All orientations supported** (portrait, landscape)
- Use SwiftUI's adaptive layouts: `GeometryReader`, size classes, `@Environment(\.horizontalSizeClass)`
- Test on smallest supported device (iPhone SE 3rd gen, 375pt width)

**Glove-Friendly Design**
- **Minimum touch target: 60pt** (defined in `NasqaTheme.minimumTouchTarget`)
- High contrast colors for outdoor visibility
- Large, clear typography (prefer `.title`, `.body` over `.caption`)
- Generous spacing between interactive elements
- Avoid fine-grained gestures (precise swipes, pinch-to-zoom)

**Layout Patterns**
```swift
// ✅ GOOD: Adaptive layout
GeometryReader { geometry in
    if geometry.size.width > 600 {
        HStack { /* Landscape/iPad layout */ }
    } else {
        VStack { /* Portrait/iPhone layout */ }
    }
}

// ✅ GOOD: Size class awareness
@Environment(\.horizontalSizeClass) var sizeClass
var body: some View {
    if sizeClass == .regular {
        // iPad or landscape iPhone
    } else {
        // Portrait iPhone
    }
}

// ❌ AVOID: Hardcoded dimensions
.frame(width: 375, height: 812) // Breaks on other devices
```

**UI Maintainability**
- **Highly maintainable UI required** - major refactor planned
- Extract reusable components into separate files
- Use `ViewBuilder` for complex conditional layouts
- Keep view logic minimal - delegate to ViewModels
- Use consistent spacing/sizing via `NasqaTheme` constants
- Document any layout decisions that aren't obvious

### Internationalization (i18n)

**Language Support**
- **Primary languages**: English (default), Spanish
- All user-facing strings must be localized
- Use `NSLocalizedString` or SwiftUI `.localized`
- Store strings in `Localizable.strings` (English.lproj, Spanish.lproj)

**Implementation**
```swift
// ✅ GOOD: Localized strings
Text("settings.title")
    .localizedString()

// ✅ GOOD: String interpolation
String(format: NSLocalizedString("ride.distance", comment: ""), distance)

// ❌ AVOID: Hardcoded strings
Text("Settings") // Not localized
```

**Guidelines**
- Use descriptive keys: `"music.connect.button"` not `"button1"`
- Provide context comments for translators
- Test with longest language (usually German/Spanish) for layout
- Numbers, dates, and measurements must use locale-aware formatting

### Code Review Checklist

Before completing any task, verify:
- [ ] SOLID principles followed
- [ ] Composition used over inheritance where applicable
- [ ] Clean code principles adhered to
- [ ] UI adapts to all device sizes and orientations
- [ ] Minimum 60pt touch targets for all interactive elements
- [ ] High contrast colors used
- [ ] All user-facing strings localized (English + Spanish)
- [ ] Code is self-documenting with intention-revealing names
- [ ] No code duplication (DRY)
- [ ] Error handling is comprehensive and user-friendly
- [ ] Dependencies injected, not hardcoded
- [ ] UI components are reusable and maintainable

## Development Workflow

1. Make code changes
2. SwiftFormat runs automatically
3. Build validation checks syntax
4. Run tests before committing
5. Review changes in Xcode if needed

## Custom Commands

You can use these shortcuts:
- `/build` - Build the project
- `/test` - Run unit tests
- `/clean` - Clean build artifacts

## Notes

- Xcode command line tools path needs to be set correctly
- Run: `sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer`
- Install SwiftFormat: `brew install swiftformat`
