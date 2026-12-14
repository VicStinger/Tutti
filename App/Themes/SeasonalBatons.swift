import SwiftUI

/// A baton laid out along the line from its tip to the hand that holds it.
private struct Stick {
    let tip: CGPoint
    let grip: CGPoint
    let length: Double
    let ux: Double
    let uy: Double

    init(tip: CGPoint, grip: CGPoint) {
        self.tip = tip
        self.grip = grip
        let dx = Double(grip.x - tip.x)
        let dy = Double(grip.y - tip.y)
        let long: Double = max(1, (dx * dx + dy * dy).squareRoot())
        length = long
        ux = dx / long
        uy = dy / long
    }

    /// A point `along` the stick from the tip and `across` to one side.
    func at(_ along: Double, _ across: Double) -> CGPoint {
        let x: Double = Double(tip.x) + ux * along - uy * across
        let y: Double = Double(tip.y) + uy * along + ux * across
        return CGPoint(x: x, y: y)
    }

    /// A piece of the stick that tapers from one width to another.
    func piece(_ from: Double, _ to: Double, _ wideFrom: Double, _ wideTo: Double) -> Path {
        var path = Path()
        path.move(to: at(from, wideFrom))
        path.addLine(to: at(to, wideTo))
        path.addLine(to: at(to, -wideTo))
        path.addLine(to: at(from, -wideFrom))
        path.closeSubpath()
        return path
    }

    /// A straight line between two places on the stick.
    func line(_ from: Double, _ across: Double, _ to: Double, _ acrossTo: Double) -> Path {
        var path = Path()
        path.move(to: at(from, across))
        path.addLine(to: at(to, acrossTo))
        return path
    }

    /// A pointed leaf growing from a place on the stick, `angle` away from the direction of the hand.
    func blade(_ along: Double, _ across: Double, _ angle: Double, _ size: Double, _ fat: Double) -> Path {
        let dA: Double = cos(angle)
        let dC: Double = sin(angle)
        let nA: Double = -dC
        let nC: Double = dA
        let half: Double = size * 0.5
        let wide: Double = size * fat
        var path = Path()
        path.move(to: at(along, across))
        path.addQuadCurve(to: at(along + dA * size, across + dC * size),
                          control: at(along + dA * half + nA * wide, across + dC * half + nC * wide))
        path.addQuadCurve(to: at(along, across),
                          control: at(along + dA * half - nA * wide, across + dC * half - nC * wide))
        path.closeSubpath()
        return path
    }

    /// The turn that points the top of a picture the way `(dAlong, dAcross)` goes.
    func heading(_ dAlong: Double, _ dAcross: Double) -> Double {
        let vx: Double = ux * dAlong - uy * dAcross
        let vy: Double = uy * dAlong + ux * dAcross
        return atan2(vx, -vy)
    }

    /// The turn that stands a picture on the tip, its top pointing away from the hand.
    var aim: Double { heading(-1, 0) }
}

/// The seasonal batons, and the path and trail that go with them.
enum SeasonalBatons {
    /// The whole bar, faintly, so you can see where it is going.
    static func route(_ flair: Flair, _ context: GraphicsContext, path: Path) {
        context.stroke(path, with: .color(flair.route),
                       style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: flair.routeDash))
    }

    /// Where the tip has just been. `points[0]` is where it is now.
    static func trail(_ flair: Flair, _ context: GraphicsContext, points: [CGPoint]) {
        guard points.count > 1 else { return }
        for k in 1..<points.count {
            let strength: Double = 1 - Double(k) / Double(points.count)
            var segment = Path()
            segment.move(to: points[k - 1])
            segment.addLine(to: points[k])
            context.stroke(segment, with: .color(flair.trailColour.opacity(strength * 0.35)),
                           style: StrokeStyle(lineWidth: 1 + 2 * strength, lineCap: .round))
            if k % 3 == 0 {
                let turn: Double = flair.tumbles ? Double(k) * 0.9 : wobble(k, 3) * 0.5
                context.stamp(flair.trail, at: points[k], size: 4 + 13 * strength, turn: turn,
                              colour: flair.trailColour.opacity(strength))
            }
        }
    }

    /// The baton, from the point that marks the beat back to the hand holding it.
    static func baton(_ look: Look, _ context: GraphicsContext, tip: CGPoint, grip: CGPoint) {
        let stick = Stick(tip: tip, grip: grip)
        switch look.id {
        case .hall, .sheet, .stadium, .chalk, .pit, .school: break
        case .valentine: arrow(look, context, stick)
        case .stpatrick: wand(look, context, stick)
        case .easter: carrot(look, context, stick)
        case .july4: sparkler(look, context, stick)
        case .halloween: bone(look, context, stick)
        case .thanksgiving: turkeyFeather(look, context, stick)
        case .hanukkah: candle(look, context, stick)
        case .christmas: cane(look, context, stick)
        case .newyear: partyWand(look, context, stick)
        case .winter: icicle(look, context, stick)
        case .spring: stem(look, context, stick)
        case .summer: sunStick(look, context, stick)
        case .autumn: twig(look, context, stick)
        }
    }

    private static func glow(_ context: GraphicsContext, _ centre: CGPoint, _ radius: Double,
                             _ colour: Color, halo: Color) {
        var lit = context
        lit.addFilter(.shadow(color: halo, radius: 11))
        lit.fill(Path.circle(center: centre, radius: radius), with: .color(colour))
    }

    // MARK: Valentine's Day

    /// Cupid's arrow: a heart for a head and two feathers at the hand.
    private static func arrow(_ look: Look, _ context: GraphicsContext, _ stick: Stick) {
        let length: Double = stick.length
        context.stroke(stick.line(8, 0, length, 0), with: .color(look.accentDeep),
                       style: StrokeStyle(lineWidth: 2.6, lineCap: .round))

        let vanes: [(side: Double, colour: Color)] = [(1, look.accent), (-1, look.trim)]
        for vane in vanes {
            var feather = Path()
            feather.move(to: stick.at(length - 38, vane.side * 1.2))
            feather.addLine(to: stick.at(length - 30, vane.side * 8))
            feather.addLine(to: stick.at(length - 6, vane.side * 8))
            feather.addLine(to: stick.at(length - 14, vane.side * 1.2))
            feather.closeSubpath()
            context.fill(feather, with: .color(vane.colour))
        }
        context.fill(Path.circle(center: stick.at(length, 0), radius: 3), with: .color(look.accentDeep))

        // A heart for the head, its point going first.
        context.stamp(.heart, at: stick.at(9, 0), size: 19, turn: stick.aim + Double.pi,
                      colour: look.accent)
    }

    // MARK: St. Patrick's Day

    /// A green wand with a shamrock on top and gold at the hand.
    private static func wand(_ look: Look, _ context: GraphicsContext, _ stick: Stick) {
        let length: Double = stick.length
        context.fill(stick.piece(12, length, 1.6, 2.6), with: .color(look.accentDeep))
        context.fill(stick.piece(length - 30, length - 22, 3.4, 3.4), with: .color(look.trim))
        context.fill(stick.piece(length - 9, length, 3.6, 3.6), with: .color(look.trim))
        context.stamp(.shamrock, at: stick.at(11, 0), size: 28, turn: stick.aim, colour: look.accent)
    }

    // MARK: Easter

    /// A carrot, leaves at the hand.
    private static func carrot(_ look: Look, _ context: GraphicsContext, _ stick: Stick) {
        let length: Double = stick.length
        let body: Double = length * 0.84
        let orange = Color(hex: 0xF28C28)
        let dark = Color(hex: 0xC9650F)
        let green = Color(hex: 0x3FAE5A)

        let fans: [Double] = [-0.55, 0, 0.55]
        for angle in fans {
            context.fill(stick.blade(body - 3, 0, angle, 26, 0.3), with: .color(green))
        }
        context.fill(stick.piece(0, body, 0.8, 7.4), with: .color(orange))

        var ridges = Path()
        for k in 1..<6 {
            let along: Double = body * Double(k) / 6
            let wide: Double = 0.8 + 6.6 * along / body
            let side: Double = k % 2 == 0 ? 1 : -1
            ridges.move(to: stick.at(along, side * wide * 0.95))
            ridges.addLine(to: stick.at(along, side * wide * 0.3))
        }
        context.stroke(ridges, with: .color(dark), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
    }

    // MARK: Fourth of July

    /// A sparkler: a burning end, a wire, and a red, white and blue handle.
    private static func sparkler(_ look: Look, _ context: GraphicsContext, _ stick: Stick) {
        let length: Double = stick.length
        context.fill(stick.piece(0, length, 0.9, 0.9), with: .color(Color(hex: 0xC9CED6)))
        context.fill(stick.piece(4, length * 0.5, 2.2, 2.2), with: .color(Color(hex: 0x555A66)))

        let handle: [Color] = [look.accent, Color.white, look.second]
        for (k, colour) in handle.enumerated() {
            let from: Double = length - 18 + Double(k) * 6
            context.fill(stick.piece(from, from + 6, 3.2, 3.2), with: .color(colour))
        }

        let tip: CGPoint = stick.tip
        var rays = Path()
        for k in 0..<14 {
            let angle: Double = Double(k) / 14 * 2 * Double.pi + wobble(k, 5) * 0.2
            let far: Double = 10 + 11 * abs(wobble(k, 6))
            rays.move(to: CGPoint(x: Double(tip.x) + 4 * cos(angle), y: Double(tip.y) + 4 * sin(angle)))
            rays.addLine(to: CGPoint(x: Double(tip.x) + far * cos(angle), y: Double(tip.y) + far * sin(angle)))
        }
        context.stroke(rays, with: .color(Color(hex: 0xFFE9A8)),
                       style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
        glow(context, tip, 4, Color.white, halo: Color(hex: 0xFFC857))
        context.stamp(.sparkle, at: tip, size: 20, colour: Color.white)
    }

    // MARK: Halloween

    /// A bone, with a knuckle at each end.
    private static func bone(_ look: Look, _ context: GraphicsContext, _ stick: Stick) {
        let length: Double = stick.length
        let ivory = Color(hex: 0xF3EAD3)
        let shade = Color(hex: 0xCDBF9E)
        context.fill(stick.piece(6, length - 6, 3.4, 3.4), with: .color(ivory))
        let ends: [Double] = [5, length - 5]
        for end in ends {
            for side in [-1.0, 1.0] {
                context.fill(Path.circle(center: stick.at(end, side * 4.2), radius: 5.2), with: .color(ivory))
            }
        }
        context.stroke(stick.line(10, 1.5, length - 10, 1.5), with: .color(shade),
                       style: StrokeStyle(lineWidth: 1, lineCap: .round))
        glow(context, stick.at(5, 0), 3.5, ivory, halo: look.accent)
    }

    // MARK: Thanksgiving

    /// A turkey feather, banded in brown, copper and wheat, held by its quill.
    private static func turkeyFeather(_ look: Look, _ context: GraphicsContext, _ stick: Stick) {
        let length: Double = stick.length
        let vane: Double = max(30, length * 0.82)
        let wide: Double = 9

        // Half the width of the vane, `u` of the way from its tip to its base.
        func half(_ u: Double) -> Double {
            wide * pow(max(0.0, sin(Double.pi * pow(u, 0.72))), 0.85)
        }
        // The part of the vane between two points on it, as one outline.
        func slice(_ from: Double, _ to: Double) -> Path {
            var path = Path()
            let steps = 12
            for step in 0...steps {
                let u: Double = from + (to - from) * Double(step) / Double(steps)
                let point: CGPoint = stick.at(2 + u * vane, half(u))
                if step == 0 {
                    path.move(to: point)
                } else {
                    path.addLine(to: point)
                }
            }
            for step in stride(from: steps, through: 0, by: -1) {
                let u: Double = from + (to - from) * Double(step) / Double(steps)
                path.addLine(to: stick.at(2 + u * vane, -half(u)))
            }
            path.closeSubpath()
            return path
        }

        let bands: [(from: Double, to: Double, colour: Color)] = [
            (0, 0.2, Color(hex: 0x5A2E12)),
            (0.2, 0.36, look.second),
            (0.36, 0.62, look.accent),
            (0.62, 1, Color(hex: 0x7A4020)),
        ]
        for band in bands {
            context.fill(slice(band.from, band.to), with: .color(band.colour))
        }
        context.stroke(slice(0, 1), with: .color(look.accentDeep.opacity(0.9)), lineWidth: 1)

        // The barbs sweep out from the shaft towards the tip.
        var barbs = Path()
        for k in 1..<12 {
            let u: Double = Double(k) / 12
            let along: Double = 2 + u * vane
            let reach: Double = half(u) * 0.92
            for side in [-1.0, 1.0] {
                barbs.move(to: stick.at(along, 0))
                barbs.addLine(to: stick.at(along - 7, side * reach))
            }
        }
        context.stroke(barbs, with: .color(Color.black.opacity(0.22)),
                       style: StrokeStyle(lineWidth: 0.9, lineCap: .round))

        // The shaft runs on past the vane as the quill, down to the hand.
        context.stroke(stick.line(2, 0, length, 0), with: .color(look.accentDeep),
                       style: StrokeStyle(lineWidth: 2, lineCap: .round))
        context.fill(stick.piece(length - 16, length, 2.8, 2.8), with: .color(look.trim))
    }

    // MARK: Hanukkah

    /// A spiral candle, silver and blue, with a flame for the tip of the baton.
    private static func candle(_ look: Look, _ context: GraphicsContext, _ stick: Stick) {
        let length: Double = stick.length
        let flame: CGPoint = stick.at(11, 0)

        // The candle, with its twist of blue.
        context.fill(stick.piece(21, length, 3.6, 3.6), with: .color(look.accent))
        var twist = Path()
        var along: Double = 24
        while along < length - 10 {
            twist.move(to: stick.at(along, -3.6))
            twist.addLine(to: stick.at(along + 5, 3.6))
            along += 9
        }
        context.stroke(twist, with: .color(look.second), style: StrokeStyle(lineWidth: 1.8, lineCap: .butt))
        context.fill(Path.circle(center: stick.at(25, 3.8), radius: 1.7), with: .color(look.accent))

        // The holder at the hand.
        context.fill(stick.piece(length - 10, length, 5.2, 5.2), with: .color(look.trim))

        // The wick, and the flame with its glow.
        context.stroke(stick.line(17, 0, 21, 0), with: .color(look.text.opacity(0.8)),
                       style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
        glow(context, flame, 6, look.trim.opacity(0.5), halo: look.trim)
        context.stamp(.flame, at: flame, size: 28, turn: stick.aim, colour: look.trim,
                      detail: Color(hex: 0xFFF6D0))
    }

    // MARK: Christmas

    /// A candy cane, hooked over at the tip, with a green bow.
    private static func cane(_ look: Look, _ context: GraphicsContext, _ stick: Stick) {
        let length: Double = stick.length
        let reach: Double = 9
        var path = Path()
        path.move(to: stick.at(length, 0))
        path.addLine(to: stick.at(reach, -reach))
        let steps = 14
        for step in 1...steps {
            let angle: Double = 1.5 * Double.pi - Double.pi * Double(step) / Double(steps)
            path.addLine(to: stick.at(reach + reach * cos(angle), reach * sin(angle)))
        }
        path.addLine(to: stick.at(reach + 6, reach))

        context.stroke(path, with: .color(Color.white),
                       style: StrokeStyle(lineWidth: 7.4, lineCap: .round, lineJoin: .round))
        context.stroke(path, with: .color(look.trim),
                       style: StrokeStyle(lineWidth: 7.4, lineCap: .butt, lineJoin: .round, dash: [4.5, 4.5]))

        // The bow.
        let knot: Double = length - 24
        var bow = Path()
        for side in [-1.0, 1.0] {
            bow.move(to: stick.at(knot, 0))
            bow.addLine(to: stick.at(knot - 9, side * 8))
            bow.addLine(to: stick.at(knot + 9, side * 8))
            bow.closeSubpath()
        }
        context.fill(bow, with: .color(look.second))
        context.fill(Path.circle(center: stick.at(knot, 0), radius: 2.8), with: .color(look.second))
    }

    // MARK: New Year's

    /// A party wand: a gold-and-silver striped pole with a mirror ball and a few sparks on top.
    private static func partyWand(_ look: Look, _ context: GraphicsContext, _ stick: Stick) {
        let length: Double = stick.length
        let ball: CGPoint = stick.at(14, 0)

        var from: Double = 24
        var stripe = 0
        while from < length {
            let to: Double = min(length, from + 9)
            context.fill(stick.piece(from, to, 2.8, 2.8),
                         with: .color(stripe % 2 == 0 ? look.accent : look.trim))
            from = to
            stripe += 1
        }

        // A ribbon tied below the ball.
        let knot: Double = length - 26
        var bow = Path()
        for side in [-1.0, 1.0] {
            bow.move(to: stick.at(knot, 0))
            bow.addLine(to: stick.at(knot - 8, side * 8))
            bow.addLine(to: stick.at(knot + 8, side * 8))
            bow.closeSubpath()
        }
        context.fill(bow, with: .color(look.second))
        context.fill(Path.circle(center: stick.at(knot, 0), radius: 2.6), with: .color(look.second))

        glow(context, ball, 9, look.trim.opacity(0.55), halo: look.accent)
        context.stamp(.ball, at: ball, size: 28, turn: stick.aim, colour: look.trim,
                      detail: look.deep.opacity(0.85))
        context.stamp(.sparkle, at: stick.at(-3, 13), size: 10, colour: look.accent)
        context.stamp(.sparkle, at: stick.at(22, -15), size: 8, colour: Color.white)
        context.stamp(.sparkle, at: stick.at(30, 12), size: 6, colour: look.second)
    }

    // MARK: Winter

    /// An icicle, frosted where it is held.
    private static func icicle(_ look: Look, _ context: GraphicsContext, _ stick: Stick) {
        let length: Double = stick.length
        let body = stick.piece(0, length, 0.4, 5.8)
        context.fill(body, with: .color(look.trim))
        context.stroke(body, with: .color(look.accent.opacity(0.7)), lineWidth: 1.1)
        context.stroke(stick.line(10, -1.1, length - 16, -3.2), with: .color(Color.white.opacity(0.9)),
                       style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
        let frost = stick.piece(length - 14, length, 6.1, 6.1)
        context.fill(frost, with: .color(Color.white))
        context.stroke(frost, with: .color(look.accent.opacity(0.5)), lineWidth: 1)
        context.fill(Path.circle(center: stick.tip, radius: 2.4), with: .color(look.accent))
    }

    // MARK: Spring

    /// A flower on a stem, with two leaves.
    private static func stem(_ look: Look, _ context: GraphicsContext, _ stick: Stick) {
        let length: Double = stick.length
        let green = Color(hex: 0x3F9B4A)
        let pair: [(along: Double, angle: Double)] = [(length * 0.42, Double.pi - 0.8), (length * 0.62, Double.pi + 0.8)]
        for leaf in pair {
            context.fill(stick.blade(leaf.along, 0, leaf.angle, 26, 0.32), with: .color(green))
        }
        context.stroke(stick.line(8, 0, length, 0), with: .color(green),
                       style: StrokeStyle(lineWidth: 3, lineCap: .round))
        context.stamp(.flower, at: stick.at(11, 0), size: 30, turn: stick.aim,
                      colour: look.trim, detail: look.second)
    }

    // MARK: Summer

    /// A striped pole with the sun on top.
    private static func sunStick(_ look: Look, _ context: GraphicsContext, _ stick: Stick) {
        let length: Double = stick.length
        var from: Double = 12
        var stripe = 0
        while from < length {
            let to: Double = min(length, from + 10)
            context.fill(stick.piece(from, to, 3.4, 3.4),
                         with: .color(stripe % 2 == 0 ? look.trim : look.text))
            from = to
            stripe += 1
        }
        context.fill(Path.circle(center: stick.grip, radius: 3.4), with: .color(look.trim))
        glow(context, stick.at(13, 0), 9, look.accent, halo: look.accent)
        context.stamp(.sun, at: stick.at(13, 0), size: 32, turn: stick.aim, colour: look.accent)
    }

    // MARK: Autumn

    /// A twig with three leaves.
    private static func twig(_ look: Look, _ context: GraphicsContext, _ stick: Stick) {
        let length: Double = stick.length
        let wood = Color(hex: 0xB07A42)
        context.fill(stick.piece(6, length, 1.0, 2.8), with: .color(wood))
        let branches: [(along: Double, across: Double)] = [(length * 0.58, 13), (length * 0.34, -12)]
        for branch in branches {
            context.stroke(stick.line(length * (branch.across > 0 ? 0.74 : 0.5), 0, branch.along, branch.across),
                           with: .color(wood), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
        }
        let detail: Color = look.accentDeep.opacity(0.85)
        context.stamp(.leaf, at: stick.at(10, 0), size: 29, turn: stick.aim, colour: look.accent, detail: detail)
        context.stamp(.leaf, at: stick.at(branches[0].along - 7, branches[0].across + 5), size: 24,
                      turn: stick.heading(-0.7, 0.7), colour: look.trim, detail: detail)
        context.stamp(.leaf, at: stick.at(branches[1].along - 7, branches[1].across - 5), size: 24,
                      turn: stick.heading(-0.7, -0.7), colour: Color(hex: 0xE2762B), detail: detail)
    }
}
