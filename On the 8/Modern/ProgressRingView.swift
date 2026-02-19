import SwiftUI

/// SwiftUI replacement for the ObjC ring view hierarchy:
/// RingView + BaseRing + CircleProgressView + MIDIStatusView + NumbersLabelView + AccentView
struct ProgressRingView: View {
    var clock: MIDIClockState
    var isFocused: Bool = true
    var accent: AccentColor = .defaultAccent

    /// Line widths for each ring state.
    static let waitingLineWidth: CGFloat = 12
    static let playingLineWidth: CGFloat = 12
    static let listLineWidth: CGFloat = 6

    private var progressGradient: AngularGradient {
        AngularGradient(
            colors: [Color(uiColor: accent.tier1), Color(uiColor: accent.gradientCompanion), Color(uiColor: accent.tier1)],
            center: .center
        )
    }

    private var lineWidth: CGFloat {
        if !isFocused { return Self.listLineWidth }
        if clock.isConnected && clock.isPlaying { return Self.playingLineWidth }
        return Self.waitingLineWidth
    }

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)

            ZStack {
                // Base ring (replaces BaseRing.m)
                Circle()
                    .stroke(Color(uiColor: .systemFill), lineWidth: lineWidth)

                // Progress arc — always mounted so @State survives connection flickers.
                // Opacity-gated instead of conditionally rendered.
                ProgressArcView(clock: clock, gradient: progressGradient, lineWidth: lineWidth + 1)
                    .opacity(isFocused && clock.isConnected ? 1 : 0)

                // Waiting spinner — only in focused mode, fades out on connection
                if isFocused {
                    WaitingRingView(lineWidth: lineWidth)
                        .opacity(clock.isConnected ? 0 : 1)
                        .animation(.easeOut(duration: 0.3), value: clock.isConnected)
                }

                // MIDI status overlay — only in focused mode
                if isFocused {
                    MIDIStatusOverlay(clock: clock)
                }

                // Bar number (replaces NumbersLabelView.m)
                if clock.isConnected {
                    BarNumberView(number: clock.barNumber, unit: clock.barCountUnit, accent: accent)
                        .opacity(isFocused ? 1 : 0)
                }

            }
            .animation(.easeInOut(duration: 0.4), value: lineWidth)
            .frame(width: size, height: size)
            .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

// MARK: - Progress Arc

/// Predictive sweep arc — one animation per cycle instead of per-tick.
///
/// Launches a single `.linear` animation from 0→1 when playback starts,
/// using the last known BPM (or a 120 BPM fallback). Core Animation
/// interpolates Shape.trim off-main-thread at display rate.
///
/// No mid-cycle retargeting — `.linear` animations are additive in SwiftUI
/// and can't be reliably cancelled, so stacking them causes chaotic
/// behavior. One uninterrupted sweep per cycle. The first cycle may use
/// fallback BPM; subsequent cycles use real BPM once it's been detected.
///
/// Always mounted (opacity-gated by parent) so @State survives connection
/// flickers from the 0.5s polling timer.
private struct ProgressArcView: View {
    var clock: MIDIClockState
    var gradient: AngularGradient
    var lineWidth: CGFloat

    @State private var displayPercent: Double = 0

    /// Full cycle duration from current BPM. Returns 0 when BPM is unknown.
    private var cycleDuration: Double {
        guard clock.bpm > 0 else { return 0 }
        return 240.0 / Double(clock.bpm) * Double(clock.barCountUnit)
    }

    /// Fallback cycle duration when BPM isn't known yet (assumes 120 BPM).
    private var fallbackCycleDuration: Double {
        240.0 / 120.0 * Double(clock.barCountUnit)
    }

    var body: some View {
        Circle()
            .trim(from: 0, to: displayPercent)
            .stroke(gradient, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
            .rotationEffect(.degrees(-90))
            .onChange(of: clock.isPlaying) { _, playing in
                if playing {
                    beginSweep()
                } else {
                    snap(to: 0)
                }
            }
            .onChange(of: clock.cycleWrapCount) {
                guard clock.isPlaying else { return }
                beginSweep()
            }
            .onAppear {
                guard clock.isPlaying else { return }
                let d = cycleDuration > 0 ? cycleDuration : fallbackCycleDuration
                let remaining = d * (1.0 - clock.percent)
                guard remaining > 0 else { return }
                snap(to: clock.percent)
                withAnimation(.linear(duration: remaining)) {
                    displayPercent = 1.0
                }
            }
    }

    /// Start a fresh sweep from 0→1.
    /// Uses real BPM if known, otherwise a 120 BPM fallback.
    private func beginSweep() {
        let duration = cycleDuration > 0 ? cycleDuration : fallbackCycleDuration
        guard duration > 0 else { return }
        snap(to: 0)
        withAnimation(.linear(duration: duration)) {
            displayPercent = 1.0
        }
    }

    /// Instant snap — disables animations to set both model and presentation value.
    private func snap(to value: Double) {
        var t = Transaction()
        t.disablesAnimations = true
        withTransaction(t) { displayPercent = value }
    }
}

// MARK: - Waiting Ring

/// Keyframe values for the waiting ring animation.
/// Matches the original 5-part CAAnimationGroup: strokeEnd draw-on,
/// strokeStart draw-off (0.5s delayed), full rotation, fade in/out.
private struct WaitingRingValues {
    var strokeStart: Double = 0
    var strokeEnd: Double = 0
    var rotation: Double = -90
    var opacity: Double = 0
}

/// Animated waiting ring shown when no MIDI connection.
/// Uses KeyframeAnimator to independently animate strokeStart, strokeEnd,
/// rotation, and opacity — replicating the original CAAnimationGroup timing.
///
/// 2.0s animation + 0.3s pause = 2.3s seamless loop.
/// At the loop boundary, opacity is 0 so the property resets are invisible.
struct WaitingRingView: View {
    let lineWidth: CGFloat

    private let gradient = AngularGradient(
        colors: [Color(uiColor: .systemPink), Color(uiColor: .systemRed), Color(uiColor: .systemPink)],
        center: .center
    )

    var body: some View {
        KeyframeAnimator(initialValue: WaitingRingValues(), repeating: true) { values in
            Circle()
                .trim(from: values.strokeStart, to: max(values.strokeEnd, values.strokeStart))
                .stroke(gradient, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(values.rotation))
                .opacity(values.opacity)
        } keyframes: { _ in
            // strokeEnd: draw on 0→1 over 1.5s, hold for remainder
            KeyframeTrack(\.strokeEnd) {
                CubicKeyframe(1.0, duration: 1.5)
                LinearKeyframe(1.0, duration: 0.8)
            }

            // strokeStart: 0.5s delay, then draw off 0→1 over 1.5s, hold for pause
            KeyframeTrack(\.strokeStart) {
                LinearKeyframe(0.0, duration: 0.5)
                CubicKeyframe(1.0, duration: 1.5)
                LinearKeyframe(1.0, duration: 0.3)
            }

            // rotation: full turn -90°→270° over 2s, hold for pause
            KeyframeTrack(\.rotation) {
                CubicKeyframe(270.0, duration: 2.0)
                LinearKeyframe(270.0, duration: 0.3)
            }

            // opacity: fade in 0.2s, hold 1.6s, fade out 0.2s, pause 0.3s
            KeyframeTrack(\.opacity) {
                CubicKeyframe(1.0, duration: 0.2)
                LinearKeyframe(1.0, duration: 1.6)
                CubicKeyframe(0.0, duration: 0.2)
                LinearKeyframe(0.0, duration: 0.3)
            }
        }
    }
}

// MARK: - MIDI Status Overlay

/// Network status icon + connection checkmark animation + connected ring draw-on.
struct MIDIStatusOverlay: View {
    var clock: MIDIClockState

    @State private var showCheckmark = false
    @State private var checkmarkProgress: CGFloat = 0

    // Connected ring animation state
    @State private var connectedStrokeEnd: CGFloat = 0
    @State private var connectedStrokeStart: CGFloat = 0
    @State private var connectedOpacity: CGFloat = 0

    var body: some View {
        ZStack {
            // Network icon — scales down and fades on connection
            Image(systemName: "network.slash")
                .font(.system(size: 64, weight: .thin, design: .rounded))
                .foregroundStyle(Color(uiColor: .systemPink))
                .symbolEffect(.pulse, options: .repeating)
                .symbolEffect(.disappear, isActive: clock.isConnected)

            // Connected ring — brief green arc draw-on, no rotation
            Circle()
                .trim(from: connectedStrokeStart, to: max(connectedStrokeEnd, connectedStrokeStart))
                .stroke(
                    Color(uiColor: .systemGreen),
                    style: StrokeStyle(lineWidth: 12, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .opacity(connectedOpacity)

            // Checkmark animation on connection
            if showCheckmark {
                CheckmarkShape()
                    .trim(from: 0, to: checkmarkProgress)
                    .stroke(
                        Color(uiColor: .systemGreen),
                        style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round)
                    )
                    .frame(width: 80, height: 80)
            }
        }
        .onChange(of: clock.isFirstConnectionAnimationPending) {
            if clock.isFirstConnectionAnimationPending {
                playConnectionAnimation()
            }
        }
    }

    private func playConnectionAnimation() {
        // Reset state
        connectedStrokeEnd = 0
        connectedStrokeStart = 0
        connectedOpacity = 0
        showCheckmark = true
        checkmarkProgress = 0
        clock.playConnectedSound()

        // t=0.0: fade in ring + draw on strokeEnd
        withAnimation(.easeOut(duration: 0.1)) {
            connectedOpacity = 1
        }
        withAnimation(.easeInOut(duration: 0.6)) {
            connectedStrokeEnd = 1
        }

        // t=0.0: checkmark draws on (with slight delay for visual stagger)
        withAnimation(.easeInOut(duration: 0.5).delay(0.25)) {
            checkmarkProgress = 1.0
        }

        // t=1.4: draw off strokeStart
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
            withAnimation(.easeInOut(duration: 0.6)) {
                connectedStrokeStart = 1
            }
        }

        // t=1.7: fade out ring + checkmark
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.7) {
            withAnimation(.easeOut(duration: 0.3)) {
                connectedOpacity = 0
                showCheckmark = false
                checkmarkProgress = 0
            }
        }

        // t=2.0: acknowledge connection, show "0"
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak clock] in
            clock?.acknowledgeConnectionAnimation()
        }
    }
}

/// Checkmark shape matching the ObjC CAShapeLayer path.
struct CheckmarkShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(
            x: rect.minX + 0.08203 * rect.width,
            y: rect.minY + 0.59766 * rect.height
        ))
        path.addLine(to: CGPoint(
            x: rect.minX + 0.33984 * rect.width,
            y: rect.minY + 0.85547 * rect.height
        ))
        path.addLine(to: CGPoint(
            x: rect.minX + 0.92578 * rect.width,
            y: rect.minY + 0.13672 * rect.height
        ))
        return path
    }
}

// MARK: - Bar Number View

/// Shows current bar number with scale-in/scale-out transitions.
struct BarNumberView: View {
    let numberFont: Font = .system(size: 160, weight: .ultraLight, design: .rounded)

    let number: Int
    let unit: Int
    var accent: AccentColor = .defaultAccent

    var body: some View {
        Text("\(number)")
            .font(numberFont)
            .foregroundStyle(labelColor)
            .frame(maxWidth: .infinity)
            .contentTransition(.numericText())
            .animation(.easeInOut(duration: 0.3), value: number)
    }

    private var labelColor: Color {
        if number == 0 {
            return Color(uiColor: .tertiaryLabel)
        }
        return Color(uiColor: accent.tier1)
    }
}


#Preview("Progress Ring - Counting") {
    struct CountingPreview: View {
        @State private var clock = MIDIClockState()
        @State private var ticks = 0
        @State private var bar = 1

        private let bpm = 120
        private let ticksPerBar = 95

        var body: some View {
            ProgressRingView(clock: clock)
                .padding(32)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .onAppear {
                    let barDuration = 240.0 / Double(bpm)
                    let tickInterval = barDuration / Double(ticksPerBar)

                    // Set state synchronously so ProgressArcView is
                    // created on the first render pass.
                    clock.isConnected = true
                    clock.isPlaying = true
                    clock.bpm = bpm
                    clock.barNumber = 1

                    Timer.scheduledTimer(withTimeInterval: tickInterval, repeats: true) { _ in
                        MainActor.assumeIsolated {
                            clock.tickUpdate(0)
                            ticks += 1
                            if ticks % ticksPerBar == 0 {
                                bar += 1
                                if bar > clock.barCountUnit { bar = 1 }
                                clock.barNumber = bar
                            }
                        }
                    }
                }
                .preferredColorScheme(.dark)
        }
    }
    return CountingPreview()
}

#Preview("Progress Ring - Connecting") {
    let clock = MIDIClockState()
    return ProgressRingView(clock: clock)
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            // Simulate connection after 1.5s of waiting ring
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                clock.isConnected = true
                clock.isFirstConnectionAnimationPending = true
            }
        }
        .preferredColorScheme(.dark)
}

#Preview("Progress Ring - Waiting") {
    let clock = MIDIClockState()
    return ProgressRingView(clock: clock)
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .preferredColorScheme(.dark)

}
