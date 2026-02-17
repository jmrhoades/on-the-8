import SwiftUI
import Combine

/// Observable bridge between ObjC SongsViewController and SwiftUI toolbar.
///
/// SongsViewController sets properties via `@objcMembers`; SwiftUI observes
/// changes via `ObservableObject` and re-renders the toolbar content.
@objcMembers
public final class ToolbarState: NSObject, ObservableObject {

    // MARK: - Toolbar mode

    @objc public enum Mode: Int {
        case focused  = 0  // timer + BPM labels
        case waiting  = 1  // "Waiting for connection"
        case list     = 2  // info, delete, midi, add buttons
    }

    public var mode: Mode = .waiting { didSet { objectWillChange.send() } }

    // MARK: - Label content (focused mode)

    public var timerText: String = "00:00" { didSet { objectWillChange.send() } }
    public var timerColor: UIColor = DesignTokens.gray1 { didSet { objectWillChange.send() } }
    public var bpmText: String = "" { didSet { objectWillChange.send() } }
    public var bpmColor: UIColor = DesignTokens.gray1 { didSet { objectWillChange.send() } }

    // MARK: - Button state (list mode)

    public var deleteEnabled: Bool = false { didSet { objectWillChange.send() } }

    // MARK: - Visibility

    public var isToolbarVisible: Bool = true { didSet { objectWillChange.send() } }

    // MARK: - Song detail sheet

    /// Set by ObjC when user taps a song cell in list mode; SwiftUI presents the edit sheet.
    public var editingSong: SongRecordBridge? {
        didSet { objectWillChange.send() }
    }

    /// Triggers the song detail sheet in create mode.
    public var showSongDetail: Bool = false { didSet { objectWillChange.send() } }

    // MARK: - Action callbacks (set by ObjC VC, called from SwiftUI)

    public var onDeleteTap: (() -> Void)?
    public var onMIDITap: (() -> Void)?
    public var onSongsChanged: (() -> Void)?
}
