import SwiftUI

/// A touch of each seasonal theme's scenery for the home screen widgets. It keeps to the edges and corners,
/// so the notes and tempos stay clear.
enum SeasonalWidgetArt {
    static func paint(_ skin: WidgetSkin, _ context: GraphicsContext, _ size: CGSize) {
        let sky = Sky(context: context, w: Double(size.width), h: Double(size.height))
        switch skin.id {
        case .hall, .sheet, .stadium, .chalk, .pit, .school:
            break

        case .valentine:
            sky.scatter(.heart, count: 6, seed: 41, size: 10...22, xs: 0.5...1, ys: 0...0.5,
                        colours: [skin.accent, skin.trim], opacity: 0.22...0.45)
            sky.scatter(.heart, count: 3, seed: 42, size: 8...14, xs: 0...0.4, ys: 0.82...1,
                        colours: [skin.trim, skin.accent], opacity: 0.2...0.4)

        case .stpatrick:
            sky.scatter(.shamrock, count: 5, seed: 43, size: 12...24, xs: 0.5...1, ys: 0...0.5,
                        colours: [skin.accent], opacity: 0.2...0.4)
            sky.scatter(.coin, count: 4, seed: 44, size: 8...12, xs: 0.55...1, ys: 0.8...1,
                        colours: [skin.trim], opacity: 0.4...0.65, detail: skin.trim)

        case .easter:
            sky.scatter(.egg, count: 5, seed: 45, size: 12...18, xs: 0...1, ys: 0.8...0.98,
                        colours: [skin.trim, skin.second, skin.accent], opacity: 0.4...0.65, detail: Color.white)
            sky.grass(Color(skin: RGB(0x5DB866)).opacity(0.6), reach: 12, seed: 46)

        case .july4:
            sky.scatter(.star, count: 6, seed: 47, size: 8...16, xs: 0.5...1, ys: 0...0.5,
                        colours: [Color.white, skin.accent], opacity: 0.25...0.5)
            sky.stripes(skin.accent, Color.white, height: 4)

        case .halloween:
            sky.glow(at: CGPoint(x: sky.w * 0.86, y: sky.h * 0.17), radius: 80, colour: skin.accent, strength: 0.32)
            sky.disc(at: CGPoint(x: sky.w * 0.86, y: sky.h * 0.17), radius: 13, colour: Color(skin: RGB(0xFFB35C)).opacity(0.85))
            sky.scatter(.bat, count: 3, seed: 48, size: 12...20, xs: 0.55...0.95, ys: 0.28...0.62,
                        colours: [skin.second], opacity: 0.4...0.65)

        case .thanksgiving:
            sky.scatter(.leaf, count: 6, seed: 56, size: 12...22, xs: 0.5...1, ys: 0...0.5,
                        colours: [skin.accent, skin.trim, skin.second], opacity: 0.25...0.5,
                        detail: skin.accentDeep)
            sky.scatter(.acorn, count: 3, seed: 57, size: 10...16, xs: 0...0.4, ys: 0.8...1,
                        colours: [skin.accentDeep, skin.trim], opacity: 0.35...0.6, detail: skin.second)
            sky.scatter(.leaf, count: 4, seed: 64, size: 10...16, xs: 0.55...1, ys: 0.8...1,
                        colours: [skin.accent, skin.second], opacity: 0.4...0.7, detail: skin.accentDeep)

        case .hanukkah:
            sky.scatter(.starOfDavid, count: 6, seed: 58, size: 10...20, xs: 0.5...1, ys: 0...0.5,
                        colours: [skin.accent, skin.second], opacity: 0.25...0.5, detail: skin.backdrop)
            sky.scatter(.sparkle, count: 5, seed: 59, size: 6...11, xs: 0...1, ys: 0...1,
                        colours: [Color.white, skin.trim], opacity: 0.3...0.7)
            sky.scatter(.flame, count: 4, seed: 60, size: 9...14, xs: 0...0.4, ys: 0.84...0.98,
                        colours: [skin.trim], opacity: 0.55...0.85, detail: Color(skin: RGB(0xFFF6D0)))

        case .christmas:
            sky.lights([skin.trim, skin.second, skin.accent], wire: skin.text.opacity(0.45))
            sky.scatter(.snowflake, count: 6, seed: 49, size: 7...12, xs: 0.45...1, ys: 0.3...1,
                        colours: [Color.white], opacity: 0.25...0.5)

        case .newyear:
            sky.glow(at: CGPoint(x: sky.w * 0.88, y: sky.h * 0.16), radius: 80, colour: skin.accent, strength: 0.25)
            sky.scatter(.confetti, count: 9, seed: 61, size: 6...11, xs: 0.4...1, ys: 0...0.6,
                        colours: [skin.accent, skin.trim, skin.second], opacity: 0.4...0.8)
            sky.scatter(.sparkle, count: 5, seed: 62, size: 7...13, xs: 0.5...1, ys: 0...0.5,
                        colours: [Color.white, skin.accent], opacity: 0.4...0.9)
            sky.scatter(.confetti, count: 4, seed: 63, size: 5...9, xs: 0...0.4, ys: 0.8...1,
                        colours: [skin.second, skin.trim], opacity: 0.4...0.7)

        case .winter:
            sky.icicles(skin.trim, edge: skin.accent.opacity(0.55), reach: 16, seed: 50)
            sky.scatter(.snowflake, count: 6, seed: 51, size: 9...16, xs: 0.5...1, ys: 0.25...1,
                        colours: [skin.accent, skin.accentLight], opacity: 0.3...0.55)

        case .spring:
            sky.scatter(.flower, count: 6, seed: 52, size: 10...16, xs: 0...1, ys: 0.84...1,
                        colours: [skin.trim, skin.second], opacity: 0.5...0.75, detail: skin.second)
            sky.scatter(.flower, count: 3, seed: 53, size: 9...14, xs: 0.6...1, ys: 0...0.4,
                        colours: [skin.trim], opacity: 0.3...0.5, detail: skin.second)

        case .summer:
            sky.glow(at: CGPoint(x: sky.w * 0.86, y: sky.h * 0.2), radius: 90, colour: skin.accent, strength: 0.3)
            context.stamp(.sun, at: CGPoint(x: sky.w * 0.86, y: sky.h * 0.2), size: 34, colour: skin.accent.opacity(0.9))
            sky.wave(skin.second.opacity(0.5), rise: 14, phase: 1.2, width: 1.4)
            sky.wave(skin.second, rise: 8, phase: 0, width: 2.2)

        case .autumn:
            sky.scatter(.leaf, count: 6, seed: 54, size: 12...22, xs: 0.5...1, ys: 0.55...1,
                        colours: [skin.accent, skin.trim, Color(skin: RGB(0xE2762B))], opacity: 0.3...0.6,
                        detail: skin.accentDeep)
            sky.scatter(.leaf, count: 3, seed: 55, size: 10...16, xs: 0.55...1, ys: 0...0.3,
                        colours: [skin.accent, skin.trim], opacity: 0.25...0.45)
        }
    }
}

/// What the art is painted on: the widget's canvas and its size.
private struct Sky {
    let context: GraphicsContext
    let w: Double
    let h: Double

    /// How many times the area of a small widget this one has, so a wide one gets more.
    private var area: Double { max(1, w * h / 24964) }

    /// Pictures scattered over part of the widget. The same seed always scatters them the same way.
    func scatter(_ glyph: Glyph, count: Int, seed: UInt64, size: ClosedRange<Double>,
                 xs: ClosedRange<Double>, ys: ClosedRange<Double>, colours: [Color],
                 opacity: ClosedRange<Double>, detail: Color? = nil) {
        guard !colours.isEmpty else { return }
        var dice = Dice(seed: seed)
        let total: Int = max(1, Int((Double(count) * area).rounded()))
        for _ in 0..<total {
            let x: Double = dice.between(xs.lowerBound, xs.upperBound) * w
            let y: Double = dice.between(ys.lowerBound, ys.upperBound) * h
            let across: Double = dice.between(size.lowerBound, size.upperBound)
            let lean: Double = dice.between(-0.5, 0.5)
            let pick: Int = min(colours.count - 1, Int(dice.next() * Double(colours.count)))
            let alpha: Double = dice.between(opacity.lowerBound, opacity.upperBound)
            context.stamp(glyph, at: CGPoint(x: x, y: y), size: across, turn: lean,
                          colour: colours[pick].opacity(alpha), detail: detail?.opacity(alpha))
        }
    }

    /// A soft pool of light.
    func glow(at centre: CGPoint, radius: Double, colour: Color, strength: Double) {
        let gradient = Gradient(colors: [colour.opacity(strength), colour.opacity(0)])
        context.fill(Path(CGRect(x: 0, y: 0, width: w, height: h)),
                     with: .radialGradient(gradient, center: centre, startRadius: 0, endRadius: radius))
    }

    func disc(at centre: CGPoint, radius: Double, colour: Color) {
        let box = CGRect(x: Double(centre.x) - radius, y: Double(centre.y) - radius,
                         width: radius * 2, height: radius * 2)
        context.fill(Path(ellipseIn: box), with: .color(colour))
    }

    /// A strip of grass along the bottom.
    func grass(_ colour: Color, reach: Double, seed: UInt64) {
        var dice = Dice(seed: seed)
        var blades = Path()
        var x: Double = 0
        while x < w {
            let tall: Double = reach * dice.between(0.45, 1)
            blades.move(to: CGPoint(x: x, y: h + 1))
            blades.addLine(to: CGPoint(x: x + 2.6, y: h - tall))
            blades.addLine(to: CGPoint(x: x + 5.2, y: h + 1))
            blades.closeSubpath()
            x += 5.2
        }
        context.fill(blades, with: .color(colour))
    }

    /// Icicles hanging from the top edge.
    func icicles(_ colour: Color, edge: Color, reach: Double, seed: UInt64) {
        var dice = Dice(seed: seed)
        var drops = Path()
        var x: Double = 0
        while x < w {
            let long: Double = reach * dice.between(0.35, 1)
            drops.move(to: CGPoint(x: x, y: -1))
            drops.addLine(to: CGPoint(x: x + 4, y: long))
            drops.addLine(to: CGPoint(x: x + 8, y: -1))
            drops.closeSubpath()
            x += 9
        }
        context.fill(drops, with: .color(colour))
        context.stroke(drops, with: .color(edge), lineWidth: 0.7)
    }

    /// Red and white stripes along the bottom edge.
    func stripes(_ first: Color, _ second: Color, height: Double) {
        var x: Double = 0
        var k = 0
        while x < w {
            let piece = CGRect(x: x, y: h - height, width: 14, height: height)
            context.fill(Path(piece), with: .color(k % 2 == 0 ? first : second))
            x += 14
            k += 1
        }
    }

    /// A wave across the bottom, `rise` above the edge.
    func wave(_ colour: Color, rise: Double, phase: Double, width: Double) {
        var path = Path()
        var x: Double = -4
        var first = true
        while x <= w + 4 {
            let here = CGPoint(x: x, y: h - rise + sin(x / 9 + phase) * 2.4)
            if first {
                path.move(to: here)
                first = false
            } else {
                path.addLine(to: here)
            }
            x += 3
        }
        context.stroke(path, with: .color(colour), style: StrokeStyle(lineWidth: width, lineCap: .round))
    }

    /// A string of bulbs swagged across the top.
    func lights(_ colours: [Color], wire: Color) {
        guard !colours.isEmpty else { return }
        let span: Double = 60
        let top: Double = 3
        let sag: Double = 9
        var cable = Path()
        var start: Double = 0
        var bulb = 0
        while start < w {
            let end: Double = start + span
            let mid: Double = (start + end) / 2
            cable.move(to: CGPoint(x: start, y: top))
            cable.addQuadCurve(to: CGPoint(x: end, y: top), control: CGPoint(x: mid, y: sag))
            for step in 1..<4 {
                let t: Double = Double(step) / 4
                let u: Double = 1 - t
                let px: Double = u * u * start + 2 * u * t * mid + t * t * end
                let py: Double = u * u * top + 2 * u * t * sag + t * t * top
                let colour: Color = colours[bulb % colours.count]
                let spot = CGPoint(x: px, y: py + 4)
                let halo = Gradient(colors: [colour.opacity(0.5), colour.opacity(0)])
                context.fill(Path(ellipseIn: CGRect(x: px - 8, y: py - 4, width: 16, height: 16)),
                             with: .radialGradient(halo, center: spot, startRadius: 0, endRadius: 8))
                context.fill(Path(ellipseIn: CGRect(x: px - 2.4, y: py + 0.5, width: 4.8, height: 6.5)),
                             with: .color(colour))
                bulb += 1
            }
            start = end
        }
        context.stroke(cable, with: .color(wire), lineWidth: 1.2)
    }
}
