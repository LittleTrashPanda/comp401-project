import Foundation
import SwiftUI
import Testing
@testable import ChefsJournal

struct BlobMorphTests {
    private let firstID = UUID(uuidString: "6F1C2A4E-0B7D-4E2A-9C1F-3D5E7A9B1C2D")!
    private let secondID = UUID(uuidString: "A2B4C6D8-E0F2-4A6C-8E0A-2C4E6A8C0E2F")!

    private func isWithinLimit(_ pushes: BlobPushes) -> Bool {
        [pushes.top, pushes.right, pushes.bottom, pushes.left].allSatisfy { abs($0) <= BlobPushes.limit }
    }

    @Test func sameSeedAndTimeGiveTheSameShape() {
        #expect(BlobMorph(id: firstID).pushes(at: 17.3) == BlobMorph(id: firstID).pushes(at: 17.3))
    }

    @Test func differentPhotosStartDifferently() {
        #expect(BlobMorph(id: firstID).pushes(at: 0) != BlobMorph(id: secondID).pushes(at: 0))
    }

    @Test func startsAtTheFirstStateAndReachesTheNextAfterOneStep() {
        let morph = BlobMorph(id: firstID)
        #expect(morph.pushes(at: 0) == morph.state(0))
        #expect(morph.pushes(at: BlobMorph.stepDuration) == morph.state(1))
        #expect(morph.state(0) != morph.state(1))
    }

    @Test func changesSlowlyAndSmoothly() {
        let morph = BlobMorph(id: firstID)
        let frame = 1.0 / 60
        for elapsed in stride(from: 0.0, to: BlobMorph.stepDuration * 3, by: 0.25) {
            let now = morph.pushes(at: elapsed), next = morph.pushes(at: elapsed + frame)
            #expect(abs(now.top - next.top) < 0.01)
            #expect(abs(now.left - next.left) < 0.01)
        }
    }

    @Test(arguments: 0..<50)
    func everyStateStaysWithinTheLimit(step: Int) {
        #expect(isWithinLimit(BlobMorph(id: firstID).state(step)))
        #expect(isWithinLimit(BlobMorph(seed: UInt64(step)).state(step)))
    }

    @Test func negativeTimeIsTheStartingState() {
        let morph = BlobMorph(id: secondID)
        #expect(morph.pushes(at: -5) == morph.state(0))
    }
}

struct BlobShapeTests {
    private let rect = CGRect(x: 0, y: 0, width: 120, height: 120)
    /// The circle's radius, shrunk so a full push still fits the rectangle.
    private var baseRadius: CGFloat { 60 / (1 + BlobPushes.limit) }

    private func bounds(_ pushes: BlobPushes) -> CGRect {
        BlobShape(pushes: pushes).path(in: rect).boundingRect
    }

    @Test func noPushesIsACircleCentredInTheRect() {
        let circle = bounds(.circle)
        #expect(abs(circle.width - baseRadius * 2) < 0.01)
        #expect(abs(circle.height - baseRadius * 2) < 0.01)
        #expect(abs(circle.midX - rect.midX) < 0.01)
        #expect(abs(circle.midY - rect.midY) < 0.01)
    }

    @Test func pushingOnePointMovesOnlyThatSide() {
        let circle = bounds(.circle)
        let pushed = bounds(BlobPushes(top: 0.2, right: 0, bottom: 0, left: 0))
        #expect(pushed.minY < circle.minY)
        #expect(abs(pushed.maxY - circle.maxY) < 0.01)
        #expect(abs(pushed.minX - circle.minX) < 0.01)
        #expect(abs(pushed.maxX - circle.maxX) < 0.01)
    }

    @Test func pullingAPointMovesItInwards() {
        let pulled = bounds(BlobPushes(top: 0, right: -0.2, bottom: 0, left: 0))
        #expect(abs(pulled.maxX - (rect.midX + baseRadius * 0.8)) < 0.01)
    }

    @Test func fullyPushedOutStillFitsTheRect() {
        let pushed = bounds(BlobPushes(top: 0.5, right: 0.5, bottom: 0.5, left: 0.5))
        #expect(rect.insetBy(dx: -0.01, dy: -0.01).contains(pushed))
    }

    @Test func animatableDataRoundTrips() {
        var shape = BlobShape(pushes: .circle)
        let pushes = BlobPushes(top: 0.1, right: -0.05, bottom: 0.2, left: -0.15)
        shape.animatableData = BlobShape(pushes: pushes).animatableData
        #expect(shape.pushes == pushes)
    }
}
