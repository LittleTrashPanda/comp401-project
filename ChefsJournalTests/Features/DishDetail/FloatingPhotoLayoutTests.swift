import CoreGraphics
import Foundation
import Testing
@testable import ChefsJournal

struct FloatingPhotoLayoutTests {
    private func layout(photos: Int, width: CGFloat = 335) -> FloatingPhotoLayout {
        FloatingPhotoLayout(areaWidth: width, photoCount: photos, spacing: 7, minimumAspectRatio: 4.0 / 3.0)
    }

    @Test func gridIsThreeAcross() {
        let layout = layout(photos: 4)
        #expect(layout.tileSide == 107)
        #expect(layout.gridOrigin(of: 0) == CGPoint(x: 0, y: 0))
        #expect(layout.gridOrigin(of: 2) == CGPoint(x: 228, y: 0))
        #expect(layout.gridOrigin(of: 3) == CGPoint(x: 0, y: 114))
    }

    @Test func areaIsAtLeastTheEnlargedPhotoAndGrowsForManyRows() {
        let enlargedPhotoHeight: CGFloat = 335 * 3 / 4
        // Seven rows of tiles need more than the enlarged photo's height.
        let sevenRowsHeight: CGFloat = 7 * 107 + 6 * 7
        #expect(abs(layout(photos: 2).areaHeight - enlargedPhotoHeight) < 0.001)
        #expect(abs(layout(photos: 20).areaHeight - sevenRowsHeight) < 0.001)
    }

    @Test func floatingStartsFromTheGrid() {
        let layout = layout(photos: 6)
        for index in 0..<6 {
            #expect(layout.floatingOrigin(of: index, elapsed: 0) == layout.gridOrigin(of: index))
        }
    }

    @Test func tilesNeverLeaveTheArea() {
        let layout = layout(photos: 9)
        for index in 0..<9 {
            for second in stride(from: 0.0, through: 600, by: 0.37) {
                let origin = layout.floatingOrigin(of: index, elapsed: second)
                #expect(origin.x >= 0 && origin.x <= layout.areaWidth - layout.tileSide)
                #expect(origin.y >= 0 && origin.y <= layout.areaHeight - layout.tileSide)
            }
        }
    }

    @Test func bounceTurnsBackAtEachEnd() {
        #expect(FloatingPhotoLayout.bounce(start: 10, travel: 30, length: 100) == 40)
        #expect(FloatingPhotoLayout.bounce(start: 90, travel: 30, length: 100) == 80)
        #expect(FloatingPhotoLayout.bounce(start: 10, travel: -30, length: 100) == 20)
        #expect(FloatingPhotoLayout.bounce(start: 0, travel: 250, length: 100) == 50)
        #expect(FloatingPhotoLayout.bounce(start: 5, travel: 5, length: 0) == 0)
    }

    @Test func tilesHeadInDifferentDirections() {
        let directions = (0..<6).map { FloatingPhotoLayout.velocity(of: $0) }
        #expect(Set(directions.map { "\($0.dx > 0)\($0.dy > 0)" }).count > 1)
        #expect(directions.allSatisfy { hypot($0.dx, $0.dy) >= FloatingPhotoLayout.baseSpeed - 0.001 })
    }
}

struct FloatingClockTests {
    private let start = Date(timeIntervalSince1970: 1_000)

    @Test func countsOnlyRunningTime() {
        var clock = FloatingClock()
        clock.resume(at: start)
        clock.pause(at: start.addingTimeInterval(5))
        // Paused for 100 seconds: none of it counts.
        clock.resume(at: start.addingTimeInterval(105))

        #expect(clock.elapsed(at: start.addingTimeInterval(107)) == 7)
    }

    @Test func pausedClockStandsStill() {
        var clock = FloatingClock()
        clock.resume(at: start)
        clock.pause(at: start.addingTimeInterval(3))

        #expect(!clock.isRunning)
        #expect(clock.elapsed(at: start.addingTimeInterval(60)) == 3)
    }

    @Test func resetStartsOverFromTheGrid() {
        var clock = FloatingClock()
        clock.resume(at: start)
        clock.reset()

        #expect(!clock.isRunning)
        #expect(clock.elapsed(at: start.addingTimeInterval(30)) == 0)
    }

    @Test func resumingTwiceDoesNotRestartTheCount() {
        var clock = FloatingClock()
        clock.resume(at: start)
        clock.resume(at: start.addingTimeInterval(10))
        #expect(clock.elapsed(at: start.addingTimeInterval(12)) == 12)
    }
}
