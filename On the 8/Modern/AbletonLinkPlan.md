# Ableton Link Integration Plan

## Overview

Add Ableton Link as an alternative sync source alongside the existing CoreMIDI clock. Link provides peer-to-peer tempo/phase/transport sync over WiFi with zero configuration — users just enable Link in the app and in Ableton Live (or any of 190+ Link-enabled apps) on the same network.

## Prerequisites

Before implementation can begin:

1. **Request LinkKit access** from Ableton at https://ableton.github.io/linkkit/ (private GitHub repo, free proprietary license for App Store distribution)
2. **Request the multicast entitlement** from Apple (`com.apple.developer.networking.multicast`) via the developer portal — required for Link's UDP multicast peer discovery on iOS 14+
3. Download `LinkKit.zip` from https://github.com/Ableton/LinkKit/releases (stable: v3.2.2, Oct 2024)

## Link vs Current MIDI Clock

| | MIDI Clock (current) | Ableton Link |
|---|---|---|
| Topology | Master/slave — app follows DAW | Peer-to-peer — any peer controls tempo |
| Network | CoreMIDI (wired, BT, WiFi MIDI session) | WiFi LAN (UDP multicast, zero config) |
| Tempo | Derived from 24ppqn clock ticks w/ smoothing | Shared as explicit double, jitter-free |
| Phase | Count ticks from MIDI Start | Built-in phase alignment via "quantum" |
| Setup | User must configure MIDI network session | Just enable Link on same WiFi |
| Hardware | Works with any MIDI hardware | Software-only |

They are complementary. Keep MIDI clock for hardware sync, add Link for Ableton Live / iOS app sync.

## Concept Mapping

| App concept | Current source (MIDI) | Link equivalent |
|---|---|---|
| `_percent` (0.0-1.0) | `_tickCount / (95 * barCountUnit)` | `ABLLinkPhaseAtTime / quantum` |
| `_barCount` (1-N) | Incremented in `onNewBar` every 96 ticks | `floor(ABLLinkPhaseAtTime) + 1` |
| `_tickCount` | Raw MIDI clock counter | `phase * 96` (if needed) |
| BPM | Smoothed from clock tick intervals | `ABLLinkGetTempo` (exact) |
| `_isPlaying` | MIDI Start (0xFA) / Stop (0xFC) | `ABLLinkIsPlaying` |
| `_transitionTime` | `60 / bpm` | Same formula, more accurate BPM |
| `barCountUnit` | User-selected (4,8,16...) | Maps to Link `quantum` |

## Implementation Steps

### Step 1: Add LinkKit to the Xcode project

- Add `LinkKit.xcframework` to link libraries
- Add `LinkKitResources.bundle` to Copy Bundle Resources
- Add `-lc++` to Other Linker Flags (if not already present)
- Add to `Info.plist`:
  - `NSLocalNetworkUsageDescription` = `"On the 8 uses the local network to sync tempo and transport with Ableton Link-enabled apps."`
  - `ABLLinkStartStopSyncSupported` = `YES`
  - `ABLLinkPeerName` = `"On the 8"`
- Add the multicast entitlement to the app's `.entitlements` file:
  - `com.apple.developer.networking.multicast` = `YES`

### Step 2: Create LinkSession singleton

New file: `On the 8/Modern/LinkSession.swift`

Wraps the ABLLink C API. Needs `@objcMembers` and `NSObject` inheritance so both view controllers can use it from Obj-C.

```
LinkSession (singleton)
  Properties:
    linkRef: ABLLinkRef              -- core Link instance
    isActive: Bool                   -- networking on/off
    isConnected: Bool                -- has peers
    quantum: Double                  -- maps to barCountUnit
    tempo: Double                    -- current BPM (direct read)
    isPlaying: Bool                  -- transport state

  Methods:
    activate() / deactivate()        -- call ABLLinkSetActive
    currentPhase() -> Double         -- ABLLinkPhaseAtTime(now, quantum), 0.0 to quantum
    currentBeat() -> Double          -- ABLLinkBeatAtTime(now, quantum)
    currentTempo() -> Double         -- ABLLinkGetTempo

  Callbacks (registered at init):
    onTempoChanged                   -- update BPM display
    onStartStopChanged               -- drive isPlaying state
    onConnectionChanged              -- update UI status indicator
```

Key API calls used:
- `ABLLinkNew(initialBpm)` / `ABLLinkDelete()` — lifecycle
- `ABLLinkSetActive(true/false)` — activate on foreground, deactivate on background
- `ABLLinkCaptureAppSessionState()` — get current timeline (non-realtime, fine since we don't generate audio)
- `ABLLinkBeatAtTime(state, hostTime, quantum)` — current beat position
- `ABLLinkPhaseAtTime(state, hostTime, quantum)` — phase within quantum (0.0 to quantum)
- `ABLLinkGetTempo(state)` — exact BPM
- `ABLLinkIsPlaying(state)` — transport state

Note: Since this app is a display-only client (no audio output), `CaptureAppSessionState` is appropriate — no need for the audio-thread-safe `CaptureAudioSessionState`.

### Step 3: Integrate into CADisplayLink rendering loop

The existing `updateProgress` (called ~60fps) currently reads `_percent` which is set by MIDI clock ticks. With Link active, poll Link state instead:

**CountdownViewController.m — `updateProgress`:**
```objc
- (void)updateProgress {
    LinkSession *link = [LinkSession shared];
    if (link.isActive && link.isConnected) {
        double phase = [link currentPhase];
        _percent = phase / _barCountUnit;

        int newBar = (int)floor(phase) + 1;
        if (newBar != _barCount && newBar >= 1 && newBar <= _barCountUnit) {
            _barCount = newBar;
            [self onNewBar];  // reuse existing bar-change visuals
        }

        double tempo = [link currentTempo];
        _transitionTime = 60.0 / tempo;
        [_bpmView setBPM:tempo];
    }
    [_progressView setProgress:_percent];
}
```

**SongsViewController.m — `updateMIDIProgress`:** Same pattern, updating the selected SongViewCell's progress.

This is the core architectural insight: **Link replaces the event-driven `tickUpdate:` callback with a simple poll in the existing display link.** All downstream visuals (`onNewBar`, accent animations, number display, progress ring) work unchanged.

### Step 4: Add sync source preference

**`On the 8/Modern/AppPreferences.swift`** — add a `syncSource` property:
```swift
enum SyncSource: Int {
    case midiClock = 0
    case abletonLink = 1
}

var syncSource: SyncSource {
    get { SyncSource(rawValue: defaults.integer(forKey: "syncSource")) ?? .midiClock }
    set { defaults.set(newValue.rawValue, forKey: "syncSource") }
}
```

When Link is the selected source, `PGMidiSession` still runs for CC-based song switching and note display, but its clock tick/BPM data is ignored in favor of Link's timeline.

### Step 5: Add Link settings UI

Ableton provides `ABLLinkSettingsViewController` — a pre-built UIViewController showing:
- Link enabled/disabled toggle
- Connected peers count
- Start/Stop Sync toggle

Ableton's integration guidelines **require** this standard view be accessible in the app.

Present it from one of these locations:
- The bluetooth/MIDI button area in SongsViewController (alongside existing Bluetooth MIDI)
- A new row in OptionsTableViewController
- A dedicated button on the main CountdownViewController

### Step 6: Handle app lifecycle

**`SceneDelegate.m`:**
```objc
- (void)sceneDidBecomeActive:(UIScene *)scene {
    if ([AppPreferences shared].syncSource == SyncSourceAbletonLink) {
        [[LinkSession shared] activate];
    }
}

- (void)sceneWillResignActive:(UIScene *)scene {
    // App doesn't produce audio in background, so deactivate
    [[LinkSession shared] deactivate];
}
```

### Step 7: Update MIDI status indicator

The existing `MIDIStatusView` shows connection state. When Link is the sync source, it should reflect Link connection status instead of (or in addition to) MIDI connection status. Options:
- Reuse the existing indicator with a different icon/color for Link
- Show both statuses if both are relevant (MIDI for CC, Link for clock)

## Files Modified/Created

| File | Change |
|---|---|
| **New: `On the 8/Modern/LinkSession.swift`** | Singleton wrapping ABLLink C API |
| `On the 8/CountdownViewController.m` | `updateProgress` polls Link when active |
| `On the 8/SongsViewController.m` | `updateMIDIProgress` polls Link when active |
| `On the 8/Modern/AppPreferences.swift` | Add `syncSource` preference |
| `On the 8/SceneDelegate.m` | Activate/deactivate Link on foreground/background |
| `On the 8/Info.plist` | Add `NSLocalNetworkUsageDescription`, `ABLLinkStartStopSyncSupported`, `ABLLinkPeerName` |
| `On the 8.xcodeproj` | Add LinkKit.xcframework, bundle, linker flags, entitlement |

## What Stays the Same

- All MIDI CC song switching and note display (untouched — PGMidiSession still runs)
- `CircleProgressView`, `NumbersLabelView`, `AccentView` animations (driven by same `_percent`/`_barCount`)
- `SongsDataStore`, `SongRecord`, all data persistence
- `SongViewCell` (receives data from its parent VC, no direct MIDI/Link dependency)
- The entire UI layout, navigation, and storyboard
- `PGMidiSession` tick counting and BPM smoothing (still used when MIDI Clock is the sync source)

## Testing Approach

1. Install Ableton Live (or the free "Link to MIDI" app) on the same WiFi network
2. Enable Link in both apps
3. Verify: peer count shows 1 in ABLLinkSettingsViewController
4. Start playback in Live — verify `_isPlaying` triggers, timer starts, bar counting begins
5. Change tempo in Live — verify BPM display updates immediately (no smoothing lag)
6. Verify phase alignment: bar 1 in the app should align with bar 1 in Live's quantum
7. Switch sync source to MIDI Clock — verify existing MIDI behavior is unchanged
8. Test foreground/background transitions — Link should deactivate in background, reconnect on foreground
9. Test with no peers — app should show "no connection" state gracefully
