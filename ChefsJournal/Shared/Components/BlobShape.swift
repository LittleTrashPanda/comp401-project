import SwiftUI

/// How far each cardinal point of a blob is pushed out (positive) or pulled in (negative),
/// as a fraction of the blob's radius. All zeros is a circle.
struct BlobPushes: Equatable, Sendable {
    /// The furthest any point can be pushed or pulled; larger values are clamped to this.
    static let limit = 0.2
    static let circle = BlobPushes(top: 0, right: 0, bottom: 0, left: 0)

    var top: Double
    var right: Double
    var bottom: Double
    var left: Double

    /// Each point moved `progress` of the way (0...1) towards `other`.
    func interpolated(to other: BlobPushes, progress: Double) -> BlobPushes {
        func mix(_ from: Double, _ to: Double) -> Double { from + (to - from) * progress }
        return BlobPushes(top: mix(top, other.top), right: mix(right, other.right),
                          bottom: mix(bottom, other.bottom), left: mix(left, other.left))
    }
}

/// A circle whose top, right, bottom and left points can each be pushed out or pulled in on their own.
/// Each quarter is a quarter-ellipse spanning its two neighbouring points, so the handles on either side
/// of every cardinal point line up and the edge stays smooth whatever the pushes. Fully pushed out, it
/// still fits its rectangle. Animatable, so a change of pushes morphs smoothly.
struct BlobShape: Shape {
    /// Bézier handle length that makes a quarter-ellipse, as a fraction of its radius.
    private static let ellipseHandle = 0.552_284_75

    var pushes: BlobPushes

    var animatableData: AnimatablePair<AnimatablePair<Double, Double>, AnimatablePair<Double, Double>> {
        get { AnimatablePair(AnimatablePair(pushes.top, pushes.right), AnimatablePair(pushes.bottom, pushes.left)) }
        set {
            pushes = BlobPushes(top: newValue.first.first, right: newValue.first.second,
                                bottom: newValue.second.first, left: newValue.second.second)
        }
    }

    func path(in rect: CGRect) -> Path {
        // Shrunk so that a point pushed out by the full limit just reaches the rectangle's edge.
        let baseRadius = min(rect.width, rect.height) / 2 / (1 + BlobPushes.limit)
        func radius(_ push: Double) -> CGFloat {
            baseRadius * (1 + min(max(push, -BlobPushes.limit), BlobPushes.limit))
        }
        let top = radius(pushes.top), right = radius(pushes.right)
        let bottom = radius(pushes.bottom), left = radius(pushes.left)
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let handle = Self.ellipseHandle

        func point(_ dx: CGFloat, _ dy: CGFloat) -> CGPoint { CGPoint(x: center.x + dx, y: center.y + dy) }

        var path = Path()
        path.move(to: point(0, -top))
        path.addCurve(to: point(right, 0), control1: point(handle * right, -top), control2: point(right, -handle * top))
        path.addCurve(to: point(0, bottom), control1: point(right, handle * bottom), control2: point(handle * right, bottom))
        path.addCurve(to: point(-left, 0), control1: point(-handle * left, bottom), control2: point(-left, handle * bottom))
        path.addCurve(to: point(0, -top), control1: point(-left, -handle * top), control2: point(-handle * left, -top))
        path.closeSubpath()
        return path
    }
}

#Preview("Circle and pushes") {
    let examples: [(String, BlobPushes)] = [
        ("Circle", .circle),
        ("Top out", BlobPushes(top: 0.2, right: 0, bottom: 0, left: 0)),
        ("Sides in", BlobPushes(top: 0, right: -0.2, bottom: 0, left: -0.2)),
        ("Mixed", BlobPushes(top: 0.15, right: -0.1, bottom: 0.05, left: 0.2)),
    ]
    VStack(spacing: Spacing.m) {
        ForEach(examples, id: \.0) { name, pushes in
            HStack {
                BlobShape(pushes: pushes)
                    .fill(.journalCobalt)
                    .frame(width: Sizing.galleryTile, height: Sizing.galleryTile)
                    .border(.journalRule)
                Text(name)
            }
        }
    }
    .padding()
}
