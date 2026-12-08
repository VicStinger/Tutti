import Foundation

public struct TunerReading: Equatable, Sendable {
    /// Nearest equal-tempered note, in concert pitch.
    public var midi: Int
    /// Smoothed distance from that note in cents. Negative is flat.
    public var cents: Double
    public var frequency: Double

    public init(midi: Int, cents: Double, frequency: Double) {
        self.midi = midi
        self.cents = cents
        self.frequency = frequency
    }
}

/// Turns jittery per-frame estimates into a steady readout.
///
/// A new note has to show up twice in a row before it is displayed, which keeps
/// clicks, key noise and one-off octave slips off the screen.
public struct PitchTracker: Sendable {
    private var recent: [Double] = []
    private var pending: [Double] = []
    private var smoothed: Double?
    private var note: Int?
    private var misses = 0

    public private(set) var reading: TunerReading?

    /// Frames without a pitch before the reading is dropped.
    public var releaseFrames = 6

    public init() {}

    public mutating func reset() {
        recent = []
        pending = []
        smoothed = nil
        note = nil
        misses = 0
        reading = nil
    }

    @discardableResult
    public mutating func push(_ estimate: PitchEstimate?, a4: Double) -> TunerReading? {
        guard let estimate else {
            misses += 1
            if misses >= releaseFrames { reset() }
            return reading
        }
        misses = 0
        let midi = Pitch.midi(forFrequency: estimate.frequency, a4: a4)

        if let current = smoothed, abs(midi - current) <= 0.6 {
            pending = []
            recent.append(midi)
            if recent.count > 5 { recent.removeFirst() }
        } else {
            if let last = pending.last, abs(midi - last) > 0.5 { pending = [] }
            pending.append(midi)
            guard pending.count >= 2 else { return reading }
            recent = pending
            pending = []
            smoothed = nil
            note = nil
        }

        let sorted = recent.sorted()
        let middle = sorted.count / 2
        let median = sorted.count % 2 == 1 ? sorted[middle] : (sorted[middle - 1] + sorted[middle]) / 2
        let value = smoothed.map { $0 + 0.5 * (median - $0) } ?? median
        smoothed = value

        // Stay on the current note until clearly past the halfway point.
        if let held = note, abs(value - Double(held)) <= 0.6 {
            // keep
        } else {
            note = Int(value.rounded())
        }
        let shown = note ?? Int(value.rounded())
        reading = TunerReading(
            midi: shown,
            cents: (value - Double(shown)) * 100,
            frequency: Pitch.frequency(forMidi: value, a4: a4)
        )
        return reading
    }
}
