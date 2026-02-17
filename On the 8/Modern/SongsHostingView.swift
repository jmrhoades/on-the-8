import SwiftUI

/// SwiftUI root view. Hosts the UIKit SongsViewController and provides
/// a bottom toolbar with `.toolbarBackground(.hidden)` to eliminate
/// the iOS 26 Liquid Glass gradient that UIToolbar cannot suppress.
///
/// Text-only modes (focused, waiting) use a custom bottom overlay to
/// avoid iOS 26 glass pill styling on toolbar items. The toolbar is
/// only used in list mode where buttons benefit from glass pills.
struct SongsHostingView: View {
    @StateObject private var toolbarState = ToolbarState()
    @State private var showAbout = false
    @State private var songDetailRecord: SongRecord?
    @State private var showSongDetail = false

    private var showToolbar: Bool {
        toolbarState.isToolbarVisible && toolbarState.mode == .list
    }

    private var showOverlay: Bool {
        toolbarState.isToolbarVisible && toolbarState.mode != .list
    }

    var body: some View {
        NavigationStack {
            SongsViewControllerRepresentable(toolbarState: toolbarState)
                .ignoresSafeArea()
                .overlay(alignment: .bottom) {
                    if showOverlay {
                        bottomOverlay
                            .padding(.bottom, 8)
                    }
                }
                .toolbar {
                    ToolbarItemGroup(placement: .bottomBar) {
                        if showToolbar {
                            listToolbar
                        }
                    }
                }
                .toolbarBackground(.hidden, for: .bottomBar)
                .toolbar(
                    showToolbar ? .visible : .hidden,
                    for: .bottomBar
                )
                .navigationBarHidden(true)
                .sheet(isPresented: $showAbout) {
                    AboutView()
                }
                .sheet(isPresented: $showSongDetail) {
                    SongDetailView(
                        toolbarState: toolbarState,
                        existingRecord: songDetailRecord
                    )
                }
        }
        .preferredColorScheme(.dark)
        .onReceive(toolbarState.objectWillChange) {
            // When ObjC sets editingSong, open the edit sheet
            if let bridge = toolbarState.editingSong {
                songDetailRecord = bridge.toSongRecord()
                toolbarState.editingSong = nil
                showSongDetail = true
            }
            // When SwiftUI "+" button sets showSongDetail flag
            if toolbarState.showSongDetail {
                songDetailRecord = nil
                toolbarState.showSongDetail = false
                showSongDetail = true
            }
        }
    }

    // MARK: - Bottom overlay for text-only modes

    @ViewBuilder
    private var bottomOverlay: some View {
        switch toolbarState.mode {
        case .focused:
            focusedOverlay
        case .waiting:
            waitingOverlay
        default:
            EmptyView()
        }
    }

    // MARK: - Focused: timer + BPM

    private var focusedOverlay: some View {
        HStack {
            Text(toolbarState.timerText)
                .font(.system(.body, design: .monospaced))
                .foregroundStyle(Color(uiColor: toolbarState.timerColor))
            Spacer()
            Text(toolbarState.bpmText)
                .font(.system(.body, design: .monospaced))
                .foregroundStyle(Color(uiColor: toolbarState.bpmColor))
        }
        .padding(.horizontal, 20)
    }

    // MARK: - Waiting: connection message

    private var waitingOverlay: some View {
        Text("Waiting for connection")
            .font(.system(size: 15))
            .foregroundStyle(Color(uiColor: DesignTokens.gray2))
    }

    // MARK: - List: action buttons (in toolbar with glass pills)

    private var listToolbar: some View {
        Group {
            Button { showAbout = true } label: {
                Image(systemName: "questionmark.circle")
            }
            Spacer()
            Button { toolbarState.onDeleteTap?() } label: {
                Image(systemName: "trash")
            }
            .disabled(!toolbarState.deleteEnabled)
            Button { toolbarState.onMIDITap?() } label: {
                Image(systemName: "antenna.radiowaves.left.and.right")
            }
            Button {
                songDetailRecord = nil
                showSongDetail = true
            } label: {
                Image(systemName: "plus")
            }
        }
    }
}
