import Foundation

// Engraves a score. All measurements are in staff spaces (the gap between two staff lines), with y pointing
// down and y = 0 on the top line of a staff. The app turns staff spaces into points and draws the items.

/// SMuFL code points from Bravura that the page uses.
public enum ScoreGlyph {
    public static let wholeHead: UInt16 = 0xE0A2
    public static let halfHead: UInt16 = 0xE0A3
    public static let blackHead: UInt16 = 0xE0A4
    public static let flag8Up: UInt16 = 0xE240
    public static let flag8Down: UInt16 = 0xE241
    public static let flag16Up: UInt16 = 0xE242
    public static let flag16Down: UInt16 = 0xE243
    public static let flag32Up: UInt16 = 0xE244
    public static let flag32Down: UInt16 = 0xE245
    public static let flag64Up: UInt16 = 0xE246
    public static let flag64Down: UInt16 = 0xE247
    public static let restWhole: UInt16 = 0xE4E3
    public static let restHalf: UInt16 = 0xE4E4
    public static let restQuarter: UInt16 = 0xE4E5
    public static let rest8: UInt16 = 0xE4E6
    public static let rest16: UInt16 = 0xE4E7
    public static let rest32: UInt16 = 0xE4E8
    public static let rest64: UInt16 = 0xE4E9
    public static let dot: UInt16 = 0xE1E7
    public static let flat: UInt16 = 0xE260
    public static let natural: UInt16 = 0xE261
    public static let sharp: UInt16 = 0xE262
    public static let doubleSharp: UInt16 = 0xE263
    public static let doubleFlat: UInt16 = 0xE264
    public static let gClef: UInt16 = 0xE050
    public static let fClef: UInt16 = 0xE062
    public static let cClef: UInt16 = 0xE05C
    public static let digit0: UInt16 = 0xE080
    public static let common: UInt16 = 0xE08A
    public static let cut: UInt16 = 0xE08B
    public static let bracketTop: UInt16 = 0xE003
    public static let bracketBottom: UInt16 = 0xE004
    public static let accentAbove: UInt16 = 0xE4A0
    public static let accentBelow: UInt16 = 0xE4A1
    public static let staccatoAbove: UInt16 = 0xE4A2
    public static let staccatoBelow: UInt16 = 0xE4A3
    public static let tenutoAbove: UInt16 = 0xE4A4
    public static let tenutoBelow: UInt16 = 0xE4A5
    public static let marcatoAbove: UInt16 = 0xE4AC
    public static let marcatoBelow: UInt16 = 0xE4AD
    public static let fermataAbove: UInt16 = 0xE4C0
    public static let fermataBelow: UInt16 = 0xE4C1
    public static let staccatissimoAbove: UInt16 = 0xE4A8
    public static let staccatissimoBelow: UInt16 = 0xE4A9
    public static let trill: UInt16 = 0xE566
    public static let breath: UInt16 = 0xE4CE
    public static let tuplet3: UInt16 = 0xE883
    public static let quarterNote: UInt16 = 0xECA5

    /// The glyph for a dynamic marking.
    public static func dynamic(_ dynamic: ScoreDynamic) -> UInt16 {
        switch dynamic {
        case .ppp: return 0xE52A
        case .pp: return 0xE52B
        case .p: return 0xE520
        case .mp: return 0xE52C
        case .mf: return 0xE52D
        case .f: return 0xE522
        case .ff: return 0xE52F
        case .fff: return 0xE530
        case .sfz: return 0xE539
        }
    }

    /// Every code point the page draws, so the app can load their outlines.
    public static var all: [UInt16] {
        var codes: [UInt16] = [wholeHead, halfHead, blackHead, flag8Up, flag8Down, flag16Up, flag16Down, flag32Up, flag32Down,
                               flag64Up, flag64Down, restWhole, restHalf, restQuarter, rest8, rest16, rest32, rest64, dot,
                               flat, natural, sharp, doubleSharp, doubleFlat, gClef, fClef, cClef, common, cut,
                               bracketTop, bracketBottom, accentAbove, accentBelow, staccatoAbove, staccatoBelow,
                               tenutoAbove, tenutoBelow, marcatoAbove, marcatoBelow, fermataAbove, fermataBelow,
                               staccatissimoAbove, staccatissimoBelow, trill, breath, tuplet3, quarterNote]
        codes += (0...9).map { digit0 + UInt16($0) }
        codes += ScoreDynamic.allCases.map { dynamic($0) }
        return codes
    }
}

// MARK: - What the layout produces

public struct ScoreRef: Hashable, Sendable {
    public var part: Int
    public var measure: Int
    public var index: Int

    public init(part: Int, measure: Int, index: Int) {
        self.part = part
        self.measure = measure
        self.index = index
    }
}

public struct ScoreItem: Sendable {
    public enum Kind: Sendable {
        /// A music symbol with its origin at (x, y).
        case glyph
        /// A line from (x, y) to (x2, y2) of width `thick`.
        case line
        /// A vertical barline at x from y to y2.
        case barline
        /// A beam: the top edge runs from (x, y) to (x2, y2), and `thick` is its signed height.
        case beam
        /// A tie from (x, y) to (x2, y2) bulging by `bulge` (positive is down).
        case curve
        /// Italic text with its baseline at (x, y); `size` is in staff spaces.
        case text
        /// The brace joining the staves of a system.
        case bracket
    }

    public enum Role: Sendable {
        case ink, staff, note, soft
    }

    public var kind: Kind
    public var x: Double
    public var y: Double
    public var x2: Double
    public var y2: Double
    public var code: UInt16
    public var thick: Double
    public var role: Role
    /// The event a note-related item belongs to.
    public var ref: ScoreRef?
    public var text: String
    public var size: Double
    public var bulge: Double

    init(_ kind: Kind, x: Double = 0, y: Double = 0, x2: Double = 0, y2: Double = 0, code: UInt16 = 0, thick: Double = 0,
         role: Role = .ink, ref: ScoreRef? = nil, text: String = "", size: Double = 1, bulge: Double = 0) {
        self.kind = kind
        self.x = x
        self.y = y
        self.x2 = x2
        self.y2 = y2
        self.code = code
        self.thick = thick
        self.role = role
        self.ref = ref
        self.text = text
        self.size = size
        self.bulge = bulge
    }
}

/// Where an event sits in a system, for tapping and highlighting.
public struct ScoreEventBox: Sendable {
    public var ref: ScoreRef
    /// Ticks from the start of the score.
    public var start: Int
    public var ticks: Int
    public var x: Double
    public var x2: Double
    public var y0: Double
    public var y1: Double
    public var isRest: Bool

    public var end: Int { start + ticks }
}

public struct ScoreColumn: Sendable {
    public var tick: Int
    public var x: Double
}

public struct ScoreMeasureBox: Sendable {
    public var measure: Int
    public var x0: Double
    public var x1: Double
    /// Length of the measure in ticks.
    public var ticks: Int
    /// The x of each tick where something starts.
    public var columns: [ScoreColumn]
}

public struct ScoreSystem: Sendable {
    public var index: Int
    public var firstMeasure: Int
    public var lastMeasure: Int
    public var width: Double
    public var height: Double
    /// y of the top line of each staff.
    public var staffTops: [Double]
    public var items: [ScoreItem]
    public var events: [ScoreEventBox]
    public var measures: [ScoreMeasureBox]
    /// Where the clef, key and time signature end.
    public var headerEnd: Double
    /// Distance from the top of the first system.
    public var top: Double

    /// The x of a tick inside a measure, between the columns where notes start. The last column runs on to the barline.
    public func x(measure: Int, tick: Int) -> Double? {
        guard let box = measures.first(where: { $0.measure == measure }), let first = box.columns.first else { return nil }
        for (k, column) in box.columns.enumerated() {
            let hasNext = k + 1 < box.columns.count
            let endTick = hasNext ? box.columns[k + 1].tick : box.ticks
            let endX = hasNext ? box.columns[k + 1].x : box.x1
            if column.tick <= tick && tick < endTick {
                let span = Double(max(1, endTick - column.tick))
                return column.x + (endX - column.x) * Double(tick - column.tick) / span
            }
        }
        return tick <= first.tick ? first.x : box.x1
    }

    /// The measure under x and the tick inside it, found by working back through the note columns.
    public func position(atX x: Double) -> (measure: Int, tick: Int)? {
        guard let box = measures.min(by: { distance($0, x) < distance($1, x) }), let first = box.columns.first else { return nil }
        if x <= first.x { return (box.measure, first.tick) }
        for (k, column) in box.columns.enumerated() {
            let hasNext = k + 1 < box.columns.count
            let endTick = hasNext ? box.columns[k + 1].tick : box.ticks
            let endX = hasNext ? box.columns[k + 1].x : box.x1
            if x < endX || !hasNext {
                let span = max(0.0001, endX - column.x)
                let fraction = max(0, min(1, (x - column.x) / span))
                let ticks = Double(endTick - column.tick) * fraction
                return (box.measure, column.tick + Int(ticks.rounded(.down)))
            }
        }
        return (box.measure, first.tick)
    }

    private func distance(_ box: ScoreMeasureBox, _ x: Double) -> Double {
        if x < box.x0 { return box.x0 - x }
        if x > box.x1 { return x - box.x1 }
        return 0
    }

    /// The staff whose centre is nearest to `y`.
    public func staff(atY y: Double) -> Int {
        var best = 0
        var bestDistance = Double.greatestFiniteMagnitude
        for (p, top) in staffTops.enumerated() {
            let d = abs(y - (top + 2))
            if d < bestDistance {
                bestDistance = d
                best = p
            }
        }
        return best
    }

    /// The event drawn at a point, preferring a tight fit over a loose one.
    public func event(atX x: Double, y: Double) -> ScoreEventBox? {
        var best: ScoreEventBox?
        var bestScore = Double.greatestFiniteMagnitude
        for box in events {
            let slack = 0.7
            guard x >= box.x - slack, x <= box.x2 + slack, y >= box.y0 - slack - 1, y <= box.y1 + slack + 1 else { continue }
            let cx = (box.x + box.x2) / 2
            let score = abs(x - cx) + abs(y - (box.y0 + box.y1) / 2) * 0.25
            if score < bestScore {
                bestScore = score
                best = box
            }
        }
        return best
    }
}

// MARK: - Entry point

public enum ScoreLayout {
    /// Breaks the score into systems for a page `width` staff spaces wide.
    public static func systems(for score: Score, width: Double, showTime: Bool = true, commonSymbols: Bool = true) -> [ScoreSystem] {
        guard !score.parts.isEmpty, score.measureCount > 0 else { return [] }
        return ScoreEngraver(score: score, showTime: showTime, commonSymbols: commonSymbols).layout(width: max(20, width))
    }

    /// The height of all systems stacked, with a gap between them.
    public static func totalHeight(_ systems: [ScoreSystem]) -> Double {
        guard let last = systems.last else { return 0 }
        return last.top + last.height
    }
}

// MARK: - The engraver

struct ScoreEngraver {
    let score: Score
    let showTime: Bool
    let commonSymbols: Bool

    enum K {
        static let headW = 1.18
        static let wholeW = 1.688
        static let stemT = 0.12
        static let ledgerT = 0.16
        static let ledgerExt = 0.4
        static let staffT = 0.13
        static let beamT = 0.5
        static let beamGap = 0.25
        static let thinBar = 0.16
        static let thickBar = 0.5
    }

    enum StemDir { case up, down, none }

    struct Slot: Hashable {
        var measure: Int
        var index: Int
    }

    struct Head {
        var step: Int
        var alter: Int
        var y: Double
        var shift: Int
        var acc: Int?
        /// Distance from the left edge of the notehead to the right edge of its accidental.
        var accRight: Double
    }

    struct Prep {
        var part: Int
        var measure: Int
        var index: Int
        var tick: Int
        var event: ScoreEvent
        var clef: Clef
        var heads: [Head] = []
        var stem: StemDir = .none
        var flags = 0
        var dots = 0
        var hw = K.headW
        var wholeRest = false
        var left = 0.0
        var right = 0.0
        var tieNext: Slot?
        var tieIn = false
    }

    struct Column {
        var tick: Int
        var left: Double
        var right: Double
        var dt: Int
    }

    struct MeasureLayout {
        var measure: Int
        var columns: [Column]
        var x0: Double
        var natural: [Double]
        var minimum: [Double]
        var preps: [[Prep]]
        var beams: [[[Int]]]
        var width: Double
    }

    struct HeadPlace {
        var step: Int
        var y: Double
        var left: Double
        var right: Double
    }

    struct Placed {
        var heads: [HeadPlace]
        var stem: StemDir
        var tieNext: Slot?
        /// The far end of the stem, when it has one.
        var tip: Double?
    }

    /// How far the drawing of one event reaches up and down, for what is hung around it.
    struct Reach {
        var x0: Double
        var x1: Double
        var top: Double
        var bottom: Double
        var stem: StemDir
        var rest: Bool
    }

    /// The part of a hairpin that sits in one system. `open1` and `open2` say how wide it is at either end, from 0
    /// (a point) to 1 (all the way open).
    struct HairpinSegment {
        var x1: Double
        var x2: Double
        var open1: Double
        var open2: Double
        var need: Double
    }

    struct Extents {
        var above: [Double]
        var below: [Double]
        /// The lowest baseline that dynamics in each part have to clear.
        var dynamicNeed: [Double]
        var dynamics: [[(x: Double, dynamic: ScoreDynamic, ref: ScoreRef)]]

        init(parts: Int) {
            above = Array(repeating: 2.0, count: parts)
            below = Array(repeating: 2.0, count: parts)
            dynamicNeed = Array(repeating: 0, count: parts)
            dynamics = Array(repeating: [], count: parts)
        }
    }

    struct BeamPlan {
        var dir: StemDir
        var polys: [(x: Double, y: Double, x2: Double, y2: Double, thick: Double)]
        var tips: [Double]
        var line0: Double
        var slope: Double
        var xFirst: Double

        func y(at x: Double) -> Double { line0 + slope * (x - xFirst) }
    }

    // MARK: Glyph facts

    static func width(of code: UInt16) -> Double {
        switch code {
        case ScoreGlyph.flat: return 0.904
        case ScoreGlyph.natural: return 0.672
        case ScoreGlyph.sharp: return 0.996
        case ScoreGlyph.doubleSharp: return 1.0
        case ScoreGlyph.doubleFlat: return 1.64
        case ScoreGlyph.gClef: return 2.684
        case ScoreGlyph.fClef: return 2.736
        case ScoreGlyph.cClef: return 2.796
        case ScoreGlyph.restWhole, ScoreGlyph.restHalf: return 1.132
        case ScoreGlyph.restQuarter: return 1.08
        case ScoreGlyph.rest8: return 1.0
        case ScoreGlyph.rest16: return 1.28
        case ScoreGlyph.rest32: return 1.45
        case ScoreGlyph.rest64: return 1.69
        case ScoreGlyph.common: return 1.696
        case ScoreGlyph.cut: return 1.668
        case ScoreGlyph.staccatoAbove, ScoreGlyph.staccatoBelow: return 0.336
        case ScoreGlyph.accentAbove, ScoreGlyph.accentBelow: return 1.356
        case ScoreGlyph.tenutoAbove, ScoreGlyph.tenutoBelow: return 1.352
        case ScoreGlyph.marcatoAbove, ScoreGlyph.marcatoBelow: return 0.94
        case ScoreGlyph.fermataAbove, ScoreGlyph.fermataBelow: return 2.42
        case ScoreGlyph.staccatissimoAbove, ScoreGlyph.staccatissimoBelow: return 0.356
        case ScoreGlyph.trill: return 2.084
        case ScoreGlyph.breath: return 0.612
        case ScoreGlyph.tuplet3: return 1.184
        default: return 1.0
        }
    }

    static func height(of code: UInt16) -> Double {
        switch code {
        case ScoreGlyph.staccatoAbove, ScoreGlyph.staccatoBelow: return 0.336
        case ScoreGlyph.accentAbove, ScoreGlyph.accentBelow: return 0.98
        case ScoreGlyph.tenutoAbove, ScoreGlyph.tenutoBelow: return 0.192
        case ScoreGlyph.marcatoAbove, ScoreGlyph.marcatoBelow: return 1.01
        case ScoreGlyph.fermataAbove, ScoreGlyph.fermataBelow: return 1.32
        case ScoreGlyph.staccatissimoAbove, ScoreGlyph.staccatissimoBelow: return 1.16
        case ScoreGlyph.trill: return 1.6
        case ScoreGlyph.breath: return 1.0
        case ScoreGlyph.tuplet3: return 1.5
        default: return 1.0
        }
    }

    /// Bounding box of a dynamic glyph along x, for centring it under its note.
    static func dynamicExtent(_ dynamic: ScoreDynamic) -> (x0: Double, x1: Double) {
        switch dynamic {
        case .ppp: return (-0.37, 4.29)
        case .pp: return (-0.33, 2.91)
        case .p: return (-0.36, 1.46)
        case .mp: return (-0.08, 3.30)
        case .mf: return (-0.08, 3.27)
        case .f: return (-0.56, 1.46)
        case .ff: return (-0.54, 2.44)
        case .fff: return (-0.62, 3.32)
        case .sfz: return (0.0, 2.932)
        }
    }

    static let digitAdvance: [Double] = [1.88, 1.336, 1.784, 1.684, 1.88, 1.612, 1.736, 1.764, 1.744, 1.736]

    static func digitsWidth(_ number: Int) -> Double {
        String(number).compactMap { $0.wholeNumberValue }.reduce(0.0) { $0 + digitAdvance[$1] }
    }

    static func naturalSpace(_ ticks: Int) -> Double {
        3.2 * pow(Double(ticks) / 480.0, 0.58)
    }

    static func clefWidth(_ clef: Clef) -> Double {
        switch clef {
        case .treble: return 2.684
        case .bass: return 2.736
        case .alto, .tenor: return 2.796
        }
    }

    static func ledgerYs(_ y: Double) -> [Double] {
        var out: [Double] = []
        if y <= -1 {
            var k = -1.0
            while k >= y - 0.01 {
                out.append(k)
                k -= 1
            }
        } else if y >= 5 {
            var k = 5.0
            while k <= y + 0.01 {
                out.append(k)
                k += 1
            }
        }
        return out
    }

    static func flagCount(_ ticks: Int) -> Int {
        guard let vd = ScoreDuration.valueAndDots(ticks) else { return 0 }
        switch vd.value {
        case 240: return 1
        case 120: return 2
        case 60: return 3
        case 30: return 4
        default: return 0
        }
    }

    static func headCode(_ ticks: Int) -> UInt16 {
        let value = ScoreDuration.valueAndDots(ticks)?.value ?? 480
        if value >= 1920 { return ScoreGlyph.wholeHead }
        if value == 960 { return ScoreGlyph.halfHead }
        return ScoreGlyph.blackHead
    }

    static func hasStem(_ ticks: Int) -> Bool {
        guard let vd = ScoreDuration.valueAndDots(ticks) else { return true }
        return vd.value < 1920
    }

    /// The rest glyph and the y of its origin.
    static func restGlyph(_ ticks: Int, wholeMeasure: Bool) -> (code: UInt16, y: Double) {
        if wholeMeasure { return (ScoreGlyph.restWhole, 1.0) }
        let value = ScoreDuration.valueAndDots(ticks)?.value ?? 480
        switch value {
        case 1920: return (ScoreGlyph.restWhole, 1.0)
        case 960: return (ScoreGlyph.restHalf, 2.0)
        case 480: return (ScoreGlyph.restQuarter, 2.0)
        case 240: return (ScoreGlyph.rest8, 2.0)
        case 120: return (ScoreGlyph.rest16, 2.0)
        case 60: return (ScoreGlyph.rest32, 2.0)
        default: return (ScoreGlyph.rest64, 2.0)
        }
    }

    static func accidentalGlyph(_ alter: Int) -> UInt16 {
        switch alter {
        case -2: return ScoreGlyph.doubleFlat
        case -1: return ScoreGlyph.flat
        case 1: return ScoreGlyph.sharp
        case 2: return ScoreGlyph.doubleSharp
        default: return ScoreGlyph.natural
        }
    }

    static func chooseStem(_ steps: [Int], clef: Clef) -> StemDir {
        let mid = clef.middleStep
        let top = (steps.max() ?? mid) - mid
        let bottom = mid - (steps.min() ?? mid)
        if top > bottom { return .down }
        if bottom > top { return .up }
        return .down
    }

    static func stemLength(_ flags: Int) -> Double {
        3.5 + 0.5 * Double(max(flags - 1, 0))
    }

    // MARK: Ties

    func tieTarget(_ p: Int, _ m: Int, _ i: Int) -> Slot? {
        let measures = score.parts[p].measures
        let event = measures[m].events[i]
        if event.isRest || !event.tie { return nil }
        var next: Slot?
        if i + 1 < measures[m].events.count {
            next = Slot(measure: m, index: i + 1)
        } else if m + 1 < measures.count {
            next = Slot(measure: m + 1, index: 0)
        }
        guard let target = next else { return nil }
        let other = measures[target.measure].events[target.index]
        if other.isRest || other.pitches != event.pitches { return nil }
        return target
    }

    // MARK: Preparing a measure

    func prepare(part p: Int, measure m: Int) -> [Prep] {
        let part = score.parts[p]
        let clef = part.clef
        let key = score.writtenKey(of: p)
        let events = part.measures[m].events
        var seen: [Int: Int] = [:]
        var preps: [Prep] = []
        var tick = 0
        var previousTied = false
        if m > 0 {
            let lastIndex = part.measures[m - 1].events.count - 1
            if lastIndex >= 0, let target = tieTarget(p, m - 1, lastIndex) {
                previousTied = target == Slot(measure: m, index: 0)
            }
        }
        for (i, e) in events.enumerated() {
            var pr = Prep(part: p, measure: m, index: i, tick: tick, event: e, clef: clef)
            pr.tieNext = tieTarget(p, m, i)
            let vd = ScoreDuration.valueAndDots(e.ticks)
            pr.dots = vd?.dots ?? 0
            if i == 0 && previousTied {
                pr.tieIn = true
            } else if i > 0, let prior = tieTarget(p, m, i - 1), prior == Slot(measure: m, index: i) {
                pr.tieIn = true
            }
            if e.isRest {
                pr.wholeRest = events.count == 1
                let glyph = ScoreEngraver.restGlyph(e.ticks, wholeMeasure: pr.wholeRest)
                pr.right = ScoreEngraver.width(of: glyph.code) + (pr.dots > 0 ? 0.4 + 0.4 * Double(pr.dots) : 0)
            } else {
                let steps = e.pitches.map { $0.step }
                pr.stem = ScoreEngraver.hasStem(e.ticks) ? ScoreEngraver.chooseStem(steps, clef: clef) : .none
                pr.flags = ScoreEngraver.flagCount(e.ticks)
                let ordered = e.pitches.sorted { $0.step < $1.step }
                var shifts: [Int: Int] = [:]
                if pr.stem == .down {
                    var previous: NotePitch?
                    for pitch in ordered.reversed() {
                        if let prev = previous, prev.step - pitch.step <= 1, (shifts[prev.step] ?? 0) == 0 {
                            shifts[pitch.step] = -1
                        }
                        previous = pitch
                    }
                } else {
                    var previous: NotePitch?
                    for pitch in ordered {
                        if let prev = previous, pitch.step - prev.step <= 1, (shifts[prev.step] ?? 0) == 0 {
                            shifts[pitch.step] = 1
                        }
                        previous = pitch
                    }
                }
                let hw: Double = (vd != nil && vd!.value >= 1920) ? K.wholeW : K.headW
                pr.hw = hw
                for pitch in ordered {
                    let current = seen[pitch.step] ?? key.alter(letter: pitch.letter)
                    var show: Int? = pitch.alter != current ? pitch.alter : nil
                    seen[pitch.step] = pitch.alter
                    if pr.tieIn { show = nil }
                    pr.heads.append(Head(step: pitch.step, alter: pitch.alter, y: clef.y(forStep: pitch.step),
                                         shift: shifts[pitch.step] ?? 0, acc: show, accRight: 0))
                }
                var rightEdge = hw
                var leftEdge = 0.0
                for h in pr.heads {
                    if h.shift >= 0 {
                        rightEdge = max(rightEdge, Double(h.shift + 1) * hw)
                    } else {
                        leftEdge = min(leftEdge, Double(h.shift) * hw)
                    }
                }
                pr.right = rightEdge + (pr.dots > 0 ? 0.4 + 0.45 * Double(pr.dots) : 0)
                if e.marks.contains(.breath) { pr.right += 0.9 }
                pr.left = -leftEdge
                let accidentals = pr.heads.indices.filter { pr.heads[$0].acc != nil }
                if !accidentals.isEmpty {
                    var columns: [[Int]] = []
                    var columnOf: [Int: Int] = [:]
                    for hi in accidentals.sorted(by: { pr.heads[$0].y < pr.heads[$1].y }) {
                        var ci = 0
                        while true {
                            if ci == columns.count { columns.append([]) }
                            let free = columns[ci].allSatisfy { abs(pr.heads[$0].y - pr.heads[hi].y) >= 2.6 }
                            if free {
                                columns[ci].append(hi)
                                columnOf[hi] = ci
                                break
                            }
                            ci += 1
                        }
                    }
                    var widths: [Double] = []
                    for column in columns {
                        var widest = 0.0
                        for hi in column {
                            widest = max(widest, ScoreEngraver.width(of: ScoreEngraver.accidentalGlyph(pr.heads[hi].acc ?? 0)))
                        }
                        widths.append(widest)
                    }
                    for hi in accidentals {
                        let ci = columnOf[hi] ?? 0
                        var offset = 0.0
                        for k in 0..<ci { offset += widths[k] + 0.2 }
                        pr.heads[hi].accRight = 0.2 + offset - leftEdge
                    }
                    var total = -leftEdge
                    for w in widths { total += w + 0.2 }
                    pr.left = max(pr.left, total)
                }
            }
            preps.append(pr)
            tick += e.ticks
        }
        return preps
    }

    /// Groups of notes (as indices into `preps`) that share a beam.
    func beamGroups(_ preps: [Prep], measure m: Int) -> [[Int]] {
        let groups = score.time.groups
        let offset = score.restOffset(m)
        var bounds: [(Int, Int)] = []
        var acc = 0
        for g in groups {
            bounds.append((acc, acc + g))
            acc += g
        }
        var out: [[Int]] = []
        var current: [Int] = []
        var currentWindow = -1

        func flush() {
            if current.count >= 2 { out.append(current) }
            current = []
        }

        for (i, pr) in preps.enumerated() {
            if pr.event.isRest || pr.flags == 0 {
                flush()
                continue
            }
            let s = pr.tick + offset
            let e = s + pr.event.ticks
            var window: Int?
            for (k, b) in bounds.enumerated() where b.0 <= s && s < b.1 {
                window = k
                break
            }
            guard let win = window, e <= bounds[win].1 else {
                flush()
                continue
            }
            if !current.isEmpty && win != currentWindow { flush() }
            currentWindow = win
            current.append(i)
        }
        flush()
        return out
    }

    // MARK: Spacing

    func columns(measure m: Int, _ all: [[Prep]]) -> [Column] {
        var tickSet = Set<Int>()
        for preps in all {
            for pr in preps { tickSet.insert(pr.tick) }
        }
        let ticks = tickSet.sorted()
        let capacity = score.capacity(ofMeasure: m)
        var out: [Column] = []
        for (k, t) in ticks.enumerated() {
            let next = k + 1 < ticks.count ? ticks[k + 1] : capacity
            var left = 0.0
            var right = 0.0
            for preps in all {
                for pr in preps where pr.tick == t && !pr.wholeRest {
                    left = max(left, pr.left)
                    right = max(right, pr.right)
                }
            }
            out.append(Column(tick: t, left: left, right: right, dt: next - t))
        }
        return out
    }

    func gaps(_ cols: [Column], capacity: Int) -> (x0: Double, natural: [Double], minimum: [Double]) {
        let x0 = 1.1 + (cols.first?.left ?? 0)
        var natural: [Double] = []
        var minimum: [Double] = []
        for (k, c) in cols.enumerated() {
            let mn: Double = k + 1 < cols.count ? c.right + 0.55 + cols[k + 1].left : c.right + 0.95
            natural.append(max(ScoreEngraver.naturalSpace(c.dt), mn))
            minimum.append(mn)
        }
        let floorWidth = 2.5 * Double(capacity) / 480.0 + 1.5
        let total = x0 + natural.reduce(0, +)
        if total < floorWidth, !natural.isEmpty { natural[natural.count - 1] += floorWidth - total }
        return (x0, natural, minimum)
    }

    /// Room for the widest signature among the parts, so the time signatures line up.
    func keySignatureWidth() -> Double {
        var widest = 0.0
        for p in score.parts.indices {
            let fifths = score.writtenKey(of: p).fifths
            if fifths != 0 { widest = max(widest, Double(abs(fifths)) * (fifths > 0 ? 1.2 : 1.1) + 0.6) }
        }
        return widest
    }

    func timeSignatureWidth() -> Double {
        let t = score.time
        if commonSymbols && ((t.num == 4 && t.den == 4) || (t.num == 2 && t.den == 2)) {
            return ScoreEngraver.width(of: ScoreGlyph.common) + 0.8
        }
        return max(ScoreEngraver.digitsWidth(t.num), ScoreEngraver.digitsWidth(t.den)) + 0.8
    }

    func headerWidth(first: Bool) -> Double {
        let n = score.parts.count
        var clefs = 0.0
        for part in score.parts { clefs = max(clefs, ScoreEngraver.clefWidth(part.clef)) }
        var w = 0.8 + (n > 1 ? 1.4 : 0) + clefs + 0.8
        w += keySignatureWidth()
        if first && showTime { w += timeSignatureWidth() }
        return w
    }

    // MARK: Systems

    func layout(width: Double) -> [ScoreSystem] {
        let nparts = score.parts.count
        let count = score.measureCount
        let spans: [[ScoreSpan]] = (0..<nparts).map { score.spans(part: $0) }
        var layouts: [MeasureLayout] = []
        for m in 0..<count {
            let all: [[Prep]] = (0..<nparts).map { prepare(part: $0, measure: m) }
            let beams: [[[Int]]] = all.map { beamGroups($0, measure: m) }
            let cols = columns(measure: m, all)
            let g = gaps(cols, capacity: score.capacity(ofMeasure: m))
            let w = g.x0 + g.natural.reduce(0, +)
            layouts.append(MeasureLayout(measure: m, columns: cols, x0: g.x0, natural: g.natural, minimum: g.minimum,
                                         preps: all, beams: beams, width: w))
        }

        var systems: [ScoreSystem] = []
        var m = 0
        var systemIndex = 0
        while m < count {
            let hw = headerWidth(first: systemIndex == 0)
            let available = width - hw - 0.4
            var used = 0.0
            var j = m
            while j < count {
                let w = layouts[j].width + K.thinBar
                if j > m && used + w > available { break }
                used += w
                j += 1
            }
            let chosen = Array(m..<j)
            let lastSystem = j >= count
            var natural = 0.0
            for k in chosen { natural += layouts[k].width }
            var factor = 1.0
            if natural > 0 {
                factor = min(available / natural, 1.7)
                if lastSystem { factor = min(factor, 1.15) }
            }
            systems.append(build(layouts, chosen: chosen, index: systemIndex, headerWidth: hw, factor: factor, last: lastSystem,
                                 withTime: showTime && systemIndex == 0, spans: spans))
            m = j
            systemIndex += 1
        }
        var y = 0.0
        for k in systems.indices {
            systems[k].top = y
            y += systems[k].height + 1.0
        }
        return systems
    }

    func build(_ layouts: [MeasureLayout], chosen: [Int], index: Int, headerWidth: Double, factor: Double, last: Bool,
               withTime: Bool, spans: [[ScoreSpan]]) -> ScoreSystem {
        let nparts = score.parts.count
        var itemsByPart: [[ScoreItem]] = Array(repeating: [], count: nparts)
        var shared: [ScoreItem] = []
        var events: [ScoreEventBox] = []
        var boxes: [ScoreMeasureBox] = []
        var ext = Extents(parts: nparts)
        var placed: [ScoreRef: Placed] = [:]

        var x = headerWidth
        for k in chosen {
            let ml = layouts[k]
            let mx0 = x
            var xs: [Double] = []
            var cx = mx0 + ml.x0
            for ci in ml.columns.indices {
                xs.append(cx)
                let g = factor >= 1 ? ml.natural[ci] * factor : max(ml.natural[ci] * factor, ml.minimum[ci])
                cx += g
            }
            let mx1 = cx
            placeMeasure(ml, xs: xs, mx0: mx0, mx1: mx1, items: &itemsByPart, events: &events, ext: &ext, placed: &placed)
            var columns: [ScoreColumn] = []
            for (i, c) in ml.columns.enumerated() { columns.append(ScoreColumn(tick: c.tick, x: xs[i])) }
            boxes.append(ScoreMeasureBox(measure: k, x0: mx0, x1: mx1, ticks: score.capacity(ofMeasure: k), columns: columns))
            x = mx1
            shared.append(ScoreItem(.barline, x: x, thick: K.thinBar))
            if last && k == chosen.last {
                shared.append(ScoreItem(.barline, x: x + 0.4 + K.thickBar / 2, thick: K.thickBar))
                x += 0.4 + K.thickBar
            }
        }
        let width = x

        // Ties, including the halves that run over the end of a system.
        let orderedKeys = placed.keys.sorted {
            if $0.part != $1.part { return $0.part < $1.part }
            if $0.measure != $1.measure { return $0.measure < $1.measure }
            return $0.index < $1.index
        }
        for key in orderedKeys {
            guard let info = placed[key], let target = info.tieNext else { continue }
            let p = key.part
            for h in info.heads {
                let below = info.stem == .up || (info.stem == .none && h.y >= 2)
                let ya = h.y + (below ? 0.62 : -0.62)
                let xa = h.right + 0.1
                var xb: Double
                if let next = placed[ScoreRef(part: p, measure: target.measure, index: target.index)] {
                    guard let match = next.heads.first(where: { $0.step == h.step }) else { continue }
                    xb = match.left - 0.1
                } else {
                    xb = (boxes.last?.x1 ?? xa) - 0.5
                    if xb - xa < 1.2 { xb = xa + 1.2 }
                }
                let length = xb - xa
                let bulge = min(1.1, 0.4 + 0.045 * length)
                itemsByPart[p].append(ScoreItem(.curve, x: xa, y: ya, x2: xb, y2: ya, role: .note, ref: key,
                                                bulge: below ? bulge : -bulge))
                if below {
                    ext.below[p] = max(ext.below[p], ya + bulge - 4 + 0.6)
                } else {
                    ext.above[p] = max(ext.above[p], -(ya - bulge) + 0.6)
                }
            }
        }
        // Ties that arrive from the system before.
        let firstMeasure = chosen[0]
        for p in 0..<nparts {
            guard firstMeasure > 0 else { continue }
            let part = score.parts[p]
            let lastIndex = part.measures[firstMeasure - 1].events.count - 1
            guard lastIndex >= 0, let target = tieTarget(p, firstMeasure - 1, lastIndex),
                  target == Slot(measure: firstMeasure, index: 0),
                  let info = placed[ScoreRef(part: p, measure: firstMeasure, index: 0)] else { continue }
            for h in info.heads {
                let below = info.stem == .up || (info.stem == .none && h.y >= 2)
                let ya = h.y + (below ? 0.62 : -0.62)
                let xb = h.left - 0.1
                let xa = max(headerWidth - 0.2, xb - 2.6)
                let length = xb - xa
                let bulge = min(1.1, 0.4 + 0.045 * length)
                itemsByPart[p].append(ScoreItem(.curve, x: xa, y: ya, x2: xb, y2: ya, role: .note,
                                                ref: ScoreRef(part: p, measure: firstMeasure, index: 0),
                                                bulge: below ? bulge : -bulge))
            }
        }

        // Slurs.
        let rightEdge = boxes.last?.x1 ?? x
        for p in 0..<nparts {
            placeSlurs(part: p, spans: spans[p], chosen: chosen, headerWidth: headerWidth, rightEdge: rightEdge,
                       placed: placed, events: events, items: &itemsByPart[p], ext: &ext)
        }

        // Dynamics and hairpins sit on one line under each staff.
        var hairpins: [[HairpinSegment]] = []
        for p in 0..<nparts {
            let segments = hairpinSegments(part: p, spans: spans[p], chosen: chosen, headerWidth: headerWidth,
                                           rightEdge: rightEdge, placed: placed, events: events, dynamics: ext.dynamics[p])
            for segment in segments { ext.dynamicNeed[p] = max(ext.dynamicNeed[p], segment.need) }
            hairpins.append(segments)
        }
        for p in 0..<nparts where !ext.dynamics[p].isEmpty || !hairpins[p].isEmpty {
            let base = max(7.4, ext.dynamicNeed[p])
            for entry in ext.dynamics[p] {
                let box = ScoreEngraver.dynamicExtent(entry.dynamic)
                itemsByPart[p].append(ScoreItem(.glyph, x: entry.x - (box.x0 + box.x1) / 2, y: base,
                                                code: ScoreGlyph.dynamic(entry.dynamic), role: .note, ref: entry.ref))
            }
            let centre = base - 0.55
            for segment in hairpins[p] {
                let widest = min(0.75, 0.42 + 0.02 * (segment.x2 - segment.x1))
                let h1 = widest * segment.open1
                let h2 = widest * segment.open2
                itemsByPart[p].append(ScoreItem(.line, x: segment.x1, y: centre - h1, x2: segment.x2, y2: centre - h2,
                                                thick: 0.14, role: .ink))
                itemsByPart[p].append(ScoreItem(.line, x: segment.x1, y: centre + h1, x2: segment.x2, y2: centre + h2,
                                                thick: 0.14, role: .ink))
            }
            ext.below[p] = max(ext.below[p], base + 0.8 - 4)
        }

        // Stack the staves.
        var staffTops: [Double] = []
        var y = ext.above[0]
        if index > 0 { y = max(y, 2.4) }
        for p in 0..<nparts {
            staffTops.append(y)
            if p + 1 < nparts {
                y += 4.0 + max(ext.below[p] + ext.above[p + 1] + 1.0, 8.0)
            }
        }
        let height = y + 4.0 + ext.below[nparts - 1]

        var items: [ScoreItem] = []
        for p in 0..<nparts {
            for li in 0..<5 {
                let yy = staffTops[p] + Double(li)
                items.append(ScoreItem(.line, x: 0, y: yy, x2: width, y2: yy, thick: K.staffT, role: .staff))
            }
        }
        for p in 0..<nparts {
            for var item in itemsByPart[p] {
                item.y += staffTops[p]
                item.y2 += staffTops[p]
                items.append(item)
            }
        }
        var eventBoxes: [ScoreEventBox] = []
        for var box in events {
            box.y0 += staffTops[box.ref.part]
            box.y1 += staffTops[box.ref.part]
            eventBoxes.append(box)
        }
        let yTop = staffTops[0]
        let yBottom = staffTops[nparts - 1] + 4
        for var item in shared {
            item.y = yTop
            item.y2 = yBottom
            items.append(item)
        }
        items.append(ScoreItem(.barline, x: K.thinBar / 2, y: yTop, y2: yBottom, thick: K.thinBar))
        if nparts > 1 {
            items.append(ScoreItem(.bracket, x: -0.6, y: yTop, y2: yBottom, thick: 0.5))
        }

        // Clef, key signature and time signature.
        let headX = 0.8 + (nparts > 1 ? 1.4 : 0)
        var clefW = 0.0
        for part in score.parts { clefW = max(clefW, ScoreEngraver.clefWidth(part.clef)) }
        for p in 0..<nparts {
            let fifths = score.writtenKey(of: p).fifths
            let clef = score.parts[p].clef
            let top = staffTops[p]
            let glyph: UInt16
            let lineY: Double
            switch clef {
            case .treble:
                glyph = ScoreGlyph.gClef
                lineY = 3.0
            case .bass:
                glyph = ScoreGlyph.fClef
                lineY = 1.0
            case .alto:
                glyph = ScoreGlyph.cClef
                lineY = 2.0
            case .tenor:
                glyph = ScoreGlyph.cClef
                lineY = 1.0
            }
            items.append(ScoreItem(.glyph, x: headX, y: top + lineY, code: glyph))
            let keyX = headX + clefW + 0.8
            if fifths != 0 {
                let table = fifths > 0 ? clef.sharpSteps : clef.flatSteps
                for i in 0..<abs(fifths) {
                    let yy = clef.y(forStep: table[i])
                    items.append(ScoreItem(.glyph, x: keyX + Double(i) * (fifths > 0 ? 1.2 : 1.1), y: top + yy,
                                           code: fifths > 0 ? ScoreGlyph.sharp : ScoreGlyph.flat))
                }
            }
            if withTime {
                let tx = keyX + keySignatureWidth()
                let t = score.time
                if commonSymbols && t.num == 4 && t.den == 4 {
                    items.append(ScoreItem(.glyph, x: tx, y: top + 2.0, code: ScoreGlyph.common))
                } else if commonSymbols && t.num == 2 && t.den == 2 {
                    items.append(ScoreItem(.glyph, x: tx, y: top + 2.0, code: ScoreGlyph.cut))
                } else {
                    let widest = max(ScoreEngraver.digitsWidth(t.num), ScoreEngraver.digitsWidth(t.den))
                    for (value, yy) in [(t.num, 1.0), (t.den, 3.0)] {
                        var cx = tx + (widest - ScoreEngraver.digitsWidth(value)) / 2
                        for ch in String(value) {
                            guard let d = ch.wholeNumberValue else { continue }
                            items.append(ScoreItem(.glyph, x: cx, y: top + yy, code: ScoreGlyph.digit0 + UInt16(d)))
                            cx += ScoreEngraver.digitAdvance[d]
                        }
                    }
                }
            }
        }
        if index > 0 {
            let number = score.barNumber(ofMeasure: chosen[0])
            if number >= 1 {
                items.append(ScoreItem(.text, x: headX, y: yTop - 1.1, role: .soft, text: String(number), size: 1.6))
            }
        }

        return ScoreSystem(index: index, firstMeasure: chosen[0], lastMeasure: chosen[chosen.count - 1], width: width,
                           height: height, staffTops: staffTops, items: items, events: eventBoxes, measures: boxes,
                           headerEnd: headerWidth, top: 0)
    }

    // MARK: Placing a measure

    func placeMeasure(_ ml: MeasureLayout, xs: [Double], mx0: Double, mx1: Double, items itemsByPart: inout [[ScoreItem]],
                      events: inout [ScoreEventBox], ext: inout Extents, placed: inout [ScoreRef: Placed]) {
        var columnX: [Int: Double] = [:]
        for (i, c) in ml.columns.enumerated() { columnX[c.tick] = xs[i] }

        for (p, preps) in ml.preps.enumerated() {
            var beamOf: [Int: BeamPlan] = [:]
            var beamID: [Int: Int] = [:]
            var reach: [Int: Reach] = [:]
            for (gi, group) in ml.beams[p].enumerated() {
                let members = group.map { preps[$0] }
                let plan = planBeam(members, columnX: columnX, clef: score.parts[p].clef)
                for i in group {
                    beamOf[i] = plan
                    beamID[i] = gi
                }
                for poly in plan.polys {
                    itemsByPart[p].append(ScoreItem(.beam, x: poly.x, y: poly.y, x2: poly.x2, y2: poly.y2, thick: poly.thick, role: .note))
                }
                if plan.dir == .up {
                    ext.above[p] = max(ext.above[p], -(plan.tips.min() ?? 0) + 0.5)
                } else {
                    ext.below[p] = max(ext.below[p], (plan.tips.max() ?? 0) - 4 + 0.5)
                }
            }
            for (pi, pr) in preps.enumerated() {
                let x = columnX[pr.tick] ?? mx0
                let e = pr.event
                let ref = ScoreRef(part: p, measure: pr.measure, index: pr.index)
                let start = score.measureStart(pr.measure) + pr.tick
                if e.isRest {
                    let glyph = ScoreEngraver.restGlyph(e.ticks, wholeMeasure: pr.wholeRest)
                    let rw = ScoreEngraver.width(of: glyph.code)
                    let rx = pr.wholeRest ? (mx0 + mx1) / 2 - rw / 2 : x
                    itemsByPart[p].append(ScoreItem(.glyph, x: rx, y: glyph.y, code: glyph.code, role: .note, ref: ref))
                    if pr.dots > 0 {
                        let dotY = glyph.code == ScoreGlyph.restWhole ? glyph.y + 0.5 : glyph.y - 0.5
                        itemsByPart[p].append(ScoreItem(.glyph, x: rx + rw + 0.4, y: dotY, code: ScoreGlyph.dot, role: .note, ref: ref))
                    }
                    events.append(ScoreEventBox(ref: ref, start: start, ticks: e.ticks, x: rx, x2: rx + rw, y0: 0, y1: 4, isRest: true))
                    reach[pi] = Reach(x0: rx, x1: rx + rw, top: 0.6, bottom: 3.4, stem: .none, rest: true)
                    continue
                }
                let hw = pr.hw
                let ys = pr.heads.map { $0.y }
                let topY = ys.min() ?? 2
                let bottomY = ys.max() ?? 2
                let headGlyph = ScoreEngraver.headCode(e.ticks)
                var headPlaces: [HeadPlace] = []
                for h in pr.heads {
                    let hx = x + Double(h.shift) * hw
                    itemsByPart[p].append(ScoreItem(.glyph, x: hx, y: h.y, code: headGlyph, role: .note, ref: ref))
                    for ly in ScoreEngraver.ledgerYs(h.y) {
                        itemsByPart[p].append(ScoreItem(.line, x: hx - K.ledgerExt, y: ly, x2: hx + hw + K.ledgerExt, y2: ly,
                                                        thick: K.ledgerT, role: .ink, ref: ref))
                    }
                    if let acc = h.acc {
                        let glyph = ScoreEngraver.accidentalGlyph(acc)
                        let gw = ScoreEngraver.width(of: glyph)
                        itemsByPart[p].append(ScoreItem(.glyph, x: x - h.accRight - gw, y: h.y, code: glyph, role: .note, ref: ref))
                    }
                    headPlaces.append(HeadPlace(step: h.step, y: h.y, left: hx, right: hx + hw))
                }
                if pr.dots > 0 {
                    var rightShift = 0
                    for h in pr.heads { rightShift = max(rightShift, h.shift) }
                    let dx = x + Double(rightShift + 1) * hw + 0.4
                    for h in pr.heads {
                        let onLine = abs(h.y - h.y.rounded()) < 1e-6
                        let dy = onLine ? h.y - 0.5 : h.y
                        for d in 0..<pr.dots {
                            itemsByPart[p].append(ScoreItem(.glyph, x: dx + Double(d) * 0.6, y: dy, code: ScoreGlyph.dot, role: .note, ref: ref))
                        }
                    }
                }
                // Stem and flags
                var direction = pr.stem
                var tip: Double?
                if pr.stem != .none {
                    let plan = beamOf[pi]
                    if let plan {
                        direction = plan.dir
                        let sxc = x + (direction == .up ? hw - K.stemT / 2 : K.stemT / 2)
                        tip = plan.y(at: sxc)
                    } else {
                        let length = ScoreEngraver.stemLength(pr.flags)
                        tip = direction == .up ? min(topY - length, 2.0) : max(bottomY + length, 2.0)
                    }
                    let tipY = tip ?? 2.0
                    if direction == .up {
                        let sx = x + hw - K.stemT / 2
                        itemsByPart[p].append(ScoreItem(.line, x: sx, y: bottomY, x2: sx, y2: tipY, thick: K.stemT, role: .note, ref: ref))
                        ext.above[p] = max(ext.above[p], -tipY + 0.5)
                    } else {
                        let sx = x + K.stemT / 2
                        itemsByPart[p].append(ScoreItem(.line, x: sx, y: topY, x2: sx, y2: tipY, thick: K.stemT, role: .note, ref: ref))
                        ext.below[p] = max(ext.below[p], tipY - 4 + 0.5)
                    }
                    if pr.flags > 0 && plan == nil {
                        let up = direction == .up
                        let sx = up ? x + hw - K.stemT / 2 : x + K.stemT / 2
                        let code: UInt16
                        let anchor: Double
                        switch pr.flags {
                        case 1:
                            code = up ? ScoreGlyph.flag8Up : ScoreGlyph.flag8Down
                            anchor = up ? -0.04 : 0.132
                        case 2:
                            code = up ? ScoreGlyph.flag16Up : ScoreGlyph.flag16Down
                            anchor = up ? -0.088 : 0.128
                        case 3:
                            code = up ? ScoreGlyph.flag32Up : ScoreGlyph.flag32Down
                            anchor = up ? 0.376 : -0.448
                        default:
                            code = up ? ScoreGlyph.flag64Up : ScoreGlyph.flag64Down
                            anchor = up ? 1.172 : -1.244
                        }
                        itemsByPart[p].append(ScoreItem(.glyph, x: sx - K.stemT / 2, y: tipY + anchor, code: code, role: .note, ref: ref))
                    }
                }
                ext.above[p] = max(ext.above[p], -topY + 1.2)
                ext.below[p] = max(ext.below[p], bottomY - 4 + 1.2)
                let marked = placeMarks(&itemsByPart[p], &ext, part: p, pr: pr, x: x, hw: hw, direction: direction,
                                        topY: topY, bottomY: bottomY, tip: tip, beamed: beamOf[pi] != nil)
                var reachTop = min(topY, marked.top)
                var reachBottom = max(bottomY, marked.bottom)
                if let tip {
                    if direction == .up { reachTop = min(reachTop, tip) }
                    if direction == .down { reachBottom = max(reachBottom, tip) }
                }
                reach[pi] = Reach(x0: x, x1: x + hw, top: reachTop, bottom: reachBottom, stem: direction, rest: false)
                if let dynamic = e.dynamic {
                    var need = bottomY + 3.0
                    if direction == .down, let tip { need = max(need, tip + 1.6) }
                    ext.dynamicNeed[p] = max(ext.dynamicNeed[p], need)
                    ext.dynamics[p].append((x: x + hw / 2, dynamic: dynamic, ref: ref))
                }
                placed[ref] = Placed(heads: headPlaces, stem: direction, tieNext: pr.tieNext, tip: tip)
                events.append(ScoreEventBox(ref: ref, start: start, ticks: e.ticks, x: x - pr.left, x2: x + pr.right,
                                            y0: topY - 1.0, y1: bottomY + 1.0, isRest: false))
            }
            placeTriplets(&itemsByPart[p], &ext, part: p, preps: preps, reach: reach, beamOf: beamOf, beamID: beamID)
        }
    }

    /// Articulations sit on the side of the note away from the stem; fermatas, trills and breath marks go above the
    /// staff. Returns how far up and down everything reaches, counting the note.
    @discardableResult
    func placeMarks(_ items: inout [ScoreItem], _ ext: inout Extents, part p: Int, pr: Prep, x: Double, hw: Double,
                    direction: StemDir, topY: Double, bottomY: Double, tip: Double?, beamed: Bool) -> (top: Double, bottom: Double) {
        let e = pr.event
        var reachTop = topY
        var reachBottom = bottomY
        guard !e.marks.intersection(.articulations).isEmpty else { return (reachTop, reachBottom) }
        let ref = ScoreRef(part: p, measure: pr.measure, index: pr.index)
        var below = direction == .up
        if direction == .none { below = (topY + bottomY) / 2 >= 2.0 }
        let cx = x + hw / 2
        var cursor = below ? bottomY + 1.0 : topY - 1.0
        var order: [UInt16] = []
        if e.marks.contains(.staccatissimo) {
            order.append(below ? ScoreGlyph.staccatissimoBelow : ScoreGlyph.staccatissimoAbove)
        } else if e.marks.contains(.staccato) {
            order.append(below ? ScoreGlyph.staccatoBelow : ScoreGlyph.staccatoAbove)
        }
        if e.marks.contains(.tenuto) { order.append(below ? ScoreGlyph.tenutoBelow : ScoreGlyph.tenutoAbove) }
        if e.marks.contains(.accent) { order.append(below ? ScoreGlyph.accentBelow : ScoreGlyph.accentAbove) }
        if e.marks.contains(.marcato) { order.append(below ? ScoreGlyph.marcatoBelow : ScoreGlyph.marcatoAbove) }
        for code in order {
            let h = ScoreEngraver.height(of: code)
            let w = ScoreEngraver.width(of: code)
            var yc = cursor
            if yc > 0.2 && yc < 3.8 { yc = yc.rounded(.down) + 0.5 }
            let originY: Double
            if below {
                originY = yc - h / 2
                cursor = yc + h / 2 + 0.55
                ext.below[p] = max(ext.below[p], yc + h / 2 - 4 + 0.4)
                reachBottom = max(reachBottom, yc + h / 2)
            } else {
                originY = yc + h / 2
                cursor = yc - h / 2 - 0.55
                ext.above[p] = max(ext.above[p], -(yc - h / 2) + 0.4)
                reachTop = min(reachTop, yc - h / 2)
            }
            items.append(ScoreItem(.glyph, x: cx - w / 2, y: originY, code: code, role: .note, ref: ref))
        }
        // Above the staff: a trill, then a fermata over it.
        var ceiling = min(-1.0, topY - 1.4)
        if direction == .up, let tip { ceiling = min(ceiling, tip - 0.9) }
        if !below && !order.isEmpty { ceiling = min(ceiling, cursor + 0.15) }
        if e.marks.contains(.trill) {
            let w = ScoreEngraver.width(of: ScoreGlyph.trill)
            let h = ScoreEngraver.height(of: ScoreGlyph.trill)
            items.append(ScoreItem(.glyph, x: cx - w / 2, y: ceiling, code: ScoreGlyph.trill, role: .note, ref: ref))
            ext.above[p] = max(ext.above[p], -(ceiling - h) + 0.4)
            reachTop = min(reachTop, ceiling - h)
            ceiling -= h + 0.4
        }
        if e.marks.contains(.fermata) {
            items.append(ScoreItem(.glyph, x: cx - 1.21, y: ceiling, code: ScoreGlyph.fermataAbove, role: .note, ref: ref))
            ext.above[p] = max(ext.above[p], -ceiling + 1.5)
            reachTop = min(reachTop, ceiling - 1.4)
        }
        if e.marks.contains(.breath) {
            let flagged = direction == .up && pr.flags > 0 && !beamed
            let bx = x + hw + (flagged ? 1.4 : 0.35)
            items.append(ScoreItem(.glyph, x: bx, y: -0.3, code: ScoreGlyph.breath, role: .note, ref: ref))
            ext.above[p] = max(ext.above[p], 1.7)
        }
        return (reachTop, reachBottom)
    }

    // MARK: Triplets

    /// Draws the 3 of each triplet: alone above or below the beam when all of its notes share one, and otherwise
    /// with a bracket that has a gap for the number.
    func placeTriplets(_ items: inout [ScoreItem], _ ext: inout Extents, part p: Int, preps: [Prep], reach: [Int: Reach],
                       beamOf: [Int: BeamPlan], beamID: [Int: Int]) {
        let groups = ScoreDuration.tripletGroups(in: preps.map { $0.event })
        for group in groups {
            let members = Array(group.first...group.last)
            guard members.contains(where: { !preps[$0].event.isRest }) else { continue }
            let reaches: [Reach] = members.compactMap { reach[$0] }
            guard reaches.count == members.count, let first = reaches.first, let last = reaches.last else { continue }
            let glyph = ScoreGlyph.tuplet3
            let gw = ScoreEngraver.width(of: glyph)
            let leftX = (first.x0 + first.x1) / 2
            let rightX = (last.x0 + last.x1) / 2

            let allNotes = !members.contains(where: { preps[$0].event.isRest })
            let ids = Set(members.compactMap { beamID[$0] })
            if allNotes, ids.count == 1, members.allSatisfy({ beamID[$0] != nil }), let plan = beamOf[group.first] {
                let cx = (leftX + rightX) / 2
                let edge = plan.y(at: cx)
                if plan.dir == .up {
                    let baseline = edge - 0.6
                    items.append(ScoreItem(.glyph, x: cx - gw / 2, y: baseline, code: glyph, role: .ink))
                    ext.above[p] = max(ext.above[p], -(baseline - 1.5) + 0.4)
                } else {
                    let baseline = edge + 0.6 + 1.5
                    items.append(ScoreItem(.glyph, x: cx - gw / 2, y: baseline, code: glyph, role: .ink))
                    ext.below[p] = max(ext.below[p], baseline - 4 + 0.4)
                    ext.dynamicNeed[p] = max(ext.dynamicNeed[p], baseline + 1.9)
                }
                continue
            }

            var up = 0
            var down = 0
            for r in reaches where !r.rest {
                if r.stem == .up { up += 1 }
                if r.stem == .down { down += 1 }
            }
            let below = down > up
            let xa = first.x0 - 0.15
            let xb = last.x1 + 0.15
            let line: Double
            if below {
                line = max((reaches.map { $0.bottom }.max() ?? 4) + 1.0, 5.0)
            } else {
                line = min((reaches.map { $0.top }.min() ?? 0) - 1.0, -1.0)
            }
            let hook: Double = below ? -0.7 : 0.7
            let mid = (xa + xb) / 2
            let gap = gw + 0.7
            if xb - xa > gap + 1.2 {
                items.append(ScoreItem(.line, x: xa, y: line, x2: mid - gap / 2, y2: line, thick: 0.13, role: .ink))
                items.append(ScoreItem(.line, x: mid + gap / 2, y: line, x2: xb, y2: line, thick: 0.13, role: .ink))
                items.append(ScoreItem(.line, x: xa, y: line, x2: xa, y2: line + hook, thick: 0.13, role: .ink))
                items.append(ScoreItem(.line, x: xb, y: line, x2: xb, y2: line + hook, thick: 0.13, role: .ink))
            }
            items.append(ScoreItem(.glyph, x: mid - gw / 2, y: line + 0.75, code: glyph, role: .ink))
            if below {
                ext.below[p] = max(ext.below[p], line + 0.8 - 4 + 0.4)
                ext.dynamicNeed[p] = max(ext.dynamicNeed[p], line + 0.8 + 1.9)
            } else {
                ext.above[p] = max(ext.above[p], -(line - 0.8) + 0.4)
            }
        }
    }

    // MARK: Slurs and hairpins

    /// The middle of a note, across all of its heads.
    func headsCenter(_ info: Placed) -> Double {
        let left = info.heads.map { $0.left }.min() ?? 0
        let right = info.heads.map { $0.right }.max() ?? 0
        return (left + right) / 2
    }

    /// Where a slur meets a note: on the head, on the side the slur is drawn, clear of a stem that points that way.
    func slurAnchor(_ info: Placed, above: Bool) -> (x: Double, y: Double) {
        let x = headsCenter(info)
        if above {
            var y = (info.heads.map { $0.y }.min() ?? 2) - 0.75
            if info.stem == .up, let tip = info.tip { y = min(y, tip - 0.4) }
            return (x, y)
        }
        var y = (info.heads.map { $0.y }.max() ?? 2) + 0.75
        if info.stem == .down, let tip = info.tip { y = max(y, tip + 0.4) }
        return (x, y)
    }

    /// Draws the slurs of a part that touch this system. One that goes on into the next system, or comes from the
    /// one before, is drawn as far as the edge.
    func placeSlurs(part p: Int, spans: [ScoreSpan], chosen: [Int], headerWidth: Double, rightEdge: Double,
                    placed: [ScoreRef: Placed], events: [ScoreEventBox], items: inout [ScoreItem], ext: inout Extents) {
        guard let firstMeasure = chosen.first, let lastMeasure = chosen.last else { return }
        for span in spans where span.kind == .slur && span.first.measure <= lastMeasure && span.last.measure >= firstMeasure {
            let startsHere = span.first.measure >= firstMeasure
            let endsHere = span.last.measure <= lastMeasure
            let a: Placed? = startsHere ? placed[span.first] : nil
            let b: Placed? = endsHere ? placed[span.last] : nil
            if startsHere && a == nil { continue }
            if endsHere && b == nil { continue }

            // The slur goes on the side of the heads: above, unless most of the stems point up.
            let inside = events.filter {
                $0.ref.part == p && !$0.isRest && $0.start >= span.startTick && $0.start <= span.endTick
            }
            var up = 0
            var down = 0
            for box in inside {
                let stem: StemDir = placed[box.ref]?.stem ?? StemDir.none
                if stem == .up { up += 1 }
                if stem == .down { down += 1 }
            }
            let above = !(up > down)

            let xa: Double
            let ya: Double
            let xb: Double
            let yb: Double
            if let a, let b {
                let from = slurAnchor(a, above: above)
                let to = slurAnchor(b, above: above)
                xa = from.x
                ya = from.y
                xb = to.x
                yb = to.y
            } else if let a {
                let from = slurAnchor(a, above: above)
                xa = from.x
                ya = from.y
                xb = rightEdge - 0.4
                yb = from.y
            } else if let b {
                let to = slurAnchor(b, above: above)
                xa = headerWidth + 0.3
                ya = to.y
                xb = to.x
                yb = to.y
            } else {
                continue
            }
            guard xb - xa > 1.0 else { continue }

            // Arch over (or under) every note it covers.
            var bulge = min(1.5, 0.45 + 0.05 * (xb - xa))
            for box in inside where box.start > span.startTick && box.start < span.endTick {
                guard let info = placed[box.ref] else { continue }
                let u = (headsCenter(info) - xa) / (xb - xa)
                guard u > 0, u < 1 else { continue }
                let weight = 4 * u * (1 - u)
                guard weight > 0.12 else { continue }
                let chord = ya + (yb - ya) * u
                if above {
                    var top = info.heads.map { $0.y }.min() ?? 2
                    if info.stem == .up, let tip = info.tip { top = min(top, tip) }
                    bulge = max(bulge, (chord - (top - 0.5)) / weight)
                } else {
                    var bottom = info.heads.map { $0.y }.max() ?? 2
                    if info.stem == .down, let tip = info.tip { bottom = max(bottom, tip) }
                    bulge = max(bulge, ((bottom + 0.5) - chord) / weight)
                }
            }
            bulge = min(bulge, 4.0)
            let signed: Double = above ? -bulge : bulge
            items.append(ScoreItem(.curve, x: xa, y: ya, x2: xb, y2: yb, role: .ink, bulge: signed))
            let peak = (ya + yb) / 2 + signed
            if above {
                ext.above[p] = max(ext.above[p], -peak + 0.4)
            } else {
                ext.below[p] = max(ext.below[p], peak - 4 + 0.4)
                ext.dynamicNeed[p] = max(ext.dynamicNeed[p], peak + 1.9)
            }
        }
    }

    /// The hairpins of a part that touch this system, as the stretch of each one that lies in it. They run from
    /// one note to another, and keep clear of a dynamic written at either end.
    func hairpinSegments(part p: Int, spans: [ScoreSpan], chosen: [Int], headerWidth: Double, rightEdge: Double,
                         placed: [ScoreRef: Placed], events: [ScoreEventBox],
                         dynamics: [(x: Double, dynamic: ScoreDynamic, ref: ScoreRef)]) -> [HairpinSegment] {
        guard let firstMeasure = chosen.first, let lastMeasure = chosen.last else { return [] }
        let systemStart = score.measureStart(firstMeasure)
        let systemEnd = score.measureStart(lastMeasure + 1)
        let hairpins = spans.filter { $0.isHairpin }
        var out: [HairpinSegment] = []
        for span in hairpins where span.first.measure <= lastMeasure && span.last.measure >= firstMeasure {
            let startsHere = span.first.measure >= firstMeasure
            let endsHere = span.last.measure <= lastMeasure
            var x1 = headerWidth + 0.8
            var x2 = rightEdge - 0.4
            if startsHere {
                guard let info = placed[span.first] else { continue }
                x1 = headsCenter(info)
                if let entry = dynamics.first(where: { $0.ref == span.first }) {
                    let box = ScoreEngraver.dynamicExtent(entry.dynamic)
                    x1 = entry.x + (box.x1 - box.x0) / 2 + 0.5
                }
                if hairpins.contains(where: { $0.last == span.first }) { x1 += 0.3 }
            }
            if endsHere {
                guard let info = placed[span.last] else { continue }
                x2 = headsCenter(info) + 0.2
                if let entry = dynamics.first(where: { $0.ref == span.last }) {
                    let box = ScoreEngraver.dynamicExtent(entry.dynamic)
                    x2 = entry.x - (box.x1 - box.x0) / 2 - 0.5
                }
                if hairpins.contains(where: { $0.first == span.last }) { x2 -= 0.3 }
            }
            if x2 < x1 + 2.0 { x2 = x1 + 2.0 }

            // How far open it is where the system begins and ends, by how far along it is in time.
            let total = Double(max(1, span.endTick - span.startTick))
            let along1: Double = startsHere ? 0 : max(0, min(1, Double(systemStart - span.startTick) / total))
            let along2: Double = endsHere ? 1 : max(0, min(1, Double(systemEnd - span.startTick) / total))
            let crescendo = span.kind == .crescendo

            // The line of dynamics has to clear the notes it runs under.
            var need = 0.0
            let from = max(span.startTick, systemStart)
            for box in events where box.ref.part == p && !box.isRest && box.start >= from && box.start <= span.endTick {
                guard let info = placed[box.ref] else { continue }
                var value = (info.heads.map { $0.y }.max() ?? 2) + 3.0
                if info.stem == .down, let tip = info.tip { value = max(value, tip + 1.6) }
                need = max(need, value)
            }
            out.append(HairpinSegment(x1: x1, x2: x2, open1: crescendo ? along1 : 1 - along1,
                                      open2: crescendo ? along2 : 1 - along2, need: need))
        }
        return out
    }

    func planBeam(_ group: [Prep], columnX: [Int: Double], clef: Clef) -> BeamPlan {
        let mid = clef.middleStep
        var allSteps: [Int] = []
        for pr in group {
            for h in pr.heads { allSteps.append(h.step) }
        }
        let top = (allSteps.max() ?? mid) - mid
        let bottom = mid - (allSteps.min() ?? mid)
        let dir: StemDir = top >= bottom ? .down : .up
        let up = dir == .up
        let sign: Double = up ? 1 : -1
        let hw = K.headW
        let n = group.count
        var sx: [Double] = []
        var outer: [Double] = []
        var natural: [Double] = []
        var tip0: [Double] = []
        for pr in group {
            let x = columnX[pr.tick] ?? 0
            sx.append(x + (up ? hw - K.stemT / 2 : K.stemT / 2))
            let ys = pr.heads.map { $0.y }
            let o = up ? (ys.min() ?? 2) : (ys.max() ?? 2)
            outer.append(o)
            let len = ScoreEngraver.stemLength(pr.flags)
            natural.append(len)
            tip0.append(up ? o - len : o + len)
        }
        let span = sx[n - 1] - sx[0]
        var dy = 0.5 * (tip0[n - 1] - tip0[0])
        dy = max(-1.0, min(1.0, dy))
        // A note inside the group that goes past both ends makes the beam level.
        if n > 2 {
            for k in 1..<(n - 1) {
                if up && outer[k] < min(outer[0], outer[n - 1]) - 0.01 { dy = 0 }
                if !up && outer[k] > max(outer[0], outer[n - 1]) + 0.01 { dy = 0 }
            }
        }
        let slope = span > 0 ? dy / span : 0.0
        var line0: Double
        if up {
            line0 = Double.greatestFiniteMagnitude
            for k in 0..<n { line0 = min(line0, outer[k] - natural[k] - slope * (sx[k] - sx[0])) }
            line0 = min(line0, 2.0 - max(0.0, slope * span))
        } else {
            line0 = -Double.greatestFiniteMagnitude
            for k in 0..<n { line0 = max(line0, outer[k] + natural[k] - slope * (sx[k] - sx[0])) }
            line0 = max(line0, 2.0 - min(0.0, slope * span))
        }
        var plan = BeamPlan(dir: dir, polys: [], tips: [], line0: line0, slope: slope, xFirst: sx[0])
        let thick = K.beamT * sign
        let step = (K.beamT + K.beamGap) * sign
        let leftEdge = sx[0] - K.stemT / 2
        let rightEdge = sx[n - 1] + K.stemT / 2
        plan.polys.append((x: leftEdge, y: plan.y(at: leftEdge), x2: rightEdge, y2: plan.y(at: rightEdge), thick: thick))
        let maxFlags = group.map { $0.flags }.max() ?? 1
        if maxFlags >= 2 {
            for level in 2...maxFlags {
                var runs: [[Int]] = []
                var run: [Int] = []
                for (k, pr) in group.enumerated() {
                    if pr.flags >= level {
                        run.append(k)
                    } else {
                        if !run.isEmpty { runs.append(run) }
                        run = []
                    }
                }
                if !run.isEmpty { runs.append(run) }
                let offset = Double(level - 1) * step
                for r in runs {
                    let a: Double
                    let b: Double
                    if r.count == 1 {
                        let k = r[0]
                        if k == 0 {
                            a = sx[k] - K.stemT / 2
                            b = sx[k] + 1.3
                        } else {
                            a = sx[k] - 1.3
                            b = sx[k] + K.stemT / 2
                        }
                    } else {
                        a = sx[r[0]] - K.stemT / 2
                        b = sx[r[r.count - 1]] + K.stemT / 2
                    }
                    plan.polys.append((x: a, y: plan.y(at: a) + offset, x2: b, y2: plan.y(at: b) + offset, thick: thick))
                }
            }
        }
        plan.tips = sx.map { plan.y(at: $0) }
        return plan
    }
}
