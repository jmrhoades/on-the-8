# MIDI Stack Modernization Plan

## Current State
- Custom `PGMidi` fork (`/On the 8/PGMidi/*.mm`) implements CoreMIDI source/destination discovery, manual queues, and quantized scheduling. Controllers such as `CountdownViewController` and `SongsViewController` poll `PGMidiSession` via `NSTimer` and `CADisplayLink`, and they rely on global shared singletons plus NSNotification names like `PGMidiSetupChangedNotification` and `PGMidiSourceAddedNotification`.
- Bluetooth advertising is handled implicitly through `CABTMIDILocalPeripheralViewController`, but there is no explicit CoreBluetooth permission handling or state propagation to the UI.
- The Objective-C API exposes raw packet callbacks; there is no typed representation of tempo, transport, or connectivity, so UI classes duplicate state (e.g., `_isMIDIConnected`, `_timeSinceMIDIConnection`).

## Goals
1. Replace the `PGMidi` dependency with first-party CoreMIDI / CoreBluetooth APIs or AudioKit's modern MIDIKit while keeping legacy controllers functional during migration.
2. Expose MIDI connectivity, tempo, and control-change events through a Swift concurrency-friendly API (actors + AsyncStream) that can be consumed by both SwiftUI and legacy Objective-C components via a thin bridge.
3. Eliminate polling timers in view controllers by pushing state updates from the MIDI subsystem using Combine publishers or delegate callbacks.
4. Make Bluetooth permissions explicit (Info.plist keys + runtime prompts) and add structured error reporting + logging (os_log / MetricKit).

## Proposed Architecture
- **MidiEngine actor (Swift)**
  - Owns CoreMIDI client, input/output ports, and optional AudioKit clock helpers.
  - Normalizes all inbound events into strongly typed enums (e.g., `.noteOn`, `.controlChange`, `.clock`), tracks tempo, and exposes `AsyncStream<MidiEvent>` plus @Published state for UIKit bridges.
  - Handles CoreBluetooth advertising/connection via `MIDINetworkSession` or AudioKit's Bluetooth helper, surfacing explicit authorization state.
- **Legacy Bridge (Objective-C visible)**
  - `@objc` facade (e.g., `MidiLegacyBridge`) subscribes to the engine's publishers and forwards simplified notifications/delegate methods to legacy controllers until they are rewritten in SwiftUI.
  - Provides imperative helpers equivalent to existing APIs (`performBlockOnMainThread:quantizedToInterval:` etc.) implemented on top of the new engine's scheduling primitives.
- **Configuration & Lifecycle**
  - Initialize `MidiEngine` in `AppDelegate` and inject into SwiftUI scenes / UIKit controllers via dependency container rather than global singletons.
  - Persist preferred MIDI device identifiers in `UserDefaults` for automatic reconnection.

## Incremental Rollout
1. **Instrumentation Phase**
   - Introduce `MidiEngine` alongside existing `PGMidiSession`; bridge CoreMIDI callbacks into logs without touching UI. Validate BLE permissions and Info.plist additions (`NSBluetoothAlwaysUsageDescription`).
2. **Dual-write Phase**
   - Have `MidiLegacyBridge` subscribe to `MidiEngine` events but continue forwarding to `PGMidiSession` consumers. De-risk by writing integration tests with virtual MIDI sources to ensure parity (clock tick counts, CC routing).
3. **Cutover Phase**
   - Flip controllers to depend solely on `MidiLegacyBridge`. Remove `NSTimer` polling (`CountdownViewController` line 34, `SongsViewController` line 284) by driving state off bridge callbacks. Delete the `PGMidi` directory once feature parity + telemetry confirmed.
4. **Enhancement Phase**
   - Expose structured logs/metrics (os_signpost, MetricKit) for MIDI connectivity, add SwiftUI status surfaces, and support background audio/MIDI sessions with proper AVAudioSession categories.
