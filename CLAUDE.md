# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

"On the 8" is an iOS app that serves as a MIDI clock display for coordinated musical performance. It shows song progress within adjustable bar intervals, displaying BPM, elapsed time, song title, and key or received MIDI notes. Connects to DAWs (e.g. Ableton Live) via MIDI over Wi-Fi, Bluetooth, or hardware interfaces.

## Build Commands

```bash
# Build
xcodebuild build -scheme "On the 8" -destination "platform=iOS Simulator,name=iPhone 17 Pro"

# Run tests
xcodebuild test -scheme "On the 8" -destination "platform=iOS Simulator,name=iPhone 17 Pro"
```

No external dependencies (CocoaPods, SPM, etc.) — the project uses only system frameworks (UIKit, Foundation, CoreMIDI, CoreAudioKit).

## Architecture

**Pure Swift / SwiftUI codebase** with a single Obj-C dependency (PGMidi). Uses `@main` App struct lifecycle.

### App Entry Point

- **`OnThe8App.swift`** — `@main` App struct. Bootstraps data store, disables idle timer, configures appearance.
- **`SongsHostingView.swift`** — Root SwiftUI view, sets `.preferredColorScheme(.dark)`.

### SwiftUI Views (`On the 8/Modern/`)

- **`SongsView.swift`** — Main screen. App-switcher card model: cards always render at full-screen size, `SongsView` applies a single `scaleEffect(listScale)` in list mode. ZStack-based carousel with unified `DragGesture` handling three modes via axis disambiguation (`DragAxis` enum): horizontal paging in list mode, swipe-down-to-unfocus when focused (rubber-banded pull with scale), and swipe-up-to-delete in list mode (task manager-style fly-off). `cardDisplayScale` combines mode scale + gesture feedback into one transform. Carousel offsets use `visualCardWidth` (post-scale screen-space width). System toolbar hidden; list mode uses the system `.toolbar(.bottomBar)` with `ToolbarItemGroup` — gets Liquid Glass capsule grouping on iOS 26+ for free.
- **`SongCardView.swift`** — Individual song card with progress ring + toolbar rows. Always renders at full-screen size; parent applies scaleEffect for list mode (no per-element scaling). Fixed 55pt corner radius (scales via parent transform). Top toolbar: waiting labels + help button (focused+waiting) or title/key (connected/list). Bottom toolbar: elapsed time + BPM (focused+connected) or CC picker + accent picker (list mode). Editable TextFields in list mode with cross-fade transitions via ZStack. Per-song accent color tinting. Accent flash fills entire card background on bar reset (driven by `onChange(of: clock.barNumber)`).
- **`ProgressRingView.swift`** — Animated progress ring. Sub-views: `ProgressArcView` (predictive sweep — one `.linear(duration: cycleDuration)` animation per full cycle instead of per-tick, Core Animation interpolates Shape.trim off-main-thread at display refresh rate), `WaitingRingView` (KeyframeAnimator-based loop with `.symbolEffect(.disappear)` transition), `MIDIStatusOverlay` (connection checkmark + green ring draw-on/draw-off animation), `BarNumberView` (centered, shows "0" when idle-connected). Playing-state visuals (arc, bar number) gated behind `isFocused` to hide in list mode.
- **`AboutView.swift`** — About/info sheet with expandable help sections.

### State Management

- **`MIDIClockState.swift`** — `@MainActor @Observable` owning MIDI clock state: tick/bar counting, BPM tracking, elapsed time, connection polling. `percent` is `@ObservationIgnored` (no longer drives animation directly). `cycleWrapCount` is observed — incremented once per full cycle so `ProgressArcView` can restart its predictive sweep. Conforms to `PGMidiSessionDelegate` for MIDI callbacks.
- **`SongsObservableStore.swift`** — `ObservableObject` wrapping `SongsDataStore` to publish `[SongRecord]` for SwiftUI.

### Data Layer

- **`SongRecord.swift`** — Core `Codable` struct for song data.
- **`SongsDataStore.swift`** — Singleton persistence layer. Stores JSON in UserDefaults under key `songLibrary.v1`. One-time migration from legacy `songsList` key on first launch.
- **`SongRecordBridge` (in `SongsLegacyBridge.swift`)** — Bridge type for converting between `SongRecord` and legacy dictionary format. Used by tests.
- **`AppPreferences.swift`** — User preferences singleton (bar count selection).

### Design System

- All colors use system UIColors (`.systemYellow`, `.tertiaryLabel`, etc.) — no custom color constants.
- All fonts use SF Pro Rounded via `.system(..., design: .rounded)` — no custom font files.
- **Display labels vs buttons** — Elapsed time, BPM, and other read-only status text are display labels that belong on the card view, never in the system toolbar. Buttons (help, add, delete, Bluetooth) go in the system `.toolbar(.bottomBar)` with `ToolbarItemGroup` — gets Liquid Glass capsule grouping on iOS 26+ for free. The toolbar visibility toggles with `isFocused` state. The card layer uses `.ignoresSafeArea(.container, edges: .bottom)` so the GeometryReader height stays stable regardless of toolbar presence, preventing layout jumps during the focused↔list transition.
- **`AccentColor.swift`** — Per-song accent color enum (yellow, cyan, purple, pink, green) mapped to system UIColors with tier1/2/3 brightness variants. Handles legacy `"gold"`/`"coral"` decoding.

### Obj-C Layer (PGMidi only)

- **`PGMidi/`** — Third-party MIDI library wrapping CoreMIDI C API. Handles session management, source/destination enumeration, message parsing.
- **Bridging Header** — `On the 8-Bridging-Header.h` imports only `PGMidi.h` and `PGMidiSession.h`.

## Build Configuration

- **Deployment target:** iOS 17.0+
- **Devices:** iPhone and iPad (arm64)
- **Swift version:** 5.0
- **Xcconfig files** in `Configs/` directory (Project-Base, App-Base, Test-Base with Debug/Release variants)
- **Zero warnings policy** — all compiler warnings are enabled and the build should remain warning-free

## Outstanding TODOs

(none)

## Shelved Features

- **Pause/resume clock support** — Attempted to add MIDI Continue (0xFB) handling so that Stop→Start preserves elapsed time and resumes in sync. PGMidiSession.mm always resets `currentNumTicks = 0` on MIDI Start (0xFA), causing counter mismatches. Two on-device attempts failed. The PGMidiSession.h/mm changes (optional `midiClockContinue` delegate method + Continue handler) are still in place but unused. Revisiting this would likely require changes to PGMidiSession.mm's Start handler or a different approach to tick synchronization.
