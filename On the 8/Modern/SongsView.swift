import SwiftUI
import CoreAudioKit

/// Main song carousel view.
///
/// ZStack-based carousel — no ScrollView layout to fight.
/// Focused: card fills available area (top safe → screen bottom).
/// List: card proportionally smaller, centered, drag to page.
///
/// Animated per card: width, height, offset, opacity.
/// Animated inside SongCardView: corner radius, ring padding, font sizes.
struct SongsView: View {
    @StateObject private var clock = MIDIClockState()
    @StateObject private var store = SongsObservableStore()

    @State private var selectedID: SongRecord.ID?
    @State private var isFocused: Bool = true
    @State private var showBluetoothMIDI = false
    @State private var showAbout = false
    @State private var hiddenIDs: Set<SongRecord.ID> = []
    @State private var dragOffset: CGFloat = 0
    @State private var isEditingField = false

    // MARK: - Body

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
                ZStack {
                    Color.black
                        .ignoresSafeArea()

                    if store.songs.isEmpty {
                        emptyState
                    } else {
                        songCarousel(in: geo)
                    }
                }
            }
            .ignoresSafeArea(.keyboard)
            .toolbar(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .bottomBar) {
                    Button { showAbout = true } label: {
                        Image(systemName: "questionmark.circle")
                    }
                    .tint(Color(uiColor: .tertiaryLabel))
                }

                ToolbarItem(placement: .bottomBar) {
                    Spacer()
                }

                if isFocused {
                    if #available(iOS 26.0, *) {
                        ToolbarItem(placement: .bottomBar) {
                            waitingLabel
                        }
                        .sharedBackgroundVisibility(.hidden)
                    } else {
                        ToolbarItem(placement: .bottomBar) {
                            waitingLabel
                        }
                    }
                } else {
                    ToolbarItem(placement: .bottomBar) {
                        Button { deleteSelectedSong() } label: {
                            Image(systemName: "trash")
                        }
                        .tint(Color(uiColor: .tertiaryLabel))
                        .disabled(store.songs.isEmpty)
                    }

                    ToolbarItem(placement: .bottomBar) {
                        Button { showBluetoothMIDI = true } label: {
                            Image(systemName: "antenna.radiowaves.left.and.right")
                        }
                        .tint(Color(uiColor: .tertiaryLabel))
                    }

                    ToolbarItem(placement: .bottomBar) {
                        Button { addSong() } label: {
                            Image(systemName: "plus")
                        }
                        .tint(Color(uiColor: .tertiaryLabel))
                    }
                }
            }
            .onAppear {
                clock.startMonitoring()
                if store.songs.isEmpty {
                    store.addSong()
                }
                selectedID = store.songs.first?.id
                updateBarCountForSelection()
            }
            .onDisappear {
                clock.stopMonitoring()
            }
            .onChange(of: selectedID) {
                updateBarCountForSelection()
            }
            .onReceive(NotificationCenter.default.publisher(for: .midiCCReceived)) { note in
                handleCCMessage(note)
            }
            .sheet(isPresented: $showBluetoothMIDI) {
                BluetoothMIDIView()
            }
            .sheet(isPresented: $showAbout) {
                AboutView()
            }
        }
    }

    // MARK: - Song Carousel

    private func songCarousel(in geo: GeometryProxy) -> some View {
        let availW = geo.size.width
        let availH = geo.size.height
        // Focused card: from content top to device bottom (behind toolbar)
        let focusedH = UIScreen.main.bounds.height - geo.frame(in: .global).minY
        let bottomExtension = focusedH - availH
        let listW = availW - 96
        let listH = listW * focusedH / availW
        let gap: CGFloat = 16

        return ZStack {
            ForEach(store.songs) { song in
                let isSelected = isFocused && song.id == selectedID
                SongCardView(
                    song: song,
                    isFocused: isSelected,
                    clock: clock,
                    onFieldCommit: { title, key in
                        store.updateSongField(id: song.id, title: title, key: key)
                    },
                    onEditingChanged: { editing in
                        isEditingField = editing
                    },
                    onAccentColorChanged: { color in
                        store.updateSongAccentColor(id: song.id, color: color)
                    }
                )
                    .frame(width: isSelected ? availW : listW,
                           height: isSelected ? focusedH : listH)
                    .offset(x: xOffset(for: song, cardWidth: listW, gap: gap),
                            y: isSelected ? bottomExtension / 2 : 0)
                    .opacity(cardOpacity(for: song))
                    .onTapGesture {
                        if isEditingField {
                            // Dismiss keyboard — tapping dead space saves and closes
                            UIApplication.shared.sendAction(
                                #selector(UIResponder.resignFirstResponder),
                                to: nil, from: nil, for: nil
                            )
                            return
                        }
                        if !isFocused { selectedID = song.id }
                        withAnimation(.spring(duration: 0.4, bounce: 0.1)) {
                            isFocused.toggle()
                        }
                    }
            }
        }
        .frame(width: availW, height: availH)
        .gesture(
            DragGesture()
                .onChanged { value in
                    guard !isFocused else { return }
                    dragOffset = value.translation.width
                }
                .onEnded { value in
                    guard !isFocused else { return }
                    let predicted = value.predictedEndTranslation.width
                    withAnimation(.spring(duration: 0.3, bounce: 0.1)) {
                        if predicted < -50 {
                            selectNext()
                        } else if predicted > 50 {
                            selectPrevious()
                        }
                        dragOffset = 0
                    }
                }
        )
    }

    // MARK: - Offset

    private func xOffset(for song: SongRecord, cardWidth: CGFloat, gap: CGFloat) -> CGFloat {
        guard let selIdx = selectedIndex else { return 0 }
        let idx = store.songs.firstIndex(where: { $0.id == song.id }) ?? 0
        let baseOffset = CGFloat(idx - selIdx) * (cardWidth + gap)
        if isFocused { return baseOffset }
        return baseOffset + dragOffset
    }

    // MARK: - Helpers

    private func cardOpacity(for song: SongRecord) -> Double {
        if hiddenIDs.contains(song.id) { return 0 }
        if isFocused && song.id != selectedID { return 0 }
        return 1
    }

    private func selectNext() {
        guard let idx = selectedIndex, idx < store.songs.count - 1 else { return }
        selectedID = store.songs[idx + 1].id
    }

    private func selectPrevious() {
        guard let idx = selectedIndex, idx > 0 else { return }
        selectedID = store.songs[idx - 1].id
    }

    private var waitingLabel: some View {
        Text(!clock.isConnected ? "Waiting for connection" : "")
            .font(.system(size: 22, weight: .regular, design: .rounded))
            .foregroundStyle(Color(uiColor: .tertiaryLabel))
            .lineLimit(1)
            .fixedSize()
    }

    // MARK: - Empty State

    private var emptyState: some View {
        Image(systemName: "music.note")
            .font(.system(size: 120, weight: .ultraLight))
            .foregroundStyle(Color.white.opacity(0.1))
    }

    // MARK: - Actions

    private var selectedSong: SongRecord? {
        store.songs.first { $0.id == selectedID }
    }

    private var selectedIndex: Int? {
        store.songs.firstIndex { $0.id == selectedID }
    }

    private func addSong() {
        let insertAfter = selectedIndex
        let newIndex = (insertAfter ?? -1) + 1

        withAnimation(.easeInOut(duration: 0.3)) {
            store.addSong(afterIndex: insertAfter)
        }
        guard store.songs.indices.contains(newIndex) else { return }
        let newID = store.songs[newIndex].id
        hiddenIDs.insert(newID)

        withAnimation(.easeInOut(duration: 0.3)) {
            selectedID = newID
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            withAnimation(.spring(duration: 0.4, bounce: 0.15)) {
                _ = hiddenIDs.remove(newID)
            }
        }
    }

    private func deleteSelectedSong() {
        guard let id = selectedID, let index = selectedIndex else { return }

        let nextID: SongRecord.ID?
        if store.songs.count <= 1 {
            nextID = nil
        } else {
            let next = index < store.songs.count - 1 ? index + 1 : index - 1
            nextID = store.songs[next].id
        }

        _ = withAnimation(.easeOut(duration: 0.25)) {
            hiddenIDs.insert(id)
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            withAnimation(.easeInOut(duration: 0.3)) {
                _ = hiddenIDs.remove(id)
                if let deleteIndex = store.songs.firstIndex(where: { $0.id == id }) {
                    store.deleteSong(at: deleteIndex)
                }
                selectedID = nextID
            }
        }
    }

    private func updateBarCountForSelection() {
        guard let song = selectedSong else { return }
        let unit = store.barCountUnit(for: song)
        clock.setBarCountUnit(unit)
    }

    private func handleCCMessage(_ notification: Notification) {
        guard let info = notification.userInfo,
              let cc = info["cc"] as? Int,
              let value = info["value"] as? Int,
              cc == 1, value > 0, value < 127,
              isFocused else { return }

        if let index = store.indexForControlChange(value) {
            let song = store.songs[index]
            guard song.id != selectedID else { return }
            withAnimation {
                selectedID = song.id
            }
            updateBarCountForSelection()
        }
    }
}

// MARK: - Bluetooth MIDI View

struct BluetoothMIDIView: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> UINavigationController {
        let btVC = CABTMIDILocalPeripheralViewController()
        let nav = UINavigationController(rootViewController: btVC)
        nav.modalPresentationStyle = .formSheet
        return nav
    }

    func updateUIViewController(_ uiViewController: UINavigationController, context: Context) {}
}
