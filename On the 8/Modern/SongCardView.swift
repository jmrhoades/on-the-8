import SwiftUI

/// A single song card with toolbar rows and center ring.
///
/// Layout from Figma: VStack of top toolbar (96pt), ring, bottom toolbar (96pt).
/// Toolbars have 24pt horizontal padding, labels vertically centered.
/// In list mode, each label scales from its natural corner anchor for zoom.
///
/// Label behavior:
/// - Focused: show title/key only when user has edited them (non-empty).
/// - List: editable TextFields with placeholder text. Tap to edit.
/// - Keyboard stays modal: tapping dead space dismisses and saves.
struct SongCardView: View {
    let song: SongRecord
    let isFocused: Bool
    var clock: MIDIClockState
    var onFieldCommit: ((_ title: String?, _ key: String?) -> Void)?
    var onEditingChanged: ((Bool) -> Void)?
    var onAccentColorChanged: ((AccentColor) -> Void)?
    var onControlChangeChanged: ((Int) -> Void)?
    var onBarCountChanged: ((Int) -> Void)?
    var onHelpTapped: (() -> Void)?

    @State private var editTitle = ""
    @State private var editKey = ""
    @State private var showFlash = false
    @FocusState private var focusedField: Field?

    private enum Field { case title, key }

    private static let cardColor = Color(uiColor: .secondarySystemBackground)

    private static let labelFont: Font = .system(size: 32, weight: .light, design: .rounded)

    /// Scale factor: 1.0 when focused, proportionally smaller in list mode.
    private static let screenW = UIScreen.main.bounds.width
    private static let listScale: CGFloat = (screenW - 96) / screenW

    /// Fixed ring size — always the focused-mode dimension so ring never redraws on focus change.
    private static let ringSize: CGFloat = screenW - 64

    private var contentScale: CGFloat { isFocused ? 1.0 : Self.listScale }

    private var cornerRadius: CGFloat { 55 * contentScale }

    /// Accent when connected (idle, playing, or paused).
    private var accentColor: Color {
        if isFocused && clock.isConnected {
            return Color(uiColor: song.accentColor.tier1)
        }
        return Color(uiColor: .tertiaryLabel)
    }

    private var isEditing: Bool { focusedField != nil }

    var body: some View {
        VStack(spacing: 0) {
            // Top toolbar — 96pt tall, 24pt horizontal padding
            topToolbar

            // Center ring — overlay so the fixed ring size doesn't inflate the card's layout width
            Color.clear
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .overlay {
                    ProgressRingView(clock: clock, isFocused: isFocused, accent: song.accentColor)
                        .overlay { barCountOverlay }
                        .frame(width: Self.ringSize, height: Self.ringSize)
                        .scaleEffect(contentScale)
                }

            // Bottom toolbar — 96pt tall, 24pt horizontal padding
            bottomToolbar
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            showFlash ? Color(uiColor: song.accentColor.tier1) : Self.cardColor,
            in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        )
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .onChange(of: clock.barNumber) {
            guard clock.isPlaying, isFocused else { return }
            if clock.barNumber == clock.barCountUnit {
                withAnimation(.easeIn(duration: clock.transitionDuration * 3.9)) {
                    showFlash = true
                }
            } else if clock.barNumber == 1 || clock.barNumber == 0 {
                withAnimation(.easeOut(duration: clock.transitionDuration)) {
                    showFlash = false
                }
            }
        }
        .onChange(of: clock.isPlaying) {
            if !clock.isPlaying {
                withAnimation(.easeOut(duration: 0.3)) { showFlash = false }
            }
        }
        .onAppear { syncEditState() }
        .onChange(of: song) { syncEditState() }
        .onChange(of: focusedField) { _, new in
            let editing = new != nil
            onEditingChanged?(editing)
            if !editing { commitChanges() }
        }
        .onChange(of: isFocused) { _, focused in
            if focused && isEditing {
                commitAndDismiss()
            }
        }
    }

    // MARK: - Top Toolbar

    private static let waitingFont: Font = .system(size: 22, weight: .light, design: .rounded)

    private var topToolbar: some View {
        HStack {
            ZStack(alignment: .topLeading) {
                // Waiting state — shown when focused + disconnected
                VStack(alignment: .leading, spacing: 2) {
                    Text("Waiting for connection")
                        .font(Self.waitingFont)
                        .foregroundStyle(Color(uiColor: .label))
                    Text("MIDI clock signal needed")
                        .font(Self.waitingFont)
                        .foregroundStyle(Color(uiColor: .tertiaryLabel))
                }
                .opacity(isFocused && !clock.isConnected ? 1 : 0)

                // Title label — ZStack cross-fades between static text and editable field
                HStack {
                    ZStack(alignment: .leading) {
                        Text(song.title)
                            .font(Self.labelFont)
                            .foregroundStyle(titleColor)
                            .lineLimit(1)
                            .opacity(isFocused && clock.isConnected && !song.title.isEmpty ? 1 : 0)
                            .animation(.easeInOut(duration: 0.3), value: titleColor)

                        TextField("Song Title", text: $editTitle)
                            .font(Self.labelFont)
                            .foregroundStyle(titleColor)
                            .tint(Color(uiColor: song.accentColor.tier1))
                            .lineLimit(1)
                            .focused($focusedField, equals: .title)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .opacity(isFocused ? 0 : 1)
                            .allowsHitTesting(!isFocused)
                            .onSubmit { commitAndDismiss() }
                            .animation(.easeInOut(duration: 0.3), value: titleColor)
                    }

                    // Key label — ZStack cross-fades between static text and editable field
                    ZStack(alignment: .trailing) {
                        Text(focusedKeyText)
                            .font(Self.labelFont)
                            .foregroundStyle(keyColor)
                            .lineLimit(1)
                            .opacity(isFocused && clock.isConnected && !focusedKeyText.isEmpty ? 1 : 0)
                            .animation(.easeInOut(duration: 0.3), value: keyColor)

                        TextField("Key", text: $editKey)
                            .font(Self.labelFont)
                            .foregroundStyle(keyColor)
                            .tint(Color(uiColor: song.accentColor.tier1))
                            .multilineTextAlignment(.trailing)
                            .lineLimit(1)
                            .fixedSize()
                            .focused($focusedField, equals: .key)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .opacity(isFocused ? 0 : 1)
                            .allowsHitTesting(!isFocused)
                            .onSubmit { commitAndDismiss() }
                            .animation(.easeInOut(duration: 0.3), value: keyColor)
                    }
                }
                .opacity(isFocused && !clock.isConnected ? 0 : 1)
            }
            .scaleEffect(contentScale, anchor: .topLeading)

            Spacer()

            // Help button — visible in focused waiting state
            Button { onHelpTapped?() } label: {
                Image(systemName: "questionmark.circle")
                    .font(.system(size: 24, weight: .light))
            }
            .tint(Color(uiColor: .tertiaryLabel))
            .opacity(isFocused && !clock.isConnected ? 1 : 0)
            .allowsHitTesting(isFocused && !clock.isConnected)
        }
        .padding(.horizontal, 24)
        .frame(maxWidth: .infinity)
        .frame(height: 96)
    }

    // MARK: - Bottom Toolbar

    private var bottomToolbar: some View {
        ZStack {
            // Focused + connected: elapsed time (left) and BPM (right) display labels
            HStack {
                Text(clock.elapsedTime)
                    .font(Self.labelFont)
                    .foregroundStyle(accentColor)
                    .monospacedDigit()

                Spacer()

                Text(clock.bpm > 0 ? "\(clock.bpm)" : "")
                    .font(Self.labelFont)
                    .foregroundStyle(accentColor)
                    .monospacedDigit()
            }
            .opacity(isFocused && clock.isConnected ? 1 : 0)

            // List mode: CC picker (left) and accent color picker (right)
            HStack {
                ccPicker
                    .scaleEffect(contentScale, anchor: .bottomLeading)

                Spacer()

                accentColorPicker
                    .scaleEffect(contentScale, anchor: .bottomTrailing)
            }
            .opacity(isFocused ? 0 : 1)
        }
        .padding(.horizontal, 24)
        .frame(maxWidth: .infinity)
        .frame(height: 96)
    }

    // MARK: - CC Picker

    private var ccPicker: some View {
        Menu {
            ForEach(1...127, id: \.self) { value in
                Button {
                    onControlChangeChanged?(value)
                } label: {
                    if value == song.controlChange {
                        Label("CC \(value)", systemImage: "checkmark")
                    } else {
                        Text("CC \(value)")
                    }
                }
            }
        } label: {
            (Text("CC ")
                .foregroundColor(Color(uiColor: .label))
            + Text("\(song.controlChange)")
                .foregroundColor(Color(uiColor: song.accentColor.tier1)))
                .font(Self.labelFont)
        }
    }

    // MARK: - Accent Color Picker

    private var accentColorPicker: some View {
        Menu {
            ForEach(AccentColor.allCases, id: \.self) { color in
                Button {
                    onAccentColorChanged?(color)
                } label: {
                    Label(color.displayName, systemImage: song.accentColor == color ? "checkmark.circle.fill" : "circle.fill")
                        .tint(Color(uiColor: color.tier1))
                }
            }
        } label: {
            Circle()
                .fill(Color(uiColor: song.accentColor.tier1))
                .frame(width: 16, height: 16)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
    }

    // MARK: - Bar Count Overlay

    /// The current bar count picker index from the song's barCount string.
    private var barCountPickerIndex: Int {
        Int(song.barCount) ?? 1
    }

    /// Always present so it scales with the ring via scaleEffect.
    /// Visible in list mode when not connected; hidden when focused or playing.
    private var barCountVisible: Bool {
        !isFocused
    }

    private var barCountOverlay: some View {
        BarCountWheelPicker(
            selectedIndex: barCountPickerIndex,
            accentColor: Color(uiColor: song.accentColor.tier1)
        ) { newIndex in
            onBarCountChanged?(newIndex)
        }
        .opacity(barCountVisible ? 1 : 0)
        .allowsHitTesting(barCountVisible)
        .animation(.easeInOut(duration: 0.3), value: barCountVisible)
    }

    // MARK: - Helpers

    private var titleColor: Color {
        if isFocused && !clock.isConnected { return Color(uiColor: .secondaryLabel) }
        return song.title.isEmpty ? Color(uiColor: .secondaryLabel) : Color(uiColor: song.accentColor.tier1)
    }

    private var keyColor: Color {
        if isFocused && !clock.isConnected { return Color(uiColor: .secondaryLabel) }
        return focusedKeyText.isEmpty ? Color(uiColor: .secondaryLabel) : Color(uiColor: song.accentColor.tier1)
    }

    private var focusedKeyText: String {
        if let note = clock.lastReceivedNote { return note }
        return song.key
    }

    private func syncEditState() {
        editTitle = song.title
        editKey = song.key
    }

    private func commitAndDismiss() {
        commitChanges()
        focusedField = nil
    }

    private func commitChanges() {
        let titleChanged = editTitle != song.title ? editTitle : nil
        let keyChanged = editKey != song.key ? editKey : nil
        if titleChanged != nil || keyChanged != nil {
            onFieldCommit?(titleChanged, keyChanged)
        }
    }
}

// MARK: - Bar Count Wheel Picker

/// Horizontal 3D wheel picker for selecting bar count.
/// Single label per item with smooth hyperbolic falloffs for scale, opacity, and rotation.
private struct BarCountWheelPicker: View {
    let selectedIndex: Int
    let accentColor: Color
    let onSelect: (Int) -> Void

    private let options = SongsObservableStore.barCountOptions
    /// Scale factor: 44pt selected / 40pt default
    private let selectedScale: CGFloat = 44.0 / 40.0

    @State private var scrolledIndex: Int?

    var body: some View {
        GeometryReader { geo in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 20) {
                    ForEach(options.indices, id: \.self) { index in
                        Text("\(options[index])")
                            .font(.system(size: 40, weight: .light, design: .rounded))
                            .foregroundStyle(scrolledIndex == index ? accentColor : Color(uiColor: .tertiaryLabel))
                            .animation(.easeInOut(duration: 0.3), value: scrolledIndex)
                            .fixedSize()
                            .scrollTransition { content, phase in
                                let d = abs(phase.value)
                                return content
                                    .opacity(0.25 + 0.75 / (1 + d * 2.5))
                                    .scaleEffect(1 + (selectedScale - 1) / (1 + d * 3))
                                    .rotation3DEffect(
                                        .degrees(phase.value * 8),
                                        axis: (x: 0, y: 1, z: 0)
                                    )
                            }
                            .id(index)
                    }
                }
                .frame(height: geo.size.height)
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.viewAligned(limitBehavior: .always))
            .scrollPosition(id: $scrolledIndex)
            .contentMargins(.horizontal, geo.size.width / 2 - 20, for: .scrollContent)
            .contentShape(Circle())
            .mask(
                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0),
                        .init(color: .clear, location: 0.1),
                        .init(color: .white, location: 0.35),
                        .init(color: .white, location: 0.65),
                        .init(color: .clear, location: 0.9),
                        .init(color: .clear, location: 1.0)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
        }
        .onAppear { scrolledIndex = selectedIndex }
        .onChange(of: scrolledIndex) { _, newIndex in
            if let newIndex {
                if newIndex != selectedIndex { onSelect(newIndex) }
            } else {
                // Scroll landed between items — snap back to last valid position
                scrolledIndex = selectedIndex
            }
        }
    }
}

// MARK: - Previews

#Preview("Focused - Not Connected") {
    let clock = MIDIClockState()
    VStack {
        Spacer()
        SongCardView(
            song: SongRecord(title: "Song Title", key: "C#", controlChange: 1, bpm: "140", barCount: "3"),
            isFocused: true,
            clock: clock
        )
    }
    .ignoresSafeArea(edges: .bottom)
    .background(.black)
    .preferredColorScheme(.dark)
}

#Preview("Focused - Empty Song") {
    let clock = MIDIClockState()
    VStack {
        Spacer()
        SongCardView(
            song: SongRecord(title: "", key: "", controlChange: 1, bpm: "", barCount: "1"),
            isFocused: true,
            clock: clock
        )
    }
    .ignoresSafeArea(edges: .bottom)
    .background(.black)
    .preferredColorScheme(.dark)
}

#Preview("Focused - Playing") {
    let clock = MIDIClockState()
    VStack {
        Spacer()
        SongCardView(
            song: SongRecord(title: "Song Title", key: "C#", controlChange: 1, bpm: "140", barCount: "3"),
            isFocused: true,
            clock: clock
        )
    }
    .ignoresSafeArea(edges: .bottom)
    .background(.black)
    .preferredColorScheme(.dark)
    .onAppear {
        clock.isConnected = true
        clock.isPlaying = true
        clock.barNumber = 5
        clock.bpm = 140
    }
}

#Preview("List Mode - Edited") {
    let screenW: CGFloat = 393
    let screenH: CGFloat = 852
    let listW = screenW - 96
    let listH = listW * screenH / screenW
    let clock = MIDIClockState()
    SongCardView(
        song: SongRecord(title: "Song Title", key: "C#", controlChange: 1, bpm: "140", barCount: "3"),
        isFocused: false,
        clock: clock
    )
    .frame(width: listW, height: listH)
    .background(.black)
    .preferredColorScheme(.dark)
}

#Preview("List Mode - Empty") {
    let screenW: CGFloat = 393
    let screenH: CGFloat = 852
    let listW = screenW - 96
    let listH = listW * screenH / screenW
    let clock = MIDIClockState()
    SongCardView(
        song: SongRecord(title: "", key: "", controlChange: 1, bpm: "", barCount: "1"),
        isFocused: false,
        clock: clock
    )
    .frame(width: listW, height: listH)
    .background(.black)
    .preferredColorScheme(.dark)
}
