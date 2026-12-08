import Foundation
import TuttiCore

/// Repeatable pseudo-random numbers in 0..<1, so failures can be reproduced.
struct SeededRandom {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed &* 0x9E37_79B9_7F4A_7C15 | 1
    }

    mutating func next() -> Double {
        state ^= state << 13
        state ^= state >> 7
        state ^= state << 17
        return Double(state % 1_000_000) / 1_000_000
    }
}

/// Relative harmonic strengths, roughly like the instruments they are named after.
let instrumentProfiles: [(name: String, harmonics: [Double])] = [
    ("sine", [1]),
    ("flute", [1, 0.35, 0.12, 0.05]),
    ("clarinet", [1, 0.05, 0.75, 0.05, 0.5, 0.03, 0.3]),
    ("brass", [0.6, 1, 0.8, 0.6, 0.45, 0.3, 0.2, 0.12]),
    ("bassoon", [0.06, 1, 0.8, 0.5, 0.35, 0.2]),
]

func tone(_ frequency: Double, sampleRate: Double, count: Int = 4096,
          harmonics: [Double] = [1], noise: Double = 0.005, amplitude: Double = 0.2) -> [Float] {
    var random = SeededRandom(seed: UInt64(frequency * 100))
    var signal = [Double](repeating: 0, count: count)
    for (index, strength) in harmonics.enumerated() {
        let partial = frequency * Double(index + 1)
        if partial >= sampleRate / 2 { break }
        let phase = random.next() * 2 * Double.pi
        for n in 0..<count {
            signal[n] += strength * sin(2 * Double.pi * partial * Double(n) / sampleRate + phase)
        }
    }
    let peak = signal.map { abs($0) }.max() ?? 1
    return signal.map { Float($0 / peak * amplitude + noise * (random.next() * 2 - 1)) }
}
