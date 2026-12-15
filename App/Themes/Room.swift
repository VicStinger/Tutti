import SwiftUI

/// What a seasonal scene is painted on: the canvas, its size, and how far to shrink it.
/// Positions are fractions of the width and height, so the same scene fits the whole screen and a small preview.
struct Room {
    let look: Look
    let context: GraphicsContext
    let w: Double
    let h: Double
    /// Below 1 shrinks the scenery to fit a preview card.
    let s: Double

    var whole: Path { Path(CGRect(x: 0, y: 0, width: w, height: h)) }

    func fill(_ path: Path, _ colour: Color) {
        context.fill(path, with: .color(colour))
    }

    /// A vertical gradient across the whole room: colours and where each one sits, from 0 at the top to 1.
    func sky(_ stops: [(Color, Double)]) {
        var list: [Gradient.Stop] = []
        for stop in stops {
            list.append(Gradient.Stop(color: stop.0, location: stop.1))
        }
        context.fill(whole, with: .linearGradient(Gradient(stops: list),
                                                  startPoint: CGPoint(x: 0, y: 0),
                                                  endPoint: CGPoint(x: 0, y: h)))
    }

    /// A soft pool of light.
    func glow(at centre: CGPoint, radius: Double, colour: Color, strength: Double) {
        let gradient = Gradient(colors: [colour.opacity(strength), colour.opacity(0)])
        context.fill(whole, with: .radialGradient(gradient, center: centre, startRadius: 0, endRadius: radius))
    }

    /// A small soft light, such as a flame's glow. It only touches the square round it,
    /// which is cheaper than a pool of light across the whole room.
    func halo(at centre: CGPoint, radius: Double, colour: Color, strength: Double) {
        let gradient = Gradient(colors: [colour.opacity(strength), colour.opacity(0)])
        context.fill(Path.circle(center: centre, radius: radius),
                     with: .radialGradient(gradient, center: centre, startRadius: 0, endRadius: radius))
    }

    func disc(at centre: CGPoint, radius: Double, colour: Color) {
        context.fill(Path.circle(center: centre, radius: radius), with: .color(colour))
    }

    /// A rolling silhouette along the bottom, peaking about `top` of the way down.
    func hills(top: Double, rise: Double, length: Double, phase: Double, colour: Color) {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: h))
        let step: Double = max(4, 6 * s)
        let long: Double = length * s
        var x: Double = 0
        while x <= w + step {
            let broad: Double = sin(x / long + phase)
            let small: Double = 0.4 * sin(x / (long * 0.43) + phase * 2.1)
            let y: Double = h * top + (broad + small) * rise * s
            path.addLine(to: CGPoint(x: x, y: y))
            x += step
        }
        path.addLine(to: CGPoint(x: w + step, y: h))
        path.closeSubpath()
        fill(path, colour)
    }

    /// Pictures scattered over part of the room. The same seed always scatters them the same way.
    func scatter(_ glyph: Glyph, count: Int, seed: UInt64, size: ClosedRange<Double>,
                 xs: ClosedRange<Double> = 0...1, ys: ClosedRange<Double> = 0...1,
                 colours: [Color], opacity: ClosedRange<Double> = 0.3...0.6,
                 tilt: Double = 0.5, detail: Color? = nil) {
        guard !colours.isEmpty else { return }
        var dice = Dice(seed: seed)
        // A preview card is small, so it gets fewer of them.
        let total: Int = s < 0.6 ? max(2, count / 3) : count
        for _ in 0..<total {
            let x: Double = dice.between(xs.lowerBound, xs.upperBound) * w
            let y: Double = dice.between(ys.lowerBound, ys.upperBound) * h
            let across: Double = dice.between(size.lowerBound, size.upperBound) * s
            let lean: Double = dice.between(-tilt, tilt)
            let pick: Int = min(colours.count - 1, Int(dice.next() * Double(colours.count)))
            let alpha: Double = dice.between(opacity.lowerBound, opacity.upperBound)
            context.stamp(glyph, at: CGPoint(x: x, y: y), size: across, turn: lean,
                          colour: colours[pick].opacity(alpha), detail: detail?.opacity(alpha))
        }
    }

    /// Specks: snow, dust, stars.
    func specks(count: Int, seed: UInt64, size: ClosedRange<Double>, ys: ClosedRange<Double> = 0...1,
                colour: Color, opacity: ClosedRange<Double>) {
        var dice = Dice(seed: seed)
        let total: Int = s < 0.6 ? max(4, count / 3) : count
        for _ in 0..<total {
            let x: Double = dice.next() * w
            let y: Double = dice.between(ys.lowerBound, ys.upperBound) * h
            let across: Double = dice.between(size.lowerBound, size.upperBound) * s
            let alpha: Double = dice.between(opacity.lowerBound, opacity.upperBound)
            context.fill(Path.circle(center: CGPoint(x: x, y: y), radius: across / 2),
                         with: .color(colour.opacity(alpha)))
        }
    }

    /// A cloud: round puffs on a flat base, drawn as one piece so it can be see-through.
    func cloud(x: Double, y: Double, size: Double, colour: Color, opacity: Double) {
        let u: Double = size * s
        let puffs: [(Double, Double, Double)] = [
            (0.0, -0.1, 0.5), (0.5, -0.02, 0.4), (-0.5, 0.02, 0.36), (0.95, 0.1, 0.3), (-0.95, 0.12, 0.26),
        ]
        var layer = context
        layer.opacity = opacity
        layer.drawLayer { inner in
            for puff in puffs {
                let radius: Double = puff.2 * u
                inner.fill(Path.circle(center: CGPoint(x: x + puff.0 * u, y: y + puff.1 * u), radius: radius),
                           with: .color(colour))
            }
            let base = CGRect(x: x - 1.0 * u, y: y + 0.02 * u, width: 2.1 * u, height: 0.36 * u)
            inner.fill(Path(roundedRect: base, cornerRadius: 0.18 * u), with: .color(colour))
        }
    }

    /// A fir tree standing on `base`, with snow on each tier if `snow` is given.
    func pine(x: Double, base: Double, height: Double, colour: Color, snow: Color? = nil) {
        let tall: Double = height * s
        for tier in 0..<4 {
            let t: Double = Double(tier)
            let apex: Double = base - tall + t * tall * 0.21
            let foot: Double = apex + tall * 0.36
            let half: Double = tall * (0.10 + 0.06 * t)
            var cone = Path()
            cone.move(to: CGPoint(x: x, y: apex))
            cone.addLine(to: CGPoint(x: x + half, y: foot))
            cone.addLine(to: CGPoint(x: x - half, y: foot))
            cone.closeSubpath()
            fill(cone, colour)
            if let snow {
                let drop: Double = (foot - apex) * 0.45
                var cap = Path()
                cap.move(to: CGPoint(x: x, y: apex))
                cap.addLine(to: CGPoint(x: x + half * 0.45, y: apex + drop))
                cap.addLine(to: CGPoint(x: x - half * 0.45, y: apex + drop))
                cap.closeSubpath()
                fill(cap, snow)
            }
        }
        let trunk = CGRect(x: x - tall * 0.035, y: base - tall * 0.05, width: tall * 0.07, height: tall * 0.08)
        fill(Path(trunk), colour)
    }

    /// A bare tree, grown from its trunk by forking branches.
    func bareTree(base: CGPoint, height: Double, colour: Color, seed: UInt64) {
        var dice = Dice(seed: seed)
        let depth = 7
        var levels: [Path] = Array(repeating: Path(), count: depth + 1)

        func grow(_ from: CGPoint, _ angle: Double, _ length: Double, _ level: Int) {
            guard level > 0 else { return }
            let to = CGPoint(x: Double(from.x) + cos(angle) * length, y: Double(from.y) + sin(angle) * length)
            levels[level].move(to: from)
            levels[level].addLine(to: to)
            let bend: Double = dice.between(0.28, 0.62)
            grow(to, angle - bend, length * dice.between(0.68, 0.8), level - 1)
            grow(to, angle + bend * 0.9, length * dice.between(0.62, 0.78), level - 1)
        }

        grow(base, -Double.pi / 2, height * s * 0.34, depth)
        for (level, path) in levels.enumerated() {
            let width: Double = (Double(level) * 1.5 + 0.6) * s
            context.stroke(path, with: .color(colour), style: StrokeStyle(lineWidth: width, lineCap: .round))
        }
    }

    /// A glowing moon or sun: a halo, then the disc.
    func orb(at centre: CGPoint, radius: Double, colour: Color, halo: Color, haloStrength: Double) {
        glow(at: centre, radius: radius * 3.4, colour: halo, strength: haloStrength)
        let shine = Gradient(colors: [colour, colour.opacity(0.9)])
        context.fill(Path.circle(center: centre, radius: radius),
                     with: .radialGradient(shine, center: CGPoint(x: Double(centre.x) - radius * 0.3,
                                                                  y: Double(centre.y) - radius * 0.3),
                                           startRadius: 0, endRadius: radius * 1.4))
    }

    /// A point `t` of the way along a curve that bends towards `control`.
    func along(_ a: CGPoint, _ control: CGPoint, _ b: CGPoint, _ t: Double) -> CGPoint {
        let u: Double = 1 - t
        let x: Double = u * u * Double(a.x) + 2 * u * t * Double(control.x) + t * t * Double(b.x)
        let y: Double = u * u * Double(a.y) + 2 * u * t * Double(control.y) + t * t * Double(b.y)
        return CGPoint(x: x, y: y)
    }

    /// A string of bulbs swagged between two points.
    func lights(from a: CGPoint, to b: CGPoint, sag: Double, count: Int, colours: [Color], wire: Color) {
        let drop: Double = sag * s
        let control = CGPoint(x: (Double(a.x) + Double(b.x)) / 2, y: (Double(a.y) + Double(b.y)) / 2 + drop * 2)
        var cable = Path()
        cable.move(to: a)
        cable.addQuadCurve(to: b, control: control)
        context.stroke(cable, with: .color(wire), lineWidth: max(0.8, 1.3 * s))

        for k in 0..<count {
            let t: Double = (Double(k) + 0.5) / Double(count)
            let spot = along(a, control, b, t)
            let px: Double = Double(spot.x)
            let py: Double = Double(spot.y)
            let colour: Color = colours[k % colours.count]
            let bulb = CGPoint(x: px, y: py + 5 * s)
            let halo = Gradient(colors: [colour.opacity(0.55), colour.opacity(0)])
            context.fill(Path.circle(center: bulb, radius: 13 * s),
                         with: .radialGradient(halo, center: bulb, startRadius: 0, endRadius: 13 * s))
            let glass = CGRect(x: px - 2.8 * s, y: py + 1.5 * s, width: 5.6 * s, height: 8 * s)
            context.fill(Path(ellipseIn: glass), with: .color(colour))
        }
    }

    /// A burst of fireworks: rays that end in sparks, round a glow. `opacity` fades the whole burst,
    /// for one that has to sit behind buttons.
    func burst(at centre: CGPoint, radius: Double, colour: Color, accent: Color, rays: Int, opacity: Double = 1) {
        let reach: Double = radius * s
        glow(at: centre, radius: reach * 1.5, colour: colour, strength: 0.22 * opacity)
        var spokes = Path()
        var sparks = Path()
        for k in 0..<rays {
            let angle: Double = Double(k) / Double(rays) * 2 * Double.pi
            let near: Double = k % 2 == 0 ? 0.34 : 0.5
            let far: Double = k % 2 == 0 ? 1.0 : 0.82
            let from = CGPoint(x: Double(centre.x) + cos(angle) * reach * near,
                               y: Double(centre.y) + sin(angle) * reach * near)
            let to = CGPoint(x: Double(centre.x) + cos(angle) * reach * far,
                             y: Double(centre.y) + sin(angle) * reach * far)
            spokes.move(to: from)
            spokes.addLine(to: to)
            sparks.addPath(Path.circle(center: to, radius: 2.4 * s))
        }
        context.stroke(spokes, with: .color(colour.opacity(0.7 * opacity)),
                       style: StrokeStyle(lineWidth: max(0.8, 1.8 * s), lineCap: .round))
        context.fill(sparks, with: .color(accent.opacity(0.9 * opacity)))
    }

    /// A row of arches along an edge, like lace or a scalloped trim.
    func arches(y: Double, radius: Double, colour: Color, line: Color, opacity: Double) {
        let r: Double = radius * s
        var layer = context
        layer.opacity = opacity
        var x: Double = 0
        var row = Path()
        while x < w + r {
            row.addPath(Path.circle(center: CGPoint(x: x, y: y), radius: r))
            x += r * 1.5
        }
        layer.fill(row, with: .color(colour))
        layer.stroke(row, with: .color(line), lineWidth: max(0.6, 0.9 * s))
    }

    /// A sine wave along the width, for the sea.
    func wave(y: Double, amplitude: Double, length: Double, phase: Double) -> Path {
        var path = Path()
        let step: Double = max(3, 4 * s)
        var x: Double = -step
        var first = true
        while x <= w + step {
            let here = CGPoint(x: x, y: y + sin(x / (length * s) + phase) * amplitude * s)
            if first {
                path.move(to: here)
                first = false
            } else {
                path.addLine(to: here)
            }
            x += step
        }
        return path
    }
}
