import Foundation

/// A speed builder: after every `every` bars the tempo moves `step` beats per
/// minute towards `goal`, and it holds there once it arrives.
public struct TempoRamp: Equatable, Sendable {
    public static let stepChoices = 1...20
    public static let barChoices = 1...16

    public var goal: Double
    /// Beats per minute added (or taken away) at each step.
    public var step: Int
    /// Whole bars played at each tempo before the next step.
    public var every: Int

    public init(goal: Double, step: Int = 4, every: Int = 4) {
        self.goal = Tempo.clamp(goal)
        self.step = min(Self.stepChoices.upperBound, max(Self.stepChoices.lowerBound, step))
        self.every = min(Self.barChoices.upperBound, max(Self.barChoices.lowerBound, every))
    }

    /// The tempo once `bars` whole bars have gone by, counting from `start`.
    public func tempo(from start: Double, afterBars bars: Int) -> Double {
        let stepsTaken = Double(max(0, bars) / max(1, every))
        let distance: Double = stepsTaken * Double(max(0, step))
        if goal >= start { return min(goal, start + distance) }
        return max(goal, start - distance)
    }

    /// How many steps it takes to get from `start` to the goal.
    public func steps(from start: Double) -> Int {
        guard step > 0 else { return 0 }
        return Int((abs(goal - start) / Double(step)).rounded(.up))
    }

    /// How many bars go by before the goal tempo is first played.
    public func bars(from start: Double) -> Int {
        steps(from: start) * max(1, every)
    }

    /// About how long it takes, in seconds, to play every bar before the goal.
    public func seconds(from start: Double, meter: Meter) -> Double {
        let units: Double = meter.beats.reduce(0, +)
        var total = 0.0
        for bar in 0..<bars(from: start) {
            total += 60 / tempo(from: start, afterBars: bar) * units
        }
        return total
    }
}
