import Foundation

// Turns a score into sound: first a list of notes with times in seconds, then a small synthesiser that plays them.

// MARK: - Notes as they sound

/// One note as it sounds: tied notes joined, transposition applied, and articulation and dynamics turned into
/// length and loudness.
public struct SoundingNote: Sendable, Equatable {
    public var part: Int
    /// Ticks from the start of the score.
    public var start: Int
    /// Written length with ties joined.
    public var ticks: Int
    /// Concert pitch.
    public var midi: Int
    public var velocity: Int
    /// How much of the written length rings.
    public var lengthFactor: Double
    public var ref: ScoreRef
}

extension Score {
    /// How far a hairpin moves the loudness when no dynamic says where it ends up.
    static let crescendoReach = 1.35
    static let diminuendoReach = 0.7

    public func soundingNotes() -> [SoundingNote] {
        var out: [SoundingNote] = []
        let beat = max(1, time.beatTicks)
        for (p, part) in parts.enumerated() where !part.muted {
            let events = placedEvents(part: p)
            let all = spans(part: p)
            let hairpins = all.filter { $0.isHairpin }
            let slurs = all.filter { $0.kind == .slur }
            // The loudness a dynamic sets stays until the next one. A hairpin moves it, and sforzando is for one note.
            var level = Double(ScoreDynamic.mf.velocity)
            var hairpinFrom: [Int: Double] = [:]
            var i = 0
            while i < events.count {
                let item = events[i]
                let event = item.event
                if let dynamic = event.dynamic, dynamic.isLevel { level = Double(dynamic.velocity) }
                if event.isRest {
                    i += 1
                    continue
                }
                var total = event.ticks
                var j = i
                while events[j].event.tie, j + 1 < events.count, !events[j + 1].event.isRest,
                      events[j + 1].event.pitches == event.pitches {
                    j += 1
                    total += events[j].event.ticks
                }

                var loudness = level
                for (h, hairpin) in hairpins.enumerated() where item.start >= hairpin.startTick && item.start <= hairpin.endTick {
                    if item.start == hairpin.startTick {
                        hairpinFrom[h] = level
                    } else if let from = hairpinFrom[h] {
                        let reach = hairpin.kind == .crescendo ? Score.crescendoReach : Score.diminuendoReach
                        var target = from * reach
                        let ending = parts[p].measures[hairpin.last.measure].events[hairpin.last.index]
                        if let dynamic = ending.dynamic, dynamic.isLevel { target = Double(dynamic.velocity) }
                        let along = Double(item.start - hairpin.startTick) / Double(max(1, hairpin.endTick - hairpin.startTick))
                        loudness = from + (target - from) * along
                        if item.start == hairpin.endTick { level = target }
                    }
                }

                var velocity = loudness
                if event.dynamic == .sfz { velocity = Double(ScoreDynamic.sfz.velocity) }
                if event.marks.contains(.accent) { velocity += 14 }
                if event.marks.contains(.marcato) { velocity += 18 }

                var factor = 0.94
                let slurred = slurs.contains { item.start >= $0.startTick && item.start < $0.endTick }
                if slurred {
                    factor = 1.0
                } else if slurs.contains(where: { item.start == $0.endTick }) {
                    factor = 0.9
                }
                if event.marks.contains(.staccatissimo) {
                    factor = 0.25
                } else if event.marks.contains(.staccato) {
                    factor = slurred ? 0.75 : 0.45
                }
                if event.marks.contains(.marcato) { factor = min(factor, 0.65) }
                if event.marks.contains(.tenuto) { factor = 1.0 }
                if event.marks.contains(.breath) {
                    // Leave a gap of nearly half a beat for the breath.
                    factor = min(factor, max(0.4, 1.0 - 0.4 * Double(beat) / Double(total)))
                }

                let ref = ScoreRef(part: p, measure: item.measure, index: item.index)
                let loud = max(1, min(127, Int(velocity.rounded())))
                for pitch in event.pitches {
                    let midi = pitch.midi - part.transposition
                    if event.marks.contains(.trill), let shake = trillSteps(for: pitch, total: total, in: writtenKey(of: p)) {
                        for step in shake {
                            out.append(SoundingNote(part: p, start: item.start + step.offset, ticks: step.ticks,
                                                    midi: step.upper ? midi + step.interval : midi, velocity: loud,
                                                    lengthFactor: 0.95, ref: ref))
                        }
                    } else {
                        out.append(SoundingNote(part: p, start: item.start, ticks: total, midi: midi, velocity: loud,
                                                lengthFactor: factor, ref: ref))
                    }
                }
                i = j + 1
            }
        }
        out.sort { a, b in
            if a.start != b.start { return a.start < b.start }
            return a.midi < b.midi
        }
        return out
    }

    /// A trill shakes the written note with the next note up in the part's key, in 32nd notes, and ends on the written one.
    /// Notes too short for that are played as they are.
    private func trillSteps(for pitch: NotePitch, total: Int,
                            in key: ScoreKey) -> [(offset: Int, ticks: Int, upper: Bool, interval: Int)]? {
        let size = total >= 480 ? 60 : max(30, total / 4)
        var count = total / size
        if count < 3 { return nil }
        if count % 2 == 0 { count -= 1 }
        let above = NotePitch(step: pitch.step + 1)
        let upper = NotePitch(step: above.step, alter: key.alter(letter: above.letter))
        let interval = max(1, upper.midi - pitch.midi)
        var out: [(offset: Int, ticks: Int, upper: Bool, interval: Int)] = []
        for k in 0..<count {
            let last = k == count - 1
            let length = last ? total - size * k : size
            out.append((offset: size * k, ticks: length, upper: k % 2 == 1, interval: interval))
        }
        return out
    }
}

// MARK: - Time

/// Maps ticks to seconds. A fermata holds its note for twice as long, in every part.
struct ScoreTimeMap: Sendable {
    var ticks: [Double]
    var seconds: [Double]
    var slope: Double

    init(score: Score, secondsPerTick: Double) {
        slope = secondsPerTick
        var ranges: [(Double, Double)] = []
        for p in score.parts.indices {
            for item in score.placedEvents(part: p) where item.event.marks.contains(.fermata) {
                ranges.append((Double(item.start), Double(item.end)))
            }
        }
        ranges.sort { $0.0 < $1.0 }
        var merged: [(Double, Double)] = []
        for r in ranges {
            if let last = merged.last, r.0 <= last.1 {
                merged[merged.count - 1].1 = max(last.1, r.1)
            } else {
                merged.append(r)
            }
        }
        var t: [Double] = [0]
        var s: [Double] = [0]
        var extra = 0.0
        for (a, b) in merged {
            if a > t[t.count - 1] {
                t.append(a)
                s.append(a * secondsPerTick + extra)
            }
            extra += (b - a) * secondsPerTick
            t.append(b)
            s.append(b * secondsPerTick + extra)
        }
        let total = Double(score.totalTicks)
        if total > t[t.count - 1] {
            t.append(total)
            s.append(total * secondsPerTick + extra)
        }
        ticks = t
        seconds = s
    }

    func seconds(forTick tick: Double) -> Double {
        if tick <= 0 { return tick * slope }
        var k = 0
        while k + 1 < ticks.count && ticks[k + 1] <= tick { k += 1 }
        let rate = k + 1 < ticks.count ? (seconds[k + 1] - seconds[k]) / (ticks[k + 1] - ticks[k]) : slope
        return seconds[k] + (tick - ticks[k]) * rate
    }

    func tick(forSeconds time: Double) -> Double {
        if time <= 0 { return time / slope }
        var k = 0
        while k + 1 < seconds.count && seconds[k + 1] <= time { k += 1 }
        let rate = k + 1 < ticks.count ? (seconds[k + 1] - seconds[k]) / (ticks[k + 1] - ticks[k]) : slope
        return ticks[k] + (time - seconds[k]) / max(rate, 1e-9)
    }
}

public struct ScoreTimeline: Sendable {
    public struct Note: Sendable {
        public var start: Double
        public var length: Double
        public var midi: Int
        public var velocity: Int
        public var part: Int
    }

    public struct Click: Sendable {
        public var time: Double
        public var accent: Bool
    }

    public let notes: [Note]
    public let clicks: [Click]
    public let duration: Double
    public let sounds: [ScoreSound]
    public let gains: [Double]
    public let totalTicks: Int
    public let secondsPerBeat: Double
    public let beatsPerBar: Int
    let map: ScoreTimeMap

    public init(_ score: Score) {
        let beat = max(1, score.time.beatTicks)
        let secondsPerTick = 60.0 / (max(20, score.tempo) * Double(beat))
        let map = ScoreTimeMap(score: score, secondsPerTick: secondsPerTick)
        self.map = map
        totalTicks = score.totalTicks
        secondsPerBeat = 60.0 / max(20, score.tempo)
        beatsPerBar = max(1, Int((Double(score.time.capacity) / Double(beat)).rounded()))
        var built: [Note] = []
        for n in score.soundingNotes() {
            let a = map.seconds(forTick: Double(n.start))
            let b = map.seconds(forTick: Double(n.start + n.ticks))
            built.append(Note(start: a, length: max(0.05, (b - a) * n.lengthFactor), midi: n.midi, velocity: n.velocity, part: n.part))
        }
        notes = built
        var beats: [Click] = []
        for m in 0..<score.measureCount {
            let start = score.measureStart(m)
            let end = start + score.capacity(ofMeasure: m)
            let barStart = start - score.restOffset(m)
            var k = 0
            while barStart + k * beat < end {
                let tick = barStart + k * beat
                if tick >= start {
                    beats.append(Click(time: map.seconds(forTick: Double(tick)), accent: k == 0))
                }
                k += 1
            }
        }
        clicks = beats
        duration = map.seconds(forTick: Double(score.totalTicks))
        sounds = score.parts.map { $0.sound }
        gains = score.parts.map { max(0, min(1, $0.volume)) }
    }

    public func seconds(forTick tick: Double) -> Double { map.seconds(forTick: tick) }
    public func tick(forSeconds seconds: Double) -> Double { map.tick(forSeconds: seconds) }
}

// MARK: - The synthesiser

/// Plays a timeline. All methods must be called with the same lock held, as the audio thread renders from it.
public final class ScorePlayer {
    public static let voiceCount = 24
    static let tableSize = 2048
    private static let blipCount = 4

    private struct Patch {
        var partials: [Double]
        var attack: Double
        /// Time constant of the decay in seconds, or 0 for a note that sustains.
        var decay: Double
        var release: Double
        var toneStart: Double
        var toneEnd: Double
        var toneTime: Double
        /// Vibrato depth as a fraction of the frequency.
        var vibrato: Double
        var gain: Double
    }

    private struct Voice {
        var active = false
        var table = 0
        var phase = 0.0
        var increment = 0.0
        var level = 0.0
        var gain = 0.0
        var stage = 0
        var remaining = 0
        var attackStep = 0.1
        var decayMul = 1.0
        var sustains = true
        var releaseMul = 0.999
        var tone = 1.0
        var toneTarget = 1.0
        var toneRate = 0.0
        var filter = 0.0
        var vibratoDepth = 0.0
        var vibratoPhase = 0.0
        var age = 0
    }

    private struct Blip {
        var active = false
        var phase = 0.0
        var increment = 0.0
        var level = 0.0
        var decay = 0.999
    }

    public let sampleRate: Double
    private let patches: [Patch]
    private let tables: UnsafeMutablePointer<Float>
    private let tableCount: Int
    private let voices: UnsafeMutablePointer<Voice>
    private let blips: UnsafeMutablePointer<Blip>
    private let reverb: TinyReverb

    private var timeline: ScoreTimeline?
    private var running = false
    private var position = 0
    private var lead = 0
    private var base = 0
    private var nextNote = 0
    private var nextClick = 0
    private var countInBeats = 0
    private var countInNext = 0
    private var beatSamples = 1
    private var clickOn = false
    private var loop: (start: Double, end: Double)?
    private var finishedAt = 0.0

    public init(sampleRate: Double) {
        self.sampleRate = sampleRate
        var built: [Patch] = []
        for sound in ScoreSound.allCases { built.append(ScorePlayer.patch(for: sound)) }
        patches = built
        var flat: [Float] = []
        for patch in built {
            var table = [Double](repeating: 0, count: ScorePlayer.tableSize)
            var peak = 0.0
            for i in 0..<ScorePlayer.tableSize {
                let angle = 2 * Double.pi * Double(i) / Double(ScorePlayer.tableSize)
                var sum = 0.0
                for (h, amplitude) in patch.partials.enumerated() where amplitude != 0 {
                    sum += amplitude * sin(angle * Double(h + 1))
                }
                table[i] = sum
                peak = max(peak, abs(sum))
            }
            let scale = peak > 0 ? 1 / peak : 1
            for value in table { flat.append(Float(value * scale)) }
        }
        tableCount = flat.count
        tables = UnsafeMutablePointer<Float>.allocate(capacity: max(1, flat.count))
        tables.initialize(from: flat, count: flat.count)
        voices = UnsafeMutablePointer<Voice>.allocate(capacity: ScorePlayer.voiceCount)
        voices.initialize(repeating: Voice(), count: ScorePlayer.voiceCount)
        blips = UnsafeMutablePointer<Blip>.allocate(capacity: ScorePlayer.blipCount)
        blips.initialize(repeating: Blip(), count: ScorePlayer.blipCount)
        reverb = TinyReverb(sampleRate: sampleRate)
    }

    deinit {
        tables.deinitialize(count: tableCount)
        tables.deallocate()
        voices.deinitialize(count: ScorePlayer.voiceCount)
        voices.deallocate()
        blips.deinitialize(count: ScorePlayer.blipCount)
        blips.deallocate()
    }

    private static func patch(for sound: ScoreSound) -> Patch {
        switch sound {
        case .piano:
            return Patch(partials: [1.0, 0.62, 0.38, 0.24, 0.14, 0.09, 0.05, 0.03, 0.02], attack: 0.004, decay: 1.5, release: 0.2,
                         toneStart: 0.6, toneEnd: 0.13, toneTime: 0.45, vibrato: 0, gain: 1.0)
        case .organ:
            return Patch(partials: [1.0, 0.7, 0.18, 0.5, 0.0, 0.2, 0.0, 0.12], attack: 0.016, decay: 0, release: 0.08,
                         toneStart: 0.5, toneEnd: 0.5, toneTime: 0.1, vibrato: 0, gain: 0.8)
        case .flute:
            return Patch(partials: [1.0, 0.18, 0.06, 0.02], attack: 0.07, decay: 0, release: 0.12,
                         toneStart: 0.4, toneEnd: 0.4, toneTime: 0.1, vibrato: 0.0035, gain: 1.2)
        case .clarinet:
            return Patch(partials: [1.0, 0.0, 0.55, 0.0, 0.3, 0.0, 0.18, 0.0, 0.1], attack: 0.035, decay: 0, release: 0.09,
                         toneStart: 0.3, toneEnd: 0.55, toneTime: 0.12, vibrato: 0, gain: 0.95)
        case .trumpet:
            return Patch(partials: [1.0, 0.85, 0.7, 0.55, 0.4, 0.3, 0.2, 0.12, 0.07, 0.04], attack: 0.05, decay: 0, release: 0.08,
                         toneStart: 0.15, toneEnd: 0.75, toneTime: 0.09, vibrato: 0, gain: 0.7)
        case .marimba:
            return Patch(partials: [1.0, 0, 0, 0.3, 0, 0, 0, 0, 0.05], attack: 0.002, decay: 0.35, release: 0.04,
                         toneStart: 0.85, toneEnd: 0.4, toneTime: 0.15, vibrato: 0, gain: 1.1)
        }
    }

    // MARK: Transport

    public var isRunning: Bool { running }

    /// Whether anything is making sound, so the audio engine knows when it may pause.
    public var isSounding: Bool {
        if running { return true }
        for i in 0..<ScorePlayer.voiceCount where voices[i].active { return true }
        for i in 0..<ScorePlayer.blipCount where blips[i].active { return true }
        return false
    }

    /// Where the song is, as of the start of the latest buffer. Negative during the count-in.
    public var songSeconds: Double {
        Double(base + position - lead) / sampleRate
    }

    public var isCountingIn: Bool { running && position < lead }

    public func start(_ timeline: ScoreTimeline, from seconds: Double, countIn: Int, click: Bool,
                      loop: (start: Double, end: Double)?) {
        releaseAll(quickly: true)
        self.timeline = timeline
        self.loop = loop
        clickOn = click
        base = max(0, Int((seconds * sampleRate).rounded()))
        beatSamples = max(1, Int((timeline.secondsPerBeat * sampleRate).rounded()))
        countInBeats = max(0, countIn)
        lead = countInBeats * beatSamples
        position = 0
        countInNext = 0
        seek(toSongSample: base)
        running = true
        finishedAt = timeline.duration + 0.6
    }

    public func stop() {
        running = false
        timeline = nil
        releaseAll(quickly: false)
    }

    /// Plays one note straight away, for hearing what was just entered.
    public func audition(midi: Int, sound: ScoreSound, velocity: Int = 80, seconds: Double = 0.45) {
        spawn(midi: midi, sound: sound, velocity: velocity, gain: 0.85, length: Int(seconds * sampleRate))
    }

    // MARK: Rendering

    /// Adds the sound of the next buffer to `samples`.
    public func render(into samples: UnsafeMutableBufferPointer<Float>) {
        guard running || isSounding else { return }
        for i in 0..<samples.count {
            if running { advance() }
            var dry = 0.0
            for v in 0..<ScorePlayer.voiceCount where voices[v].active {
                dry += ScorePlayer.step(&voices[v], tables: tables, sampleRate: sampleRate)
            }
            let wet = Double(reverb.process(Float(dry)))
            let mixed = ScorePlayer.softClip(dry + wet * 0.22)
            var click = 0.0
            for b in 0..<ScorePlayer.blipCount where blips[b].active {
                blips[b].phase += blips[b].increment
                blips[b].level *= blips[b].decay
                click += sin(blips[b].phase) * blips[b].level
                if blips[b].level < 0.001 { blips[b].active = false }
            }
            samples[i] += Float(mixed + click * 0.35)
        }
    }

    private func advance() {
        guard let timeline else {
            running = false
            return
        }
        if position < lead {
            if countInNext < countInBeats && position >= countInNext * beatSamples {
                spawnBlip(accent: countInNext == 0)
                countInNext += 1
            }
            position += 1
            return
        }
        let songSample = base + position - lead
        let seconds = Double(songSample) / sampleRate
        if let loop, seconds >= loop.end {
            releaseAll(quickly: true)
            base = max(0, Int((loop.start * sampleRate).rounded()))
            position = 0
            lead = 0
            seek(toSongSample: base)
            return
        }
        while nextNote < timeline.notes.count, timeline.notes[nextNote].start <= seconds {
            let note = timeline.notes[nextNote]
            let part = note.part
            let sound = part < timeline.sounds.count ? timeline.sounds[part] : .piano
            let gain = part < timeline.gains.count ? timeline.gains[part] : 0.8
            spawn(midi: note.midi, sound: sound, velocity: note.velocity, gain: gain, length: Int(note.length * sampleRate))
            nextNote += 1
        }
        if clickOn {
            while nextClick < timeline.clicks.count, timeline.clicks[nextClick].time <= seconds {
                spawnBlip(accent: timeline.clicks[nextClick].accent)
                nextClick += 1
            }
        }
        position += 1
        if loop == nil && seconds > finishedAt {
            running = false
            self.timeline = nil
        }
    }

    private func seek(toSongSample sample: Int) {
        guard let timeline else { return }
        let seconds = Double(sample) / sampleRate
        var lo = 0
        var hi = timeline.notes.count
        while lo < hi {
            let mid = (lo + hi) / 2
            if timeline.notes[mid].start < seconds - 0.0005 { lo = mid + 1 } else { hi = mid }
        }
        nextNote = lo
        lo = 0
        hi = timeline.clicks.count
        while lo < hi {
            let mid = (lo + hi) / 2
            if timeline.clicks[mid].time < seconds - 0.0005 { lo = mid + 1 } else { hi = mid }
        }
        nextClick = lo
    }

    // MARK: Voices

    private func spawn(midi: Int, sound: ScoreSound, velocity: Int, gain: Double, length: Int) {
        let patchIndex = ScoreSound.allCases.firstIndex(of: sound) ?? 0
        let patch = patches[patchIndex]
        let frequency = 440.0 * pow(2.0, (Double(midi) - 69.0) / 12.0)
        // Take a free voice, or the one that is quietest.
        var slot = -1
        for i in 0..<ScorePlayer.voiceCount where !voices[i].active {
            slot = i
            break
        }
        if slot < 0 {
            var best = 0
            var bestScore = Double.greatestFiniteMagnitude
            for i in 0..<ScorePlayer.voiceCount {
                let score = voices[i].level + (voices[i].stage == 2 ? -1 : 0)
                if score < bestScore {
                    bestScore = score
                    best = i
                }
            }
            slot = best
        }
        let brightness = min(1.0, pow(max(frequency, 60) / 262.0, 0.5))
        let amplitude = pow(Double(max(1, min(127, velocity))) / 127.0, 1.6)
        var v = Voice()
        v.active = true
        v.table = patchIndex
        v.increment = frequency / sampleRate
        v.gain = 0.34 * amplitude * gain * patch.gain
        v.remaining = max(1, length)
        v.attackStep = 1.0 / max(1.0, patch.attack * sampleRate)
        v.sustains = patch.decay <= 0
        v.decayMul = patch.decay > 0 ? exp(-1.0 / (patch.decay * sampleRate)) : 1.0
        v.releaseMul = exp(-6.9 / max(1.0, patch.release * sampleRate))
        v.tone = min(1.0, patch.toneStart * brightness)
        v.toneTarget = min(1.0, patch.toneEnd * brightness)
        v.toneRate = 1.0 - exp(-1.0 / max(1.0, patch.toneTime * sampleRate))
        v.vibratoDepth = patch.vibrato
        voices[slot] = v
    }

    private func spawnBlip(accent: Bool) {
        var slot = 0
        for i in 0..<ScorePlayer.blipCount where !blips[i].active {
            slot = i
            break
        }
        var b = Blip()
        b.active = true
        b.increment = 2 * Double.pi * (accent ? 1500 : 1000) / sampleRate
        b.level = accent ? 1.0 : 0.7
        b.decay = exp(-1.0 / (0.012 * sampleRate))
        blips[slot] = b
    }

    private func releaseAll(quickly: Bool) {
        for i in 0..<ScorePlayer.voiceCount where voices[i].active {
            voices[i].stage = 2
            if quickly { voices[i].releaseMul = exp(-6.9 / (0.02 * sampleRate)) }
        }
    }

    private static func step(_ v: inout Voice, tables: UnsafeMutablePointer<Float>, sampleRate: Double) -> Double {
        var inc = v.increment
        if v.vibratoDepth > 0 {
            v.vibratoPhase += 5.2 / sampleRate
            if v.vibratoPhase >= 1 { v.vibratoPhase -= 1 }
            let fadeIn = min(1.0, Double(v.age) / (0.35 * sampleRate))
            inc *= 1 + v.vibratoDepth * sin(2 * Double.pi * v.vibratoPhase) * fadeIn
        }
        v.phase += inc
        if v.phase >= 1 { v.phase -= 1 }
        let position = v.phase * Double(tableSize)
        let i0 = Int(position)
        let fraction = position - Double(i0)
        let offset = v.table * tableSize
        let a = Double(tables[offset + (i0 & (tableSize - 1))])
        let b = Double(tables[offset + ((i0 + 1) & (tableSize - 1))])
        var sample = a + (b - a) * fraction
        v.tone += (v.toneTarget - v.tone) * v.toneRate
        v.filter += v.tone * (sample - v.filter)
        sample = v.filter
        v.age += 1
        switch v.stage {
        case 0:
            v.level += v.attackStep
            v.remaining -= 1
            if v.level >= 1 {
                v.level = 1
                v.stage = 1
            }
            if v.remaining <= 0 { v.stage = 2 }
        case 1:
            if !v.sustains {
                v.level *= v.decayMul
                if v.level < 0.0004 { v.active = false }
            }
            v.remaining -= 1
            if v.remaining <= 0 { v.stage = 2 }
        default:
            v.level *= v.releaseMul
            if v.level < 0.0002 { v.active = false }
        }
        return sample * v.level * v.gain
    }

    /// A gentle limiter so a full chord never harshly clips.
    static func softClip(_ x: Double) -> Double {
        let c = max(-3.0, min(3.0, x))
        return c * (27 + c * c) / (27 + 9 * c * c)
    }
}

// MARK: - Reverb

/// A small room: four combs and two all-passes, enough to take the dryness off a synthesised tone.
final class TinyReverb {
    private var combs: [[Float]]
    private var combIndex: [Int]
    private var combFilter: [Float]
    private var allpasses: [[Float]]
    private var allpassIndex: [Int]
    private let feedback: Float = 0.8
    private let damping: Float = 0.3

    init(sampleRate: Double) {
        let scale = sampleRate / 44100.0
        let combLengths = [1116, 1188, 1277, 1356].map { max(8, Int(Double($0) * scale)) }
        let allpassLengths = [556, 441].map { max(8, Int(Double($0) * scale)) }
        combs = combLengths.map { [Float](repeating: 0, count: $0) }
        combIndex = Array(repeating: 0, count: combLengths.count)
        combFilter = Array(repeating: 0, count: combLengths.count)
        allpasses = allpassLengths.map { [Float](repeating: 0, count: $0) }
        allpassIndex = Array(repeating: 0, count: allpassLengths.count)
    }

    func process(_ input: Float) -> Float {
        var sum: Float = 0
        let x = input * 0.15
        for c in combs.indices {
            let i = combIndex[c]
            let out = combs[c][i]
            combFilter[c] = out * (1 - damping) + combFilter[c] * damping
            combs[c][i] = x + combFilter[c] * feedback
            combIndex[c] = i + 1 == combs[c].count ? 0 : i + 1
            sum += out
        }
        for a in allpasses.indices {
            let i = allpassIndex[a]
            let buffered = allpasses[a][i]
            let out = buffered - sum
            allpasses[a][i] = sum + buffered * 0.5
            allpassIndex[a] = i + 1 == allpasses[a].count ? 0 : i + 1
            sum = out
        }
        return sum
    }
}
