import SwiftUI

/// The scenery behind everything.
struct BackdropArt: View {
    var look: Look = Theme.look
    /// Below 1 shrinks the scenery to fit a preview card.
    var scale: Double = 1

    var body: some View {
        Canvas { context, size in
            Backdrop.paint(look, context, size: size, scale: scale)
        }
        .accessibilityHidden(true)
    }
}

struct StageBackground: View {
    var body: some View {
        BackdropArt().ignoresSafeArea()
    }
}

/// Repeatable randomness, so the scenery does not move about.
struct Dice {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed &* 0x9E37_79B9_7F4A_7C15 | 1
    }

    mutating func next() -> Double {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Double(state >> 40) / 16_777_216
    }
}

enum Backdrop {
    static func paint(_ look: Look, _ context: GraphicsContext, size: CGSize, scale: Double) {
        let width = Double(size.width)
        let height = Double(size.height)
        switch look.id {
        case .hall: spotlight(look, context, width, height, scale)
        case .sheet: manuscript(look, context, width, height, scale)
        case .stadium: field(look, context, width, height, scale)
        case .chalk: blackboard(look, context, width, height, scale)
        case .pit: standLamps(look, context, width, height, scale)
        case .school: letterman(look, context, width, height, scale)
        }
    }

    private static func everything(_ width: Double, _ height: Double) -> Path {
        Path(CGRect(x: 0, y: 0, width: width, height: height))
    }

    /// A spotlight on the curtain.
    private static func spotlight(_ look: Look, _ context: GraphicsContext,
                                  _ width: Double, _ height: Double, _ scale: Double) {
        let centre = CGPoint(x: width * 0.5, y: height * 0.34)
        context.fill(everything(width, height),
                     with: .radialGradient(Gradient(colors: [look.lit, look.backdrop, look.deep]),
                                           center: centre, startRadius: 0, endRadius: 540 * scale))
    }

    /// Manuscript paper, with a treble clef on every staff.
    private static func manuscript(_ look: Look, _ context: GraphicsContext,
                                   _ width: Double, _ height: Double, _ scale: Double) {
        context.fill(everything(width, height), with: .color(look.backdrop))

        let gap: Double = 8 * scale
        let margin: Double = 14 * scale
        let clef = MusicFont.outline(Smufl.gClef)
        var top: Double = 58 * scale
        while top < height {
            var staff = Path()
            for line in 0..<5 {
                let y: Double = top + Double(line) * gap
                staff.move(to: CGPoint(x: margin, y: y))
                staff.addLine(to: CGPoint(x: width - margin, y: y))
            }
            let bottom: Double = top + 4 * gap
            staff.move(to: CGPoint(x: width - margin, y: top))
            staff.addLine(to: CGPoint(x: width - margin, y: bottom))
            context.stroke(staff, with: .color(look.text.opacity(0.13)), lineWidth: 0.8)

            // The clef curls round the second line from the bottom.
            let units: Double = gap / 250
            let curl: Double = top + 3 * gap
            let place = CGAffineTransform(translationX: margin + gap, y: curl).scaledBy(x: units, y: units)
            context.fill(clef.applying(place), with: .color(look.text.opacity(0.16)))
            top += 124 * scale
        }
    }

    /// A marching field under the lights.
    private static func field(_ look: Look, _ context: GraphicsContext,
                              _ width: Double, _ height: Double, _ scale: Double) {
        context.fill(everything(width, height),
                     with: .linearGradient(Gradient(colors: [look.lit, look.backdrop, look.deep]),
                                           startPoint: .zero, endPoint: CGPoint(x: 0, y: height)))

        let fiveYards: Double = 72 * scale
        let numbers = ["10", "20", "30", "40", "50", "40", "30", "20", "10"]
        var y: Double = 34 * scale
        var index = 0
        while y < height {
            if index % 2 == 0 {
                // Mown stripes.
                context.fill(Path(CGRect(x: 0, y: y, width: width, height: fiveYards)),
                             with: .color(Color.white.opacity(0.035)))
            }
            var line = Path()
            line.move(to: CGPoint(x: 0, y: y))
            line.addLine(to: CGPoint(x: width, y: y))
            context.stroke(line, with: .color(Color.white.opacity(0.17)), lineWidth: 2 * scale)

            var hashes = Path()
            for yard in 1..<5 {
                let hashY: Double = y + fiveYards * Double(yard) / 5
                let columns: [Double] = [width * 0.3, width * 0.7]
                for x in columns {
                    hashes.move(to: CGPoint(x: x - 5 * scale, y: hashY))
                    hashes.addLine(to: CGPoint(x: x + 5 * scale, y: hashY))
                }
            }
            context.stroke(hashes, with: .color(Color.white.opacity(0.15)), lineWidth: 1.5 * scale)

            if index % 2 == 0 {
                let number = Text(numbers[(index / 2) % numbers.count])
                    .font(.custom("AvenirNextCondensed-Heavy", fixedSize: 44 * scale))
                    .foregroundColor(Color.white.opacity(0.17))
                let sides: [(x: Double, degrees: Double)] = [(width * 0.09, 90), (width * 0.91, -90)]
                for side in sides {
                    var turned = context
                    turned.translateBy(x: side.x, y: y)
                    turned.rotate(by: .degrees(side.degrees))
                    turned.draw(number, at: .zero)
                }
            }
            y += fiveYards
            index += 1
        }

        // Floodlights from both corners.
        let towers: [Double] = [width * -0.05, width * 1.05]
        for x in towers {
            let beam = Gradient(colors: [Color.white.opacity(0.26), Color.white.opacity(0)])
            context.fill(everything(width, height),
                         with: .radialGradient(beam, center: CGPoint(x: x, y: -20 * scale),
                                               startRadius: 0, endRadius: width * 0.85))
        }
    }

    /// Slate with eraser smears, dust and a few doodled notes.
    private static func blackboard(_ look: Look, _ context: GraphicsContext,
                                   _ width: Double, _ height: Double, _ scale: Double) {
        context.fill(everything(width, height),
                     with: .radialGradient(Gradient(colors: [look.lit, look.backdrop, look.deep]),
                                           center: CGPoint(x: width * 0.45, y: height * 0.4),
                                           startRadius: 0, endRadius: max(width, height) * 0.8))

        var dice = Dice(seed: 7)
        var smears = context
        smears.addFilter(.blur(radius: 22 * scale))
        for _ in 0..<9 {
            let x: Double = dice.next() * width
            let y: Double = dice.next() * height
            let wide: Double = (90 + dice.next() * 170) * scale
            let tall: Double = (20 + dice.next() * 36) * scale
            let smear = CGRect(x: x - wide / 2, y: y - tall / 2, width: wide, height: tall)
            smears.fill(Path(ellipseIn: smear), with: .color(Color.white.opacity(0.05)))
        }

        var dust = Path()
        for _ in 0..<260 {
            let x: Double = dice.next() * width
            let y: Double = dice.next() * height
            let size: Double = (0.8 + dice.next() * 1.8) * scale
            dust.addEllipse(in: CGRect(x: x, y: y, width: size, height: size))
        }
        context.fill(dust, with: .color(Color.white.opacity(0.1)))

        let note = MusicFont.outline(Smufl.quarterNote)
        let doodles: [(x: Double, y: Double, turn: Double)] = [
            (0.08, 0.16, -0.2), (0.93, 0.31, 0.25), (0.05, 0.62, 0.15), (0.9, 0.74, -0.15),
        ]
        for doodle in doodles {
            let size: Double = 0.05 * scale
            let place = CGAffineTransform(translationX: width * doodle.x, y: height * doodle.y)
                .rotated(by: doodle.turn)
                .scaledBy(x: size, y: size)
            context.fill(note.applying(place), with: .color(look.text.opacity(0.09)))
        }
    }

    /// Black, with the red lamps off the music stands.
    private static func standLamps(_ look: Look, _ context: GraphicsContext,
                                   _ width: Double, _ height: Double, _ scale: Double) {
        context.fill(everything(width, height), with: .color(look.deep))
        let above = Gradient(colors: [look.accentDeep.opacity(0.3), look.accentDeep.opacity(0)])
        context.fill(everything(width, height),
                     with: .radialGradient(above, center: CGPoint(x: width * 0.5, y: -40 * scale),
                                           startRadius: 0, endRadius: 430 * scale))
        let below = Gradient(colors: [look.accentDeep.opacity(0.14), look.accentDeep.opacity(0)])
        context.fill(everything(width, height),
                     with: .radialGradient(below, center: CGPoint(x: width * 0.5, y: height + 60 * scale),
                                           startRadius: 0, endRadius: 360 * scale))
    }

    /// Stripes off a letterman jacket, across two corners.
    private static func letterman(_ look: Look, _ context: GraphicsContext,
                                  _ width: Double, _ height: Double, _ scale: Double) {
        context.fill(everything(width, height),
                     with: .linearGradient(Gradient(colors: [look.lit, look.backdrop, look.deep]),
                                           startPoint: .zero, endPoint: CGPoint(x: width, y: height)))

        func stripes(_ corner: CGPoint, _ degrees: Double, _ strength: Double) {
            var turned = context
            turned.translateBy(x: corner.x, y: corner.y)
            turned.rotate(by: .degrees(degrees))
            let bands: [(from: Double, thickness: Double, colour: Color)] = [
                (56, 24, look.second.opacity(strength)),
                (86, 7, Color.white.opacity(strength * 0.7)),
                (99, 24, look.second.opacity(strength)),
            ]
            for band in bands {
                let rect = CGRect(x: -width, y: band.from * scale, width: width * 2, height: band.thickness * scale)
                turned.fill(Path(rect), with: .color(band.colour))
            }
        }
        stripes(CGPoint(x: width, y: 0), 40, 0.3)
        stripes(CGPoint(x: 0, y: height), 220, 0.18)
    }
}

/// The app's name, lettered the way each theme would.
struct Wordmark: View {
    var look: Look = Theme.look
    var size: CGFloat = 30

    var body: some View {
        switch look.id {
        case .hall:
            Text("Tutti")
                .italic()
                .font(.system(size: size, weight: .bold, design: .serif))
                .foregroundStyle(look.sheen)
        case .sheet:
            Text("Tutti")
                .font(.custom("Baskerville-BoldItalic", fixedSize: size * 1.12))
                .foregroundStyle(look.text)
        case .stadium:
            Text("Tutti")
                .font(.custom("AvenirNextCondensed-HeavyItalic", fixedSize: size * 1.2))
                .foregroundStyle(look.accent)
                .shadow(color: Color.black.opacity(0.55), radius: 0, x: 2, y: 2)
        case .chalk:
            Text("Tutti")
                .font(.custom("Chalkduster", fixedSize: size * 0.9))
                .foregroundStyle(look.text)
                .overlay(alignment: .bottom) {
                    Rectangle()
                        .fill(look.accent)
                        .frame(height: 2)
                        .rotationEffect(.degrees(-2))
                }
        case .pit:
            Text("Tutti")
                .font(.custom("DINAlternate-Bold", fixedSize: size))
                .foregroundStyle(look.accent)
                .shadow(color: look.accent.opacity(0.7), radius: 8)
        case .school:
            Text("Tutti")
                .font(.custom("Rockwell-Bold", fixedSize: size))
                .foregroundStyle(look.text)
                .padding(.bottom, 4)
                .overlay(alignment: .bottom) {
                    Rectangle()
                        .fill(look.accent)
                        .frame(height: 3)
                }
        }
    }
}

/// The line between the stage and the tabs.
struct TabEdge: View {
    var look: Look = Theme.look

    var body: some View {
        switch look.id {
        case .hall:
            Rectangle().fill(look.accent.opacity(0.2)).frame(height: 1)
        case .sheet:
            // A double barline, laid on its side.
            VStack(spacing: 2) {
                Rectangle().fill(look.text).frame(height: 0.7)
                Rectangle().fill(look.text).frame(height: 2)
            }
        case .stadium:
            Rectangle().fill(Color.white.opacity(0.85)).frame(height: 3)
        case .chalk:
            // The chalk tray.
            ZStack(alignment: .topLeading) {
                Rectangle().fill(Color(hex: 0x8A5A33)).frame(height: 7)
                Rectangle().fill(Color(hex: 0xB98255)).frame(height: 2)
                Capsule().fill(look.text).frame(width: 30, height: 6).offset(x: 24, y: -4)
                Capsule().fill(look.accent).frame(width: 19, height: 6).offset(x: 62, y: -4)
            }
        case .pit:
            Rectangle().fill(look.accent.opacity(0.35)).frame(height: 0.7)
        case .school:
            VStack(spacing: 2) {
                Rectangle().fill(look.accent).frame(height: 3)
                Rectangle().fill(Color.white.opacity(0.8)).frame(height: 1.5)
            }
        }
    }
}
