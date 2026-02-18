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

    // Gesture state
    private enum DragAxis { case undecided, horizontal, vertical }
    @State private var dragAxis: DragAxis = .undecided
    @State private var focusPullOffset: CGFloat = 0
    @State private var dismissingID: SongRecord.ID? = nil
    @State private var dismissOffset: CGFloat = 0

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
                if !isFocused || !clock.isConnected {
                    ToolbarItem(placement: .bottomBar) {
                        Button { showAbout = true } label: {
                            Image(systemName: "questionmark.circle")
                        }
                        .tint(Color(uiColor: .tertiaryLabel))
                    }

                    ToolbarItem(placement: .bottomBar) {
                        Spacer()
                    }
                }

                if isFocused && !clock.isConnected {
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
                }

                if !isFocused {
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
        let gap: CGFloat = 20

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
                    },
                    onControlChangeChanged: { cc in
                        store.updateSongControlChange(id: song.id, cc: cc)
                    },
                    onBarCountChanged: { pickerIndex in
                        store.updateSongBarCount(id: song.id, pickerIndex: pickerIndex)
                        updateBarCountForSelection()
                    }
                )
                    .frame(width: isSelected ? availW : listW,
                           height: isSelected ? focusedH : listH)
                    .offset(x: xOffset(for: song, cardWidth: listW, gap: gap),
                            y: cardYOffset(for: song, isSelected: isSelected, bottomExtension: bottomExtension))
                    .scaleEffect(cardScale(for: song, isSelected: isSelected))
                    .opacity(cardOpacity(for: song))
                    .onTapGesture {
                        guard dismissingID == nil else { return }
                        if isEditingField {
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
                    let dx = value.translation.width
                    let dy = value.translation.height

                    if isFocused {
                        // Gesture 1: pull down to unfocus
                        focusPullOffset = max(dy, 0)
                    } else {
                        // List mode: decide axis on first significant movement
                        if dragAxis == .undecided {
                            let total = abs(dx) + abs(dy)
                            guard total > 10 else { return }
                            dragAxis = abs(dx) >= abs(dy) ? .horizontal : .vertical
                            if dragAxis == .vertical {
                                dismissingID = cardIDNearestTo(
                                    point: value.startLocation,
                                    cardWidth: listW, gap: gap,
                                    containerWidth: availW
                                )
                            }
                        }

                        switch dragAxis {
                        case .horizontal:
                            dragOffset = dx
                        case .vertical:
                            dismissOffset = min(dy, 0) // upward only
                        case .undecided:
                            break
                        }
                    }
                }
                .onEnded { value in
                    if isFocused {
                        handleFocusPullEnd(value)
                    } else if dragAxis == .horizontal {
                        let predicted = value.predictedEndTranslation.width
                        withAnimation(.spring(duration: 0.3, bounce: 0.1)) {
                            if predicted < -50 {
                                selectNext()
                            } else if predicted > 50 {
                                selectPrevious()
                            }
                            dragOffset = 0
                        }
                        dragAxis = .undecided
                    } else if dragAxis == .vertical {
                        handleDismissEnd(value)
                        dragAxis = .undecided
                    } else {
                        dragAxis = .undecided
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

    private func cardYOffset(for song: SongRecord, isSelected: Bool, bottomExtension: CGFloat) -> CGFloat {
        if isSelected && isFocused {
            return bottomExtension / 2 + focusPullOffset * 0.5
        }
        if song.id == dismissingID {
            return dismissOffset
        }
        return 0
    }

    private func cardScale(for song: SongRecord, isSelected: Bool) -> CGFloat {
        if isSelected && isFocused {
            return 1.0 - min(focusPullOffset / 1000, 0.1)
        }
        if song.id == dismissingID {
            let progress = min(abs(dismissOffset) / 300, 1.0)
            return 1.0 - progress * 0.15
        }
        return 1.0
    }

    private func cardIDNearestTo(point: CGPoint, cardWidth: CGFloat, gap: CGFloat, containerWidth: CGFloat) -> SongRecord.ID? {
        guard let selIdx = selectedIndex else { return selectedID }
        let containerCenter = containerWidth / 2
        var bestID = selectedID
        var bestDist = CGFloat.greatestFiniteMagnitude
        for (i, song) in store.songs.enumerated() {
            let baseOffset = CGFloat(i - selIdx) * (cardWidth + gap)
            let cardCenter = containerCenter + baseOffset + dragOffset
            let dist = abs(point.x - cardCenter)
            if dist < bestDist {
                bestDist = dist
                bestID = song.id
            }
        }
        return bestID
    }

    private func handleFocusPullEnd(_ value: DragGesture.Value) {
        let drag = value.translation.height
        let predicted = value.predictedEndTranslation.height
        if drag > 80 || predicted > 300 {
            withAnimation(.spring(duration: 0.4, bounce: 0.1)) {
                isFocused = false
                focusPullOffset = 0
            }
        } else {
            withAnimation(.spring(duration: 0.3, bounce: 0.15)) {
                focusPullOffset = 0
            }
        }
    }

    private func handleDismissEnd(_ value: DragGesture.Value) {
        let drag = abs(value.translation.height)
        let velocity = abs(value.predictedEndTranslation.height)
        guard let dismissID = dismissingID else {
            dismissOffset = 0
            return
        }

        if drag > 150 || velocity > 500 {
            // Fly off screen + delete
            let screenHeight = UIScreen.main.bounds.height
            withAnimation(.spring(duration: 0.3, bounce: 0)) {
                dismissOffset = -(screenHeight + 200)
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                let index = store.songs.firstIndex { $0.id == dismissID }
                let nextID: SongRecord.ID?
                if store.songs.count <= 1 {
                    nextID = nil
                } else if let idx = index {
                    let next = idx < store.songs.count - 1 ? idx + 1 : idx - 1
                    nextID = store.songs[next].id
                } else {
                    nextID = selectedID
                }

                withAnimation(.spring(duration: 0.3, bounce: 0.1)) {
                    if let idx = store.songs.firstIndex(where: { $0.id == dismissID }) {
                        store.deleteSong(at: idx)
                    }
                    dismissingID = nil
                    dismissOffset = 0
                    selectedID = nextID
                }
            }
        } else {
            // Snap back
            withAnimation(.spring(duration: 0.3, bounce: 0.15)) {
                dismissOffset = 0
                dismissingID = nil
            }
        }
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

// MARK: - Previews

#Preview("Songs View") {
    SongsView()
        .preferredColorScheme(.dark)
}
