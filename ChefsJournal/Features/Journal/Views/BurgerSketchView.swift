import SwiftUI

/// A pencil that sketches a burger, then ticks a small check mark beside it and rests there.
/// Plays when the app is first opened and again whenever it's tapped — never just because the
/// Journal screen reappears. Drawn instantly when Reduce Motion is on.
struct BurgerSketchView: View {
    let playsAnimation: Bool
    let onAnimationStarted: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var progress: Double
    @State private var replayCount = 0
    /// The last tap that was drawn. `.task` reruns whenever the view reappears (coming back from a
    /// restaurant, switching tabs), so only a tap that hasn't been drawn yet may replay it.
    @State private var drawnReplayCount = 0

    init(playsAnimation: Bool, onAnimationStarted: @escaping () -> Void = {}) {
        self.playsAnimation = playsAnimation
        self.onAnimationStarted = onAnimationStarted
        _progress = State(initialValue: playsAnimation ? 0 : 1)
    }

    var body: some View {
        Button { replayCount += 1 } label: {
            BurgerSketchFrame(progress: progress)
                .frame(width: BurgerSketchPath.canvas.width, height: BurgerSketchPath.canvas.height)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Burger drawing"))
        .accessibilityHint(Text("Draws it again"))
        .accessibilityIdentifier("burgerSketch")
        // A new tap cancels a drawing in progress and starts again from a blank canvas.
        .task(id: replayCount) {
            if replayCount == 0 {
                await playOnLaunch()
            } else if replayCount != drawnReplayCount {
                drawnReplayCount = replayCount
                await draw(from: 0)
            }
        }
    }

    private func playOnLaunch() async {
        guard progress < 1 else { return }
        onAnimationStarted()
        do {
            try await Task.sleep(for: Timing.sketchDelay)
        } catch {
            // Cancelled because the view went away; show it finished next time instead of replaying.
            progress = 1
            return
        }
        await draw(from: progress)
    }

    private func draw(from start: Double) async {
        guard !reduceMotion else {
            progress = 1
            return
        }
        var reset = Transaction()
        reset.disablesAnimations = true
        withTransaction(reset) { progress = start }
        // Let the blank canvas render first; otherwise both changes merge and nothing animates.
        do {
            try await Task.sleep(for: Timing.sketchResetPause)
        } catch {
            progress = 1
            return
        }
        withAnimation(.easeInOut(duration: Timing.sketchDuration)) { progress = 1 }
    }
}

/// One frame of the sketch: the path drawn up to `progress`, with the pencil's tip on its end.
/// The sesame seeds aren't drawn by the pencil; they fade in once the top bun is finished.
private struct BurgerSketchFrame: View, @MainActor Animatable {
    var progress: Double

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        let drawn = BurgerSketchPath.path.trimmedPath(from: 0, to: progress)
        let tip = drawn.currentPoint ?? BurgerSketchPath.start
        let style = StrokeStyle(lineWidth: Sizing.stampStroke, lineCap: .round, lineJoin: .round)
        ZStack(alignment: .topLeading) {
            drawn.stroke(.journalInk, style: style)
            BurgerSketchPath.seeds
                .stroke(.journalInk, style: style)
                .opacity(seedOpacity)
            Image(systemName: "pencil")
                .font(.system(size: Sizing.sketchPencil, weight: .semibold))
                .foregroundStyle(.journalCobalt)
                .frame(width: Sizing.sketchPencil, height: Sizing.sketchPencil)
                // The symbol's tip is its bottom-leading corner, so shift it to sit on the line's end.
                .position(x: tip.x + Sizing.sketchPencil / 2, y: tip.y - Sizing.sketchPencil / 2)
        }
    }

    private var seedOpacity: Double {
        let fade = (progress - BurgerSketchPath.topBunFraction) / BurgerSketchPath.seedFadeSpan
        return min(max(fade, 0), 1)
    }
}

/// The burger outline plus the check mark, in a fixed design space.
/// Each shape starts on the side the previous one ended (left or right), so the pencil never
/// darts across the drawing: bun ends left → lettuce left to right → patty right round to right →
/// bottom bun from the bottom right back to it → check mark beside it.
private enum BurgerSketchPath {
    static let canvas = CGSize(width: 130, height: 84)
    static let start = CGPoint(x: 10, y: 40)
    /// How much of the drawing the seeds take to fade in, once the bun is done.
    static let seedFadeSpan = 0.05

    /// The part the pencil draws: everything except the seeds.
    static let path: Path = {
        var path = Path()
        addTopBun(to: &path)
        addLettuce(to: &path)
        addPatty(to: &path)
        addBottomBun(to: &path)
        addCheckMark(to: &path)
        return path
    }()

    private static func addTopBun(to path: inout Path) {
        path.move(to: start)
        path.addCurve(to: CGPoint(x: 90, y: 40), control1: CGPoint(x: 12, y: 8), control2: CGPoint(x: 88, y: 8))
        path.addLine(to: start)
    }

    static let seeds: Path = {
        var path = Path()
        for (from, to) in [(CGPoint(x: 34, y: 25), CGPoint(x: 38, y: 23)),
                           (CGPoint(x: 49, y: 19), CGPoint(x: 53, y: 18)),
                           (CGPoint(x: 64, y: 24), CGPoint(x: 68, y: 26))] {
            path.move(to: from)
            path.addLine(to: to)
        }
        return path
    }()

    /// The share of the pencil's path taken by the top bun, so the seeds appear just as it's finished.
    static let topBunFraction: Double = {
        var bun = Path()
        addTopBun(to: &bun)
        return approximateLength(of: bun) / approximateLength(of: path)
    }()

    /// Path has no length API, so curves are measured by sampling points along them.
    private static func approximateLength(of path: Path) -> Double {
        let samplesPerCurve = 24
        var length = 0.0
        var current = CGPoint.zero
        var subpathStart = CGPoint.zero
        func walk(to point: CGPoint) {
            length += hypot(point.x - current.x, point.y - current.y)
            current = point
        }
        path.forEach { element in
            switch element {
            case let .move(to: point):
                current = point
                subpathStart = point
            case let .line(to: point):
                walk(to: point)
            case let .quadCurve(to: end, control: control):
                let from = current
                for step in 1...samplesPerCurve {
                    let t = Double(step) / Double(samplesPerCurve)
                    let u = 1 - t
                    walk(to: CGPoint(x: u * u * from.x + 2 * u * t * control.x + t * t * end.x,
                                     y: u * u * from.y + 2 * u * t * control.y + t * t * end.y))
                }
            case let .curve(to: end, control1: c1, control2: c2):
                let from = current
                for step in 1...samplesPerCurve {
                    let t = Double(step) / Double(samplesPerCurve)
                    let u = 1 - t
                    let a = u * u * u, b = 3 * u * u * t, c = 3 * u * t * t, d = t * t * t
                    walk(to: CGPoint(x: a * from.x + b * c1.x + c * c2.x + d * end.x,
                                     y: a * from.y + b * c1.y + c * c2.y + d * end.y))
                }
            case .closeSubpath:
                walk(to: subpathStart)
            }
        }
        return length
    }

    /// A wavy leaf edge between the bun and the patty.
    private static func addLettuce(to path: inout Path) {
        let waves = 7
        let left = 8.0
        let width = 84.0 / Double(waves)
        path.move(to: CGPoint(x: left, y: 45))
        for wave in 0..<waves {
            let endX = left + width * Double(wave + 1)
            path.addQuadCurve(to: CGPoint(x: endX, y: 45), control: CGPoint(x: endX - width / 2, y: 51))
        }
    }

    /// A rounded patty drawn from its right end, up and over the top, round the left and back to the right.
    private static func addPatty(to path: inout Path) {
        path.move(to: CGPoint(x: 88, y: 56))
        path.addQuadCurve(to: CGPoint(x: 82, y: 50), control: CGPoint(x: 88, y: 50))
        path.addLine(to: CGPoint(x: 18, y: 50))
        path.addQuadCurve(to: CGPoint(x: 12, y: 56), control: CGPoint(x: 12, y: 50))
        path.addQuadCurve(to: CGPoint(x: 18, y: 62), control: CGPoint(x: 12, y: 62))
        path.addLine(to: CGPoint(x: 82, y: 62))
        path.addQuadCurve(to: CGPoint(x: 88, y: 56), control: CGPoint(x: 88, y: 62))
    }

    /// Starts and finishes at the bottom-right corner, so it leads straight into the check mark.
    private static func addBottomBun(to path: inout Path) {
        path.move(to: CGPoint(x: 82, y: 77))
        path.addQuadCurve(to: CGPoint(x: 90, y: 66), control: CGPoint(x: 90, y: 77))
        path.addLine(to: CGPoint(x: 10, y: 66))
        path.addQuadCurve(to: CGPoint(x: 18, y: 77), control: CGPoint(x: 10, y: 77))
        path.addLine(to: CGPoint(x: 82, y: 77))
    }

    /// A small, slightly hand-drawn tick beside the burger, ending where the pencil rests.
    private static func addCheckMark(to path: inout Path) {
        path.move(to: CGPoint(x: 96, y: 66))
        path.addQuadCurve(to: CGPoint(x: 102, y: 75), control: CGPoint(x: 98, y: 71))
        path.addQuadCurve(to: CGPoint(x: 117, y: 56), control: CGPoint(x: 106, y: 64))
    }
}

#Preview("Plays on appear") {
    BurgerSketchView(playsAnimation: true)
        .padding()
        .background(.journalPaper)
}

#Preview("Finished") {
    BurgerSketchView(playsAnimation: false)
        .padding()
        .background(.journalPaper)
}
