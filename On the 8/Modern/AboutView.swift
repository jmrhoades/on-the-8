import SwiftUI

/// Native SwiftUI About & Help screen with expandable help topics.
struct AboutView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    helpSections
                    aboutSection
                }
                .padding(32)
            }
            .background(Color.black)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .medium))
                    }
                    .tint(Color(uiColor: .secondaryLabel))
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Help Sections

    private var helpSections: some View {
        VStack(alignment: .leading, spacing: 0) {
            HelpSection(
                title: "Connect MIDI via Wi-Fi",
                steps: [
                    "Make sure your iOS device and your Mac are on the same Wi-Fi network.",
                    "Open the Audio MIDI Setup app on your Mac.",
                    "Select Show MIDI Studio from the Window menu.",
                    "Double click the Network icon to open MIDI Network Setup.",
                    "If there's no session, add and enable a MIDI Network Session.",
                    "Select your device from the Directory.",
                    "Wait for On the 8 to connect. If it fails the first time, try again.",
                    "Once connected, open your DAW of choice, like Ableton Live.",
                    "Open your DAW's MIDI preferences settings and enable Sync on the Network Session Output.",
                    "Hit Stop then Play on your DAW. On the 8 should begin playing.",
                ]
            )
            HelpSection(
                title: "Connect MIDI via Bluetooth",
                steps: [
                    "Open on the 8, tap on a song to get to the Songs view, tap on the Bluetooth icon in the lower right corner of the screen.",
                    "Turn on Advertise MIDI service.",
                    "On your Mac, open the Audio MIDI Setup app.",
                    "Select Show MIDI Studio from the Window menu.",
                    "Double click the Bluetooth icon in the MIDI Studio window.",
                    "Your iOS device should appear in the device list, click its Connect button.",
                    "Once connected, open your DAW of choice, like Ableton Live.",
                    "Open your DAW's MIDI preferences settings and enable Sync on your device's Bluetooth Output.",
                    "Select a song in On the 8.",
                    "Hit Stop then Play on your DAW. On the 8 should begin playing.",
                ]
            )
            HelpSection(
                title: "Connect MIDI via Hardware",
                steps: [
                    "Use the USB Camera Adapter to plug a USB MIDI interface into your iOS device.",
                    "On the 8 should connect.",
                    "Connect your iOS device's MIDI in to a MIDI clock source.",
                    "Hit Play on your MIDI clock source. On the 8 should begin playing.",
                ]
            )
            HelpSection(
                title: "Display Notes in Place of Key",
                steps: [
                    "Create a new MIDI track in your DAW.",
                    "Set the MIDI output of the track to the MIDI interface that's connected to your iOS device.",
                    "Any MIDI notes played on this track will be displayed in the upper right corner of On the 8.",
                ]
            )
            HelpSection(
                title: "Change Songs with MIDI CC 1",
                steps: [
                    "Create a new MIDI track in your DAW.",
                    "Set the MIDI output of the track to the MIDI interface that's connected to your iOS device.",
                    "If using Ableton Live, create a new MIDI clip in that MIDI track.",
                    "Draw in some automation for MIDI CC 1 - (Modulation). On the 8 songs' CC value maps to the current incoming MIDI CC 1 value. Changing MIDI CC 1 selects and shows the corresponding song in On the 8. If no match exists, the CC 1 messages are ignored.",
                ]
            )
        }
    }

    // MARK: - About Section

    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Image("AppIcon")
                .resizable()
                .frame(width: 76, height: 76)
                .clipShape(RoundedRectangle(cornerRadius: 17))
                .padding(.bottom, 8)

            Text("On the 8 is a MIDI clock display for coordinated performance.")
                .font(.system(size: 18, weight: .regular, design: .rounded))
                .foregroundStyle(Color(uiColor: .secondaryLabel))

            Text("It shows the progress of a song in the context of an adjustable bar interval. It also displays BPM, elapsed time, song title and either key or received MIDI notes.")
                .font(.system(size: 18, weight: .regular, design: .rounded))
                .foregroundStyle(Color(uiColor: .secondaryLabel))

            Divider()
                .background(Color(uiColor: .separator))
                .padding(.top, 32)

            (Text("On the 8 was made by ")
                + Text("[Justin Rhoades](https://jmrhoades.com)")
                + Text(" in Portland Oregon."))
                .font(.system(size: 16, weight: .regular, design: .rounded))
                .foregroundStyle(Color(uiColor: .secondaryLabel))
                .tint(Color(uiColor: .systemYellow))
                .padding(.top, 8)
        }
        .padding(.top, 48)
    }
}

// MARK: - Help Section

private struct HelpSection: View {
    let title: String
    let steps: [String]

    @State private var isExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.25)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack {
                    Text(title)
                        .font(.system(size: 18, weight: .regular, design: .rounded))
                        .foregroundStyle(isExpanded
                            ? Color(uiColor: .secondaryLabel)
                            : Color(uiColor: .systemYellow))
                    Spacer()
                    Image(systemName: isExpanded ? "minus" : "plus")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(isExpanded
                            ? Color(uiColor: .secondaryLabel)
                            : Color(uiColor: .systemYellow))
                }
                .contentShape(Rectangle())
                .padding(.bottom, 12)
            }
            .buttonStyle(.plain)

            Divider()
                .background(Color(uiColor: .separator))

            if isExpanded {
                VStack(alignment: .leading, spacing: 24) {
                    ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                        HStack(alignment: .top, spacing: 12) {
                            Text("\(index + 1).")
                                .font(.system(size: 18, weight: .regular, design: .rounded))
                                .foregroundStyle(Color(uiColor: .tertiaryLabel))
                                .frame(width: 28, alignment: .trailing)
                            Text(step)
                                .font(.system(size: 18, weight: .regular, design: .rounded))
                                .foregroundStyle(Color(uiColor: .secondaryLabel))
                        }
                    }
                }
                .padding(.top, 16)
                .transition(.opacity)
            }
        }
        .padding(.vertical, 8)
    }
}

#Preview("About") {
    AboutView()
}
