import CoreGraphics
import Foundation

/// Where each photo tile sits in the dish gallery: in a three-column grid, or drifting around the
/// gallery area and bouncing off its edges. Positions are worked out from elapsed time alone, so
/// pausing and resuming is exact and nothing has to be stepped frame by frame.
struct FloatingPhotoLayout: Equatable {
    static let columnCount = 3
    /// Points per second for the slowest tile; others are a little faster so they drift apart.
    static let baseSpeed: Double = 34
    static let speedStep: Double = 9
    static let speedVariants = 4
    /// Spreads the starting directions evenly around the circle.
    static let goldenAngle = 2.399_963
    static let firstAngle = 0.6

    let areaWidth: CGFloat
    let photoCount: Int
    let spacing: CGFloat
    /// The enlarged photo's shape; the area is never shorter than this.
    let minimumAspectRatio: CGFloat

    var tileSide: CGFloat {
        max(0, (areaWidth - spacing * CGFloat(Self.columnCount - 1)) / CGFloat(Self.columnCount))
    }

    private var rowCount: Int {
        (photoCount + Self.columnCount - 1) / Self.columnCount
    }

    /// Tall enough for the whole grid, and at least the enlarged photo's height.
    var areaHeight: CGFloat {
        let gridHeight = CGFloat(rowCount) * tileSide + CGFloat(max(0, rowCount - 1)) * spacing
        return max(gridHeight, areaWidth / minimumAspectRatio)
    }

    /// Top-left corner of tile `index` in the grid.
    func gridOrigin(of index: Int) -> CGPoint {
        let column = index % Self.columnCount
        let row = index / Self.columnCount
        return CGPoint(x: CGFloat(column) * (tileSide + spacing), y: CGFloat(row) * (tileSide + spacing))
    }

    /// Top-left corner of tile `index` after floating for `elapsed` seconds from its grid spot.
    func floatingOrigin(of index: Int, elapsed: TimeInterval) -> CGPoint {
        let start = gridOrigin(of: index)
        let velocity = Self.velocity(of: index)
        return CGPoint(
            x: Self.bounce(start: start.x, travel: velocity.dx * elapsed, length: areaWidth - tileSide),
            y: Self.bounce(start: start.y, travel: velocity.dy * elapsed, length: areaHeight - tileSide)
        )
    }

    /// A different direction and a slightly different speed for each tile.
    static func velocity(of index: Int) -> CGVector {
        let angle = firstAngle + Double(index) * goldenAngle
        let speed = baseSpeed + Double(index % speedVariants) * speedStep
        return CGVector(dx: cos(angle) * speed, dy: sin(angle) * speed)
    }

    /// Moving `travel` from `start` along a track of `length`, turning back at each end.
    static func bounce(start: CGFloat, travel: CGFloat, length: CGFloat) -> CGFloat {
        guard length > 0 else { return 0 }
        let round = length * 2
        var position = (start + travel).truncatingRemainder(dividingBy: round)
        if position < 0 { position += round }
        return position <= length ? position : round - position
    }
}

/// How long the photos have been floating, not counting time spent paused or stopped.
struct FloatingClock: Equatable {
    private(set) var accumulated: TimeInterval = 0
    private(set) var runningSince: Date?

    var isRunning: Bool { runningSince != nil }

    func elapsed(at now: Date) -> TimeInterval {
        accumulated + (runningSince.map { now.timeIntervalSince($0) } ?? 0)
    }

    mutating func resume(at now: Date) {
        guard runningSince == nil else { return }
        runningSince = now
    }

    mutating func pause(at now: Date) {
        accumulated = elapsed(at: now)
        runningSince = nil
    }

    /// Back to the start, so floating begins again from the grid.
    mutating func reset() {
        accumulated = 0
        runningSince = nil
    }
}
