import SwiftUI

/// SwiftUI replacement for the ObjC ring view hierarchy:
/// RingView + BaseRing + CircleProgressView + MIDIStatusView + NumbersLabelView + AccentView
struct ProgressRingView: View {
    @ObservedObject var clock: MIDIClockState
    
    private let progressGradient = AngularGradient(
        colors: [Color(uiColor: .systemYellow), Color(uiColor: .systemOrange), Color(uiColor: .systemYellow)],
        center: .center
    )

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let lineWidth = Self.lineWidth(for: size)

            ZStack {
                // Base ring (replaces BaseRing.m)
                Circle()
                    .stroke(Color(uiColor: .systemFill), lineWidth: lineWidth)

                // Progress arc (replaces CircleProgressView.m)
                if clock.isConnected && clock.isPlaying {
                    Circle()
                        .trim(from: 0, to: clock.progress)
                        .stroke(
                            progressGradient,
                            style: StrokeStyle(lineWidth: lineWidth + 1, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                }

                // Waiting spinner (replaces CircleProgressView waiting animation)
                if !clock.isConnected {
                    WaitingRingView(lineWidth: lineWidth)
                }

                // MIDI status overlay (replaces MIDIStatusView.m)
                MIDIStatusOverlay(clock: clock)

                // Bar number (replaces NumbersLabelView.m)
                if clock.isConnected {
                    BarNumberView(number: clock.barNumber, unit: clock.barCountUnit)
                }

                // Accent flash (replaces AccentView.m)
                AccentFlashView(clock: clock)
            }
            .frame(width: size, height: size)
            .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    static func lineWidth(for size: CGFloat) -> CGFloat {
        if size > 700 { return 12 }
        if size > 400 { return 12 }
        return 12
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

/// Network status icon + connection checkmark animation.
struct MIDIStatusOverlay: View {
    @ObservedObject var clock: MIDIClockState

    @State private var showCheckmark = false
    @State private var checkmarkProgress: CGFloat = 0

    var body: some View {
        ZStack {
            // Network icon (shown when waiting)
            if !clock.isConnected {
                Image(systemName: "network.slash")
                    .font(.system(size: 64, weight: .thin, design: .rounded))
                    .foregroundStyle(Color(uiColor: .systemPink))
                    .symbolEffect(.pulse, options: .repeating)
            }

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
        showCheckmark = true
        checkmarkProgress = 0
        clock.playConnectedSound()

        withAnimation(.easeInOut(duration: 0.5).delay(0.25)) {
            checkmarkProgress = 1.0
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            withAnimation(.easeOut(duration: 0.3)) {
                showCheckmark = false
                checkmarkProgress = 0
            }
            clock.acknowledgeConnectionAnimation()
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

    var body: some View {
        Text(number > 0 ? "\(number)" : "")
            .font(numberFont)
            .foregroundStyle(labelColor)
            .contentTransition(.numericText())
            .animation(.easeInOut(duration: 0.3), value: number)
    }

    private var labelColor: Color {
        if number == 0 {
            return Color(uiColor: .tertiaryLabel)
        }
        return Color(uiColor: .systemYellow)
    }
}

// MARK: - Accent Flash View

/// Full-screen gradient flash on bar reset.
struct AccentFlashView: View {
    @ObservedObject var clock: MIDIClockState

    @State private var showFlash = false

    var body: some View {
        Rectangle()
            .fill(Color(uiColor: .systemYellow))
            .opacity(showFlash ? 1.0 : 0.0)
            .allowsHitTesting(false)
            .onChange(of: clock.barNumber) {
                guard clock.isPlaying else { return }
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
                    withAnimation(.easeOut(duration: 0.3)) {
                        showFlash = false
                    }
                }
            }
    }
}

#Preview("Progress Ring - Connected") {
    let clock = MIDIClockState()
    return ProgressRingView(clock: clock)
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.black)
        .onAppear {
            clock.isConnected = true
            clock.isPlaying = true
            clock.progress = 0.65
            clock.barNumber = 5
        }
        .preferredColorScheme(.dark)
}

#Preview("Progress Ring - Waiting") {
    let clock = MIDIClockState()
    return ProgressRingView(clock: clock)
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.black)
        .preferredColorScheme(.dark)
}
