import Foundation

/// An event with its place in the score.
public struct PlacedEvent: Hashable, Sendable {
    /// Ticks from the start of the score.
    public var start: Int
    public var measure: Int
    public var index: Int
    public var event: ScoreEvent

    public var end: Int { start + event.ticks }
}

// The rules of editing. Every measure of every part always adds up to the length of the measure, so a
// note that is entered over others replaces them, and what it leaves behind becomes rests.

extension Score {
    public static let maxMeasures = 400

    // MARK: Structure

    public var measureCount: Int { parts.first?.measures.count ?? 0 }

    /// A pickup measure is short; every other measure is a full bar.
    public func capacity(ofMeasure measure: Int) -> Int {
        if measure == 0 && pickup > 0 { return pickup }
        return time.capacity
    }

    public func measureStart(_ measure: Int) -> Int {
        if measure <= 0 { return 0 }
        return capacity(ofMeasure: 0) + (measure - 1) * time.capacity
    }

    public var totalTicks: Int { measureStart(measureCount) }

    /// The measure and tick inside it for a tick counted from the start of the score.
    public func locate(_ absolute: Int) -> (measure: Int, tick: Int) {
        let first = capacity(ofMeasure: 0)
        if absolute < first { return (0, max(0, absolute)) }
        let rest = absolute - first
        return (1 + rest / time.capacity, rest % time.capacity)
    }

    public func emptyMeasure(_ measure: Int) -> ScoreMeasure {
        ScoreMeasure(events: [.rest(capacity(ofMeasure: measure))])
    }

    public mutating func addMeasures(_ count: Int) {
        guard count > 0 else { return }
        for p in parts.indices {
            for _ in 0..<count {
                let index = parts[p].measures.count
                let empty = emptyMeasure(index)
                parts[p].measures.append(empty)
            }
        }
    }

    /// A pickup measure is the end of a whole bar, so its beats start part of the way in.
    func restOffset(_ measure: Int) -> Int {
        time.capacity - capacity(ofMeasure: measure)
    }

    /// "Bar 3" in the numbering a reader sees (the pickup is bar 0).
    public func barNumber(ofMeasure measure: Int) -> Int {
        pickup > 0 ? measure : measure + 1
    }

    // MARK: Reading

    public func placedEvents(part: Int) -> [PlacedEvent] {
        guard parts.indices.contains(part) else { return [] }
        var out: [PlacedEvent] = []
        for (m, measure) in parts[part].measures.enumerated() {
            var position = measureStart(m)
            for (i, event) in measure.events.enumerated() {
                out.append(PlacedEvent(start: position, measure: m, index: i, event: event))
                position += event.ticks
            }
        }
        return out
    }

    /// The event that sounds or rests at `absolute`.
    public func event(atTick absolute: Int, part: Int) -> PlacedEvent? {
        guard parts.indices.contains(part), absolute >= 0 else { return nil }
        let (m, t) = locate(absolute)
        guard m < parts[part].measures.count else { return nil }
        var position = 0
        for (i, event) in parts[part].measures[m].events.enumerated() {
            if t >= position && t < position + event.ticks {
                return PlacedEvent(start: measureStart(m) + position, measure: m, index: i, event: event)
            }
            position += event.ticks
        }
        return nil
    }

    /// Whether every measure adds up. Used by tests.
    public var isConsistent: Bool {
        for part in parts {
            if part.measures.count != measureCount { return false }
            for (m, measure) in part.measures.enumerated() {
                if measure.events.reduce(0, { $0 + $1.ticks }) != capacity(ofMeasure: m) { return false }
                if measure.events.contains(where: { $0.ticks <= 0 }) { return false }
            }
        }
        return true
    }

    // MARK: Entering music

    /// Merges runs of tied notes into one long note, as a reader would count them.
    static func mergingTies(_ events: [ScoreEvent]) -> [ScoreEvent] {
        var out: [ScoreEvent] = []
        for event in events {
            if let last = out.last, !last.isRest, last.tie, !event.isRest, event.pitches == last.pitches {
                out[out.count - 1].ticks += event.ticks
                out[out.count - 1].tie = event.tie
                out[out.count - 1].marks.formUnion(event.marks.intersection([.slurEnd, .hairpinEnd]))
            } else {
                out.append(event)
            }
        }
        return out
    }

    /// Replaces [absolute, absolute + ticks) with a note, chord or (when `pitches` is empty) rest, splitting it
    /// at barlines with ties. Returns the tick where the new music ends.
    ///
    /// A triplet note or rest is entered into the triplet that holds its place, or makes a new one with rests in
    /// the slots it does not fill. When there is no room for that in the bar nothing changes and `absolute` comes
    /// back, unless `strict` is off, which puts it down as it is. With `literal` the length is taken as it is, to
    /// clear an exact stretch of time.
    @discardableResult
    public mutating func put(part: Int, at absolute: Int, pitches: [NotePitch], ticks: Int, tie: Bool = false,
                             marks: ScoreMarks = [], dynamic: ScoreDynamic? = nil, extend: Bool = true,
                             strict: Bool = true, literal: Bool = false) -> Int {
        guard parts.indices.contains(part), ticks > 0, absolute >= 0 else { return absolute }
        if !literal && ScoreDuration.isTriplet(ticks) {
            if let end = putTriplet(part: part, at: absolute, pitches: pitches, ticks: ticks, tie: tie, marks: marks,
                                    dynamic: dynamic, extend: extend) {
                return end
            }
            if strict { return absolute }
        }
        let end = absolute + ticks
        if extend {
            while measureStart(measureCount) < end && measureCount < Score.maxMeasures { addMeasures(1) }
        }
        let clippedEnd = min(end, totalTicks)
        guard clippedEnd > absolute else { return absolute }

        var pieces: [(measure: Int, tick: Int, length: Int)] = []
        var a = absolute
        while a < clippedEnd {
            let (m, t) = locate(a)
            let room = capacity(ofMeasure: m) - t
            let n = min(room, clippedEnd - a)
            pieces.append((m, t, n))
            a += n
        }
        for (index, piece) in pieces.enumerated() {
            let last = index == pieces.count - 1
            overwrite(part: part, measure: piece.measure, at: piece.tick, length: piece.length, pitches: pitches,
                      tie: last ? tie : true, marks: index == 0 ? marks : [], dynamic: index == 0 ? dynamic : nil)
        }
        cleanTies(part: part, before: absolute)
        return clippedEnd
    }

    private mutating func overwrite(part: Int, measure m: Int, at t: Int, length n: Int, pitches: [NotePitch], tie: Bool,
                                    marks: ScoreMarks, dynamic: ScoreDynamic?, insideTriplet: Bool = false) {
        if !insideTriplet { dissolveTriplets(part: part, measure: m, from: t, to: t + n) }
        var before: [ScoreEvent] = []
        var after: [ScoreEvent] = []
        var position = 0
        for event in parts[part].measures[m].events {
            let s = position
            let f = position + event.ticks
            position = f
            if f <= t {
                before.append(event)
            } else if s >= t + n {
                after.append(event)
            } else {
                if s < t {
                    if event.isRest {
                        if insideTriplet {
                            before.append(contentsOf: ScoreDuration.tripletRests(from: 0, to: t - s).map { ScoreEvent.rest($0) })
                        } else {
                            before.append(.rest(t - s))
                        }
                    } else {
                        // What is left of a triplet note stays in triplet note values, so the triplet still adds up.
                        let sizes = insideTriplet && ScoreDuration.isTriplet(event.ticks)
                            ? ScoreDuration.tripletRests(from: 0, to: t - s)
                            : ScoreDuration.decompose(t - s)
                        for (k, size) in sizes.enumerated() {
                            var head = event
                            head.ticks = size
                            head.tie = k < sizes.count - 1
                            if k > 0 {
                                head.marks = []
                                head.dynamic = nil
                            }
                            before.append(head)
                        }
                    }
                }
                if f > t + n {
                    if insideTriplet {
                        after.append(contentsOf: ScoreDuration.tripletRests(from: 0, to: f - (t + n)).map { ScoreEvent.rest($0) })
                    } else {
                        after.append(.rest(f - (t + n)))
                    }
                }
            }
        }
        var middle: [ScoreEvent] = []
        if pitches.isEmpty {
            middle.append(.rest(n))
        } else {
            let sizes = ScoreDuration.decompose(n)
            for (k, size) in sizes.enumerated() {
                let last = k == sizes.count - 1
                middle.append(ScoreEvent(ticks: size, pitches: pitches, tie: last ? tie : true,
                                         marks: k == 0 ? marks : [], dynamic: k == 0 ? dynamic : nil))
            }
        }
        parts[part].measures[m] = ScoreMeasure(events: before + middle + after)
        normalizeMeasure(part: part, measure: m)
    }

    /// Merges neighbouring rests and writes them in the beat-aligned sizes a reader expects. The rests inside a
    /// triplet stay inside it, because the triplet is what gives them their length.
    mutating func normalizeMeasure(part: Int, measure m: Int) {
        let events = parts[part].measures[m].events
        let capacity = capacity(ofMeasure: m)
        let offset = restOffset(m)

        // Which triplet each event belongs to, or -1. A triplet that holds no notes is only rests.
        var owner = [Int](repeating: -1, count: events.count)
        for (id, group) in ScoreDuration.tripletGroups(in: events).enumerated() {
            if events[group.first...group.last].contains(where: { !$0.isRest }) {
                for k in group.first...group.last { owner[k] = id }
            }
        }

        var out: [ScoreEvent] = []
        var i = 0
        var tick = 0
        while i < events.count {
            let event = events[i]
            if !event.isRest {
                out.append(event)
                tick += event.ticks
                i += 1
                continue
            }
            var j = i
            var run = 0
            while j < events.count && events[j].isRest && owner[j] == owner[i] {
                run += events[j].ticks
                j += 1
            }
            if owner[i] >= 0 {
                for size in ScoreDuration.tripletRests(from: tick, to: tick + run) { out.append(.rest(size)) }
            } else if run == capacity {
                out.append(.rest(capacity))
            } else {
                for size in ScoreDuration.restFill(from: tick + offset, to: tick + offset + run, time: time) {
                    out.append(.rest(size))
                }
            }
            tick += run
            i = j
        }
        parts[part].measures[m] = ScoreMeasure(events: out)
    }

    // MARK: Triplets

    /// A plain note cannot cut a triplet through one of its notes. When a new note would, the triplet becomes a
    /// rest first, so that what is left over is always whole notes and rests.
    private mutating func dissolveTriplets(part: Int, measure m: Int, from start: Int, to end: Int) {
        let events = parts[part].measures[m].events
        let groups = ScoreDuration.tripletGroups(in: events)
        guard !groups.isEmpty else { return }
        var starts: [Int] = []
        var acc = 0
        for event in events {
            starts.append(acc)
            acc += event.ticks
        }
        var cut: [ScoreDuration.TripletGroup] = []
        for group in groups {
            for k in group.first...group.last {
                let s = starts[k]
                let f = s + events[k].ticks
                if (s < start && start < f) || (s < end && end < f) {
                    cut.append(group)
                    break
                }
            }
        }
        guard !cut.isEmpty else { return }
        var out = events
        for group in cut.reversed() {
            out.replaceSubrange(group.first...group.last, with: [ScoreEvent.rest(group.span)])
        }
        parts[part].measures[m] = ScoreMeasure(events: out)
        for group in cut { cleanTies(part: part, before: measureStart(m) + group.start) }
    }

    /// Enters one note or rest of a triplet. A triplet that is already there takes it in the slot it falls in. A new
    /// one is made whole, with rests in the slots that are not filled, so its other notes only have to be entered.
    /// Returns where the note ends, or nil when there is no room for it.
    private mutating func putTriplet(part: Int, at absolute: Int, pitches: [NotePitch], ticks t: Int, tie: Bool,
                                     marks: ScoreMarks, dynamic: ScoreDynamic?, extend: Bool) -> Int? {
        if extend {
            while locate(absolute).measure >= measureCount && measureCount < Score.maxMeasures { addMeasures(1) }
        }
        let (m, tick) = locate(absolute)
        guard m < measureCount else { return nil }
        let base = measureStart(m)

        // A triplet that is already there keeps its slots.
        for group in ScoreDuration.tripletGroups(in: parts[part].measures[m].events)
        where ScoreDuration.tripletSpans.contains(group.span) && tick >= group.start && tick < group.start + group.span {
            let unit = min(t, group.span / 3)
            guard unit > 0 else { return nil }
            let slot = group.start + (tick - group.start) / unit * unit
            guard slot + t <= group.start + group.span else { return nil }
            overwrite(part: part, measure: m, at: slot, length: t, pitches: pitches, tie: tie, marks: marks,
                      dynamic: dynamic, insideTriplet: true)
            cleanTies(part: part, before: base + slot)
            return base + slot + t
        }

        // A new one takes three slots. It lines up with the beats when the note falls on one of its slots, and
        // otherwise starts on the nearest plain grid line before the note.
        let span = 3 * t
        let grain = min(span, ScoreTicks.quarter)
        let offset = restOffset(m)
        let bar = tick + offset
        var found: Int?
        for k in 0..<3 where found == nil {
            let candidate = bar - k * t
            if candidate - offset >= 0 && candidate % grain == 0 { found = candidate - offset }
        }
        for k in 0..<3 where found == nil {
            let candidate = tick - k * t
            if candidate >= 0 && candidate % ScoreTicks.smallest == 0 { found = candidate }
        }
        guard let frame = found, frame + span <= capacity(ofMeasure: m) else { return nil }

        overwrite(part: part, measure: m, at: frame, length: span, pitches: [], tie: false, marks: [], dynamic: nil)
        var before: [ScoreEvent] = []
        var after: [ScoreEvent] = []
        var position = 0
        for event in parts[part].measures[m].events {
            let s = position
            let f = position + event.ticks
            position = f
            if f <= frame {
                before.append(event)
            } else if s >= frame + span {
                after.append(event)
            } else {
                if s < frame { before.append(.rest(frame - s)) }
                if f > frame + span { after.append(.rest(f - (frame + span))) }
            }
        }
        let index = (tick - frame) / t
        var inside: [ScoreEvent] = []
        for k in 0..<3 {
            if k == index && !pitches.isEmpty {
                inside.append(ScoreEvent(ticks: t, pitches: pitches, tie: tie, marks: marks, dynamic: dynamic))
            } else {
                inside.append(.rest(t))
            }
        }
        parts[part].measures[m] = ScoreMeasure(events: before + inside + after)
        normalizeMeasure(part: part, measure: m)
        cleanTies(part: part, before: base + tick)
        return base + tick + t
    }

    /// Where a plain note or rest goes when the cursor is at `absolute`. The cursor can sit inside a triplet, or
    /// between plain grid lines after triplet notes, and a plain note has to start where the triplet ends.
    public func settledPosition(part: Int, at absolute: Int) -> Int {
        guard parts.indices.contains(part), absolute >= 0 else { return absolute }
        let (m, tick) = locate(absolute)
        guard m < measureCount else { return absolute }
        for group in ScoreDuration.tripletGroups(in: parts[part].measures[m].events)
        where tick > group.start && tick < group.start + group.span {
            return measureStart(m) + group.start + group.span
        }
        if tick % ScoreTicks.smallest != 0 {
            let offset = restOffset(m)
            let grain = ScoreDuration.tripletGrain(at: tick + offset)
            let next = ((tick + offset) / grain + 1) * grain - offset
            return measureStart(m) + min(next, capacity(ofMeasure: m))
        }
        return absolute
    }

    /// Turns [start, end) into rests.
    public mutating func clear(part: Int, from start: Int, to end: Int) {
        guard end > start else { return }
        put(part: part, at: start, pitches: [], ticks: end - start, extend: false, literal: true)
        normalizeSpans()
    }

    /// A tie only stays when the next event is a note with the same pitches. With `before`, only the event that
    /// ends there is checked, so a tie set on a note that was just entered stays until its partner arrives.
    public mutating func cleanTies(part: Int, before: Int? = nil) {
        let sequence = placedEvents(part: part)
        for k in sequence.indices {
            let item = sequence[k]
            guard item.event.tie else { continue }
            if let before, item.end != before { continue }
            var ok = false
            if k + 1 < sequence.count && !item.event.isRest {
                let next = sequence[k + 1].event
                ok = !next.isRest && next.pitches == item.event.pitches
            }
            if !ok { parts[part].measures[item.measure].events[item.index].tie = false }
        }
    }

    // MARK: Changing what is there

    /// Moves every note in [start, end) by a number of semitones, spelling the result for the key.
    public mutating func transpose(part: Int, from start: Int, to end: Int, semitones: Int) {
        guard parts.indices.contains(part), semitones != 0 else { return }
        let octaves = semitones / 12
        let exactOctaves = semitones % 12 == 0
        for item in placedEvents(part: part) where item.start >= start && item.start < end && !item.event.isRest {
            var pitches: [NotePitch] = []
            for pitch in item.event.pitches {
                if exactOctaves {
                    pitches.append(NotePitch(step: pitch.step + 7 * octaves, alter: pitch.alter))
                } else {
                    pitches.append(NotePitch.spelled(midi: pitch.midi + semitones, in: writtenKey(of: part)))
                }
            }
            parts[part].measures[item.measure].events[item.index].pitches = pitches.sorted()
        }
        cleanTies(part: part)
    }

    public mutating func setTie(part: Int, atTick absolute: Int, _ tie: Bool) {
        guard let item = event(atTick: absolute, part: part), !item.event.isRest else { return }
        parts[part].measures[item.measure].events[item.index].tie = tie
    }

    /// Turns a mark on or off for every note in [start, end).
    public mutating func setMarks(part: Int, from start: Int, to end: Int, _ marks: ScoreMarks, on: Bool) {
        guard parts.indices.contains(part) else { return }
        for item in placedEvents(part: part) where item.start >= start && item.start < end && !item.event.isRest {
            if on {
                parts[part].measures[item.measure].events[item.index].marks.formUnion(marks)
            } else {
                parts[part].measures[item.measure].events[item.index].marks.subtract(marks)
            }
        }
    }

    public mutating func setDynamic(part: Int, atTick absolute: Int, _ dynamic: ScoreDynamic?) {
        guard let item = event(atTick: absolute, part: part), !item.event.isRest else { return }
        parts[part].measures[item.measure].events[item.index].dynamic = dynamic
    }

    // MARK: Copy and paste

    /// The events in [start, end) with tied runs joined, ready to paste elsewhere.
    public func clip(part: Int, from start: Int, to end: Int) -> [ScoreEvent] {
        let events = placedEvents(part: part).filter { $0.start >= start && $0.start < end }.map(\.event)
        return Score.mergingTies(events)
    }

    /// Pastes a clip at `absolute`, replacing what is there. Returns the tick after the pasted music.
    @discardableResult
    public mutating func paste(_ clip: [ScoreEvent], part: Int, at absolute: Int) -> Int {
        var position = absolute
        for event in clip {
            let end = put(part: part, at: position, pitches: event.pitches, ticks: event.ticks, tie: event.tie,
                          marks: event.marks, dynamic: event.dynamic, strict: false)
            position = end > position ? end : position + event.ticks
        }
        normalizeSpans()
        return position
    }

    // MARK: Measures

    /// Adds an empty measure before `index` in every part.
    public mutating func insertMeasure(at index: Int) {
        guard measureCount < Score.maxMeasures else { return }
        let at = max(pickup > 0 ? 1 : 0, min(index, measureCount))
        for p in parts.indices {
            parts[p].measures.insert(ScoreMeasure(events: [.rest(time.capacity)]), at: at)
        }
        for p in parts.indices { cleanTies(part: p) }
    }

    /// Removes a measure from every part. The last measure is emptied rather than removed.
    public mutating func deleteMeasure(_ index: Int) {
        guard index >= 0, index < measureCount else { return }
        if measureCount == 1 {
            for p in parts.indices { clear(part: p, from: 0, to: totalTicks) }
            return
        }
        if index == 0 && pickup > 0 { pickup = 0 }
        for p in parts.indices { parts[p].measures.remove(at: index) }
        for p in parts.indices { cleanTies(part: p) }
        normalizeSpans()
    }

    /// Drops empty measures from the end, keeping at least `minimum`.
    public mutating func trimEmptyTail(minimum: Int = 1) {
        while measureCount > max(1, minimum) {
            let last = measureCount - 1
            let empty = parts.allSatisfy { $0.measures[last].events.allSatisfy { $0.isRest } }
            guard empty else { break }
            for p in parts.indices { parts[p].measures.removeLast() }
        }
    }

    // MARK: Time, key and parts

    /// Changes the time signature or pickup and sets the music again in the new bars.
    public mutating func reflow(time newTime: ScoreTime, pickup newPickup: Int) {
        let kept: [[PlacedEvent]] = parts.indices.map { p in
            var merged: [PlacedEvent] = []
            for item in placedEvents(part: p) where !item.event.isRest {
                if let last = merged.last, last.event.tie, last.end == item.start, last.event.pitches == item.event.pitches {
                    merged[merged.count - 1].event.ticks += item.event.ticks
                    merged[merged.count - 1].event.tie = item.event.tie
                    merged[merged.count - 1].event.marks.formUnion(item.event.marks.intersection([.slurEnd, .hairpinEnd]))
                } else {
                    merged.append(item)
                }
            }
            return merged
        }
        let total = totalTicks
        time = newTime
        pickup = newPickup > 0 && newPickup < newTime.capacity ? newPickup : 0
        for p in parts.indices { parts[p].measures = [] }
        addMeasures(1)
        while measureStart(measureCount) < total && measureCount < Score.maxMeasures { addMeasures(1) }
        for (p, items) in kept.enumerated() {
            for item in items {
                put(part: p, at: item.start, pitches: item.event.pitches, ticks: item.event.ticks, tie: item.event.tie,
                    marks: item.event.marks, dynamic: item.event.dynamic, strict: false)
            }
        }
        normalizeSpans()
    }

    /// Changes the key signature. With `transposing` the notes move to the new key; otherwise they stay as they are.
    public mutating func changeKey(to newKey: ScoreKey, transposing: Bool) {
        let old = key
        key = newKey
        guard transposing, newKey.fifths != old.fifths else { return }
        var semitones = (((newKey.fifths - old.fifths) * 7) % 12 + 12) % 12
        if semitones > 6 { semitones -= 12 }
        for p in parts.indices {
            transpose(part: p, from: 0, to: totalTicks, semitones: semitones)
        }
    }

    public mutating func addPart(name: String, instrument: String = "concert", clef: Clef = .treble, sound: ScoreSound = .piano) {
        var part = ScorePart(name: name, instrument: instrument, clef: clef, sound: sound)
        for m in 0..<measureCount { part.measures.append(emptyMeasure(m)) }
        parts.append(part)
    }

    public mutating func removePart(at index: Int) {
        guard parts.count > 1, parts.indices.contains(index) else { return }
        parts.remove(at: index)
    }

    // MARK: Sounding range

    /// The lowest and highest written pitch in the score, for choosing a clef.
    public var writtenRange: ClosedRange<Int>? {
        var low = Int.max
        var high = Int.min
        for part in parts {
            for measure in part.measures {
                for event in measure.events {
                    for pitch in event.pitches {
                        low = min(low, pitch.step)
                        high = max(high, pitch.step)
                    }
                }
            }
        }
        return low <= high ? low...high : nil
    }
}
