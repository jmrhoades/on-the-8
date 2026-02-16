# Modernization Plan: Swift Migration, SF Symbols, SF Rounded Font

## Current State

- **4 Swift files** in `Modern/`: AppPreferences, SongsDataStore, SongRecord, SongsLegacyBridge
- **~52 Objective-C file pairs** (.m/.h) plus **6 PGMidi C++/Obj-C++ files**
- **StyleKit.m** (2,236 lines) — PaintCode-generated icon/color drawing
- **4 custom Bryant font files** (.otf) with **~30 call sites** across the codebase
- **NumbersBezierView.m** — custom bezier path digit rendering (0–8)
- iOS 15+ minimum, storyboard-based navigation, zero build warnings

---

## Phase 0: Dead Code Cleanup

Delete files that are unused or superseded. Zero risk.

| File | Reason |
|---|---|
| `Song.h` / `Song.m` | Legacy NSCoding model, superseded by `SongRecord.swift`. Zero imports anywhere. |
| `iOSVersionDetection.h` | Pre-iOS 15 macros. Only imported by pbxproj, not by any source file. |

Also confirm `SongsListView.h/m` is unused — it's not imported by any `.m` file; only referenced in the storyboard. If the storyboard scene using it is dead, delete it too.

---

## Phase 1: SF Symbols — Replace Custom Icons

Replace PaintCode-generated StyleKit icon methods with system SF Symbols. This eliminates ~800 lines of bezier drawing code and gives the app a native iOS look.

### Icon Mapping

| StyleKit method | SF Symbol | Notes |
|---|---|---|
| `imageOfHelpIconOutline` / `imageOfHelpIconFilled` | `questionmark.circle` / `questionmark.circle.fill` | Exact match |
| `imageOfDeleteIcon` | `trash` | Standard iOS delete |
| `imageOfPlusIcon` / `imageOfPlusCircleIcon` | `plus` / `plus.circle` | Exact match |
| `imageOfCloseIcon` | `xmark` | Standard iOS dismiss |
| `imageOfBluetoothStatus` | No built-in bluetooth symbol | Keep custom drawing, or use `antenna.radiowaves.left.and.right` |
| `imageOfSongsListIcon` | `list.bullet` | Standard list icon |
| `imageOfSaveCircleIcon` | `checkmark.circle` / `checkmark.circle.fill` | Standard confirm |
| `imageOfChevron` | `chevron.right` | Built-in disclosure |
| `imageOfEmailIcon` | `envelope` | Standard email |
| `imageOfMidiConnectorButton` | No built-in MIDI symbol | Keep custom drawing — MIDI DIN connector is distinctive |
| `imageOfSongsBgSymbol` | `music.note` | Background decoration |
| `imageOfAboutIcon` | Keep custom | Golden gradient "8" logo — brand-specific |

### Usage Pattern (Objective-C)

Current:
```objc
CGRect frame = CGRectMake(0, 0, 24.0, 24.0);
UIImage *normal = [StyleKit imageOfDeleteIconWithFrame:frame color:StyleKit.gray1];
UIImage *highlighted = [StyleKit imageOfDeleteIconWithFrame:frame color:StyleKit.red];
[_deleteButton setImage:normal forState:UIControlStateNormal];
[_deleteButton setImage:highlighted forState:UIControlStateHighlighted];
```

Replacement:
```objc
UIImageSymbolConfiguration *config =
    [UIImageSymbolConfiguration configurationWithPointSize:24 weight:UIImageSymbolWeightMedium];
UIImage *icon = [UIImage systemImageNamed:@"trash" withConfiguration:config];
[_deleteButton setImage:icon forState:UIControlStateNormal];
_deleteButton.tintColor = StyleKit.gray1;
// Highlighted tint is automatic via UIButton's adjustsImageWhenHighlighted
```

### Files to Update

These files call `[StyleKit imageOf...]` and need SF Symbol replacements:

| File | Icons used |
|---|---|
| `CountdownViewController.m` | helpIconOutline, helpIconFilled, songsListIcon |
| `SongsViewController.m` | deleteIcon, plusIcon, helpIcon, helpFilledIcon, bluetoothStatus, songsBgSymbol |
| `SongDetailTableViewController.m` | saveCircleIcon |
| `AboutViewController.m` | closeIcon |
| `MIDIConnectionsViewController.m` | closeIcon |
| `TrackLabels.m` | songsListIcon |
| `CloseSongTableViewCell.m` | closeIcon |
| `ActionTableViewCell.m` | various icons |

### StyleKit.m Cleanup

After migrating all icon call sites, the following can be deleted from StyleKit.m:
- All `drawXxxIcon` and `imageOfXxxIcon` methods (~800 lines)
- Keep: all color class properties (`gray0`, `gray1`, `yellow1`, `red`, etc.)
- Keep: any icon methods that have no SF Symbol equivalent (aboutIcon, midiConnector, bluetoothStatus if desired)

---

## Phase 2: SF Compact Rounded Font — Replace Bryant

Replace the bundled Bryant font family with the system SF Pro Rounded font. This removes 4 .otf files from the bundle, improves text rendering consistency, and gives the app a modern Apple look.

### Font Mapping

| Bryant variant | SF Rounded equivalent | Usage |
|---|---|---|
| `Bryant-RegularCondensed` | `UIFontWeightRegular` + `.rounded` | Corner labels, table cells, UI text (~25 call sites) |
| `Bryant-LightCondensed` | `UIFontWeightLight` + `.rounded` | Center countdown numbers (large, 150–272pt) |
| `BryantPro-Regular` | `UIFontWeightRegular` + `.rounded` | MIDI status label |
| `BryantPro-Medium` | `UIFontWeightMedium` + `.rounded` | Registered in Info.plist but usage not found in code |

### Important: Width Difference

Bryant is a **condensed** typeface. SF Pro Rounded is **standard width** — noticeably wider. Expect to:
- Reduce font sizes by ~10–15% for equivalent visual density
- Test all labels for truncation, especially song titles and key labels in `SongViewCell`
- The large countdown numbers (150–272pt) will need size adjustment

### Helper Methods

Add to a new utility file or as a category on `UIFont`:

```objc
// On the 8/Modern/UIFont+Rounded.h / .m
@interface UIFont (Rounded)
+ (UIFont *)ot8_roundedFontOfSize:(CGFloat)size weight:(UIFontWeight)weight;
+ (UIFont *)ot8_roundedMonospacedDigitFontOfSize:(CGFloat)size weight:(UIFontWeight)weight;
@end

@implementation UIFont (Rounded)
+ (UIFont *)ot8_roundedFontOfSize:(CGFloat)size weight:(UIFontWeight)weight {
    UIFontDescriptor *desc = [UIFont systemFontOfSize:size weight:weight].fontDescriptor;
    UIFontDescriptor *rounded = [desc fontDescriptorWithDesign:UIFontDescriptorSystemDesignRounded];
    return rounded ? [UIFont fontWithDescriptor:rounded size:size]
                   : [UIFont systemFontOfSize:size weight:weight];
}

+ (UIFont *)ot8_roundedMonospacedDigitFontOfSize:(CGFloat)size weight:(UIFontWeight)weight {
    UIFont *mono = [UIFont monospacedDigitSystemFontOfSize:size weight:weight];
    UIFontDescriptor *rounded = [mono.fontDescriptor fontDescriptorWithDesign:UIFontDescriptorSystemDesignRounded];
    return rounded ? [UIFont fontWithDescriptor:rounded size:size] : mono;
}
@end
```

### Monospaced Digits

Use `ot8_roundedMonospacedDigitFontOfSize:weight:` for any numeric display where digits change (BPM, timer, countdown numbers) to prevent layout jitter when digits change width.

### Migration Points (All ~30 Bryant References)

**Central font factory methods (change once, affects many views):**
- `CountdownViewController.m:720` — `getCornerLabelFont` → `ot8_roundedFontOfSize:weight:UIFontWeightRegular`
- `CountdownViewController.m:771` — `getCenterNumberFont` → `ot8_roundedFontOfSize:weight:UIFontWeightLight`
- `CountdownViewController.m:800` — `getCenterNumberFontSmall` → `ot8_roundedFontOfSize:weight:UIFontWeightLight`

**Individual call sites:**
- `AppDelegate.m:23` — nav bar appearance font
- `BarCountSegmentControl.m:30` — 19pt
- `SongTableViewCell.m:21,24,31` — 24pt, 15pt, 19pt
- `SongDetailTextFieldTableViewCell.m:19,23` — 15pt, 24pt
- `OptionSectionFooterCell.m:17` — 17pt
- `OptionsSectionHeaderCell.m:21` — 15pt
- `OptionsSingleTableViewCell.m:23` — 19pt
- `ContactTableViewCell.m:22` — 19pt
- `AddSongTableViewCell.m:21` — 24pt
- `TitleKeyTableViewCell.m:17` — 19pt
- `SongCell.m:44` — 34pt
- `SongsListView.m:219-221` — 34pt, 24pt, 14pt
- `AboutTableViewController.m:82,114` — 19pt
- `MIDIStatusView.m:221` — BryantPro-Regular, dynamic size
- `SongViewCell.m:27` — uses `getCornerLabelFont` (covered by factory method change)

**Storyboard font references (2 instances in Main.storyboard):**
- Line 500: `Bryant-RegularCondensed` 24pt
- Line 513: `Bryant-RegularCondensed` 16pt
- These need to be changed to system font in Interface Builder, or overridden in `awakeFromNib`

**CSS reference:**
- `assets/info_view_styles.css:4` — `font-family: "Bryant-RegularCondensed"` — change to `-apple-system` or `system-ui` with the `font` CSS shorthand

### After Migration

- Remove `Bryant-RegularCondensed.otf`, `Bryant-LightCondensed.otf`, `BryantPro-Regular.otf`, `BryantPro-Medium.otf` from the project
- Remove the `UIAppFonts` entries from `Info.plist`
- Remove the storyboard `<mutableArray key="Bryant-RegularCondensed.otf">` block

---

## Phase 3: Swift Migration — Prioritized File List

### Tier 1: Quick Wins (trivial, self-contained)

| File | Lines | Notes |
|---|---|---|
| `AppDelegate.m/h` | 78 | Minimal, mostly delegates to SceneDelegate |
| `SceneDelegate.m/h` | 38 | Boilerplate |
| `BPMView.m/h` | 52 | Simple label update |
| `AccentView.m/h` | 49 | Simple fade animation |
| `BackgroundGradient.m/h` | 62 | CAGradientLayer wrapper |
| `PanelFlowLayout.m/h` | 141 | UICollectionViewFlowLayout subclass |
| `ZoomedInFlowLayout.m/h` | 48 | Simple layout |

### Tier 2: Modal View Controllers (self-contained, good SwiftUI candidates)

| File | Lines | Notes |
|---|---|---|
| `MIDIHelpViewController.m/h` | 77 | WKWebView wrapper — could be a SwiftUI sheet |
| `AboutViewController.m/h` | 142 | WKWebView + labels — SwiftUI candidate |
| `AboutTableViewController.m/h` | 154 | Static table — SwiftUI List candidate |
| `MIDIConnectionsViewController.m/h` | 60 | Delegate pattern, simple |

### Tier 3: Table/Collection Cells (many files, low complexity each)

| File | Lines | Notes |
|---|---|---|
| `AddSongTableViewCell.m/h` | ~30 | Label + styling |
| `CloseSongTableViewCell.m/h` | ~30 | Button + icon |
| `ActionTableViewCell.m/h` | ~50 | Icon + label |
| `OptionsSectionHeaderCell.m/h` | ~30 | Header label |
| `OptionSectionFooterCell.m/h` | ~30 | Footer label |
| `OptionsSingleTableViewCell.m/h` | ~30 | Single option row |
| `SongTableViewCell.m/h` | 78 | Song row display |
| `SongDetailPickerTableViewCell.m/h` | 75 | Picker row |
| `SongDetailTextFieldTableViewCell.m/h` | 53 | Text field row |
| `BarCountTableViewCell.m/h` | ~30 | Bar count display |
| `ContactTableViewCell.m/h` | ~30 | Contact row |
| `TitleKeyTableViewCell.m/h` | ~30 | Title/key row |

### Tier 4: Data-Connected Controllers

| File | Lines | Notes |
|---|---|---|
| `OptionsTableViewController.m/h` | 356 | Settings screen — data layer already in Swift |
| `SongsTableViewController.m/h` | 182 | Song list — SongsDataStore bridge ready |
| `SongDetailTableViewController.m/h` | 289 | Song editor — multiple cell types |

### Tier 5: Keep as Objective-C (complex, high-risk, low ROI)

| File | Lines | Reason |
|---|---|---|
| `CountdownViewController.m/h` | 855 | State machine, MIDI threading, display link, many subviews |
| `SongsViewController.m/h` | 1000 | Collection view, MIDI, Bluetooth, complex state |
| `SongViewCell.m/h` | 537 | Complex geometry, constraint animation, MIDI display |
| `StyleKit.m/h` | 2236 | PaintCode-generated — replace icons with SF Symbols, keep colors |
| `NumbersBezierView.m/h` | 481 | Custom digit bezier paths — unique visual identity |
| `MIDIStatusView.m/h` | 434 | Complex ring animation with CADisplayLink |
| `CircleProgressView.m/h` | 314 | Animated CAShapeLayer progress ring |
| `TypeOnView.m/h` | 328 | Animated typing effect |
| `TrackLabels.m/h` | 259 | Corner label layout (recently updated for safe area) |
| `TimerView.m/h` | 159 | Timer display with NSTimer |
| `SongsListView.m/h` | 432 | Custom song list visualization |
| `BaseRing.m/h` | 131 | Ring drawing |
| `CenterRing.m/h` | ~150 | Interactive ring |
| `RingView.m/h` | 73 | Base ring class |
| `BarCountPickerView.m/h` | ~100 | Bar count picker |
| `BarCountSegmentControl.m/h` | 161 | Segment control |
| `SlantedGradientView.m/h` | 66 | Gradient drawing |
| `NumbersLabelView.m/h` | 198 | Number display coordinator |
| `SongCell.m/h` | 78 | Song cell |

### Never Migrate (C++/Obj-C++ CoreMIDI)

| File | Lines | Reason |
|---|---|---|
| `PGMidi.mm` | 610 | C++ CoreMIDI framework — no Swift equivalent |
| `PGMidiSession.mm` | 442 | MIDI clock threading/quantization |
| `PGMidiAllSources.mm` | 52 | MIDI source enumeration |
| `PGMidiFind.mm` | 57 | MIDI connection discovery |
| `PGMidiMessage.m/h` | 90 | MIDI message construction |

These stay as Obj-C/C++ and are accessed from Swift via the bridging header.

---

## Recommended Execution Order

1. **Phase 0** — Delete dead code (Song.h/m, iOSVersionDetection.h). Quick, zero risk.
2. **Phase 1** — SF Symbols. High visual impact, touches many files but each change is small and mechanical.
3. **Phase 2** — SF Rounded font. Central factory methods first (`getCornerLabelFont`, etc.), then individual call sites. Requires visual testing for size tuning.
4. **Phase 3 Tier 1** — Migrate trivial files to Swift (AppDelegate, SceneDelegate, BPMView, etc.).
5. **Phase 3 Tier 2** — Migrate modal VCs, consider SwiftUI for these.
6. **Phase 3 Tier 3+4** — Migrate cells and data-connected controllers as needed.
7. **Phase 3 Tier 5** — Leave as-is unless doing a full UI rewrite to SwiftUI.

---

## What NOT to Do

- Don't migrate StyleKit.m line-by-line to Swift — replace icons with SF Symbols, keep colors as a Swift enum/struct
- Don't migrate PGMidi to Swift — CoreMIDI's C API works better from Obj-C++
- Don't migrate the complex animation views (CircleProgressView, MIDIStatusView, NumbersBezierView) — they work fine and the risk/effort ratio is bad
- Don't migrate CountdownViewController or SongsViewController incrementally — they're too intertwined. Only worth it as part of a full SwiftUI rewrite
- Don't replace NumbersBezierView custom digit rendering with a font — the bezier-drawn numbers are a deliberate design choice (they animate between states)
