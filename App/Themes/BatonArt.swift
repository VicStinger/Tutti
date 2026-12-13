import SwiftUI

/// The conducting pattern in each theme's hand: a corked baton, a red-and-blue
/// pencil, a drum major's mace, a stick of chalk, a light baton or a taped stick.
enum BatonArt {
    /// The whole bar, faintly, so you can see where it is going.
    static func route(_ look: Look, _ context: GraphicsContext, points: [CGPoint]) {
        var path = Path()
        for (index, point) in points.enumerated() {
            var next = point
            if look.id == .chalk {
                next.x += CGFloat(wobble(index / 3, 1))
                next.y += CGFloat(wobble(index / 3, 2))
            }
            if index == 0 {
                path.move(to: next)
            } else {
                path.addLine(to: next)
            }
        }

        if let flair = look.flair {
            SeasonalBatons.route(flair, context, path: path)
            return
        }

        let colour: Color
        let style: StrokeStyle
        switch look.id {
        case .hall:
            colour = look.text.opacity(0.16)
            style = StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: [2, 6])
        case .sheet:
            colour = look.text.opacity(0.45)
            style = StrokeStyle(lineWidth: 1.6, lineCap: .round, dash: [1, 5])
        case .stadium:
            colour = Color.white.opacity(0.45)
            style = StrokeStyle(lineWidth: 2, dash: [10, 7])
        case .chalk:
            colour = look.text.opacity(0.4)
            style = StrokeStyle(lineWidth: 2.2, lineCap: .round, dash: [9, 7])
        case .pit:
            colour = look.accent.opacity(0.28)
            style = StrokeStyle(lineWidth: 1)
        case .school:
            colour = look.accent.opacity(0.45)
            style = StrokeStyle(lineWidth: 2, lineCap: .round, dash: [3, 7])
        default:
            // The seasonal themes were drawn above.
            colour = look.accent.opacity(0.3)
            style = StrokeStyle(lineWidth: 2, lineCap: .round, dash: [2, 6])
        }
        context.stroke(path, with: .color(colour), style: style)
    }

    static func marker(_ look: Look, _ context: GraphicsContext, centre: CGPoint, radius: Double,
                       number: Int, current: Bool) {
        let box = CGRect(x: Double(centre.x) - radius, y: Double(centre.y) - radius,
                         width: radius * 2, height: radius * 2)
        let shape = MarkerShape(kind: look.markerKind).path(in: box)
        context.fill(shape, with: .color(current ? look.accent : look.well.opacity(0.9)))
        context.stroke(shape, with: .color(look.markerStroke), lineWidth: look.markerWidth)
        // Some of the seasonal shapes are narrower, or heavier below, than a circle.
        let across: Double = radius * 1.05 * look.markerTextScale
        let label = Text("\(number)")
            .font(look.display(CGFloat(across), weight: .bold))
            .foregroundColor(current ? look.onAccent : look.text)
        let low = CGPoint(x: centre.x, y: centre.y + CGFloat(radius * 2 * look.markerTextShift))
        context.draw(label, at: low)
    }

    /// Where the tip has just been. `points[0]` is where it is now.
    static func trail(_ look: Look, _ context: GraphicsContext, points: [CGPoint]) {
        guard points.count > 1 else { return }
        if let flair = look.flair {
            SeasonalBatons.trail(flair, context, points: points)
            return
        }
        for k in 1..<points.count {
            let strength: Double = 1 - Double(k) / Double(points.count)
            var segment = Path()
            segment.move(to: points[k - 1])
            segment.addLine(to: points[k])

            switch look.id {
            case .hall:
                line(context, segment, look.accent.opacity(strength * 0.85), 1 + 9 * strength)
            case .sheet:
                // The blue pencil leaves a mark.
                line(context, segment, look.second.opacity(strength), 0.8 + 2.4 * strength)
            case .stadium:
                if k % 3 == 0 {
                    context.fill(Path.circle(center: points[k], radius: 1.5 + 4.5 * strength),
                                 with: .color(Color.white.opacity(strength)))
                }
            case .chalk:
                line(context, segment, look.text.opacity(strength * 0.65), 1 + 5 * strength)
                for grain in 0..<3 {
                    let spread: Double = 8 * (1 - strength * 0.5)
                    let speck = CGPoint(x: Double(points[k].x) + wobble(k, grain) * spread,
                                        y: Double(points[k].y) + wobble(k + 50, grain) * spread)
                    context.fill(Path.circle(center: speck, radius: 1.1),
                                 with: .color(look.text.opacity(strength * 0.8)))
                }
            case .pit:
                line(context, segment, look.accent.opacity(strength * 0.55), 1 + 3 * strength)
            case .school:
                line(context, segment, look.accent.opacity(strength * 0.9), 2 + 10 * strength)
                line(context, segment, Color.white.opacity(strength * 0.8), 3 * strength)
            default:
                break
            }
        }
    }

    private static func line(_ context: GraphicsContext, _ path: Path, _ colour: Color, _ width: Double) {
        context.stroke(path, with: .color(colour), style: StrokeStyle(lineWidth: width, lineCap: .round))
    }

    private static func glow(_ context: GraphicsContext, _ centre: CGPoint, _ radius: Double,
                             _ colour: Color, halo: Color) {
        var lit = context
        lit.addFilter(.shadow(color: halo, radius: 11))
        lit.fill(Path.circle(center: centre, radius: radius), with: .color(colour))
    }

    /// The baton, from the point that marks the beat back to the hand holding it.
    static func baton(_ look: Look, _ context: GraphicsContext, tip: CGPoint, grip: CGPoint) {
        let dx = Double(grip.x - tip.x)
        let dy = Double(grip.y - tip.y)
        let length: Double = max(1, (dx * dx + dy * dy).squareRoot())
        let ux: Double = dx / length
        let uy: Double = dy / length

        // A point `along` the stick from the tip and `across` to one side.
        func at(_ along: Double, _ across: Double) -> CGPoint {
            let x: Double = Double(tip.x) + ux * along - uy * across
            let y: Double = Double(tip.y) + uy * along + ux * across
            return CGPoint(x: x, y: y)
        }
        // A tapering piece of the stick.
        func piece(_ from: Double, _ to: Double, _ wideFrom: Double, _ wideTo: Double) -> Path {
            var path = Path()
            path.move(to: at(from, wideFrom))
            path.addLine(to: at(to, wideTo))
            path.addLine(to: at(to, -wideTo))
            path.addLine(to: at(from, -wideFrom))
            path.closeSubpath()
            return path
        }

        switch look.id {
        case .hall:
            context.fill(piece(0, length, 1, 3.2), with: .color(look.text))
            let turn = CGAffineTransform(rotationAngle: atan2(uy, ux))
                .concatenating(CGAffineTransform(translationX: grip.x, y: grip.y))
            let cork = Path(ellipseIn: CGRect(x: -13, y: -7.5, width: 26, height: 15)).applying(turn)
            context.fill(cork, with: .color(look.trim))
            glow(context, tip, 6.5, look.text, halo: look.accent)

        case .sheet:
            // A conductor's red-and-blue pencil, sharpened at the red end.
            let cone: Double = min(18, length * 0.2)
            let middle: Double = cone + (length - cone) / 2
            context.fill(piece(cone, middle, 5, 5), with: .color(look.trim))
            context.fill(piece(middle, length, 5, 5), with: .color(look.second))
            context.fill(piece(3, cone, 1.6, 5), with: .color(Color(hex: 0xD9B07C)))
            context.fill(piece(0, 5, 0.4, 2.2), with: .color(look.trim))
            var facet = Path()
            facet.move(to: at(cone, 1.7))
            facet.addLine(to: at(length, 1.7))
            context.stroke(facet, with: .color(Color.white.opacity(0.4)), lineWidth: 1)

        case .stadium:
            // A drum major's mace.
            let wrap: Double = max(12, length - 38)
            context.fill(piece(8, length, 2.2, 2.6), with: .color(look.second))
            context.fill(piece(wrap, length, 4.5, 4.5), with: .color(Color.white))
            var cord = Path()
            for k in 0..<6 {
                let along: Double = wrap + Double(k) * 6
                cord.move(to: at(along, -4.5))
                cord.addLine(to: at(along + 5, 4.5))
            }
            context.stroke(cord, with: .color(look.accentDeep), lineWidth: 1.8)
            context.fill(Path.circle(center: grip, radius: 6), with: .color(look.accent))
            context.fill(piece(9, 18, 5.5, 3), with: .color(look.accent))
            let shine = CGPoint(x: tip.x - 3.5, y: tip.y - 3.5)
            context.fill(Path.circle(center: tip, radius: 11),
                         with: .radialGradient(
                            Gradient(colors: [look.accentLight, look.accent, look.accentDeep]),
                            center: shine, startRadius: 0, endRadius: 15))

        case .chalk:
            // A long stick of chalk in a paper sleeve.
            var stick = Path()
            stick.move(to: at(3, 0))
            stick.addLine(to: at(length, 0))
            context.stroke(stick, with: .color(look.text), style: StrokeStyle(lineWidth: 8, lineCap: .round))
            var grain = Path()
            grain.move(to: at(6, 1.8))
            grain.addLine(to: at(length, 1.8))
            context.stroke(grain, with: .color(look.well.opacity(0.3)),
                           style: StrokeStyle(lineWidth: 1.2, dash: [5, 3]))
            context.fill(piece(max(8, length - 34), length, 4.6, 4.6), with: .color(look.accent))
            for k in 0..<9 {
                let speck = CGPoint(x: Double(tip.x) + wobble(k, 21) * 11,
                                    y: Double(tip.y) + wobble(k, 22) * 11)
                context.fill(Path.circle(center: speck, radius: 1.3), with: .color(look.text.opacity(0.75)))
            }

        case .pit:
            // A light baton.
            context.fill(piece(0, length, 0.9, 2), with: .color(look.accentDeep))
            context.fill(piece(max(8, length - 24), length, 3.5, 3.5), with: .color(look.trim))
            glow(context, tip, 5, look.accentLight, halo: look.accent)

        case .school:
            // A white stick with the grip taped in school colours.
            context.fill(piece(0, length, 1.2, 3.4), with: .color(Color.white))
            let band: Double = min(7, length / 8)
            for k in 0..<6 {
                let from: Double = length - Double(k + 1) * band
                let tape = k % 2 == 0 ? look.accent : look.trim
                context.fill(piece(from, from + band, 5.5, 5.5), with: .color(tape))
            }
            glow(context, tip, 7, look.accent, halo: look.accent)
            context.fill(Path.circle(center: tip, radius: 3), with: .color(Color.white))

        default:
            SeasonalBatons.baton(look, context, tip: tip, grip: grip)
        }
    }
}
