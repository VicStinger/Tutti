import Foundation

public enum ClickSound: String, CaseIterable, Sendable {
    case woodblock
    case click
    case cowbell
}

public struct ClickPattern: Equatable, Sendable {
    public var bpm: Double
    public var meter: Meter
    /// Clicks per beat unit. See `Meter.divisionChoices`.
    public var divisions: Int
    public var accents: [Accent]
    /// A speed builder. While it runs, `bpm` is where it starts from.
    public var ramp: TempoRamp?

    public init(bpm: Double, meter: Meter, divisions: Int, accents: [Accent], ramp: TempoRamp? = nil) {
        self.bpm = bpm
        self.meter = meter
        self.divisions = divisions
        self.accents = accents
        self.ramp = ramp
    }

    public func seconds(ofBeat index: Int) -> Double {
        let length = meter.beats.indices.contains(index) ? meter.beats[index] : 1
        return 60 / bpm * length
    }
}

/// Where the music is: which beat, and how far through it.
public struct ClickPosition: Equatable, Sendable {
    public var running: Bool
    public var beat: Int
    /// 0..<1 through the current beat.
    public var fraction: Double
    /// Beats since the metronome started. Negative before the first one.
    public var serial: Int

    public init(running: Bool, beat: Int, fraction: Double, serial: Int) {
        self.running = running
        self.beat = beat
        self.fraction = fraction
        self.serial = serial
    }

    public static let stopped = ClickPosition(running: false, beat: 0, fraction: 0, serial: -1)

    /// The position `seconds` later (or earlier, if negative) in the same pattern.
    public func advanced(by seconds: Double, in pattern: ClickPattern) -> ClickPosition {
        guard running else { return self }
        var result = self
        let count = max(1, pattern.meter.beatCount)
        result.beat = ((beat % count) + count) % count
        var remaining = seconds
        var guardCount = 0
        while guardCount < 64 {
            guardCount += 1
            let length = pattern.seconds(ofBeat: result.beat)
            let target = result.fraction + remaining / length
            if target >= 1 {
                remaining -= (1 - result.fraction) * length
                result.fraction = 0
                result.beat = (result.beat + 1) % count
                result.serial += 1
            } else if target < 0 {
                // Never rewind past the very first beat.
                if result.serial <= 0 {
                    result.fraction = 0
                    break
                }
                remaining += result.fraction * length
                result.beat = (result.beat + count - 1) % count
                result.serial -= 1
                result.fraction = 1
            } else {
                result.fraction = target
                break
            }
        }
        return result
    }
}

/// A sample-accurate metronome. `render` is called from the audio thread and
/// does not allocate.
public struct ClickSequencer: Sendable {
    private struct Voice: Sendable {
        var sound = 0
        var level = 0
        var position = 0
        var active = false
    }

    public let sampleRate: Double
    public private(set) var pattern: ClickPattern
    public var sound: ClickSound = .woodblock
    public var volume: Float = 1

    /// [sound][level] where level is accent strong, medium, normal, then subdivision.
    private let bank: [[[Float]]]
    private var voices = [Voice](repeating: Voice(), count: 8)
    private var pending: ClickPattern?
    private var running = false
    private var beat = 0
    private var tick = 0
    private var ticksInBeat = 0
    private var serial = -1
    private var untilTick = 0.0
    private var elapsedInBeat = 0.0
    /// The tempo the player chose. A speed builder starts from it, and
    /// `pattern.bpm` is whatever tempo is being played now.
    private var base: Double
    /// Whole bars played since the start, or since the tempo was last changed.
    private var bars = 0

    public init(sampleRate: Double, pattern: ClickPattern) {
        self.sampleRate = sampleRate
        self.pattern = pattern
        base = pattern.bpm
        bank = ClickSound.allCases.map { ClickSynth.levels(for: $0, sampleRate: sampleRate) }
    }

    public var isRunning: Bool { running }

    public mutating func start() {
        if let next = pending {
            pattern = next
            base = next.bpm
            pending = nil
        }
        // Every run begins at the tempo on the dial, even after a speed builder.
        pattern.bpm = base
        bars = 0
        running = true
        beat = 0
        tick = 0
        ticksInBeat = 0
        serial = -1
        untilTick = 0
        elapsedInBeat = 0
    }

    public mutating func stop() {
        running = false
    }

    /// Tempo and accents apply at once; a new meter or subdivision waits for the next beat.
    /// Changing the tempo or the speed builder starts the speed builder again from there.
    public mutating func update(_ new: ClickPattern) {
        guard running else {
            pattern = new
            base = new.bpm
            pending = nil
            return
        }
        if new.bpm != base || new.ramp != pattern.ramp {
            let ratio = pattern.bpm / new.bpm
            untilTick *= ratio
            elapsedInBeat *= ratio
            base = new.bpm
            bars = 0
            pattern.bpm = new.bpm
            pattern.ramp = new.ramp
        }
        if new.meter == pattern.meter && new.divisions == pattern.divisions {
            pattern.accents = new.accents
            pending = nil
        } else {
            pending = new
        }
    }

    public var position: ClickPosition {
        guard running else { return .stopped }
        let length = pattern.seconds(ofBeat: beat) * sampleRate
        let fraction = serial < 0 ? 0 : min(0.999999, elapsedInBeat / length)
        return ClickPosition(running: true, beat: beat, fraction: fraction, serial: max(0, serial))
    }

    /// Mixes clicks into `output` (adds to what is already there).
    public mutating func render(into output: UnsafeMutableBufferPointer<Float>) {
        for i in 0..<output.count {
            if running {
                if untilTick <= 0.5 { fire() }
                untilTick -= 1
                elapsedInBeat += 1
            }
            var sample: Float = 0
            for v in 0..<voices.count where voices[v].active {
                let s = voices[v].sound
                let l = voices[v].level
                let p = voices[v].position
                sample += bank[s][l][p]
                voices[v].position = p + 1
                if p + 1 >= bank[s][l].count { voices[v].active = false }
            }
            output[i] += sample * volume
        }
    }

    private mutating func fire() {
        tick += 1
        if tick >= ticksInBeat {
            var next = serial < 0 ? 0 : beat + 1
            if let waiting = pending {
                if waiting.meter != pattern.meter { next = 0 }
                let tempo = pattern.bpm
                pattern = waiting
                pattern.bpm = tempo
                pending = nil
            }
            beat = next % max(1, pattern.meter.beatCount)
            serial += 1
            if beat == 0 && serial > 0 { startBar() }
            tick = 0
            ticksInBeat = pattern.meter.clicks(inBeat: beat, divisions: pattern.divisions)
            elapsedInBeat = 0
        }
        let accent = pattern.accents.indices.contains(beat) ? pattern.accents[beat] : .normal
        if accent != .mute {
            if tick > 0 {
                trigger(level: 3)
            } else {
                trigger(level: accent == .strong ? 0 : (accent == .medium ? 1 : 2))
            }
        }
        untilTick += pattern.seconds(ofBeat: beat) * sampleRate / Double(max(1, ticksInBeat))
    }

    /// A speed builder changes tempo exactly on the bar line, to the sample.
    private mutating func startBar() {
        bars += 1
        if let ramp = pattern.ramp {
            pattern.bpm = ramp.tempo(from: base, afterBars: bars)
        }
    }

    private mutating func trigger(level: Int) {
        let slot = voices.firstIndex { !$0.active } ?? 0
        let soundIndex = ClickSound.allCases.firstIndex(of: sound) ?? 0
        voices[slot] = Voice(sound: soundIndex, level: level, position: 0, active: true)
    }
}

/// Builds the click samples from a few decaying partials, so no audio files ship.
enum ClickSynth {
    static func levels(for sound: ClickSound, sampleRate: Double) -> [[Float]] {
        let gains: [Double] = [0.95, 0.75, 0.62, 0.28]
        let pitches: [Double]
        let partials: [(ratio: Double, amplitude: Double, decay: Double)]
        let noise: Double
        switch sound {
        case .woodblock:
            pitches = [1180, 940, 800, 640]
            partials = [(1, 1, 0.014), (1.58, 0.55, 0.009), (2.71, 0.2, 0.005)]
            noise = 0.25
        case .click:
            pitches = [2400, 1900, 1600, 1250]
            partials = [(1, 1, 0.007)]
            noise = 0
        case .cowbell:
            pitches = [845, 700, 587, 520]
            partials = [(1, 1, 0.045), (1.48, 0.8, 0.035), (2.95, 0.25, 0.018)]
            noise = 0.1
        }
        return (0..<4).map { level in
            render(pitch: pitches[level], gain: gains[level], partials: partials, noise: noise, sampleRate: sampleRate)
        }
    }

    private static func render(pitch: Double, gain: Double,
                               partials: [(ratio: Double, amplitude: Double, decay: Double)],
                               noise: Double, sampleRate: Double) -> [Float] {
        let count = Int(sampleRate * 0.09)
        var state: UInt64 = 0x9E37_79B9_7F4A_7C15
        var samples = [Double](repeating: 0, count: count)
        for i in 0..<count {
            let t = Double(i) / sampleRate
            var value = 0.0
            for partial in partials {
                value += partial.amplitude * sin(2 * Double.pi * pitch * partial.ratio * t) * exp(-t / partial.decay)
            }
            // xorshift noise gives the attack its "wood"
            state ^= state << 13
            state ^= state >> 7
            state ^= state << 17
            let random = Double(state % 2001) / 1000 - 1
            value += noise * random * exp(-t / 0.0012)
            let attack = min(1, t / 0.0003)
            let release = min(1, Double(count - 1 - i) / (sampleRate * 0.004))
            samples[i] = value * attack * release
        }
        let peak = samples.map { abs($0) }.max() ?? 1
        return samples.map { Float($0 / max(peak, 1e-9) * gain) }
    }
}
