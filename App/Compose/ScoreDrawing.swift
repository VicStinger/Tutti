import SwiftUI

/// The colours of a score's page in the current theme, as SwiftUI colours.
struct ScoreSkin: Equatable {
    let style: ScoreStyle
    let theme: ThemeID

    var paper: Color { Color(style.paper) }
    var ink: Color { Color(style.ink) }
    var staff: Color { Color(style.staff) }
    var soft: Color { Color(style.soft) }
    var accent: Color { Color(style.accent) }
    var wash: Color { Color(style.wash) }
    var playhead: Color { Color(style.playhead) }
    var rule: Color { Color(style.rule) }
    var finish: ScoreFinish { style.finish }

    /// The page as the current theme dresses it. With `classic`, white paper and black ink in every theme.
    static func current(classic: Bool) -> ScoreSkin {
        let themes = ThemeStore.shared
        let style = ScoreStyle.of(themes.theme, primary: themes.primary, secondary: themes.secondary, classic: classic)
        return ScoreSkin(style: style, theme: themes.theme)
    }
}

/// A place in a measure.
struct ScoreSpot: Equatable {
    var measure: Int
    var tick: Int
}

/// Draws the page: paper, notation, and what is laid over it. Everything is measured in staff spaces and
/// scaled by `sp`, the number of points in one space.
enum ScoreDrawing {
    /// Points per staff space for each size of page.
    static func spacing(zoom: Int) -> CGFloat {
        switch zoom {
        case 0: return 6.2
        case 2: return 9.4
        default: return 7.6
        }
    }

    // MARK: Paper

    static func corner(for look: Look) -> CGFloat {
        switch look.barCut {
        case .round(let radius): return min(radius, 16)
        default: return 8
        }
    }

    /// `compact` is for the small pictures on the shelf: the frame hugs the edge and leaves out the corner
    /// pictures, which would cover the notes at that size.
    static func paintPaper(_ context: GraphicsContext, size: CGSize, skin: ScoreSkin, look: Look,
                           compact: Bool = false) {
        let corner = corner(for: look)
        let rect = CGRect(origin: .zero, size: size)
        let rule = skin.rule
        context.fill(Path(roundedRect: rect, cornerRadius: corner, style: .continuous), with: .color(skin.paper))
        switch skin.finish {
        case .plain:
            let edge = rect.insetBy(dx: 0.5, dy: 0.5)
            context.stroke(Path(roundedRect: edge, cornerRadius: corner, style: .continuous),
                           with: .color(rule.opacity(0.7)), lineWidth: 1)
        case .pencil:
            let edge = rect.insetBy(dx: 0.6, dy: 0.6)
            context.stroke(Path(roundedRect: edge, cornerRadius: corner, style: .continuous),
                           with: .color(skin.ink), lineWidth: 1.2)
        case .gilt:
            let outer = rect.insetBy(dx: compact ? 2.5 : 6, dy: compact ? 2.5 : 6)
            let inner = rect.insetBy(dx: compact ? 5 : 10, dy: compact ? 5 : 10)
            context.stroke(Path(roundedRect: outer, cornerRadius: max(2, corner - 5), style: .continuous),
                           with: .color(rule), lineWidth: 1.6)
            context.stroke(Path(roundedRect: inner, cornerRadius: max(2, corner - 9), style: .continuous),
                           with: .color(rule.opacity(0.8)), lineWidth: 0.7)
        case .chalk:
            context.stroke(Sketch.rectangle(rect.insetBy(dx: compact ? 3 : 7, dy: compact ? 3 : 7), radius: 8),
                           with: .color(skin.ink.opacity(0.85)),
                           style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))
        case .frame:
            let edge = rect.insetBy(dx: compact ? 3 : 7, dy: compact ? 3 : 7)
            context.stroke(Path(roundedRect: edge, cornerRadius: max(2, corner - 4), style: .continuous),
                           with: .color(rule), lineWidth: 1)
            if !compact, case .glyph(let glyph) = look.markerKind {
                let corners: [CGPoint] = [
                    CGPoint(x: 7, y: 7), CGPoint(x: size.width - 7, y: 7),
                    CGPoint(x: 7, y: size.height - 7), CGPoint(x: size.width - 7, y: size.height - 7),
                ]
                for centre in corners {
                    // A small disc of paper breaks the rule, and the season's picture sits on it.
                    context.fill(Path.circle(center: centre, radius: 10), with: .color(skin.paper))
                    let box = CGRect(x: centre.x - 7.5, y: centre.y - 7.5, width: 15, height: 15)
                    context.fill(glyph.path(in: box), with: .color(rule))
                }
            }
        }
    }

    // MARK: Notation

    private static func point(_ x: Double, _ y: Double, _ sp: CGFloat) -> CGPoint {
        CGPoint(x: CGFloat(x) * sp, y: CGFloat(y) * sp)
    }

    private static func glyphPath(_ code: UInt16, x: Double, y: Double, sp: CGFloat) -> Path {
        let outline = MusicFont.outline(code)
        let unit: CGFloat = sp / 250
        let move = CGAffineTransform(translationX: CGFloat(x) * sp, y: CGFloat(y) * sp).scaledBy(x: unit, y: unit)
        return outline.applying(move)
    }

    /// The notation of one system. Notes belonging to `highlight` are drawn in the accent colour.
    static func paintNotation(_ system: ScoreSystem, in context: GraphicsContext, sp: CGFloat, skin: ScoreSkin,
                              highlight: Set<ScoreRef>) {
        let chalk = skin.finish == .chalk
        for item in system.items where item.role == .staff {
            paint(item, in: context, sp: sp, color: skin.staff, chalk: chalk)
        }
        for item in system.items where item.role != .staff {
            var color = item.role == .soft ? skin.soft : skin.ink
            if let ref = item.ref, highlight.contains(ref) { color = skin.accent }
            paint(item, in: context, sp: sp, color: color, chalk: chalk)
        }
    }

    private static func paint(_ item: ScoreItem, in context: GraphicsContext, sp: CGFloat, color: Color, chalk: Bool) {
        switch item.kind {
        case .glyph:
            context.fill(glyphPath(item.code, x: item.x, y: item.y, sp: sp), with: .color(color))

        case .line:
            let a = point(item.x, item.y, sp)
            let b = point(item.x2, item.y2, sp)
            let width: CGFloat = max(0.5, CGFloat(item.thick) * sp)
            if chalk && item.role == .staff {
                context.stroke(chalkLine(from: a, to: b, width: width), with: .color(color),
                               style: StrokeStyle(lineWidth: width * 1.15, lineCap: .round, lineJoin: .round))
            } else {
                var path = Path()
                path.move(to: a)
                path.addLine(to: b)
                context.stroke(path, with: .color(color), lineWidth: width)
            }

        case .barline:
            var path = Path()
            path.move(to: point(item.x, item.y, sp))
            path.addLine(to: point(item.x, item.y2, sp))
            context.stroke(path, with: .color(color), lineWidth: max(0.6, CGFloat(item.thick) * sp))

        case .bracket:
            var path = Path()
            path.move(to: point(item.x, item.y - 0.2, sp))
            path.addLine(to: point(item.x, item.y2 + 0.2, sp))
            context.stroke(path, with: .color(color), lineWidth: max(1, CGFloat(item.thick) * sp))
            context.fill(glyphPath(ScoreGlyph.bracketTop, x: item.x - 0.25, y: item.y - 0.2, sp: sp), with: .color(color))
            context.fill(glyphPath(ScoreGlyph.bracketBottom, x: item.x - 0.25, y: item.y2 + 0.2, sp: sp), with: .color(color))

        case .beam:
            var path = Path()
            path.move(to: point(item.x, item.y, sp))
            path.addLine(to: point(item.x2, item.y2, sp))
            path.addLine(to: point(item.x2, item.y2 + item.thick, sp))
            path.addLine(to: point(item.x, item.y + item.thick, sp))
            path.closeSubpath()
            context.fill(path, with: .color(color))

        case .curve:
            let across: Double = item.x2 - item.x
            let bulge: Double = item.bulge
            let sign: Double = bulge >= 0 ? 1 : -1
            let outer: Double = bulge / 0.75
            let inner: Double = (abs(bulge) - 0.22) / 0.75 * sign
            var path = Path()
            path.move(to: point(item.x, item.y, sp))
            path.addCurve(to: point(item.x2, item.y2, sp),
                          control1: point(item.x + across * 0.25, item.y + outer, sp),
                          control2: point(item.x2 - across * 0.25, item.y2 + outer, sp))
            path.addCurve(to: point(item.x, item.y, sp),
                          control1: point(item.x2 - across * 0.25, item.y2 + inner, sp),
                          control2: point(item.x + across * 0.25, item.y + inner, sp))
            path.closeSubpath()
            context.fill(path, with: .color(color))

        case .text:
            let font = Font.system(size: CGFloat(item.size) * sp, design: .serif).italic()
            let text = Text(item.text).font(font).foregroundColor(color)
            context.draw(text, at: point(item.x, item.y, sp), anchor: UnitPoint(x: 0, y: 0.8))
        }
    }

    /// A staff line drawn the way chalk goes down on a board: a little uneven.
    private static func chalkLine(from a: CGPoint, to b: CGPoint, width: CGFloat) -> Path {
        var path = Path()
        let length: CGFloat = hypot(b.x - a.x, b.y - a.y)
        let steps: Int = max(2, Int(length / 9))
        let seed: Int = Int(a.y.rounded())
        for step in 0...steps {
            let t: CGFloat = CGFloat(step) / CGFloat(steps)
            let x: CGFloat = a.x + (b.x - a.x) * t
            let drift: CGFloat = CGFloat(wobble(step, seed)) * width * 0.4
            let y: CGFloat = a.y + (b.y - a.y) * t + drift
            if step == 0 {
                path.move(to: CGPoint(x: x, y: y))
            } else {
                path.addLine(to: CGPoint(x: x, y: y))
            }
        }
        return path
    }

    // MARK: Laid behind the notation

    /// The selection, the cursor and the playhead, drawn behind the notes.
    static func paintUnderlay(_ system: ScoreSystem, in context: GraphicsContext, sp: CGFloat, skin: ScoreSkin,
                              selection: ScoreSelection?, caret: (part: Int, spot: ScoreSpot)?, playhead: ScoreSpot?) {
        if let selection, system.staffTops.indices.contains(selection.part) {
            let boxes = system.events.filter {
                $0.ref.part == selection.part && $0.start >= selection.from && $0.start < selection.to
            }
            if let first = boxes.first {
                var left: Double = first.x
                var right: Double = first.x2
                var top: Double = first.y0
                var bottom: Double = first.y1
                for box in boxes {
                    left = min(left, box.x)
                    right = max(right, box.x2)
                    top = min(top, box.y0)
                    bottom = max(bottom, box.y1)
                }
                let staffTop: Double = system.staffTops[selection.part]
                top = min(top, staffTop - 0.8)
                bottom = max(bottom, staffTop + 4.8)
                let rect = CGRect(x: CGFloat(left - 0.5) * sp, y: CGFloat(top) * sp,
                                  width: CGFloat(right - left + 1.0) * sp, height: CGFloat(bottom - top) * sp)
                context.fill(Path(roundedRect: rect, cornerRadius: 0.6 * sp, style: .continuous), with: .color(skin.wash))
            }
        }

        if let caret, system.staffTops.indices.contains(caret.part),
           let x = system.x(measure: caret.spot.measure, tick: caret.spot.tick) {
            let top: Double = system.staffTops[caret.part]
            var line = Path()
            line.move(to: point(x - 0.55, top - 0.9, sp))
            line.addLine(to: point(x - 0.55, top + 4.9, sp))
            context.stroke(line, with: .color(skin.accent),
                           style: StrokeStyle(lineWidth: max(2, 0.3 * sp), lineCap: .round))
        }

        if let playhead, let x = system.x(measure: playhead.measure, tick: playhead.tick),
           let firstTop = system.staffTops.first, let lastTop = system.staffTops.last {
            var line = Path()
            line.move(to: point(x - 0.4, firstTop - 1.4, sp))
            line.addLine(to: point(x - 0.4, lastTop + 5.4, sp))
            context.stroke(line, with: .color(skin.playhead),
                           style: StrokeStyle(lineWidth: max(2, 0.26 * sp), lineCap: .round))
        }
    }
}

// MARK: - Views

/// The notation of one system. SwiftUI skips redrawing it unless something that shows has changed.
struct SystemNotation: View, Equatable {
    let system: ScoreSystem
    let revision: Int
    let sp: CGFloat
    let skin: ScoreSkin
    let highlight: Set<ScoreRef>

    static func == (a: SystemNotation, b: SystemNotation) -> Bool {
        a.revision == b.revision && a.system.index == b.system.index && a.system.width == b.system.width
            && a.sp == b.sp && a.skin == b.skin && a.highlight == b.highlight
    }

    var body: some View {
        Canvas { context, _ in
            ScoreDrawing.paintNotation(system, in: context, sp: sp, skin: skin, highlight: highlight)
        }
        .frame(width: CGFloat(system.width) * sp, height: CGFloat(system.height) * sp)
    }
}

/// What sits behind the notes: the selection, the cursor and the playhead.
struct SystemUnderlay: View {
    let system: ScoreSystem
    let sp: CGFloat
    let skin: ScoreSkin
    let selection: ScoreSelection?
    let caret: (part: Int, spot: ScoreSpot)?
    let playing: Bool
    let playhead: () -> ScoreSpot?

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !playing)) { _ in
            let spot: ScoreSpot? = playing ? playhead() : nil
            Canvas { context, _ in
                ScoreDrawing.paintUnderlay(system, in: context, sp: sp, skin: skin,
                                           selection: selection, caret: caret, playhead: spot)
            }
        }
        .frame(width: CGFloat(system.width) * sp, height: CGFloat(system.height) * sp)
    }
}

/// A small picture of a score's first bars, for the shelf.
struct ScoreThumbnail: View {
    let score: Score
    let skin: ScoreSkin
    let look: Look
    /// A fixed width, or nil to fill the room on offer.
    var width: CGFloat? = 132
    var height: CGFloat = 64

    var body: some View {
        Canvas { context, size in
            ScoreDrawing.paintPaper(context, size: size, skin: skin, look: look, compact: true)
            let sp: CGFloat = 2.5
            var trimmed = score
            for p in trimmed.parts.indices {
                trimmed.parts[p].measures = Array(trimmed.parts[p].measures.prefix(3))
            }
            for p in trimmed.parts.indices { trimmed.cleanTies(part: p) }
            let widthSp = Double((size.width - 12) / sp)
            guard let system = ScoreLayout.systems(for: trimmed, width: widthSp, showTime: true).first else { return }
            let drawing = CGFloat(system.height) * sp
            let room = size.height - 6
            var shown = context
            shown.clip(to: Path(CGRect(x: 3, y: 2, width: size.width - 6, height: size.height - 4)))
            shown.translateBy(x: 6, y: 3 + max(0, (room - drawing) / 2))
            ScoreDrawing.paintNotation(system, in: shown, sp: sp, skin: skin, highlight: [])
        }
        .frame(width: width, height: height)
        .frame(maxWidth: width == nil ? .infinity : nil)
        .accessibilityHidden(true)
    }
}
