import Foundation

public enum Timbre: String, CaseIterable, Sendable {
    case warm
    case reed
    case pure

    var harmonics: [Double] {
        switch self {
        case .warm: return [1, 0.5, 0.32, 0.18, 0.1, 0.06]
        case .reed: return [1, 0.04, 0.55, 0.04, 0.3, 0.02, 0.15]
        case .pure: return [1]
        }
    }
}

public enum Temperament: String, CaseIterable, Sendable {
    case just
    case equal
}

public enum Chord: String, CaseIterable, Sendable {
    case unison
    case fifth
    case major
    case minor

    var semitones: [Int] {
        switch self {
        case .unison: return [0]
        case .fifth: return [0, 7]
        case .major: return [0, 4, 7]
        case .minor: return [0, 3, 7]
        }
    }

    var ratios: [Double] {
        switch self {
        case .unison: return [1]
        case .fifth: return [1, 3.0 / 2.0]
        case .major: return [1, 5.0 / 4.0, 3.0 / 2.0]
        case .minor: return [1, 6.0 / 5.0, 3.0 / 2.0]
        }
    }

    /// Whole-number form of the just ratios, used to draw the chord figure.
    public var lobes: [Int] {
        switch self {
        case .unison: return [6]
        case .fifth: return [4, 6]
        case .major: return [4, 5, 6]
        case .minor: return [10, 12, 15]
        }
    }

    /// The interval a section has to adjust: its index in the chord and its just ratio p/q.
    private var colourInterval: (index: Int, p: Double, q: Double)? {
        switch self {
        case .unison: return nil
        case .fifth: return (1, 3, 2)
        case .major: return (1, 5, 4)
        case .minor: return (1, 6, 5)
        }
    }

    public func frequencies(rootMidi: Int, temperament: Temperament, a4: Double) -> [Double] {
        let root = Pitch.frequency(forMidi: Double(rootMidi), a4: a4)
        switch temperament {
        case .just:
            return ratios.map { root * $0 }
        case .equal:
            return semitones.map { Pitch.frequency(forMidi: Double(rootMidi + $0), a4: a4) }
        }
    }

    /// Cents to move the third (or fifth) from equal temperament to sound pure.
    public var justAdjustment: Double? {
        guard let interval = colourInterval else { return nil }
        return 1200 * log2(interval.p / interval.q) - Double(semitones[interval.index]) * 100
    }

    /// Audible beats per second when that interval is played in equal temperament.
    public func equalBeatRate(rootMidi: Int, a4: Double) -> Double? {
        guard let interval = colourInterval else { return nil }
        let tempered = frequencies(rootMidi: rootMidi, temperament: .equal, a4: a4)
        return abs(interval.p * tempered[0] - interval.q * tempered[interval.index])
    }
}

/// A small additive synthesiser for up to three sustained notes. `render` is
/// called from the audio thread and does not allocate.
public struct DroneSynth: Sendable {
    private struct Voice: Sendable {
        var phase = 0.0
        var frequency = 220.0
        var target = 220.0
        var gain = 0.0
        var targetGain = 0.0
    }

    public let sampleRate: Double
    private var voices = [Voice](repeating: Voice(), count: 3)
    private var harmonics = Timbre.warm.harmonics

    public init(sampleRate: Double) {
        self.sampleRate = sampleRate
    }

    public var isSounding: Bool {
        voices.contains { $0.targetGain > 0 || $0.gain > 0.0005 }
    }

    public mutating func play(_ frequencies: [Double], timbre: Timbre) {
        harmonics = timbre.harmonics
        let total = harmonics.reduce(0, +)
        let count = max(1, min(frequencies.count, voices.count))
        let level = 0.42 / (Double(count).squareRoot() * total.squareRoot())
        for i in 0..<voices.count {
            if i < frequencies.count {
                voices[i].target = frequencies[i]
                if voices[i].gain < 0.001 { voices[i].frequency = frequencies[i] }
                voices[i].targetGain = level
            } else {
                voices[i].targetGain = 0
            }
        }
    }

    public mutating func stop() {
        for i in 0..<voices.count { voices[i].targetGain = 0 }
    }

    /// Mixes the drone into `output` (adds to what is already there).
    public mutating func render(into output: UnsafeMutableBufferPointer<Float>) {
        let gainStep = 1 - exp(-1 / (0.03 * sampleRate))
        let glideStep = 1 - exp(-1 / (0.012 * sampleRate))
        let ceiling = sampleRate * 0.45
        let twoPi = 2 * Double.pi
        for v in 0..<voices.count {
            var voice = voices[v]
            if voice.targetGain == 0 && voice.gain < 0.0005 {
                voices[v].gain = 0
                continue
            }
            for i in 0..<output.count {
                voice.gain += (voice.targetGain - voice.gain) * gainStep
                voice.frequency += (voice.target - voice.frequency) * glideStep
                voice.phase += twoPi * voice.frequency / sampleRate
                if voice.phase >= twoPi { voice.phase -= twoPi }
                var sample = 0.0
                var number = 1.0
                for amplitude in harmonics {
                    if number * voice.frequency >= ceiling { break }
                    sample += amplitude * sin(number * voice.phase)
                    number += 1
                }
                output[i] += Float(sample * voice.gain)
            }
            voices[v] = voice
        }
    }
}
