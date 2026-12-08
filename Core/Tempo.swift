import Foundation

public enum Tempo {
    public static let range: ClosedRange<Double> = 30...260

    /// Where each Italian marking starts. The boundaries are conventions, not rules.
    public static let markings: [(from: Double, name: String)] = [
        (30, "Largo"),
        (60, "Larghetto"),
        (66, "Adagio"),
        (76, "Andante"),
        (108, "Moderato"),
        (120, "Allegro"),
        (156, "Vivace"),
        (176, "Presto"),
        (200, "Prestissimo"),
    ]

    public static func marking(for bpm: Double) -> String {
        markings.last { bpm >= $0.from }?.name ?? markings[0].name
    }

    public static func clamp(_ bpm: Double) -> Double {
        min(range.upperBound, max(range.lowerBound, bpm.rounded()))
    }
}

/// Works out a tempo from taps. A pause of more than 2.4 seconds starts over.
public struct TapTempo: Sendable {
    private var taps: [Double] = []

    public init() {}

    /// `time` is in seconds on any steady clock. Returns nil until the second tap.
    public mutating func tap(at time: Double) -> Double? {
        if let last = taps.last, time - last > 2.4 { taps = [] }
        taps.append(time)
        if taps.count > 5 { taps.removeFirst() }
        guard taps.count >= 2, let first = taps.first, let last = taps.last, last > first else { return nil }
        let interval = (last - first) / Double(taps.count - 1)
        return Tempo.clamp(60 / interval)
    }
}
