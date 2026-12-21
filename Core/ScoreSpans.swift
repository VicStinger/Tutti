import Foundation

// Hairpins and slurs join several notes. A note carries the mark where one begins or ends, so a span survives
// copying and moving the way the notes do, and what the page draws and what plays are both read from the notes.

/// A hairpin or a slur, from its first note to its last.
public struct ScoreSpan: Hashable, Sendable {
    public enum Kind: Hashable, Sendable {
        case crescendo, diminuendo, slur
    }

    public var kind: Kind
    public var part: Int
    /// The first and last note it covers.
    public var first: ScoreRef
    public var last: ScoreRef
    /// Ticks from the start of the score where those two notes begin.
    public var startTick: Int
    public var endTick: Int

    public var isHairpin: Bool { kind != .slur }
}

/// A mark with no partner, found while reading a part.
struct StrayMark {
    var measure: Int
    var index: Int
    var marks: ScoreMarks
}

extension Score {
    /// Reads the spans of a part. A hairpin ends on the note that carries its end mark, on the first note after it that
    /// has a dynamic of its own, or on the note where another hairpin begins. A slur ends on its own end mark. A mark
    /// that never finds its partner is left out here and comes back from `strayMarks`.
    func scanSpans(part: Int) -> (spans: [ScoreSpan], strays: [StrayMark]) {
        let notes = placedEvents(part: part).filter { !$0.event.isRest }
        var spans: [ScoreSpan] = []
        var strays: [StrayMark] = []
        var hairpin: (kind: ScoreSpan.Kind, from: Int)?
        var slurs: [Int] = []

        func span(_ kind: ScoreSpan.Kind, _ a: Int, _ b: Int) -> ScoreSpan {
            ScoreSpan(kind: kind, part: part,
                      first: ScoreRef(part: part, measure: notes[a].measure, index: notes[a].index),
                      last: ScoreRef(part: part, measure: notes[b].measure, index: notes[b].index),
                      startTick: notes[a].start, endTick: notes[b].start)
        }

        for k in notes.indices {
            let item = notes[k]
            let marks = item.event.marks
            let endsHairpin = marks.contains(.hairpinEnd)
            let startsHairpin = marks.contains(.crescendo) || marks.contains(.diminuendo)

            if let open = hairpin {
                if endsHairpin || startsHairpin || item.event.dynamic != nil {
                    spans.append(span(open.kind, open.from, k))
                    hairpin = nil
                }
            } else if endsHairpin {
                strays.append(StrayMark(measure: item.measure, index: item.index, marks: .hairpinEnd))
            }
            if startsHairpin {
                let kind: ScoreSpan.Kind = marks.contains(.crescendo) ? .crescendo : .diminuendo
                hairpin = (kind, k)
            }

            if marks.contains(.slurEnd) {
                if let open = slurs.popLast() {
                    spans.append(span(.slur, open, k))
                } else {
                    strays.append(StrayMark(measure: item.measure, index: item.index, marks: .slurEnd))
                }
            }
            if marks.contains(.slurStart) { slurs.append(k) }
        }
        if let open = hairpin {
            let item = notes[open.from]
            strays.append(StrayMark(measure: item.measure, index: item.index, marks: [.crescendo, .diminuendo]))
        }
        for open in slurs {
            let item = notes[open]
            strays.append(StrayMark(measure: item.measure, index: item.index, marks: .slurStart))
        }
        return (spans, strays)
    }

    /// Every hairpin and slur in a part, in the order they begin.
    public func spans(part: Int) -> [ScoreSpan] {
        guard parts.indices.contains(part) else { return [] }
        return scanSpans(part: part).spans.sorted {
            if $0.startTick != $1.startTick { return $0.startTick < $1.startTick }
            return $0.endTick < $1.endTick
        }
    }

    /// Takes off the span marks that have lost their partner, for instance when a note that ended a slur was deleted.
    public mutating func normalizeSpans() {
        for p in parts.indices {
            let scan = scanSpans(part: p)
            for stray in scan.strays where parts[p].measures.indices.contains(stray.measure)
                && parts[p].measures[stray.measure].events.indices.contains(stray.index) {
                parts[p].measures[stray.measure].events[stray.index].marks.subtract(stray.marks)
            }
        }
    }

    // MARK: Editing spans

    /// The notes that begin in [start, end). The pieces of a tied note after the first are not counted again.
    private func noteItems(part: Int, from start: Int, to end: Int) -> [PlacedEvent] {
        guard parts.indices.contains(part) else { return [] }
        let all = placedEvents(part: part)
        var out: [PlacedEvent] = []
        for k in all.indices {
            let item = all[k]
            guard item.start >= start, item.start < end, !item.event.isRest else { continue }
            if k > 0 {
                let before = all[k - 1]
                if before.event.tie && before.end == item.start && before.event.pitches == item.event.pitches { continue }
            }
            out.append(item)
        }
        return out
    }

    /// Takes every hairpin and slur mark off the notes in [start, end).
    public mutating func clearSpans(part: Int, from start: Int, to end: Int) {
        for item in noteItems(part: part, from: start, to: end) {
            parts[part].measures[item.measure].events[item.index].marks.subtract([.hairpins, .slurs])
        }
        normalizeSpans()
    }

    /// Whether the notes in [start, end) are joined by a hairpin of this kind from the first to the last.
    public func hasHairpin(_ kind: ScoreSpan.Kind, part: Int, from start: Int, to end: Int) -> Bool {
        let items = noteItems(part: part, from: start, to: end)
        guard items.count >= 2, let first = items.first, let last = items.last else { return false }
        let begin: ScoreMarks = kind == .crescendo ? .crescendo : .diminuendo
        return first.event.marks.contains(begin) && last.event.marks.contains(.hairpinEnd)
    }

    /// Whether the notes in [start, end) are joined by a slur from the first to the last.
    public func hasSlur(part: Int, from start: Int, to end: Int) -> Bool {
        let items = noteItems(part: part, from: start, to: end)
        guard items.count >= 2, let first = items.first, let last = items.last else { return false }
        return first.event.marks.contains(.slurStart) && last.event.marks.contains(.slurEnd)
    }

    /// Puts a hairpin over the notes in [start, end), or takes it off. It needs two notes at least. Returns false when
    /// there was nothing to do it with.
    @discardableResult
    public mutating func setHairpin(_ kind: ScoreSpan.Kind, part: Int, from start: Int, to end: Int, on: Bool) -> Bool {
        guard kind != .slur else { return false }
        let items = noteItems(part: part, from: start, to: end)
        guard items.count >= 2, let first = items.first, let last = items.last else { return false }
        // Whatever hairpin marks were inside the stretch are replaced.
        for item in items {
            parts[part].measures[item.measure].events[item.index].marks.subtract(.hairpins)
        }
        if on {
            let begin: ScoreMarks = kind == .crescendo ? .crescendo : .diminuendo
            parts[part].measures[first.measure].events[first.index].marks.formUnion(begin)
            parts[part].measures[last.measure].events[last.index].marks.formUnion(.hairpinEnd)
        }
        normalizeSpans()
        return true
    }

    /// Puts a slur over the notes in [start, end), or takes it off. It needs two notes at least.
    @discardableResult
    public mutating func setSlur(part: Int, from start: Int, to end: Int, on: Bool) -> Bool {
        let items = noteItems(part: part, from: start, to: end)
        guard items.count >= 2, let first = items.first, let last = items.last else { return false }
        for item in items {
            parts[part].measures[item.measure].events[item.index].marks.subtract(.slurs)
        }
        if on {
            parts[part].measures[first.measure].events[first.index].marks.formUnion(.slurStart)
            parts[part].measures[last.measure].events[last.index].marks.formUnion(.slurEnd)
        }
        normalizeSpans()
        return true
    }
}
