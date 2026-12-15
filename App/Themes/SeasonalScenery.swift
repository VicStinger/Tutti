import SwiftUI

/// The scenery behind each seasonal theme. Each scene keeps its detail to the edges and the foot of the
/// screen, where the tuner has room to show it, and leaves the middle quiet for the controls.
enum SeasonalScenery {
    static func paint(_ look: Look, _ context: GraphicsContext, _ width: Double, _ height: Double, _ scale: Double) {
        let room = Room(look: look, context: context, w: width, h: height, s: scale)
        switch look.id {
        case .hall, .sheet, .stadium, .chalk, .pit, .school: break
        case .valentine: valentine(room)
        case .stpatrick: stpatrick(room)
        case .easter: easter(room)
        case .july4: july4(room)
        case .halloween: halloween(room)
        case .thanksgiving: thanksgiving(room)
        case .hanukkah: hanukkah(room)
        case .christmas: christmas(room)
        case .newyear: newYear(room)
        case .winter: winter(room)
        case .spring: spring(room)
        case .summer: summer(room)
        case .autumn: autumn(room)
        }
    }

    // MARK: Holidays

    /// Blush paper with pressed hearts, and lace round the edge.
    private static func valentine(_ r: Room) {
        let look = r.look
        r.sky([(look.lit, 0), (look.backdrop, 0.5), (look.deep, 1)])
        r.scatter(.heart, count: 5, seed: 11, size: 140...250, colours: [look.trim], opacity: 0.1...0.16)
        r.scatter(.heart, count: 28, seed: 12, size: 9...26, colours: [look.accent, look.trim, look.second],
                  opacity: 0.18...0.4)
        r.scatter(.sparkle, count: 18, seed: 13, size: 8...16, colours: [Color.white, look.second],
                  opacity: 0.55...0.9)
        r.arches(y: r.h + 3 * r.s, radius: 14, colour: Color.white, line: look.trim, opacity: 0.85)
        r.arches(y: -3 * r.s, radius: 11, colour: Color.white, line: look.trim, opacity: 0.8)
    }

    /// Clover and gold coins, and a rainbow over the hills with the pot at its foot.
    private static func stpatrick(_ r: Room) {
        let look = r.look
        r.sky([(look.lit, 0), (look.backdrop, 0.55), (look.deep, 1)])
        r.scatter(.shamrock, count: 4, seed: 21, size: 130...220, colours: [look.accent], opacity: 0.07...0.11,
                  tilt: 0.7)
        r.scatter(.shamrock, count: 22, seed: 22, size: 12...30, colours: [look.accent, look.accentLight],
                  opacity: 0.14...0.3, tilt: 0.9)
        r.scatter(.coin, count: 8, seed: 23, size: 12...20, ys: 0.05...0.7, colours: [look.trim],
                  opacity: 0.4...0.65, detail: Color(hex: 0x9A6700))

        // The rainbow, seven bands wide, rising out of the hills.
        let colours: [UInt32] = [0xE53935, 0xFB8C00, 0xFDD835, 0x43A047, 0x1E88E5, 0x3949AB, 0x8E24AA]
        let centre = CGPoint(x: r.w * 0.5, y: r.h * 0.97)
        let band: Double = r.w * 0.026
        let outer: Double = r.w * 0.66
        for (index, hex) in colours.enumerated() {
            var arc = Path()
            arc.addArc(center: centre, radius: outer - band * (Double(index) + 0.5),
                       startAngle: .radians(Double.pi), endAngle: .radians(2 * Double.pi), clockwise: false)
            r.context.stroke(arc, with: .color(Color(hex: hex).opacity(0.42)), lineWidth: band + 0.5)
        }
        r.hills(top: 0.935, rise: 14, length: 60, phase: 0.5, colour: look.accent.opacity(0.24))
        r.hills(top: 0.965, rise: 10, length: 50, phase: 2.2, colour: look.accentDeep.opacity(0.34))

        // The pot of gold.
        let potX: Double = r.w * 0.86
        let potY: Double = r.h * 0.962
        let u: Double = r.s
        r.fill(Path(ellipseIn: CGRect(x: potX - 22 * u, y: potY - 16 * u, width: 44 * u, height: 30 * u)),
               look.text.opacity(0.88))
        let spots: [(Double, Double)] = [(-11, -24), (0, -30), (11, -24), (-5, -19), (6, -19)]
        for spot in spots {
            r.context.stamp(.coin, at: CGPoint(x: potX + spot.0 * u, y: potY + spot.1 * u),
                            size: 13 * u, colour: look.trim, detail: Color(hex: 0x9A6700))
        }
        r.fill(Path(ellipseIn: CGRect(x: potX - 24 * u, y: potY - 21 * u, width: 48 * u, height: 11 * u)),
               look.text.opacity(0.95))
    }

    /// Lavender sky, clouds, dyed eggs, wild flowers and spring grass.
    private static func easter(_ r: Room) {
        let look = r.look
        r.sky([(look.lit, 0), (look.backdrop, 0.5), (look.deep, 1)])
        r.cloud(x: r.w * 0.18, y: r.h * 0.085, size: 50, colour: Color.white, opacity: 0.8)
        r.cloud(x: r.w * 0.84, y: r.h * 0.2, size: 36, colour: Color.white, opacity: 0.6)
        let dyes: [Color] = [look.trim, look.second, Color(hex: 0xFFF1A8), Color(hex: 0xBDE0FE), Color(hex: 0xCDB4F6)]
        r.scatter(.egg, count: 14, seed: 31, size: 22...44, colours: dyes, opacity: 0.55...0.8, detail: Color.white)
        r.scatter(.flower, count: 16, seed: 32, size: 14...26, ys: 0.05...0.9,
                  colours: [look.trim, Color.white, Color(hex: 0xFFE066)], opacity: 0.5...0.85, tilt: 0.6,
                  detail: Color(hex: 0xFFB703))
        grass(r, base: 1.0, tall: 18...34, colour: look.inTune.opacity(0.32), seed: 33)
        grass(r, base: 1.0, tall: 8...20, colour: look.inTune.opacity(0.5), seed: 34)
    }

    /// A night sky with fireworks, flag bunting along the top, and stripes along the foot.
    private static func july4(_ r: Room) {
        let look = r.look
        r.sky([(look.lit, 0), (look.backdrop, 0.5), (look.deep, 1)])
        r.specks(count: 70, seed: 41, size: 1...2.6, ys: 0...0.75, colour: Color.white, opacity: 0.2...0.7)
        r.scatter(.sparkle, count: 14, seed: 42, size: 6...12, ys: 0...0.7, colours: [Color.white],
                  opacity: 0.4...0.9)
        r.scatter(.star, count: 3, seed: 43, size: 150...230, colours: [Color.white], opacity: 0.04...0.07,
                  tilt: 0.4)
        r.burst(at: CGPoint(x: r.w * 0.2, y: r.h * 0.22), radius: 78, colour: look.accent, accent: Color.white, rays: 18)
        r.burst(at: CGPoint(x: r.w * 0.82, y: r.h * 0.14), radius: 62, colour: Color.white,
                accent: Color(hex: 0xFFD54F), rays: 16)
        r.burst(at: CGPoint(x: r.w * 0.64, y: r.h * 0.4), radius: 88, colour: look.second, accent: Color.white, rays: 20)

        // The flag's stripes, rippling along the foot of the screen.
        let top: Double = r.h * 0.9
        let band: Double = (r.h - top) / 7
        for stripe in 0..<7 {
            let y: Double = top + (Double(stripe) + 0.5) * band
            let ripple = r.wave(y: y, amplitude: 4, length: 36, phase: Double(stripe) * 0.15 + 0.3)
            let colour: Color = stripe % 2 == 0 ? look.accent.opacity(0.32) : Color.white.opacity(0.2)
            r.context.stroke(ripple, with: .color(colour), style: StrokeStyle(lineWidth: band + 0.6))
        }

        // Bunting along the very top edge.
        let colours: [Color] = [look.accent, Color.white, look.second]
        let count: Int = max(8, Int(r.w / (16 * r.s)))
        let gap: Double = r.w / Double(count)
        for k in 0..<count {
            let x: Double = (Double(k) + 0.5) * gap
            var pennant = Path()
            pennant.move(to: CGPoint(x: x - gap * 0.42, y: 0))
            pennant.addLine(to: CGPoint(x: x + gap * 0.42, y: 0))
            pennant.addLine(to: CGPoint(x: x, y: 13 * r.s))
            pennant.closeSubpath()
            r.fill(pennant, colours[k % colours.count].opacity(0.85))
        }
    }

    /// A harvest moon behind a haunted hill, with bats, a bare tree, lanterns and a cobweb.
    private static func halloween(_ r: Room) {
        let look = r.look
        let black = Color(hex: 0x07020F)
        r.sky([(look.deep, 0), (look.backdrop, 0.55), (look.lit, 1)])
        r.specks(count: 40, seed: 51, size: 1...2.2, ys: 0...0.6, colour: look.text, opacity: 0.15...0.55)
        r.scatter(.bat, count: 4, seed: 54, size: 18...32, ys: 0.05...0.5, colours: [look.second],
                  opacity: 0.35...0.6, tilt: 0.3)

        // The moon sits low, half behind the hill: the controls on the other screens are above it.
        let moon = CGPoint(x: r.w * 0.7, y: r.h * 0.87)
        r.orb(at: moon, radius: 54 * r.s, colour: Color(hex: 0xFFE2B0), halo: look.accent, haloStrength: 0.3)
        r.scatter(.bat, count: 5, seed: 52, size: 24...42, xs: 0.5...0.95, ys: 0.74...0.9, colours: [black],
                  opacity: 0.9...1.0, tilt: 0.35)

        r.hills(top: 0.9, rise: 12, length: 70, phase: 0.8, colour: black)
        r.bareTree(base: CGPoint(x: r.w * 0.1, y: r.h * 0.9 + 4 * r.s), height: 190, colour: black, seed: 53)
        house(r, x: r.w * 0.42, base: r.h * 0.9 + 2 * r.s, colour: black)
        lantern(r, x: r.w * 0.26, y: r.h * 0.955, size: 46)
        lantern(r, x: r.w * 0.88, y: r.h * 0.968, size: 34)
        web(r)
    }

    /// A harvest table in the late sun: a garland across the top, falling leaves, and pumpkins and corn at the foot.
    private static func thanksgiving(_ r: Room) {
        let look = r.look
        let copper = Color(hex: 0xA8561A)
        let leaves: [Color] = [look.accent, look.trim, look.second, copper]
        r.sky([(look.lit, 0), (look.backdrop, 0.55), (look.deep, 1)])
        r.glow(at: CGPoint(x: r.w * 0.5, y: r.h), radius: r.h * 0.5, colour: look.accent, strength: 0.1)

        // Big pale leaves, as if pressed into the linen, and the small ones that are falling.
        r.scatter(.leaf, count: 5, seed: 111, size: 150...240, colours: [look.accent], opacity: 0.05...0.09, tilt: 3)
        r.scatter(.acorn, count: 4, seed: 112, size: 110...170, colours: [look.accentDeep], opacity: 0.04...0.07,
                  tilt: 0.5)
        r.scatter(.leaf, count: 26, seed: 113, size: 14...32, colours: leaves, opacity: 0.35...0.7, tilt: 3,
                  detail: look.accentDeep)
        r.scatter(.acorn, count: 8, seed: 114, size: 14...22, colours: [look.accentDeep, look.trim],
                  opacity: 0.4...0.7, tilt: 0.6, detail: look.second)

        // The garland across the top: leaves and acorns on a length of twine.
        let hangs: [Hang] = [
            Hang(glyph: .leaf, colour: look.accent, detail: look.accentDeep, size: 18, drop: 8),
            Hang(glyph: .leaf, colour: look.trim, detail: look.accentDeep, size: 17, drop: 8),
            Hang(glyph: .acorn, colour: look.accentDeep, detail: look.second, size: 14, drop: 9),
            Hang(glyph: .leaf, colour: look.second, detail: look.accentDeep, size: 18, drop: 8),
            Hang(glyph: .leaf, colour: copper, detail: look.accentDeep, size: 17, drop: 8),
            Hang(glyph: .acorn, colour: look.trim, detail: look.second, size: 14, drop: 9),
        ]
        swag(r, from: CGPoint(x: -10 * r.s, y: 1 * r.s), to: CGPoint(x: r.w * 0.55, y: 1 * r.s), sag: 12,
             count: 11, cord: look.second.opacity(0.9), hangs: hangs)
        swag(r, from: CGPoint(x: r.w * 0.45, y: 1 * r.s), to: CGPoint(x: r.w + 10 * r.s, y: 1 * r.s), sag: 12,
             count: 11, cord: look.second.opacity(0.9), hangs: hangs)

        // The harvest: stubble fields, corn at both edges, and pumpkins on the ground.
        r.hills(top: 0.935, rise: 8, length: 90, phase: 0.9, colour: look.second.opacity(0.4))
        r.hills(top: 0.965, rise: 6, length: 70, phase: 2.4, colour: look.accentDeep.opacity(0.32))
        cornStalk(r, x: r.w * 0.035, base: r.h * 0.97, height: 230, lean: 0.06)
        cornStalk(r, x: r.w * 0.085, base: r.h * 0.975, height: 160, lean: 0.1)
        cornStalk(r, x: r.w * 0.965, base: r.h * 0.97, height: 210, lean: -0.07)

        let ground: Double = r.h * 0.972
        let pumpkins: [(x: Double, size: Double)] = [(0.27, 50), (0.35, 34), (0.69, 44), (0.8, 30)]
        for pumpkin in pumpkins {
            let size: Double = pumpkin.size * r.s
            r.context.stamp(.pumpkin, at: CGPoint(x: r.w * pumpkin.x, y: ground - size * 0.42), size: size,
                            colour: look.accentLight, detail: look.accentDeep)
        }
        r.scatter(.leaf, count: 18, seed: 115, size: 12...24, ys: 0.94...0.995, colours: leaves,
                  opacity: 0.75...1.0, tilt: 3, detail: look.accentDeep)
    }

    /// A blue night of stars, with a string of stars and dreidels across the top and a menorah, every light lit.
    private static func hanukkah(_ r: Room) {
        let look = r.look
        r.sky([(look.deep, 0), (look.backdrop, 0.5), (look.lit, 1)])
        r.glow(at: CGPoint(x: r.w * 0.5, y: r.h), radius: r.h * 0.5, colour: look.trim, strength: 0.16)
        r.specks(count: 90, seed: 121, size: 1...2.8, ys: 0...0.8, colour: Color.white, opacity: 0.2...0.7)
        r.scatter(.sparkle, count: 16, seed: 122, size: 7...14, ys: 0...0.75, colours: [Color.white, look.accent],
                  opacity: 0.4...0.9)
        r.scatter(.starOfDavid, count: 3, seed: 123, size: 150...230, colours: [Color.white], opacity: 0.04...0.07,
                  tilt: 0.4)
        r.scatter(.starOfDavid, count: 14, seed: 124, size: 12...26, ys: 0.05...0.85,
                  colours: [look.accent, look.second], opacity: 0.2...0.5, tilt: 0.5)
        r.scatter(.dreidel, count: 6, seed: 125, size: 22...38, ys: 0.05...0.8, colours: [look.accent, look.trim],
                  opacity: 0.25...0.5, tilt: 0.6)
        r.scatter(.coin, count: 6, seed: 126, size: 12...20, ys: 0.05...0.8, colours: [look.trim],
                  opacity: 0.35...0.6, detail: Color(hex: 0x9A6700))

        // A string of stars and dreidels across the top.
        let hangs: [Hang] = [
            Hang(glyph: .starOfDavid, colour: look.accent, detail: look.backdrop, size: 16, drop: 9),
            Hang(glyph: .starOfDavid, colour: look.second, detail: look.backdrop, size: 14, drop: 8),
            Hang(glyph: .dreidel, colour: look.trim, detail: Color(hex: 0x9A6700), size: 17, drop: 10),
            Hang(glyph: .starOfDavid, colour: Color.white, detail: look.backdrop, size: 15, drop: 8),
        ]
        swag(r, from: CGPoint(x: -10 * r.s, y: 1 * r.s), to: CGPoint(x: r.w * 0.55, y: 1 * r.s), sag: 12,
             count: 10, cord: look.accent.opacity(0.7), hangs: hangs)
        swag(r, from: CGPoint(x: r.w * 0.45, y: 1 * r.s), to: CGPoint(x: r.w + 10 * r.s, y: 1 * r.s), sag: 12,
             count: 10, cord: look.accent.opacity(0.7), hangs: hangs)

        menorah(r, centre: r.w * 0.5, holders: r.h - 112 * r.s)
    }

    /// Evergreens in the snow, a string of lights across the top, and a tree dressed for the day.
    private static func christmas(_ r: Room) {
        let look = r.look
        let night = Color(hex: 0x04150F)
        r.sky([(look.deep, 0), (look.backdrop, 0.5), (look.lit, 1)])
        r.glow(at: CGPoint(x: r.w * 0.5, y: r.h), radius: r.h * 0.45, colour: look.accent, strength: 0.12)
        r.specks(count: 110, seed: 61, size: 1.2...3.4, colour: Color.white, opacity: 0.2...0.6)
        r.scatter(.snowflake, count: 22, seed: 62, size: 12...30, colours: [Color.white], opacity: 0.25...0.55,
                  tilt: 0.8)

        let base: Double = r.h * 0.97
        let trees: [(Double, Double)] = [(0.05, 120), (0.2, 90), (0.34, 70), (0.64, 80), (0.78, 105), (0.88, 145)]
        for tree in trees {
            r.pine(x: r.w * tree.0, base: base, height: tree.1, colour: night, snow: Color.white.opacity(0.8))
        }
        dress(r, x: r.w * 0.88, base: base, height: 145)
        r.hills(top: 0.975, rise: 5, length: 50, phase: 0.2, colour: Color.white.opacity(0.92))

        let bulbs: [Color] = [look.trim, look.accent, look.second, Color.white]
        r.lights(from: CGPoint(x: -10 * r.s, y: 1 * r.s), to: CGPoint(x: r.w * 0.55, y: 1 * r.s), sag: 9,
                 count: 9, colours: bulbs, wire: look.text.opacity(0.35))
        r.lights(from: CGPoint(x: r.w * 0.45, y: 1 * r.s), to: CGPoint(x: r.w + 10 * r.s, y: 1 * r.s), sag: 9,
                 count: 9, colours: bulbs, wire: look.text.opacity(0.35))
    }

    /// Midnight in the city: fireworks, gold and silver confetti, and the ball waiting at the top of its pole.
    private static func newYear(_ r: Room) {
        let look = r.look
        let night = Color(hex: 0x050609)
        r.sky([(look.deep, 0), (look.backdrop, 0.55), (look.lit, 1)])
        r.glow(at: CGPoint(x: r.w * 0.5, y: r.h), radius: r.h * 0.5, colour: look.accent, strength: 0.14)
        r.specks(count: 70, seed: 131, size: 1...2.6, ys: 0...0.7, colour: look.text, opacity: 0.15...0.6)
        // Fainter than the Fourth of July's: these two sit behind the buttons at the top of the screen.
        r.burst(at: CGPoint(x: r.w * 0.2, y: r.h * 0.2), radius: 64, colour: look.accent, accent: Color.white, rays: 18,
                opacity: 0.55)
        r.burst(at: CGPoint(x: r.w * 0.84, y: r.h * 0.13), radius: 50, colour: look.second, accent: Color.white,
                rays: 16, opacity: 0.5)
        r.scatter(.sparkle, count: 18, seed: 132, size: 6...13, ys: 0...0.75,
                  colours: [look.accent, look.trim, Color.white], opacity: 0.4...0.9)
        r.scatter(.confetti, count: 46, seed: 133, size: 8...15,
                  colours: [look.accent, look.trim, look.second, Color(hex: 0x6EF3C5)], opacity: 0.45...0.85,
                  tilt: 3)

        let base: Double = r.h * 0.975
        skyline(r, base: base, colour: night)

        // The ball, at the top of its pole above the rooftops.
        let pole: Double = r.w * 0.78
        let top: Double = r.h * 0.77
        var mast = Path()
        mast.move(to: CGPoint(x: pole, y: base - 30 * r.s))
        mast.addLine(to: CGPoint(x: pole, y: top))
        r.context.stroke(mast, with: .color(look.trim.opacity(0.9)), lineWidth: max(1, 2 * r.s))
        let ball = CGPoint(x: pole, y: top - 13 * r.s)
        r.halo(at: ball, radius: 52 * r.s, colour: look.accent, strength: 0.42)
        r.context.stamp(.ball, at: ball, size: 30 * r.s, colour: look.trim, detail: night.opacity(0.85))
        r.context.stamp(.sparkle, at: CGPoint(x: pole + 20 * r.s, y: top - 28 * r.s), size: 11 * r.s,
                        colour: Color.white)
        r.context.stamp(.sparkle, at: CGPoint(x: pole - 18 * r.s, y: top - 8 * r.s), size: 8 * r.s,
                        colour: look.accent)
    }

    // MARK: Seasons

    /// A snow day: flakes, frosted pines, drifts and icicles.
    private static func winter(_ r: Room) {
        let look = r.look
        r.sky([(look.lit, 0), (look.backdrop, 0.55), (look.deep, 1)])
        r.scatter(.snowflake, count: 26, seed: 71, size: 12...34, colours: [look.accent, look.accentLight],
                  opacity: 0.18...0.4, tilt: 0.9)
        r.specks(count: 90, seed: 72, size: 2...5, colour: Color.white, opacity: 0.6...0.95)

        let pines: [(Double, Double)] = [(0.06, 150), (0.17, 100), (0.3, 70), (0.7, 80), (0.83, 120), (0.94, 160)]
        for pine in pines {
            r.pine(x: r.w * pine.0, base: r.h * 0.97, height: pine.1, colour: look.accentDeep.opacity(0.34),
                   snow: Color.white)
        }
        r.hills(top: 0.955, rise: 8, length: 80, phase: 1.2, colour: Color.white.opacity(0.92))
        r.hills(top: 0.985, rise: 5, length: 60, phase: 0.2, colour: Color.white)

        var dice = Dice(seed: 77)
        var x: Double = 0
        while x < r.w {
            let wide: Double = dice.between(5, 10) * r.s
            let long: Double = dice.between(10, 34) * r.s
            var spike = Path()
            spike.move(to: CGPoint(x: x, y: 0))
            spike.addLine(to: CGPoint(x: x + wide, y: 0))
            spike.addLine(to: CGPoint(x: x + wide / 2, y: long))
            spike.closeSubpath()
            r.fill(spike, look.trim.opacity(0.9))
            x += wide * 1.1
        }
    }

    /// Green hills, wild flowers, a blossom branch, drifting petals and a passing shower.
    private static func spring(_ r: Room) {
        let look = r.look
        r.sky([(look.lit, 0), (look.backdrop, 0.55), (look.deep, 1)])
        r.cloud(x: r.w * 0.2, y: r.h * 0.2, size: 52, colour: Color.white, opacity: 0.85)
        r.scatter(.drop, count: 14, seed: 85, size: 8...13, xs: 0.06...0.34, ys: 0.23...0.34,
                  colours: [look.accent], opacity: 0.35...0.6, tilt: 0.15)
        r.scatter(.drop, count: 22, seed: 86, size: 6...12, colours: [look.trim], opacity: 0.45...0.8, tilt: 3)

        r.hills(top: 0.84, rise: 16, length: 120, phase: 0.3, colour: Color(hex: 0x7BC96F).opacity(0.3))
        r.hills(top: 0.89, rise: 14, length: 90, phase: 1.7, colour: Color(hex: 0x4CAF50).opacity(0.35))
        r.hills(top: 0.95, rise: 10, length: 70, phase: 2.9, colour: look.inTune.opacity(0.45))
        r.scatter(.flower, count: 26, seed: 81, size: 10...20, ys: 0.88...0.99,
                  colours: [look.trim, Color.white, look.second], opacity: 0.8...1.0, detail: Color(hex: 0xFFB703))

        // A branch of blossom across the top.
        // It stays above the clock and the battery: the status bar is drawn over it.
        let start = CGPoint(x: r.w + 12 * r.s, y: -2 * r.s)
        let end = CGPoint(x: r.w * 0.5, y: r.h * 0.016)
        let bend = CGPoint(x: r.w * 0.8, y: r.h * 0.026)
        var branch = Path()
        branch.move(to: start)
        branch.addQuadCurve(to: end, control: bend)
        r.context.stroke(branch, with: .color(Color(hex: 0x7B4B2A).opacity(0.75)),
                         style: StrokeStyle(lineWidth: max(1.5, 4 * r.s), lineCap: .round))
        var dice = Dice(seed: 82)
        for k in 0..<11 {
            let spot = r.along(start, bend, end, 0.06 + Double(k) / 11 * 0.92)
            let x: Double = Double(spot.x) + dice.between(-6, 6) * r.s
            let y: Double = Double(spot.y) + dice.between(-6, 8) * r.s
            let colour: Color = k % 3 == 0 ? Color.white : look.trim
            r.context.stamp(.flower, at: CGPoint(x: x, y: y), size: dice.between(11, 19) * r.s,
                            turn: dice.between(-0.6, 0.6), colour: colour, detail: Color(hex: 0xFFB703))
        }
    }

    /// Dusk by the sea: the sun going down, its glitter on the water, palms and a sailboat.
    private static func summer(_ r: Room) {
        let look = r.look
        let shadow = Color(hex: 0x120826)
        let horizon: Double = r.h * 0.84
        r.sky([(look.deep, 0), (look.backdrop, 0.45), (look.lit, 0.84), (look.lit, 1)])
        r.specks(count: 40, seed: 101, size: 1...2.2, ys: 0...0.4, colour: Color.white, opacity: 0.1...0.5)

        let sun = CGPoint(x: r.w * 0.5, y: horizon)
        r.orb(at: sun, radius: 48 * r.s, colour: Color(hex: 0xFFD27A), halo: look.accent, haloStrength: 0.42)

        // The sea covers the lower half of the sun.
        let sea = Path(CGRect(x: 0, y: horizon, width: r.w, height: r.h - horizon))
        let water = Gradient(colors: [Color(hex: 0x6B2A52), look.backdrop, look.deep])
        r.context.fill(sea, with: .linearGradient(water, startPoint: CGPoint(x: 0, y: horizon),
                                                  endPoint: CGPoint(x: 0, y: r.h)))
        for line in 0..<8 {
            let across: Double = (48 - Double(line) * 4) * r.s
            let y: Double = horizon + (6 + Double(line) * 9) * r.s
            var glitter = Path()
            glitter.move(to: CGPoint(x: Double(sun.x) - across, y: y))
            glitter.addLine(to: CGPoint(x: Double(sun.x) + across, y: y))
            let fade: Double = 0.55 - Double(line) * 0.045
            let dashes: [CGFloat] = [CGFloat(14 * r.s), CGFloat(6 * r.s)]
            r.context.stroke(glitter, with: .color(Color(hex: 0xFFD27A).opacity(fade)),
                             style: StrokeStyle(lineWidth: CGFloat(max(1, 2.2 * r.s)), lineCap: .round, dash: dashes))
        }
        for line in 0..<3 {
            let swell = r.wave(y: horizon + (24 + Double(line) * 38) * r.s, amplitude: 3, length: 40,
                               phase: Double(line) * 1.3)
            r.context.stroke(swell, with: .color(Color.white.opacity(0.12)), lineWidth: max(0.8, 1.4 * r.s))
        }
        sailboat(r, x: r.w * 0.8, base: horizon, colour: shadow)

        // The shore, with a palm on each side.
        r.hills(top: 0.93, rise: 10, length: 90, phase: 0.4, colour: shadow.opacity(0.95))
        palm(r, base: CGPoint(x: r.w * 0.07, y: r.h * 0.94), height: 230, lean: 0.22, colour: shadow)
        palm(r, base: CGPoint(x: r.w * 0.95, y: r.h * 0.945), height: 150, lean: -0.2, colour: shadow)
        gull(r, x: r.w * 0.58, y: r.h * 0.16, size: 11)
        gull(r, x: r.w * 0.66, y: r.h * 0.19, size: 8)
        gull(r, x: r.w * 0.2, y: r.h * 0.3, size: 9)
    }

    /// A low harvest moon, bare branches, hills and falling leaves.
    private static func autumn(_ r: Room) {
        let look = r.look
        let earth = Color(hex: 0x120A05)
        r.sky([(look.deep, 0), (look.backdrop, 0.55), (look.lit, 1)])
        r.specks(count: 24, seed: 91, size: 1...2, ys: 0...0.5, colour: look.text, opacity: 0.12...0.4)
        r.orb(at: CGPoint(x: r.w * 0.48, y: r.h * 0.88), radius: 62 * r.s, colour: Color(hex: 0xF2B04A),
              halo: Color(hex: 0xE8832A), haloStrength: 0.34)
        r.hills(top: 0.9, rise: 12, length: 90, phase: 2.0, colour: earth)
        r.bareTree(base: CGPoint(x: r.w * 0.88, y: r.h * 0.9 + 4 * r.s), height: 200, colour: earth, seed: 92)

        let leaves: [Color] = [look.trim, look.accent, Color(hex: 0xD9381E), look.second]
        r.scatter(.leaf, count: 34, seed: 93, size: 14...36, colours: leaves, opacity: 0.4...0.75, tilt: 3,
                  detail: Color(hex: 0x3A1F0F))
        r.scatter(.leaf, count: 26, seed: 94, size: 14...28, ys: 0.93...0.995, colours: leaves,
                  opacity: 0.8...1.0, tilt: 3, detail: Color(hex: 0x3A1F0F))
    }

    // MARK: Pieces

    /// A picture hung from a cord, and where it hangs.
    private struct Hang {
        let glyph: Glyph
        let colour: Color
        let detail: Color?
        let size: Double
        /// How far below the cord its middle sits.
        let drop: Double
    }

    /// A cord swagged between two points with a picture hung from it every so often.
    private static func swag(_ r: Room, from a: CGPoint, to b: CGPoint, sag: Double, count: Int, cord: Color,
                             hangs: [Hang]) {
        guard !hangs.isEmpty else { return }
        let dip: Double = sag * r.s
        let control = CGPoint(x: (Double(a.x) + Double(b.x)) / 2, y: (Double(a.y) + Double(b.y)) / 2 + dip * 2)
        var line = Path()
        line.move(to: a)
        line.addQuadCurve(to: b, control: control)
        r.context.stroke(line, with: .color(cord), lineWidth: max(1, 1.6 * r.s))

        for k in 0..<count {
            let t: Double = (Double(k) + 0.5) / Double(count)
            let spot = r.along(a, control, b, t)
            let hang: Hang = hangs[k % hangs.count]
            let place = CGPoint(x: Double(spot.x), y: Double(spot.y) + hang.drop * r.s)
            // A leaf's stem is at its foot, so it is turned over to hang by it.
            let turn: Double
            if hang.glyph == .leaf {
                turn = Double.pi + wobble(k, 21) * 0.5
            } else {
                turn = wobble(k, 22) * 0.4
            }
            r.context.stamp(hang.glyph, at: place, size: hang.size * r.s, turn: turn,
                            colour: hang.colour, detail: hang.detail)
        }
    }

    /// A stalk of corn with arching leaves and an ear.
    private static func cornStalk(_ r: Room, x: Double, base: Double, height: Double, lean: Double) {
        let tall: Double = height * r.s
        let green = Color(hex: 0x8A9A3B)
        let foot = CGPoint(x: x, y: base)
        let bend = CGPoint(x: x + lean * tall * 0.1, y: base - tall * 0.6)
        let top = CGPoint(x: x + lean * tall, y: base - tall)

        var stalk = Path()
        stalk.move(to: foot)
        stalk.addQuadCurve(to: top, control: bend)
        r.context.stroke(stalk, with: .color(green), style: StrokeStyle(lineWidth: max(1.5, 3.4 * r.s), lineCap: .round))

        var blades = Path()
        for k in 0..<6 {
            let t: Double = 0.22 + Double(k) * 0.12
            let from = r.along(foot, bend, top, t)
            let side: Double = k % 2 == 0 ? 1 : -1
            let reach: Double = tall * (0.34 - Double(k) * 0.03)
            let tip = CGPoint(x: Double(from.x) + side * reach, y: Double(from.y) + reach * 0.35)
            let arch = CGPoint(x: Double(from.x) + side * reach * 0.55, y: Double(from.y) - reach * 0.32)
            blades.move(to: from)
            blades.addQuadCurve(to: tip, control: arch)
        }
        r.context.stroke(blades, with: .color(green), style: StrokeStyle(lineWidth: max(1.2, 3 * r.s), lineCap: .round))

        // The ear, in its husk, a little below the middle.
        let ear = r.along(foot, bend, top, 0.5)
        let across: Double = 4.5 * r.s
        let long: Double = 20 * r.s
        let left: Double = Double(ear.x) + 2 * r.s
        let upper: Double = Double(ear.y) - long / 2
        r.fill(Path(ellipseIn: CGRect(x: left, y: upper, width: across * 2, height: long)), Color(hex: 0xE9B949))
        var husk = Path()
        husk.move(to: CGPoint(x: left + across, y: upper + long))
        husk.addQuadCurve(to: CGPoint(x: left + across, y: upper + long * 0.18),
                          control: CGPoint(x: left - across * 0.9, y: upper + long / 2))
        r.context.stroke(husk, with: .color(green), style: StrokeStyle(lineWidth: max(1.2, 2.4 * r.s), lineCap: .round))
    }

    /// A menorah with its nine lights lit: eight arms and the helper candle in the middle, standing
    /// so that its arms rise out of the bar at the foot of the screen. It is as wide as it is tall, so
    /// that the candles stay in the gap between the two buttons at the foot of the metronome and the
    /// label of the one on the left is never written over a flame.
    private static func menorah(_ r: Room, centre: Double, holders: Double) {
        let look = r.look
        let u: Double = r.s
        let gap: Double = 10.5 * u
        let bowl: Double = 30 * u
        let silver: Color = look.accent.opacity(0.92)

        // The stem, and four arms on each side, each a half ellipse that meets the stem low down.
        var frame = Path()
        frame.move(to: CGPoint(x: centre, y: holders - 16 * u))
        frame.addLine(to: CGPoint(x: centre, y: holders + bowl + 40 * u))
        for reach in 1...4 {
            for side in [-1.0, 1.0] {
                let wide: Double = Double(reach) * gap
                for step in 0...16 {
                    let t: Double = Double(step) / 16 * Double.pi / 2
                    let point = CGPoint(x: centre + side * wide * sin(t), y: holders + bowl * cos(t))
                    if step == 0 {
                        frame.move(to: point)
                    } else {
                        frame.addLine(to: point)
                    }
                }
            }
        }
        r.context.stroke(frame, with: .color(silver), style: StrokeStyle(lineWidth: max(1.6, 3.4 * u), lineCap: .round))

        // The candles, the helper a little higher than the rest, each with a flame and its glow.
        for light in -4...4 {
            let x: Double = centre + Double(light) * gap
            let seat: Double = light == 0 ? holders - 16 * u : holders
            let height: Double = (light == 0 ? 18 : 15) * u
            r.fill(Path(roundedRect: CGRect(x: x - 4.3 * u, y: seat - 1 * u, width: 8.6 * u, height: 3.2 * u),
                        cornerRadius: 1.4 * u), silver)
            r.fill(Path(roundedRect: CGRect(x: x - 2.1 * u, y: seat - height, width: 4.2 * u, height: height),
                        cornerRadius: 1.1 * u), Color.white.opacity(0.94))
            let flame = CGPoint(x: x, y: seat - height - 7 * u)
            r.halo(at: flame, radius: 17 * u, colour: look.trim, strength: 0.5)
            r.context.stamp(.flame, at: flame, size: 12.5 * u, colour: look.trim, detail: Color(hex: 0xFFF6D0))
        }
    }

    /// A city skyline in silhouette with some of its windows lit.
    private static func skyline(_ r: Room, base: Double, colour: Color) {
        let look = r.look
        let u: Double = r.s
        var dice = Dice(seed: 134)
        var towers = Path()
        var windows = Path()
        var x: Double = -4 * u
        while x < r.w {
            let wide: Double = dice.between(20, 38) * u
            let tall: Double = dice.between(18, 64) * u
            towers.addRect(CGRect(x: x, y: base - tall, width: wide, height: tall + 8 * u))
            var wy: Double = base - tall + 6 * u
            while wy < base - 4 * u {
                var wx: Double = x + 4 * u
                while wx < x + wide - 5 * u {
                    if dice.next() < 0.45 {
                        windows.addRect(CGRect(x: wx, y: wy, width: 2.4 * u, height: 3 * u))
                    }
                    wx += 6 * u
                }
                wy += 8 * u
            }
            x += wide + dice.between(0, 3) * u
        }
        r.fill(towers, colour)
        r.fill(windows, look.accent.opacity(0.7))
    }

    /// A fringe of grass along the bottom.
    private static func grass(_ r: Room, base: Double, tall: ClosedRange<Double>, colour: Color, seed: UInt64) {
        var dice = Dice(seed: seed)
        var blades = Path()
        let floor: Double = r.h * base
        let step: Double = 7 * r.s
        var x: Double = -step
        while x < r.w + step {
            let height: Double = dice.between(tall.lowerBound, tall.upperBound) * r.s
            let lean: Double = dice.between(-5, 5) * r.s
            blades.move(to: CGPoint(x: x - 3.2 * r.s, y: floor))
            blades.addLine(to: CGPoint(x: x + lean, y: floor - height))
            blades.addLine(to: CGPoint(x: x + 3.2 * r.s, y: floor))
            blades.closeSubpath()
            x += step * dice.between(0.7, 1.2)
        }
        r.fill(blades, colour)
    }

    /// A haunted house in silhouette, with its windows lit.
    private static func house(_ r: Room, x: Double, base: Double, colour: Color) {
        let look = r.look
        let u: Double = 90 * r.s
        r.fill(Path(CGRect(x: x - 0.5 * u, y: base - 0.5 * u, width: u, height: 0.55 * u)), colour)
        var roof = Path()
        roof.move(to: CGPoint(x: x - 0.58 * u, y: base - 0.5 * u))
        roof.addLine(to: CGPoint(x: x, y: base - 0.95 * u))
        roof.addLine(to: CGPoint(x: x + 0.58 * u, y: base - 0.5 * u))
        roof.closeSubpath()
        r.fill(roof, colour)
        r.fill(Path(CGRect(x: x - 0.5 * u, y: base - 0.8 * u, width: 0.22 * u, height: 0.4 * u)), colour)
        var spire = Path()
        spire.move(to: CGPoint(x: x - 0.54 * u, y: base - 0.8 * u))
        spire.addLine(to: CGPoint(x: x - 0.39 * u, y: base - 1.08 * u))
        spire.addLine(to: CGPoint(x: x - 0.24 * u, y: base - 0.8 * u))
        spire.closeSubpath()
        r.fill(spire, colour)

        let windows: [(Double, Double)] = [(-0.3, -0.38), (0.05, -0.38), (0.3, -0.38), (-0.44, -0.66)]
        for window in windows {
            let box = CGRect(x: x + window.0 * u, y: base + window.1 * u, width: 0.1 * u, height: 0.14 * u)
            r.glow(at: CGPoint(x: box.midX, y: box.midY), radius: 0.3 * u, colour: look.accent, strength: 0.4)
            r.fill(Path(box), look.accentLight)
        }
    }

    /// A jack-o'-lantern with a lit face.
    private static func lantern(_ r: Room, x: Double, y: Double, size: Double) {
        let look = r.look
        let u: Double = size * r.s
        let centre = CGPoint(x: x, y: y - u * 0.45)
        r.glow(at: centre, radius: u * 1.3, colour: look.accent, strength: 0.4)
        r.context.stamp(.pumpkin, at: centre, size: u, colour: look.accent, detail: look.accentDeep)
        let glow = Color(hex: 0xFFE066)
        for side in [-1.0, 1.0] {
            var eye = Path()
            eye.move(to: CGPoint(x: x + side * 0.22 * u, y: Double(centre.y) - 0.14 * u))
            eye.addLine(to: CGPoint(x: x + side * 0.1 * u, y: Double(centre.y) - 0.02 * u))
            eye.addLine(to: CGPoint(x: x + side * 0.34 * u, y: Double(centre.y) - 0.02 * u))
            eye.closeSubpath()
            r.fill(eye, glow)
        }
        var mouth = Path()
        mouth.move(to: CGPoint(x: x - 0.28 * u, y: Double(centre.y) + 0.12 * u))
        let teeth: [Double] = [-0.18, -0.09, 0, 0.09, 0.18, 0.28]
        for (index, tooth) in teeth.enumerated() {
            let down: Double = index % 2 == 0 ? 0.28 : 0.14
            mouth.addLine(to: CGPoint(x: x + tooth * u, y: Double(centre.y) + down * u))
        }
        mouth.closeSubpath()
        r.fill(mouth, glow)
    }

    /// A cobweb across the top-left corner.
    private static func web(_ r: Room) {
        let look = r.look
        let reach: Double = 78 * r.s
        let spokes = 6
        var strands = Path()
        for k in 0..<spokes {
            let angle: Double = Double(k) / Double(spokes - 1) * Double.pi / 2
            strands.move(to: CGPoint(x: 0, y: 0))
            strands.addLine(to: CGPoint(x: cos(angle) * reach, y: sin(angle) * reach))
        }
        for ring in 1...4 {
            let radius: Double = reach * Double(ring) / 4
            for k in 0..<(spokes - 1) {
                let from: Double = Double(k) / Double(spokes - 1) * Double.pi / 2
                let to: Double = Double(k + 1) / Double(spokes - 1) * Double.pi / 2
                let middle: Double = (from + to) / 2
                strands.move(to: CGPoint(x: cos(from) * radius, y: sin(from) * radius))
                strands.addQuadCurve(to: CGPoint(x: cos(to) * radius, y: sin(to) * radius),
                                     control: CGPoint(x: cos(middle) * radius * 0.86, y: sin(middle) * radius * 0.86))
            }
        }
        r.context.stroke(strands, with: .color(look.text.opacity(0.32)), lineWidth: max(0.5, 0.9 * r.s))
    }

    /// A fir tree hung with baubles and topped with a star.
    private static func dress(_ r: Room, x: Double, base: Double, height: Double) {
        let look = r.look
        let tall: Double = height * r.s
        var dice = Dice(seed: 63)
        let colours: [Color] = [look.trim, look.accent, Color.white, look.second]
        for k in 0..<16 {
            let down: Double = dice.between(0.22, 0.94)
            let half: Double = tall * (0.10 + 0.24 * down) * 0.8
            let across: Double = dice.between(-1, 1) * half
            let spot = CGPoint(x: x + across, y: base - tall + tall * down)
            r.context.stamp(.bauble, at: spot, size: 8 * r.s, colour: colours[k % colours.count])
        }
        r.context.stamp(.star, at: CGPoint(x: x, y: base - tall - 2 * r.s), size: 18 * r.s, colour: look.accent)
    }

    /// A palm, leaning out over the water.
    private static func palm(_ r: Room, base: CGPoint, height: Double, lean: Double, colour: Color) {
        let tall: Double = height * r.s
        let top = CGPoint(x: Double(base.x) + lean * tall, y: Double(base.y) - tall)
        let bend = CGPoint(x: Double(base.x) + lean * tall * 0.1, y: Double(base.y) - tall * 0.55)
        var trunk = Path()
        trunk.move(to: base)
        trunk.addQuadCurve(to: top, control: bend)
        r.context.stroke(trunk, with: .color(colour), style: StrokeStyle(lineWidth: max(2, 7 * r.s), lineCap: .round))

        let angles: [Double] = [-175, -148, -120, -92, -64, -36, -8]
        let reach: Double = tall * 0.42
        var fronds = Path()
        for degrees in angles {
            let a: Double = degrees * Double.pi / 180
            let tip = CGPoint(x: Double(top.x) + cos(a) * reach, y: Double(top.y) + sin(a) * reach + reach * 0.4)
            let arch = CGPoint(x: Double(top.x) + cos(a) * reach * 0.55, y: Double(top.y) + sin(a) * reach * 0.55 - reach * 0.3)
            fronds.move(to: top)
            fronds.addQuadCurve(to: tip, control: arch)
        }
        r.context.stroke(fronds, with: .color(colour), style: StrokeStyle(lineWidth: max(1.5, 4 * r.s), lineCap: .round))
    }

    private static func gull(_ r: Room, x: Double, y: Double, size: Double) {
        let u: Double = size * r.s
        var wings = Path()
        wings.move(to: CGPoint(x: x - u, y: y))
        wings.addQuadCurve(to: CGPoint(x: x, y: y + u * 0.15), control: CGPoint(x: x - u * 0.5, y: y - u * 0.55))
        wings.addQuadCurve(to: CGPoint(x: x + u, y: y), control: CGPoint(x: x + u * 0.5, y: y - u * 0.55))
        r.context.stroke(wings, with: .color(Color(hex: 0xFFE9D0).opacity(0.7)),
                         style: StrokeStyle(lineWidth: max(1, 1.8 * r.s), lineCap: .round, lineJoin: .round))
    }

    private static func sailboat(_ r: Room, x: Double, base: Double, colour: Color) {
        let u: Double = 26 * r.s
        let sail = Color(hex: 0xFFE9D0)
        var mainsail = Path()
        mainsail.move(to: CGPoint(x: x, y: base - 1.5 * u))
        mainsail.addLine(to: CGPoint(x: x + 0.6 * u, y: base - 0.2 * u))
        mainsail.addLine(to: CGPoint(x: x, y: base - 0.2 * u))
        mainsail.closeSubpath()
        r.fill(mainsail, sail.opacity(0.85))
        var jib = Path()
        jib.move(to: CGPoint(x: x - 0.1 * u, y: base - 1.1 * u))
        jib.addLine(to: CGPoint(x: x - 0.55 * u, y: base - 0.2 * u))
        jib.addLine(to: CGPoint(x: x - 0.1 * u, y: base - 0.2 * u))
        jib.closeSubpath()
        r.fill(jib, sail.opacity(0.7))
        var hull = Path()
        hull.move(to: CGPoint(x: x - 0.65 * u, y: base - 0.2 * u))
        hull.addLine(to: CGPoint(x: x + 0.7 * u, y: base - 0.2 * u))
        hull.addLine(to: CGPoint(x: x + 0.48 * u, y: base + 0.1 * u))
        hull.addLine(to: CGPoint(x: x - 0.42 * u, y: base + 0.1 * u))
        hull.closeSubpath()
        r.fill(hull, colour)
    }
}
