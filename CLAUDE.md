# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

"On the 8" is an iOS app that serves as a MIDI clock display for coordinated musical performance. It shows song progress within adjustable bar intervals, displaying BPM, elapsed time, song title, and key or received MIDI notes. Connects to DAWs (e.g. Ableton Live) via MIDI over Wi-Fi, Bluetooth, or hardware interfaces.

## Build Commands

```bash
# Build
xcodebuild build -scheme "On the 8" -destination "platform=iOS Simulator,name=iPhone 16"

# Run tests
xcodebuild test -scheme "On the 8" -destination "platform=iOS Simulator,name=iPhone 16"
```

No external dependencies (CocoaPods, SPM, etc.) — the project uses only system frameworks (UIKit, Foundation, CoreMIDI).

## Architecture

**Hybrid Objective-C / Swift codebase** undergoing gradual modernization. Currently ~80% Obj-C, ~20% Swift.

### Modern Swift Layer (`On the 8/Modern/`)

The modernization entry point. All new data layer code goes here:

- **`SongRecord.swift`** — Core `Codable` struct for song data. Handles conversion to/from legacy dictionaries.
- **`SongsDataStore.swift`** — Singleton persistence layer. Stores JSON in UserDefaults under key `songLibrary.v1`. Dual-writes to both modern (JSON) and legacy (NSArray of dictionaries under key `songsList`) formats for backward compatibility.
- **`SongsLegacyBridge.swift`** — Two bridge classes (`SongRecordBridge`, `SongsLegacyBridge`) that expose Swift types to Obj-C via `@objcMembers`. This is how existing Obj-C controllers interact with the modern data layer.
- **`AppPreferences.swift`** — User preferences singleton (bar count selection).

### Legacy Objective-C Layer

- **`CountdownViewController`** — Main screen (821 lines). Manages MIDI monitoring via `PGMidiSourceDelegate`, drives animated circular progress ring via `CADisplayLink`, handles state machine (`Running`, `NoMIDI`, `MIDIConnected`, `SetBarCount`, `Default`), and coordinates three scrollable sections (songs, progress, bar count).
- **`SongsTableViewController` / `SongsCollectionViewController`** — Song list management.
- **`SongDetailTableViewController`** — Song editing.
- **`OptionsTableViewController`** — Settings screen.
- **`PGMidi/`** — Third-party MIDI library (handles CoreMIDI session, source/destination management, message parsing).

### Key Patterns

- **Storyboard-based navigation** — UI layout in `Main.storyboard` with custom segues (`HideSongSegue`, `ShowSongsSegue`).
- **Data persistence** — `SongsDataStore` always dual-writes legacy + modern formats. When modifying persistence, maintain both paths until Obj-C code is fully migrated.
- **Obj-C ↔ Swift interop** — Swift classes use `@objcMembers` and inherit `NSObject`. Bridge classes convert between Swift value types and Obj-C-compatible types (`NSDictionary`, `NSArray`, `NSNumber`).
- **Custom views** — `CircleProgressView`, `BaseRing`, `CenterRing` form the animated progress ring. `StyleKit` centralizes colors and styling.

## Build Configuration

- **Deployment target:** iOS 15.0+
- **Devices:** iPhone and iPad (arm64)
- **Swift version:** 5.0
- **Xcconfig files** in `Configs/` directory (Project-Base, App-Base, Test-Base with Debug/Release variants)
- **Zero warnings policy** — all compiler warnings are enabled and the build should remain warning-free

## Bridging Header

The auto-generated bridging header (`On the 8-Bridging-Header.h`) enables Swift code to access Obj-C types. When adding new Obj-C headers that Swift needs to see, they must be imported there.
