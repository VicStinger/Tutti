import SwiftUI

/// Carries the disc's rotation from one frame to the next.
final class StrobeMotion {
    private var last: Date?
    private(set) var phase = 0.0
    /// The cents value, eased so the pointer glides.
    private(set) var needle = 0.0

    func advance(to date: Date, cents: Double?) {
        let dt = last.map { min(0.05, max(0, date.timeIntervalSince($0))) } ?? 0
        last = date
        guard let cents else {
            needle *= exp(-dt / 0.35)
            return
        }
        let target = max(-50, min(50, cents))
        needle += (target - needle) * (needle == 0 ? 1 : 1 - exp(-dt / 0.07))
        phase += needle * 0.045 * dt
    }
}

/// A strobe tuner: the bands turn clockwise when the note is sharp,
/// anticlockwise when flat, and stand still when it is in tune.
struct StrobeDisc: View {
    let cents: Double?
    let inTune: Bool

    @State var motion = StrobeMotion()
    @Environment(\.accessibilityReduceMotion) var reduceMotion

    var body: some View {
        let look = Theme.look
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                motion.advance(to: timeline.date, cents: cents)
                let state = DiscState(turn: reduceMotion ? 0 : motion.phase,
                                      needle: motion.needle,
                                      active: cents != nil,
                                      inTune: inTune)
                DiscArt.paint(look, context, size: size, state: state)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(spoken)
    }

    private var spoken: String {
        guard let cents else { return "Tuner, waiting for a note" }
        if inTune { return "In tune" }
        return "\(Int(abs(cents).rounded())) cents \(cents < 0 ? "flat" : "sharp")"
    }
}

/// One frame of the disc.
struct DiscState {
    /// How far the bands have turned, in radians.
    var turn: Double
    /// Where the pointer sits, in cents.
    var needle: Double
    var active: Bool
    var inTune: Bool
}

/// Draws the disc in each theme's own way: lamp blocks, engraver's hatching,
/// drill dots, chalk, fine red arcs or two-tone school colours.
enum DiscArt {
    private struct Ring {
        let inner: Double
        let outer: Double
        let bands: Int
    }

    /// Each ring has twice as many bands as the one inside it.
    private static let rings: [Ring] = [
        Ring(inner: 0.505, outer: 0.585, bands: 6),
        Ring(inner: 0.598, outer: 0.678, bands: 12),
        Ring(inner: 0.691, outer: 0.771, bands: 24),
        Ring(inner: 0.784, outer: 0.852, bands: 48),
    ]

    static func paint(_ look: Look, _ context: GraphicsContext, size: CGSize, state: DiscState) {
        let centre = CGPoint(x: size.width / 2, y: size.height / 2)
        let radius = Double(min(size.width, size.height)) / 2
        let lamp = state.inTune ? look.inTune : look.accent

        if state.inTune {
            context.fill(Path.circle(center: centre, radius: radius),
                         with: .radialGradient(
                            Gradient(colors: [look.inTune.opacity(0.5), look.inTune.opacity(0)]),
                            center: centre, startRadius: radius * 0.8, endRadius: radius))
        }

        context.fill(Path.circle(center: centre, radius: radius * 0.875), with: .color(look.well))

        for (index, ring) in rings.enumerated() {
            // The outer rings smear away as the note drifts further off.
            let smear: Double = min(1, abs(state.needle) / 30) * Double(index) / 3
            let strength: Double = state.active ? 0.95 - 0.6 * smear : 0.16
            paintRing(look, context, centre: centre, radius: radius, index: index, ring: ring,
                      turn: state.turn, colour: lamp, strength: strength, inTune: state.inTune)
        }

        paintRim(look, context, size: size, centre: centre, radius: radius)
        paintHub(look, context, centre: centre, radius: radius, lamp: lamp, inTune: state.inTune)
        paintScale(look, context, centre: centre, radius: radius, state: state)
    }

    private static func polar(_ centre: CGPoint, _ distance: Double, _ angle: Double) -> CGPoint {
        CGPoint(x: Double(centre.x) + distance * cos(angle),
                y: Double(centre.y) + distance * sin(angle))
    }

    private static func sector(_ centre: CGPoint, _ inner: Double, _ outer: Double,
                               _ start: Double, _ end: Double) -> Path {
        var path = Path()
        path.addArc(center: centre, radius: outer,
                    startAngle: .radians(start), endAngle: .radians(end), clockwise: false)
        path.addArc(center: centre, radius: inner,
                    startAngle: .radians(end), endAngle: .radians(start), clockwise: true)
        path.closeSubpath()
        return path
    }

    private static func paintRing(_ look: Look, _ context: GraphicsContext, centre: CGPoint, radius: Double,
                                  index: Int, ring: Ring, turn: Double, colour: Color, strength: Double,
                                  inTune: Bool) {
        if let flair = look.flair {
            paintSeasonalRing(flair, context, centre: centre, radius: radius, index: index, ring: ring,
                              turn: turn, colour: colour, strength: strength, inTune: inTune)
            return
        }

        let period: Double = 2 * Double.pi / Double(ring.bands)
        let half: Double = period / 2
        let inner: Double = radius * ring.inner
        let outer: Double = radius * ring.outer
        let starts: [Double] = (0..<ring.bands).map { band -> Double in
            turn - Double.pi / 2 + Double(band) * period
        }

        switch look.id {
        case .hall:
            var bands = Path()
            for start in starts {
                bands.addPath(sector(centre, inner, outer, start, start + half))
            }
            context.fill(bands, with: .color(colour.opacity(strength)))

        case .school:
            var lit = Path()
            var rest = Path()
            for start in starts {
                lit.addPath(sector(centre, inner, outer, start, start + half))
                rest.addPath(sector(centre, inner, outer, start + half, start + period))
            }
            // The first school colour fills the gaps, unless it matches the second.
            let distinct = look.palette.trim.contrast(with: look.palette.accent) > 1.8
            let other = distinct ? look.trim.opacity(strength * 0.8) : Color.white.opacity(strength * 0.16)
            context.fill(rest, with: .color(other))
            context.fill(lit, with: .color(colour.opacity(strength)))

        case .sheet:
            // Engraver's hatching.
            var hatch = Path()
            let step: Double = 3.2 / ((inner + outer) / 2)
            for start in starts {
                var angle = start
                while angle <= start + half {
                    hatch.move(to: polar(centre, inner + 1, angle))
                    hatch.addLine(to: polar(centre, outer - 1, angle))
                    angle += step
                }
            }
            context.stroke(hatch, with: .color(colour.opacity(strength)), lineWidth: 1.4)
            context.stroke(Path.circle(center: centre, radius: inner),
                           with: .color(look.text.opacity(0.2)), lineWidth: 0.6)

        case .stadium:
            // Marching drill: dots that file round the ring.
            let dot: Double = (outer - inner) * 0.8
            let middle: Double = (inner + outer) / 2
            let fits: Double = half * middle / (dot * 1.15)
            let count = max(1, Int(fits))
            var lit = Path()
            var dim = Path()
            for start in starts {
                for k in 0..<(count * 2) {
                    let angle: Double = start + (Double(k) + 0.5) * half / Double(count)
                    let point = polar(centre, middle, angle)
                    let rect = CGRect(x: Double(point.x) - dot / 2, y: Double(point.y) - dot / 2,
                                      width: dot, height: dot)
                    if k < count {
                        lit.addEllipse(in: rect)
                    } else {
                        dim.addEllipse(in: rect)
                    }
                }
            }
            context.fill(dim, with: .color(Color.white.opacity(0.09)))
            context.fill(lit, with: .color(colour.opacity(strength)))

        case .chalk:
            // The wobble belongs to the band, so it turns with it.
            var fills = Path()
            var strokes = Path()
            let rough: Double = radius * 0.007
            for (band, start) in starts.enumerated() {
                let seed = index * 97 + band
                var shape = Path()
                for k in 0...5 {
                    let angle: Double = start + half * Double(k) / 5
                    let point = polar(centre, outer + wobble(k, seed) * rough, angle)
                    if k == 0 {
                        shape.move(to: point)
                    } else {
                        shape.addLine(to: point)
                    }
                }
                for k in 0...5 {
                    let angle: Double = start + half - half * Double(k) / 5
                    shape.addLine(to: polar(centre, inner + wobble(k + 31, seed) * rough, angle))
                }
                shape.closeSubpath()
                fills.addPath(shape)
                for k in 0..<3 {
                    let angle: Double = start + half * (0.2 + 0.3 * Double(k))
                    strokes.move(to: polar(centre, inner + 2, angle + wobble(k, seed) * 0.012))
                    strokes.addLine(to: polar(centre, outer - 2, angle - wobble(k + 5, seed) * 0.012))
                }
            }
            context.fill(fills, with: .color(colour.opacity(strength * 0.65)))
            context.stroke(strokes, with: .color(colour.opacity(strength)), lineWidth: 0.9)

        case .pit:
            var arcs = Path()
            let depths: [Double] = [0.3, 0.7]
            for start in starts {
                for depth in depths {
                    var arc = Path()
                    arc.addArc(center: centre, radius: inner + (outer - inner) * depth,
                               startAngle: .radians(start), endAngle: .radians(start + half), clockwise: false)
                    arcs.addPath(arc)
                }
            }
            context.stroke(arcs, with: .color(colour.opacity(strength)), lineWidth: 2.4)

        default:
            break
        }
    }

    private static func paintRim(_ look: Look, _ context: GraphicsContext, size: CGSize,
                                 centre: CGPoint, radius: Double) {
        let edge: Double = radius * 0.875
        let rim = Path.circle(center: centre, radius: edge)
        let outside = Path.circle(center: centre, radius: edge + radius * 0.018)

        switch look.id {
        case .hall:
            context.stroke(rim,
                           with: .linearGradient(
                            Gradient(colors: [look.accentLight, look.accentDeep, look.accent]),
                            startPoint: .zero, endPoint: CGPoint(x: size.width, y: size.height)),
                           lineWidth: radius * 0.022)
        case .sheet:
            context.stroke(rim, with: .color(look.text), lineWidth: 1.8)
            context.stroke(outside, with: .color(look.text.opacity(0.6)), lineWidth: 0.7)
        case .stadium:
            context.stroke(rim, with: .color(Color.white), lineWidth: radius * 0.018)
            context.stroke(outside, with: .color(look.accent), lineWidth: radius * 0.012)
        case .chalk:
            context.stroke(Sketch.circle(center: centre, radius: edge, seed: 3, amount: radius * 0.006),
                           with: .color(look.text.opacity(0.85)), lineWidth: 2)
            context.stroke(Sketch.circle(center: centre, radius: edge + radius * 0.012, seed: 11,
                                         amount: radius * 0.008),
                           with: .color(look.text.opacity(0.4)), lineWidth: 1)
        case .pit:
            context.stroke(rim, with: .color(look.accentDeep), lineWidth: 1)
        case .school:
            context.stroke(rim, with: .color(look.accent), lineWidth: radius * 0.028)
            context.stroke(rim, with: .color(Color.white), lineWidth: radius * 0.008)
        default:
            if let flair = look.flair {
                paintSeasonalRim(look, flair, context, centre: centre, radius: radius)
            }
        }
    }

    private static func paintHub(_ look: Look, _ context: GraphicsContext, centre: CGPoint, radius: Double,
                                 lamp: Color, inTune: Bool) {
        let size: Double = radius * 0.482
        let hub: Path
        if look.id == .chalk {
            hub = Sketch.circle(center: centre, radius: size, seed: 5, amount: radius * 0.005)
        } else {
            hub = Path.circle(center: centre, radius: size)
        }
        let width: CGFloat
        switch look.id {
        case .school: width = 4
        case .pit: width = 1
        default: width = 2
        }
        context.fill(hub, with: .color(look.well))
        context.stroke(hub, with: .color(lamp.opacity(inTune ? 1 : 0.55)), lineWidth: width)
        if look.id == .sheet {
            context.stroke(Path.circle(center: centre, radius: size - 4),
                           with: .color(look.text.opacity(0.35)), lineWidth: 0.7)
        }
    }

    /// The cents arc across the top: flat to the left, sharp to the right.
    private static func paintScale(_ look: Look, _ context: GraphicsContext, centre: CGPoint, radius: Double,
                                   state: DiscState) {
        func angle(_ value: Double) -> Double {
            -Double.pi / 2 + value / 50 * Double.pi / 3
        }
        func point(_ value: Double, _ distance: Double) -> CGPoint {
            polar(centre, distance, angle(value))
        }

        for value in stride(from: -50, through: 50, by: 5) {
            let major = value % 25 == 0
            var tick = Path()
            tick.move(to: point(Double(value), radius * (major ? 0.908 : 0.922)))
            tick.addLine(to: point(Double(value), radius * (major ? 0.985 : 0.966)))
            let colour = value == 0 ? look.inTune : look.text.opacity(major ? 0.7 : 0.35)
            context.stroke(tick, with: .color(colour),
                           style: StrokeStyle(lineWidth: major ? 2.5 : 1.5, lineCap: .round))
        }

        let symbol = Font.system(size: radius * 0.11, weight: .semibold)
        context.draw(Text("♭").font(symbol).foregroundColor(look.flat), at: point(-58, radius * 0.945))
        context.draw(Text("♯").font(symbol).foregroundColor(look.sharp), at: point(58, radius * 0.945))

        guard state.active else { return }
        let colour = state.inTune ? look.inTune : (state.needle < 0 ? look.flat : look.sharp)
        let here = point(state.needle, radius * 0.945)
        let size: Double = radius * 0.042

        switch look.id {
        case .hall:
            var glow = context
            glow.addFilter(.shadow(color: colour, radius: 9))
            glow.fill(Path.circle(center: here, radius: size), with: .color(colour))
        case .sheet:
            // A pencilled arrow.
            var arrow = Path()
            arrow.move(to: point(state.needle, radius * 0.896))
            arrow.addLine(to: point(state.needle - 2.6, radius * 0.995))
            arrow.addLine(to: point(state.needle + 2.6, radius * 0.995))
            arrow.closeSubpath()
            context.fill(arrow, with: .color(colour))
        case .stadium:
            // A football.
            let long: Double = size * 2
            let short: Double = size * 1.15
            var ball = Path()
            ball.move(to: CGPoint(x: -long, y: 0))
            ball.addQuadCurve(to: CGPoint(x: long, y: 0), control: CGPoint(x: 0, y: -short * 2))
            ball.addQuadCurve(to: CGPoint(x: -long, y: 0), control: CGPoint(x: 0, y: short * 2))
            var laces = Path()
            laces.move(to: CGPoint(x: -long * 0.35, y: 0))
            laces.addLine(to: CGPoint(x: long * 0.35, y: 0))
            for k in -1...1 {
                let x: Double = Double(k) * long * 0.22
                laces.move(to: CGPoint(x: x, y: -short * 0.3))
                laces.addLine(to: CGPoint(x: x, y: short * 0.3))
            }
            let lean: Double = angle(state.needle) + Double.pi / 2
            let place = CGAffineTransform(translationX: here.x, y: here.y).rotated(by: lean)
            context.fill(ball.applying(place), with: .color(colour))
            context.stroke(laces.applying(place), with: .color(Color.black.opacity(0.65)), lineWidth: 1.2)
        case .chalk:
            context.stroke(Sketch.circle(center: here, radius: size * 1.25, seed: 9, amount: 1),
                           with: .color(colour), lineWidth: 2)
            context.fill(Path.circle(center: here, radius: size * 0.55), with: .color(colour))
        case .pit:
            context.fill(Path.circle(center: here, radius: size * 0.85), with: .color(colour))
        case .school:
            context.fill(Path.circle(center: here, radius: size * 1.25), with: .color(Color.white))
            context.fill(Path.circle(center: here, radius: size * 0.85), with: .color(colour))
        default:
            // The theme's own picture, standing on the scale.
            if let flair = look.flair {
                context.fill(Path.circle(center: here, radius: radius * 0.07), with: .color(look.well.opacity(0.9)))
                context.stamp(flair.emblem, at: here, size: radius * 0.15,
                              turn: angle(state.needle) + Double.pi / 2,
                              colour: colour, detail: look.well.opacity(0.7))
            }
        }
    }

    // MARK: Seasonal dials

    /// A ring in a seasonal theme. The lit half of each band is the lamp colour and the other half is the
    /// theme's second colour. On the two inner rings the other half carries the theme's own picture.
    private static func paintSeasonalRing(_ flair: Flair, _ context: GraphicsContext, centre: CGPoint,
                                          radius: Double, index: Int, ring: Ring, turn: Double,
                                          colour: Color, strength: Double, inTune: Bool) {
        let period: Double = 2 * Double.pi / Double(ring.bands)
        let half: Double = period / 2
        let inner: Double = radius * ring.inner
        let outer: Double = radius * ring.outer
        let middle: Double = (inner + outer) / 2
        let thick: Double = outer - inner
        let pictures: Bool = index < 2
        // The second colour fades once the note is in tune, so the lamp colour stands alone.
        let other: Color = inTune ? colour.opacity(0.3) : flair.gaps
        var starts: [Double] = []
        for band in 0..<ring.bands {
            starts.append(turn - Double.pi / 2 + Double(band) * period)
        }

        switch flair.bands {
        case .stripes:
            var lit = Path()
            var rest = Path()
            for start in starts {
                lit.addPath(sector(centre, inner, outer, start, start + half))
                rest.addPath(sector(centre, inner, outer, start + half, start + period))
            }
            context.fill(rest, with: .color(other.opacity(strength * 0.9)))
            context.fill(lit, with: .color(colour.opacity(strength)))
            if pictures {
                for start in starts {
                    let angle: Double = start + half * 1.5
                    context.stamp(flair.emblem, at: polar(centre, middle, angle), size: thick * 0.85,
                                  turn: angle + Double.pi / 2, colour: colour.opacity(strength))
                }
            }

        case .pills:
            let bar: Double = min(thick * 0.78, half * middle * 0.86)
            let cap: Double = bar / 2 / middle
            let reach: Double = max(0.002, half / 2 - cap - half * 0.06)
            var lit = Path()
            var rest = Path()
            for start in starts {
                var first = Path()
                first.addArc(center: centre, radius: middle,
                             startAngle: .radians(start + half / 2 - reach),
                             endAngle: .radians(start + half / 2 + reach), clockwise: false)
                lit.addPath(first)
                var second = Path()
                second.addArc(center: centre, radius: middle,
                              startAngle: .radians(start + half * 1.5 - reach),
                              endAngle: .radians(start + half * 1.5 + reach), clockwise: false)
                rest.addPath(second)
            }
            let round = StrokeStyle(lineWidth: bar, lineCap: .round)
            context.stroke(lit, with: .color(colour.opacity(strength)), style: round)
            if !pictures {
                context.stroke(rest, with: .color(other.opacity(strength * 0.7)), style: round)
            }

        case .beads:
            let dot: Double = thick * 0.8
            let fits: Double = half * middle / (dot * 1.15)
            let count = max(1, Int(fits))
            var lit = Path()
            var rest = Path()
            for start in starts {
                for k in 0..<(count * 2) {
                    let angle: Double = start + (Double(k) + 0.5) * half / Double(count)
                    let point = polar(centre, middle, angle)
                    let box = CGRect(x: Double(point.x) - dot / 2, y: Double(point.y) - dot / 2,
                                     width: dot, height: dot)
                    if k < count {
                        lit.addEllipse(in: box)
                    } else {
                        rest.addEllipse(in: box)
                    }
                }
            }
            context.fill(lit, with: .color(colour.opacity(strength)))
            if !pictures {
                context.fill(rest, with: .color(other.opacity(strength * 0.7)))
            }

        case .arcs:
            let depths: [Double] = [0.15, 0.5, 0.85]
            var lit = Path()
            var rest = Path()
            for start in starts {
                for depth in depths {
                    var arc = Path()
                    arc.addArc(center: centre, radius: inner + thick * depth,
                               startAngle: .radians(start), endAngle: .radians(start + half), clockwise: false)
                    lit.addPath(arc)
                }
                var low = Path()
                low.addArc(center: centre, radius: middle,
                           startAngle: .radians(start + half), endAngle: .radians(start + period), clockwise: false)
                rest.addPath(low)
            }
            context.stroke(lit, with: .color(colour.opacity(strength)), lineWidth: 1.8)
            if !pictures {
                context.stroke(rest, with: .color(other.opacity(strength * 0.8)), lineWidth: 1.2)
            }
        }

        // The theme's own picture, one to a band, going round with the rest.
        if pictures && flair.bands != .stripes {
            for start in starts {
                let angle: Double = start + half * 1.5
                context.stamp(flair.emblem, at: polar(centre, middle, angle), size: thick * 1.15,
                              turn: angle + Double.pi / 2, colour: other.opacity(strength))
            }
        }
    }

    /// The edge of a seasonal dial: a glowing line, two lines, or a string of beads.
    private static func paintSeasonalRim(_ look: Look, _ flair: Flair, _ context: GraphicsContext,
                                         centre: CGPoint, radius: Double) {
        let edge: Double = radius * 0.875
        let rim = Path.circle(center: centre, radius: edge)
        let first: Color = flair.rimColours.first ?? look.accent
        let second: Color = flair.rimColours.count > 1 ? flair.rimColours[1] : first

        switch flair.rim {
        case .glow:
            var lit = context
            lit.addFilter(.shadow(color: second.opacity(0.9), radius: radius * 0.05))
            lit.stroke(rim, with: .color(first), lineWidth: radius * 0.016)
        case .double:
            context.stroke(rim, with: .color(first), lineWidth: radius * 0.02)
            context.stroke(Path.circle(center: centre, radius: edge + radius * 0.02),
                           with: .color(second), lineWidth: radius * 0.01)
        case .beads:
            context.stroke(rim, with: .color(first.opacity(0.6)), lineWidth: radius * 0.008)
            let colours: [Color] = flair.rimColours
            let pictures: Bool = flair.rimBead != nil
            let count: Int = pictures ? 26 : 42
            let size: Double = radius * (pictures ? 0.075 : 0.05)
            for k in 0..<count {
                let angle: Double = Double(k) / Double(count) * 2 * Double.pi - Double.pi / 2
                let spot = polar(centre, edge, angle)
                let ink: Color = colours[k % colours.count]
                if let bead = flair.rimBead {
                    context.stamp(bead, at: spot, size: size, turn: angle + Double.pi / 2, colour: ink)
                } else {
                    context.fill(Path.circle(center: spot, radius: size / 2), with: .color(ink))
                }
            }
        }
    }
}
