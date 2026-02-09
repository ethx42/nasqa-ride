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
