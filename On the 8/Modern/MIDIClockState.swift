import UIKit
import AVFoundation

/// Observable MIDI clock state extracted from SongsViewController.
///
/// Owns: tick/bar counting, BPM tracking, elapsed-time timer,
/// MIDI connection polling, and CADisplayLink progress updates.
/// All published properties drive the SwiftUI progress ring and song cards.
@MainActor
final class MIDIClockState: NSObject, ObservableObject {

    // MARK: - Published state

    @Published var progress: Double = 0
    @Published var barNumber: Int = 0
    @Published var barCountUnit: Int = 8
    @Published var isConnected: Bool = false
    @Published var isPlaying: Bool = false
    @Published var bpm: Int = 0
    @Published var elapsedTime: String = "00:00"
    @Published var transitionDuration: Double = 0.3
    @Published var lastReceivedNote: String?
    @Published private(set) var isFirstConnectionAnimationPending: Bool = false

    // MARK: - Internal counters

    private var tickCount: Int = 0
    private var barCount: Int = 1
    private var beatCount: Int = 0
    private var percent: Double = 0
    private var isFirstRun: Bool = true
    private var wasPlaying: Bool = false

    // MARK: - Timers

    private var displayLink: CADisplayLink?
    private var scanTimer: Timer?
    private var elapsedTimer: Timer?
    private var startTime: CFTimeInterval = 0

    // MARK: - Sounds

    private var connectedSound: SystemSoundID = 0
    private var searchingSound: SystemSoundID = 0

    // MARK: - Lifecycle

    override init() {
        super.init()
        loadSounds()
    }

    /// Call from the view's onAppear to begin MIDI monitoring.
    func startMonitoring() {
        guard displayLink == nil else { return }

        let session = PGMidiSession.shared()
        session?.delegate = self

        NotificationCenter.default.addObserver(
            self, selector: #selector(midiSetupChanged),
            name: NSNotification.Name("PGMidiSetupChangedNotification"),
            object: session?.midi
        )

        // Bar/beat callback
        session?.performBlock(onMainThread: { [weak self] in
            self?.onNewBar()
        }, quantizedToInterval: 1, repeat: true)

        // MIDI connection polling (every 0.5s)
        scanTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.rescanMIDI()
            }
        }

        // CADisplayLink for smooth progress updates
        let link = CADisplayLink(target: self, selector: #selector(updateProgress))
        link.add(to: .main, forMode: .common)
        displayLink = link

        isFirstRun = true
    }

    func stopMonitoring() {
        displayLink?.invalidate()
        displayLink = nil
        scanTimer?.invalidate()
        scanTimer = nil
        stopElapsedTimer()
        NotificationCenter.default.removeObserver(self)
    }

    deinit {
        if connectedSound != 0 { AudioServicesDisposeSystemSoundID(connectedSound) }
        if searchingSound != 0 { AudioServicesDisposeSystemSoundID(searchingSound) }
    }

    // MARK: - Connection state

    func acknowledgeConnectionAnimation() {
        isFirstConnectionAnimationPending = false
    }

    private func rescanMIDI() {
        let session = PGMidiSession.shared()
        let connected = session?.midi.isMidiConnected() ?? false
        updateTransitionDuration()
        let changed = isConnected != connected

        isConnected = connected

        if connected && (changed || isFirstRun) {
            isFirstConnectionAnimationPending = true
            isFirstRun = false
        }

        if !connected && (changed || isFirstRun) {
            stopElapsedTimer()
            resetCounters()
            isPlaying = false
            isFirstRun = false
        }
    }

    // MARK: - Clock logic

    private func resetCounters() {
        percent = 0
        progress = 0
        beatCount = 0
        barCount = 1
        tickCount = 0
        barNumber = 0
    }

    private func updateTransitionDuration() {
        let bpmValue = PGMidiSession.shared()?.bpm ?? 0
        if isConnected && bpmValue > 1 && bpmValue < 300 {
            let rounded = Int(round(bpmValue))
            bpm = rounded
            var dur = 60.0 / bpmValue
            if dur < 0.3 { dur = 0.3 }
            transitionDuration = dur
        } else {
            transitionDuration = 0.3
        }
    }

    @objc private func updateProgress() {
        if isPlaying {
            progress = percent
        }
    }

    private func onNewBar() {
        guard isPlaying else { return }

        if barCount == barCountUnit {
            // Accent flash will trigger
        }

        if barCount == 1 {
            tickCount = 0
        }

        barNumber = barCount

        barCount += 1
        if barCount > barCountUnit {
            barCount = 1
        }
    }

    // MARK: - Elapsed timer

    func startElapsedTimer() {
        startTime = CACurrentMediaTime()
        elapsedTime = "00:00"
        elapsedTimer?.invalidate()
        elapsedTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.updateElapsed()
            }
        }
    }

    func stopElapsedTimer() {
        elapsedTimer?.invalidate()
        elapsedTimer = nil
    }

    private func updateElapsed() {
        let elapsed = CACurrentMediaTime() - startTime
        let minutes = Int(elapsed) / 60
        let seconds = Int(elapsed) % 60
        elapsedTime = String(format: "%02d:%02d", minutes, seconds)
    }

    // MARK: - Bar count

    func setBarCountUnit(_ unit: Int) {
        barCountUnit = unit
        resetCounters()
    }

    // MARK: - Sounds

    private func loadSounds() {
        if let path = Bundle.main.path(forResource: "connected02", ofType: "caf") {
            AudioServicesCreateSystemSoundID(URL(fileURLWithPath: path) as CFURL, &connectedSound)
        }
        if let path = Bundle.main.path(forResource: "searching03", ofType: "caf") {
            AudioServicesCreateSystemSoundID(URL(fileURLWithPath: path) as CFURL, &searchingSound)
        }
    }

    func playConnectedSound() {
        if connectedSound != 0 { AudioServicesPlaySystemSound(connectedSound) }
    }

    // MARK: - Notifications

    @objc private func midiSetupChanged(_ note: Notification) {
        // Handled by rescanMIDI polling
    }
}

// MARK: - PGMidiSessionDelegate

extension MIDIClockState: PGMidiSessionDelegate {
    nonisolated func midiClockStart() {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.resetCounters()
            self.isPlaying = true
            self.startElapsedTimer()
        }
    }

    nonisolated func midiClockStop() {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.isPlaying = false
            self.stopElapsedTimer()
        }
    }

    nonisolated func tickUpdate(_ count: Int32) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            let totalTicks = 95.0 * Double(self.barCountUnit)
            if self.tickCount == Int(totalTicks) - 1 {
                self.tickCount = 0
            } else {
                self.tickCount += 1
            }
            self.percent = Double(self.tickCount) / totalTicks
        }
    }

    nonisolated func midiSource(_ source: PGMidiSource!, sentNote note: Int32, velocity: Int32) {
        let noteStrings = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
        let noteIndex = Int(note) % 12
        let noteString = noteStrings[noteIndex]
        DispatchQueue.main.async { [weak self] in
            self?.lastReceivedNote = noteString
        }
    }

    nonisolated func midiSource(_ source: PGMidiSource!, sentCC cc: Int32, value: Int32) {
        // CC handling is done by SongsView for song selection
        // Post notification so SongsView can react
        DispatchQueue.main.async {
            NotificationCenter.default.post(
                name: .midiCCReceived,
                object: nil,
                userInfo: ["cc": Int(cc), "value": Int(value)]
            )
        }
    }

    nonisolated func midiSource(_ source: PGMidiSource!, midiReceived packetList: UnsafePointer<MIDIPacketList>!) {
        // Handled by PGMidiSession internally
    }
}

extension Notification.Name {
    static let midiCCReceived = Notification.Name("MIDIClockState.ccReceived")
}
