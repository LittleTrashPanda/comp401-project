import Foundation

/// A photo's blob over time: it eases from one push-pull state to the next, each step taking
/// `stepDuration`. The states come from a seed, so the same seed and elapsed time always give the
/// same shape, and photos with different seeds start, and stay, different.
struct BlobMorph: Equatable, Sendable {
    /// Seconds to ease from one state to the next; long enough that the change reads as slow breathing.
    static let stepDuration: TimeInterval = 6
    /// SplitMix64's increment, also used to spread step numbers across the seed space.
    private static let goldenGamma: UInt64 = 0x9E37_79B9_7F4A_7C15

    let seed: UInt64

    init(seed: UInt64) {
        self.seed = seed
    }

    /// Folds a photo's ID into a seed.
    init(id: UUID) {
        let bytes = withUnsafeBytes(of: id.uuid) { Array($0) }
        let high = bytes[0..<8].reduce(UInt64(0)) { $0 << 8 | UInt64($1) }
        let low = bytes[8..<16].reduce(UInt64(0)) { $0 << 8 | UInt64($1) }
        self.init(seed: high ^ low.rotatedLeft(by: 32))
    }

    /// The blob after `elapsed` seconds of animation. At zero it's the starting state.
    func pushes(at elapsed: TimeInterval) -> BlobPushes {
        let position = max(0, elapsed) / Self.stepDuration
        let step = Int(position.rounded(.down))
        let progress = Self.easeInOut(position - Double(step))
        return state(step).interpolated(to: state(step + 1), progress: progress)
    }

    /// The `step`th resting state, each point somewhere within the push limit.
    func state(_ step: Int) -> BlobPushes {
        var generator = SplitMix64(state: seed &+ UInt64(truncatingIfNeeded: step) &* Self.goldenGamma)
        func nextPush() -> Double { (generator.nextUnitValue() * 2 - 1) * BlobPushes.limit }
        return BlobPushes(top: nextPush(), right: nextPush(), bottom: nextPush(), left: nextPush())
    }

    /// Starts and ends each step at rest, so moving into the next step has no visible jolt.
    private static func easeInOut(_ progress: Double) -> Double {
        progress * progress * (3 - 2 * progress)
    }
}

/// A small, fast, deterministic random number generator (Steele, Lea and Flood's SplitMix64).
private struct SplitMix64 {
    private static let gamma: UInt64 = 0x9E37_79B9_7F4A_7C15
    private static let firstMultiplier: UInt64 = 0xBF58_476D_1CE4_E5B9
    private static let secondMultiplier: UInt64 = 0x94D0_49BB_1331_11EB
    /// A Double has 53 bits of precision, so the top 53 bits of each value make a uniform 0..<1.
    private static let unitBits = 53

    var state: UInt64

    mutating func next() -> UInt64 {
        state &+= Self.gamma
        var value = state
        value = (value ^ (value >> 30)) &* Self.firstMultiplier
        value = (value ^ (value >> 27)) &* Self.secondMultiplier
        return value ^ (value >> 31)
    }

    /// A value in 0..<1.
    mutating func nextUnitValue() -> Double {
        Double(next() >> UInt64(64 - Self.unitBits)) / Double(UInt64(1) << UInt64(Self.unitBits))
    }
}

private extension UInt64 {
    func rotatedLeft(by bits: UInt64) -> UInt64 {
        (self << bits) | (self >> (64 - bits))
    }
}
