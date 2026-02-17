import SwiftUI

struct SongDetailView: View {
    @Environment(\.dismiss) private var dismiss
    let toolbarState: ToolbarState

    /// Non-nil when editing an existing song.
    let existingRecord: SongRecord?

    @State private var title: String
    @State private var key: String
    @State private var barCountIndex: Int
    @State private var controlChange: Int
    @State private var accentColor: AccentColor

    private static let barCountOptions = [4, 8, 16, 24, 32, 40, 48, 56, 64]

    private var isEditing: Bool { existingRecord != nil }

    init(toolbarState: ToolbarState, existingRecord: SongRecord? = nil) {
        self.toolbarState = toolbarState
        self.existingRecord = existingRecord

        if let record = existingRecord {
            _title = State(initialValue: record.title)
            _key = State(initialValue: record.key)
            let barInt = Int(record.barCount) ?? 0
            _barCountIndex = State(initialValue: barInt)
            _controlChange = State(initialValue: record.controlChange)
            _accentColor = State(initialValue: record.accentColor)
        } else {
            _title = State(initialValue: "Untitled")
            _key = State(initialValue: "C")
            _barCountIndex = State(initialValue: 0)
            _controlChange = State(initialValue: SongDetailView.nextAvailableCC())
            _accentColor = State(initialValue: .defaultAccent)
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Title", text: $title)
                        .foregroundStyle(Color(uiColor: DesignTokens.cellTextFieldColor))
                    TextField("Key", text: $key)
                        .foregroundStyle(Color(uiColor: DesignTokens.cellTextFieldColor))
                }

                Section {
                    Picker("Bar Count", selection: $barCountIndex) {
                        ForEach(Array(Self.barCountOptions.enumerated()), id: \.offset) { index, value in
                            Text("\(value)").tag(index)
                        }
                    }

                    Picker("CC", selection: $controlChange) {
                        ForEach(1...128, id: \.self) { value in
                            Text("\(value)").tag(value)
                        }
                    }
                }

                Section("Accent Color") {
                    HStack(spacing: 16) {
                        Spacer()
                        ForEach(AccentColor.allCases, id: \.rawValue) { color in
                            colorCircle(for: color)
                        }
                        Spacer()
                    }
                    .padding(.vertical, 8)
                    .listRowBackground(Color(uiColor: DesignTokens.tableBgColor))
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color(uiColor: DesignTokens.tableBgColor))
            .navigationTitle(isEditing ? "Edit Song" : "New Song")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Accent color circle

    @ViewBuilder
    private func colorCircle(for color: AccentColor) -> some View {
        let isSelected = accentColor == color
        Circle()
            .fill(Color(uiColor: color.tier1))
            .frame(width: 32, height: 32)
            .overlay {
                if isSelected {
                    Circle()
                        .strokeBorder(Color.white, lineWidth: 2)
                }
            }
            .onTapGesture { accentColor = color }
    }

    // MARK: - Save

    private func save() {
        let store = SongsDataStore.shared
        var records = store.currentRecords()

        let now = Date()
        let record = SongRecord(
            id: existingRecord?.id ?? UUID(),
            title: title,
            key: key,
            controlChange: controlChange,
            bpm: existingRecord?.bpm ?? "",
            barCount: "\(barCountIndex)",
            accentColor: accentColor,
            createdAt: existingRecord?.createdAt ?? now,
            updatedAt: now
        )

        if let existing = existingRecord,
           let index = records.firstIndex(where: { $0.id == existing.id }) {
            records[index] = record
        } else {
            records.append(record)
        }

        store.overwrite(with: records)
        toolbarState.onSongsChanged?()
        dismiss()
    }

    // MARK: - Helpers

    private static func nextAvailableCC() -> Int {
        let records = SongsDataStore.shared.currentRecords()
        let usedCCs = Set(records.map(\.controlChange))
        for cc in 1...128 {
            if !usedCCs.contains(cc) { return cc }
        }
        return 1
    }
}
