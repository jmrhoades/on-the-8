import UIKit
import AVFoundation

/// Observable MIDI clock state extracted from SongsViewController.
///
/// Owns: tick/bar counting, BPM tracking, elapsed-time timer,
/// MIDI connection polling. Uses @Observable for fine-grained
/// reactivity — views only re-evaluate when properties they read change.
/// `percent` is observed so SwiftUI's animation system can interpolate
/// Shape.trim() through Core Animation off-main-thread (no TimelineView).
@MainActor
@Observable
final class MIDIClockState: NSObject {

    // MARK: - Observed state

    var barNumber: Int = 0
    var barCountUnit: Int = 8
    var isConnected: Bool = false
    var isPlaying: Bool = false
    var bpm: Int = 0
    var elapsedTime: String = "00:00"
    var transitionDuration: Double = 0.3
    var lastReceivedNote: String?
    var isFirstConnectionAnimationPending: Bool = false

    /// Incremented each time the tick counter wraps (full cycle complete).
    /// ProgressArcView observes this to restart its predictive sweep.
    var cycleWrapCount: Int = 0

    // MARK: - Internal counters (not observed)

    @ObservationIgnored private var tickCount: Int = 0
    @ObservationIgnored private var barCount: Int = 1
    @ObservationIgnored private var beatCount: Int = 0
    @ObservationIgnored private(set) var percent: Double = 0
    @ObservationIgnored private var isFirstRun: Bool = true

    // MARK: - Timers

    @ObservationIgnored private var scanTimer: Timer?
    @ObservationIgnored private var elapsedTimer: Timer?
    @ObservationIgnored private var startTime: CFTimeInterval = 0

    // MARK: - Sounds

    @ObservationIgnored private var connectedSound: SystemSoundID = 0
    @ObservationIgnored private var searchingSound: SystemSoundID = 0

    // MARK: - Lifecycle

    override init() {
        super.init()
        loadSounds()
    }

    /// Call from the view's onAppear to begin MIDI monitoring.
    func startMonitoring() {
        guard scanTimer == nil else { return }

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

        isFirstRun = true
    }

    func stopMonitoring() {
        scanTimer?.invalidate()
        scanTimer = nil
        stopElapsedTimer()
        NotificationCenter.default.removeObserver(self)

        // Break the strong delegate cycle — PGMidiSession singleton
        // declares its delegate property as `strong` (PGArc.h).
        let session = PGMidiSession.shared()
        if session?.delegate === self {
            session?.delegate = nil
        }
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

    /// Expected time between MIDI ticks, for animation duration.
    var tickDuration: Double {
        guard bpm > 0 else { return 0.02 }
        return 240.0 / (Double(bpm) * 95.0)
    }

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
            self.resetCounters()
            self.elapsedTime = "00:00"
        }
    }

    nonisolated func tickUpdate(_ count: Int32) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            let totalTicks = 95.0 * Double(self.barCountUnit)
            if self.tickCount == Int(totalTicks) - 1 {
                self.tickCount = 0
                self.cycleWrapCount += 1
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
