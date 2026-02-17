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
    @ObservedObject var clock: MIDIClockState
    var onFieldCommit: ((_ title: String?, _ key: String?) -> Void)?
    var onEditingChanged: ((Bool) -> Void)?
    var onAccentColorChanged: ((AccentColor) -> Void)?

    @State private var editTitle = ""
    @State private var editKey = ""
    @FocusState private var focusedField: Field?

    private enum Field { case title, key }

    /// Dark Elevated Primary — always 1C1C1E regardless of mode.
    private static let cardColor = Color(red: 28/255, green: 28/255, blue: 30/255)

    private static let labelFont: Font = .system(size: 32, weight: .light, design: .rounded)

    /// Scale factor: 1.0 when focused, proportionally smaller in list mode.
    private static let screenW = UIScreen.main.bounds.width
    private static let listScale: CGFloat = (screenW - 96) / screenW

    private var contentScale: CGFloat { isFocused ? 1.0 : Self.listScale }

    private var cornerRadius: CGFloat { 55 * contentScale }

    private var accentColor: Color {
        if isFocused && clock.isPlaying {
            return Color(uiColor: song.accentColor.tier1)
        }
        return Color(uiColor: .tertiaryLabel)
    }

    private var isEditing: Bool { focusedField != nil }

    var body: some View {
        VStack(spacing: 0) {
            // Top toolbar — 96pt tall, 24pt horizontal padding
            topToolbar

            // Center ring — fills space between toolbars
            ProgressRingView(clock: clock)
                .padding(32)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Bottom toolbar — 96pt tall, 24pt horizontal padding
            bottomToolbar
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            Self.cardColor,
            in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        )
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .ignoresSafeArea(.keyboard)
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

    private var topToolbar: some View {
        HStack {
            // Title label — ZStack cross-fades between static text and editable field
            ZStack(alignment: .leading) {
                Text(song.title)
                    .font(Self.labelFont)
                    .foregroundStyle(accentColor)
                    .lineLimit(1)
                    .opacity(isFocused && !song.title.isEmpty ? 1 : 0)

                TextField("Song Title", text: $editTitle)
                    .font(Self.labelFont)
                    .foregroundStyle(accentColor)
                    .tint(Color(uiColor: song.accentColor.tier1))
                    .lineLimit(1)
                    .focused($focusedField, equals: .title)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .opacity(isFocused ? 0 : 1)
                    .allowsHitTesting(!isFocused)
                    .onSubmit { commitAndDismiss() }
            }
            .scaleEffect(contentScale, anchor: .topLeading)

            

            // Key label — ZStack cross-fades between static text and editable field
            ZStack(alignment: .trailing) {
                Text(focusedKeyText)
                    .font(Self.labelFont)
                    .foregroundStyle(accentColor)
                    .lineLimit(1)
                    .opacity(isFocused && !focusedKeyText.isEmpty ? 1 : 0)

                TextField("Key", text: $editKey)
                    .font(Self.labelFont)
                    .foregroundStyle(accentColor)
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
            }
            .scaleEffect(contentScale, anchor: .topTrailing)
        }
        .padding(.horizontal, 24)
        .frame(maxWidth: .infinity)
        .frame(height: 96)
    }

    // MARK: - Bottom Toolbar

    private var bottomToolbar: some View {
        HStack {
            ZStack(alignment: .leading) {
                Text("CC \(song.controlChange)")
                    .font(Self.labelFont)
                    .foregroundStyle(accentColor)
                    .opacity(isFocused ? 0 : 1)

                Text(clock.isPlaying ? clock.elapsedTime : "")
                    .font(Self.labelFont)
                    .foregroundStyle(accentColor)
                    .monospacedDigit()
                    .opacity(isFocused && clock.isPlaying ? 1 : 0)
            }
            .scaleEffect(contentScale, anchor: .bottomLeading)

            Spacer()

            ZStack(alignment: .trailing) {
                accentColorPicker
                    .opacity(isFocused ? 0 : 1)

                Text(clock.bpm > 0 ? "\(clock.bpm)" : "")
                    .font(Self.labelFont)
                    .foregroundStyle(accentColor)
                    .monospacedDigit()
                    .opacity(isFocused && clock.isPlaying ? 1 : 0)
            }
            .scaleEffect(contentScale, anchor: .bottomTrailing)
        }
        .padding(.horizontal, 24)
        .frame(maxWidth: .infinity)
        .frame(height: 96)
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

    // MARK: - Helpers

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
        clock.progress = 0.65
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
