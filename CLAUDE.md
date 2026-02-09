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
