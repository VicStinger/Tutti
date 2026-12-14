import SwiftUI

/// The app's name in the seasonal themes: a script or a poster face, with a small picture perched on the end.
struct SeasonalWordmark: View {
    let look: Look
    let size: CGFloat

    var body: some View {
        switch look.id {
        case .hall, .sheet, .stadium, .chalk, .pit, .school:
            EmptyView()
        case .valentine:
            lettered("SnellRoundhand-Bold", 1.15, look.accent, .heart, look.accentLight)
        case .stpatrick:
            lettered("HoeflerText-BlackItalic", 1.0, look.accentDeep, .shamrock, look.accent)
        case .easter:
            lettered("BradleyHandITCTT-Bold", 1.2, look.accent, .egg, Color(hex: 0xF06CA6), detail: Color.white)
        case .july4:
            lettered("Superclarendon-BlackItalic", 0.9, Color.white, .star, look.accent)
                .shadow(color: look.accent, radius: 0, x: 2, y: 2)
        case .halloween:
            lettered("Papyrus", 1.0, look.accent, .bat, look.second)
                .shadow(color: look.accent.opacity(0.65), radius: 7)
        case .thanksgiving:
            lettered("Marion-Bold", 1.1, look.accent, .acorn, look.trim, detail: look.second)
        case .hanukkah:
            lettered("TrebuchetMS-Bold", 1.0, look.text, .starOfDavid, look.trim, detail: look.deep)
        case .christmas:
            lettered("Palatino-BoldItalic", 1.05, look.accent, .bauble, look.trim, detail: Color.white)
        case .newyear:
            lettered("Didot-Bold", 1.1, look.accent, .sparkle, look.trim)
                .shadow(color: look.accent.opacity(0.5), radius: 6)
        case .winter:
            lettered("Optima-BoldItalic", 1.0, look.accentDeep, .snowflake, look.accentLight)
        case .spring:
            lettered("GillSans-BoldItalic", 1.1, look.accent, .flower, look.trim, detail: look.second)
        case .summer:
            lettered("Futura-Bold", 0.98, look.text, .sun, look.accent)
        case .autumn:
            lettered("IowanOldStyle-BoldItalic", 1.05, look.accent, .leaf, Color(hex: 0xE2762B),
                     detail: look.accentDeep)
        }
    }

    private func lettered(_ font: String, _ scale: CGFloat, _ ink: Color, _ glyph: Glyph, _ spark: Color,
                          detail: Color? = nil) -> some View {
        Text("Tutti")
            .font(.custom(font, fixedSize: size * scale))
            .foregroundStyle(ink)
            .overlay(alignment: .topTrailing) {
                Canvas { context, box in
                    let across = Double(min(box.width, box.height))
                    context.stamp(glyph, at: CGPoint(x: box.width / 2, y: box.height / 2), size: across * 0.9,
                                  colour: spark, detail: detail)
                }
                .frame(width: size * 0.45, height: size * 0.45)
                .offset(x: size * 0.08, y: -size * 0.1)
            }
    }
}

/// The line between the stage and the tabs, in the seasonal themes. It is drawn straddling the top of the
/// tab bar: hanging things below the line and growing things above it.
struct SeasonalEdge: View {
    let look: Look

    var body: some View {
        Canvas { context, size in
            SeasonalEdge.paint(look, context, Double(size.width), Double(size.height))
        }
        .frame(height: 24)
        .offset(y: -12)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private static func paint(_ look: Look, _ context: GraphicsContext, _ w: Double, _ h: Double) {
        let y: Double = h / 2
        switch look.id {
        case .hall, .sheet, .stadium, .chalk, .pit, .school: break
        case .valentine: lace(look, context, w, y)
        case .stpatrick: clover(look, context, w, y)
        case .easter: meadow(look, context, w, y)
        case .july4: ribbon(look, context, w, y)
        case .halloween: bunting(look, context, w, y)
        case .thanksgiving: harvest(look, context, w, y)
        case .hanukkah: stars(look, context, w, y)
        case .christmas: lights(look, context, w, y)
        case .newyear: streamers(look, context, w, y)
        case .winter: icicles(look, context, w, y)
        case .spring: vine(look, context, w, y)
        case .summer: surf(look, context, w, y)
        case .autumn: leaves(look, context, w, y)
        }
    }

    private static func rule(_ context: GraphicsContext, _ y: Double, _ w: Double, _ colour: Color, _ width: Double) {
        var line = Path()
        line.move(to: CGPoint(x: 0, y: y))
        line.addLine(to: CGPoint(x: w, y: y))
        context.stroke(line, with: .color(colour), lineWidth: width)
    }

    /// Scalloped lace.
    private static func lace(_ look: Look, _ context: GraphicsContext, _ w: Double, _ y: Double) {
        rule(context, y, w, look.accent.opacity(0.8), 1.2)
        var scallops = Path()
        var x: Double = 0
        while x < w {
            var arc = Path()
            arc.addArc(center: CGPoint(x: x + 5, y: y), radius: 5,
                       startAngle: .degrees(0), endAngle: .degrees(180), clockwise: false)
            scallops.addPath(arc)
            x += 10
        }
        context.fill(scallops, with: .color(look.trim.opacity(0.5)))
        context.stroke(scallops, with: .color(look.accent.opacity(0.75)), lineWidth: 0.9)
    }

    /// A green line with gold coins and the odd shamrock.
    private static func clover(_ look: Look, _ context: GraphicsContext, _ w: Double, _ y: Double) {
        rule(context, y, w, look.accent, 2)
        var x: Double = 7
        var k = 0
        while x < w {
            if k % 4 == 3 {
                context.stamp(.shamrock, at: CGPoint(x: x, y: y - 6), size: 12, turn: wobble(k, 2) * 0.4,
                              colour: look.accent)
            } else {
                context.fill(Path.circle(center: CGPoint(x: x, y: y), radius: 2.4), with: .color(look.trim))
            }
            x += 14
            k += 1
        }
    }

    /// Grass with a few eggs in it.
    private static func meadow(_ look: Look, _ context: GraphicsContext, _ w: Double, _ y: Double) {
        let tints: [Color] = [look.trim, look.second, look.accent]
        var egg: Double = 20
        var n = 0
        while egg < w {
            context.stamp(.egg, at: CGPoint(x: egg, y: y - 3), size: 10, turn: wobble(n, 9) * 0.4,
                          colour: tints[n % 3], detail: Color.white.opacity(0.8))
            egg += 46
            n += 1
        }
        var blades = Path()
        var x: Double = 0
        var k = 0
        while x < w {
            let tall: Double = 4 + 5 * abs(wobble(k, 4))
            blades.move(to: CGPoint(x: x, y: y + 2))
            blades.addLine(to: CGPoint(x: x + 2.2 + wobble(k, 5), y: y - tall))
            blades.addLine(to: CGPoint(x: x + 4.4, y: y + 2))
            blades.closeSubpath()
            x += 4.4
            k += 1
        }
        context.fill(blades, with: .color(Color(hex: 0x5DB866)))
    }

    /// A strip of stars over red and white stripes.
    private static func ribbon(_ look: Look, _ context: GraphicsContext, _ w: Double, _ y: Double) {
        context.fill(Path(CGRect(x: 0, y: y - 4, width: w, height: 4)), with: .color(look.second))
        var star: Double = 9
        while star < w {
            context.stamp(.star, at: CGPoint(x: star, y: y - 2), size: 3.8, colour: Color.white)
            star += 18
        }
        var x: Double = 0
        var k = 0
        while x < w {
            let piece = CGRect(x: x, y: y, width: 12, height: 4)
            context.fill(Path(piece), with: .color(k % 2 == 0 ? look.accent : Color.white))
            x += 12
            k += 1
        }
    }

    /// Pennants on a string.
    private static func bunting(_ look: Look, _ context: GraphicsContext, _ w: Double, _ y: Double) {
        rule(context, y, w, look.accent.opacity(0.8), 1)
        var x: Double = 0
        var k = 0
        while x < w {
            var flag = Path()
            flag.move(to: CGPoint(x: x, y: y))
            flag.addLine(to: CGPoint(x: x + 10, y: y))
            flag.addLine(to: CGPoint(x: x + 5, y: y + 8))
            flag.closeSubpath()
            context.fill(flag, with: .color(k % 2 == 0 ? look.accent : look.second))
            x += 11
            k += 1
        }
    }

    /// A garland of acorns and turning leaves on a length of twine.
    private static func harvest(_ look: Look, _ context: GraphicsContext, _ w: Double, _ y: Double) {
        rule(context, y, w, look.second.opacity(0.9), 1.6)
        let leaves: [Color] = [look.accent, look.trim, look.second]
        var x: Double = 9
        var k = 0
        while x < w {
            if k % 2 == 0 {
                context.stamp(.acorn, at: CGPoint(x: x, y: y + 5), size: 11, turn: wobble(k, 3) * 0.3,
                              colour: look.accentDeep, detail: look.second)
            } else {
                context.stamp(.leaf, at: CGPoint(x: x, y: y - 3), size: 11, turn: wobble(k, 4) * 1.1,
                              colour: leaves[(k / 2) % leaves.count])
            }
            x += 17
            k += 1
        }
    }

    /// A silver cord hung with stars and the odd dreidel, and beads of gold between them.
    private static func stars(_ look: Look, _ context: GraphicsContext, _ w: Double, _ y: Double) {
        rule(context, y, w, look.accent.opacity(0.75), 1)
        var x: Double = 10
        var k = 0
        while x < w {
            if k % 5 == 4 {
                context.stamp(.dreidel, at: CGPoint(x: x, y: y + 5), size: 12, colour: look.trim)
            } else {
                context.stamp(.starOfDavid, at: CGPoint(x: x, y: y + 4), size: 10, colour: look.accent,
                              detail: look.backdrop)
            }
            context.fill(Path.circle(center: CGPoint(x: x + 9, y: y), radius: 1.7), with: .color(look.trim))
            x += 18
            k += 1
        }
    }

    /// A string of lit bulbs, swagged along the top.
    private static func lights(_ look: Look, _ context: GraphicsContext, _ w: Double, _ y: Double) {
        let colours: [Color] = [look.trim, look.second, look.accent]
        let span: Double = 48
        let top: Double = y - 3
        let sag: Double = y + 7
        var wire = Path()
        var start: Double = 0
        var bulb = 0
        while start < w {
            let end: Double = start + span
            let mid: Double = (start + end) / 2
            wire.move(to: CGPoint(x: start, y: top))
            wire.addQuadCurve(to: CGPoint(x: end, y: top), control: CGPoint(x: mid, y: sag))
            for step in 1..<4 {
                let t: Double = Double(step) / 4
                let u: Double = 1 - t
                let px: Double = u * u * start + 2 * u * t * mid + t * t * end
                let py: Double = u * u * top + 2 * u * t * sag + t * t * top
                let colour: Color = colours[bulb % colours.count]
                let spot = CGPoint(x: px, y: py + 3.5)
                let halo = Gradient(colors: [colour.opacity(0.5), colour.opacity(0)])
                context.fill(Path.circle(center: spot, radius: 7),
                             with: .radialGradient(halo, center: spot, startRadius: 0, endRadius: 7))
                context.fill(Path(ellipseIn: CGRect(x: px - 2, y: py + 0.5, width: 4, height: 6)), with: .color(colour))
                bulb += 1
            }
            start = end
        }
        context.stroke(wire, with: .color(look.text.opacity(0.55)), lineWidth: 1)
    }

    /// Streamers curling down from a gold line, with confetti caught on it.
    private static func streamers(_ look: Look, _ context: GraphicsContext, _ w: Double, _ y: Double) {
        rule(context, y, w, look.accent.opacity(0.8), 1.2)
        let colours: [Color] = [look.accent, look.trim, look.second]

        var curl: Double = 14
        var n = 0
        while curl < w {
            var ribbon = Path()
            ribbon.move(to: CGPoint(x: curl, y: y))
            for step in 1...10 {
                let down: Double = Double(step)
                ribbon.addLine(to: CGPoint(x: curl + sin(down * 0.9 + Double(n)) * 2.6, y: y + down))
            }
            context.stroke(ribbon, with: .color(colours[n % colours.count].opacity(0.9)),
                           style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
            curl += 41
            n += 1
        }

        var x: Double = 5
        var k = 0
        while x < w {
            let spot = CGPoint(x: x, y: y - 4 + wobble(k, 11) * 4)
            context.stamp(.confetti, at: spot, size: 7, turn: wobble(k, 12) * 2.6, colour: colours[k % colours.count])
            x += 11
            k += 1
        }
    }

    /// Icicles of every length.
    private static func icicles(_ look: Look, _ context: GraphicsContext, _ w: Double, _ y: Double) {
        rule(context, y, w, look.accent.opacity(0.6), 1.2)
        var drops = Path()
        var x: Double = 0
        var k = 0
        while x < w {
            let long: Double = 4 + 6 * abs(wobble(k, 8))
            drops.move(to: CGPoint(x: x, y: y))
            drops.addLine(to: CGPoint(x: x + 3.5, y: y + long))
            drops.addLine(to: CGPoint(x: x + 7, y: y))
            drops.closeSubpath()
            x += 8
            k += 1
        }
        context.fill(drops, with: .color(look.trim))
        context.stroke(drops, with: .color(look.accent.opacity(0.55)), lineWidth: 0.7)
    }

    /// A winding vine in blossom.
    private static func vine(_ look: Look, _ context: GraphicsContext, _ w: Double, _ y: Double) {
        var stem = Path()
        stem.move(to: CGPoint(x: 0, y: y))
        var x: Double = 0
        while x <= w {
            x += 3
            stem.addLine(to: CGPoint(x: x, y: y + sin(x / 9) * 2.4))
        }
        context.stroke(stem, with: .color(Color(hex: 0x3F9B4A)),
                       style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
        var bloom: Double = 14
        var k = 0
        while bloom < w {
            let petal: Color = k % 2 == 0 ? look.trim : look.second
            let centre: Color = k % 2 == 0 ? look.second : look.trim
            context.stamp(.flower, at: CGPoint(x: bloom, y: y + sin(bloom / 9) * 2.4 - 4), size: 10,
                          colour: petal, detail: centre)
            bloom += 26
            k += 1
        }
    }

    /// Waves with flecks of foam.
    private static func surf(_ look: Look, _ context: GraphicsContext, _ w: Double, _ y: Double) {
        var near = Path()
        var far = Path()
        var x: Double = -3
        var first = true
        while x <= w + 3 {
            let a = CGPoint(x: x, y: y + sin(x / 7) * 2.2)
            let b = CGPoint(x: x, y: y + 5 + sin(x / 7 + 1.6) * 1.8)
            if first {
                near.move(to: a)
                far.move(to: b)
                first = false
            } else {
                near.addLine(to: a)
                far.addLine(to: b)
            }
            x += 3
        }
        context.stroke(far, with: .color(look.second.opacity(0.5)), lineWidth: 1)
        context.stroke(near, with: .color(look.second), style: StrokeStyle(lineWidth: 2, lineCap: .round))
        var foam: Double = 11
        while foam < w {
            let crest = CGPoint(x: foam, y: y + sin(foam / 7) * 2.2 - 2)
            context.fill(Path.circle(center: crest, radius: 1.4), with: .color(Color.white.opacity(0.85)))
            foam += 34
        }
    }

    /// Fallen leaves along a twig.
    private static func leaves(_ look: Look, _ context: GraphicsContext, _ w: Double, _ y: Double) {
        rule(context, y, w, Color(hex: 0xB07A42).opacity(0.7), 1.2)
        let colours: [Color] = [look.accent, look.trim, Color(hex: 0xE2762B)]
        var x: Double = 6
        var k = 0
        while x < w {
            let size: Double = 9 + 3 * abs(wobble(k, 8))
            let spot = CGPoint(x: x, y: y - 1 + wobble(k, 7) * 2)
            context.stamp(.leaf, at: spot, size: size, turn: wobble(k, 6) * 1.2, colour: colours[k % 3])
            x += 13
            k += 1
        }
    }
}
