import SwiftUI

/// A repeatable wobble in -1...1, so hand-drawn lines hold still between frames.
func wobble(_ a: Int, _ b: Int = 0) -> Double {
    let seed = Double(a) * 12.9898 + Double(b) * 78.233
    let value = sin(seed) * 43758.5453
    return (value - value.rounded(.down)) * 2 - 1
}

/// A whole number to seed a wobble with. Shapes are never measured as infinite
/// or not-a-number, but a crash is a poor reward for being wrong about that.
private func seedNumber(_ size: CGFloat) -> Int {
    size.isFinite ? Int(min(max(size, 0), 100_000)) : 0
}

/// Outlines that look drawn by hand.
enum Sketch {
    static func circle(center: CGPoint, radius: CGFloat, seed: Int, amount: Double = 1.1) -> Path {
        var path = Path()
        let steps = 36
        // Runs a little past the start, as a quick chalk circle does.
        for step in 0...(steps + 2) {
            let angle = Double(step) / Double(steps) * 2 * Double.pi
            let reach: Double = Double(radius) + wobble(step, seed) * amount
            let point = CGPoint(x: Double(center.x) + reach * cos(angle),
                                y: Double(center.y) + reach * sin(angle))
            if step == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        return path
    }

    static func rectangle(_ rect: CGRect, radius: CGFloat) -> Path {
        var points: [CGPoint] = []

        func edge(_ from: CGPoint, _ to: CGPoint) {
            let length: CGFloat = abs(to.x - from.x) + abs(to.y - from.y)
            let steps = max(1, Int(length / 16))
            for step in 0..<steps {
                let t = CGFloat(step) / CGFloat(steps)
                points.append(CGPoint(x: from.x + (to.x - from.x) * t, y: from.y + (to.y - from.y) * t))
            }
        }
        func corner(_ x: CGFloat, _ y: CGFloat, from start: Double) {
            for step in 0..<4 {
                let angle = start + Double(step) / 4 * Double.pi / 2
                let across: CGFloat = radius * CGFloat(cos(angle))
                let down: CGFloat = radius * CGFloat(sin(angle))
                points.append(CGPoint(x: x + across, y: y + down))
            }
        }

        let left = rect.minX + radius
        let right = rect.maxX - radius
        let top = rect.minY + radius
        let bottom = rect.maxY - radius
        edge(CGPoint(x: left, y: rect.minY), CGPoint(x: right, y: rect.minY))
        corner(right, top, from: -Double.pi / 2)
        edge(CGPoint(x: rect.maxX, y: top), CGPoint(x: rect.maxX, y: bottom))
        corner(right, bottom, from: 0)
        edge(CGPoint(x: right, y: rect.maxY), CGPoint(x: left, y: rect.maxY))
        corner(left, bottom, from: Double.pi / 2)
        edge(CGPoint(x: rect.minX, y: bottom), CGPoint(x: rect.minX, y: top))
        corner(left, top, from: Double.pi)

        let seed: Int = seedNumber(rect.width) &+ seedNumber(rect.height) &* 31
        var path = Path()
        for (index, point) in points.enumerated() {
            let moved = CGPoint(x: point.x + CGFloat(wobble(index, seed)),
                                y: point.y + CGFloat(wobble(index + 101, seed)))
            if index == 0 {
                path.move(to: moved)
            } else {
                path.addLine(to: moved)
            }
        }
        path.closeSubpath()
        return path
    }
}

/// The outline of buttons, tiles and beat bars. Each theme cuts its own.
struct ControlShape: InsettableShape {
    enum Cut: Equatable {
        /// Rounded corners; a large radius makes a capsule.
        case round(CGFloat)
        /// Leaning forward, like lettering on a jersey.
        case slant
        /// Clipped corners.
        case chamfer
        /// Drawn in chalk.
        case sketch
        /// Rounded at the top only, like a headstone.
        case tombstone
        /// Clipped at the left, like a gift tag.
        case tag
        /// An edge of shallow arches, like a doily.
        case scallop
    }

    var cut: Cut
    var insetAmount: CGFloat = 0

    func inset(by amount: CGFloat) -> ControlShape {
        var copy = self
        copy.insetAmount += amount
        return copy
    }

    func path(in rect: CGRect) -> Path {
        let box = rect.insetBy(dx: insetAmount, dy: insetAmount)
        guard box.width > 0, box.height > 0 else { return Path() }
        switch cut {
        case .round(let radius):
            let half: CGFloat = min(box.width, box.height) / 2
            if radius >= half { return Capsule().path(in: box) }
            return Path(roundedRect: box, cornerRadius: radius, style: .continuous)
        case .slant:
            let lean: CGFloat = min(box.height * 0.2, 10)
            var path = Path()
            path.move(to: CGPoint(x: box.minX + lean, y: box.minY))
            path.addLine(to: CGPoint(x: box.maxX, y: box.minY))
            path.addLine(to: CGPoint(x: box.maxX - lean, y: box.maxY))
            path.addLine(to: CGPoint(x: box.minX, y: box.maxY))
            path.closeSubpath()
            return path
        case .chamfer:
            let corner: CGFloat = min(box.height * 0.28, 12)
            var path = Path()
            path.move(to: CGPoint(x: box.minX + corner, y: box.minY))
            path.addLine(to: CGPoint(x: box.maxX - corner, y: box.minY))
            path.addLine(to: CGPoint(x: box.maxX, y: box.minY + corner))
            path.addLine(to: CGPoint(x: box.maxX, y: box.maxY - corner))
            path.addLine(to: CGPoint(x: box.maxX - corner, y: box.maxY))
            path.addLine(to: CGPoint(x: box.minX + corner, y: box.maxY))
            path.addLine(to: CGPoint(x: box.minX, y: box.maxY - corner))
            path.addLine(to: CGPoint(x: box.minX, y: box.minY + corner))
            path.closeSubpath()
            return path
        case .sketch:
            let radius: CGFloat = min(11, min(box.width, box.height) / 2)
            return Sketch.rectangle(box, radius: radius)
        case .tombstone:
            let top: CGFloat = min(box.height * 0.5, box.width / 2)
            let shape = UnevenRoundedRectangle(topLeadingRadius: top, bottomLeadingRadius: 3,
                                               bottomTrailingRadius: 3, topTrailingRadius: top,
                                               style: .continuous)
            return shape.path(in: box)
        case .tag:
            let corner: CGFloat = min(box.height * 0.32, 14)
            let small: CGFloat = 4
            var path = Path()
            path.move(to: CGPoint(x: box.minX + corner, y: box.minY))
            path.addLine(to: CGPoint(x: box.maxX - small, y: box.minY))
            path.addLine(to: CGPoint(x: box.maxX, y: box.minY + small))
            path.addLine(to: CGPoint(x: box.maxX, y: box.maxY - small))
            path.addLine(to: CGPoint(x: box.maxX - small, y: box.maxY))
            path.addLine(to: CGPoint(x: box.minX + corner, y: box.maxY))
            path.addLine(to: CGPoint(x: box.minX, y: box.maxY - corner))
            path.addLine(to: CGPoint(x: box.minX, y: box.minY + corner))
            path.closeSubpath()
            return path
        case .scallop:
            return scalloped(box)
        }
    }

    /// Each edge is a row of arches, with a notch where one meets the next.
    private func scalloped(_ box: CGRect) -> Path {
        let bite: CGFloat = min(box.height * 0.1, 4.5)
        let across: Int = max(3, Int((box.width / 20).rounded()))
        let down: Int = max(2, Int((box.height / 20).rounded()))
        var path = Path()

        func edge(_ from: CGPoint, _ to: CGPoint, inward: CGPoint, arches: Int) {
            let steps: Int = arches * 8
            for step in 0...steps {
                let t: Double = Double(step) / Double(steps)
                let pull: CGFloat = bite * CGFloat(1 - abs(sin(Double.pi * Double(arches) * t)))
                let x: CGFloat = from.x + (to.x - from.x) * CGFloat(t) + inward.x * pull
                let y: CGFloat = from.y + (to.y - from.y) * CGFloat(t) + inward.y * pull
                if path.isEmpty {
                    path.move(to: CGPoint(x: x, y: y))
                } else {
                    path.addLine(to: CGPoint(x: x, y: y))
                }
            }
        }

        edge(CGPoint(x: box.minX, y: box.minY), CGPoint(x: box.maxX, y: box.minY),
             inward: CGPoint(x: 0, y: 1), arches: across)
        edge(CGPoint(x: box.maxX, y: box.minY), CGPoint(x: box.maxX, y: box.maxY),
             inward: CGPoint(x: -1, y: 0), arches: down)
        edge(CGPoint(x: box.maxX, y: box.maxY), CGPoint(x: box.minX, y: box.maxY),
             inward: CGPoint(x: 0, y: -1), arches: across)
        edge(CGPoint(x: box.minX, y: box.maxY), CGPoint(x: box.minX, y: box.minY),
             inward: CGPoint(x: 1, y: 0), arches: down)
        path.closeSubpath()
        return path
    }
}

/// The shape of beat markers and drone note buttons.
struct MarkerShape: InsettableShape {
    enum Kind: Equatable {
        case circle
        /// A boxed rehearsal mark.
        case box
        case sketch
        case shield
        /// One of the seasonal pictures.
        case glyph(Glyph)
    }

    var kind: Kind
    var insetAmount: CGFloat = 0

    func inset(by amount: CGFloat) -> MarkerShape {
        var copy = self
        copy.insetAmount += amount
        return copy
    }

    func path(in rect: CGRect) -> Path {
        let box = rect.insetBy(dx: insetAmount, dy: insetAmount)
        guard box.width > 0, box.height > 0 else { return Path() }
        switch kind {
        case .circle:
            return Path(ellipseIn: box)
        case .box:
            let trimmed = box.insetBy(dx: box.width * 0.05, dy: box.height * 0.05)
            return Path(roundedRect: trimmed, cornerRadius: 2)
        case .sketch:
            let radius: CGFloat = min(box.width, box.height) / 2
            return Sketch.circle(center: CGPoint(x: box.midX, y: box.midY), radius: radius,
                                 seed: seedNumber(box.width))
        case .shield:
            let top: CGFloat = box.minY + box.height * 0.04
            let waist: CGFloat = box.minY + box.height * 0.55
            let hip: CGFloat = box.minY + box.height * 0.88
            var path = Path()
            path.move(to: CGPoint(x: box.minX, y: top))
            path.addLine(to: CGPoint(x: box.maxX, y: top))
            path.addLine(to: CGPoint(x: box.maxX, y: waist))
            path.addQuadCurve(to: CGPoint(x: box.midX, y: box.maxY), control: CGPoint(x: box.maxX, y: hip))
            path.addQuadCurve(to: CGPoint(x: box.minX, y: waist), control: CGPoint(x: box.minX, y: hip))
            path.closeSubpath()
            return path
        case .glyph(let glyph):
            return glyph.path(in: box)
        }
    }
}

/// The face of a button, tile or field in the current theme.
struct Plate: View {
    enum Role {
        case quiet
        case chosen
        case primary
    }

    var role: Role
    var cut: ControlShape.Cut
    var look: Look = Theme.look

    var body: some View {
        let shape = ControlShape(cut: cut)
        switch role {
        case .quiet:
            shape.fill(look.plateFill)
                .overlay(shape.strokeBorder(look.plateStroke, lineWidth: look.lineWidth))
        case .chosen:
            shape.fill(look.accent)
        case .primary:
            shape.fill(look.sheen)
                .overlay(finish(shape))
        }
    }

    @ViewBuilder
    private func finish(_ shape: ControlShape) -> some View {
        switch look.id {
        case .sheet, .school:
            shape.inset(by: 4).stroke(look.onAccent.opacity(0.45), lineWidth: 1)
        case .stadium:
            shape.strokeBorder(Color.white, lineWidth: 2)
        case .chalk:
            shape.inset(by: -3).stroke(look.accent.opacity(0.6), lineWidth: 1.2)
        case .hall, .pit:
            EmptyView()
        case .valentine:
            // A row of lace dots inside the edge.
            shape.inset(by: 4).stroke(look.onAccent.opacity(0.6),
                                      style: StrokeStyle(lineWidth: 1.3, lineCap: .round, dash: [0.1, 4]))
        case .stpatrick:
            shape.inset(by: 4).stroke(look.onAccent.opacity(0.4), lineWidth: 1)
        case .easter, .spring:
            shape.inset(by: 2).fill(gloss)
        case .july4:
            shape.strokeBorder(Color.white, lineWidth: 2)
        case .halloween, .autumn, .thanksgiving:
            // Stitching.
            shape.inset(by: 4).stroke(look.onAccent.opacity(0.5),
                                      style: StrokeStyle(lineWidth: 1.2, dash: [4, 3]))
        case .hanukkah:
            shape.inset(by: 3).stroke(look.onAccent.opacity(0.5), lineWidth: 1)
        case .newyear:
            // Polished metal: the shine, and a fine line inside the edge.
            shape.inset(by: 2).fill(gloss)
                .overlay(shape.inset(by: 4).stroke(Color.white.opacity(0.55), lineWidth: 0.8))
        case .christmas:
            shape.inset(by: 4).stroke(Color.white.opacity(0.75),
                                      style: StrokeStyle(lineWidth: 1.2, dash: [4, 3]))
        case .winter:
            shape.inset(by: 2).fill(gloss)
                .overlay(shape.inset(by: 4).stroke(Color.white.opacity(0.7), lineWidth: 1))
        case .summer:
            shape.inset(by: 4).stroke(look.onAccent.opacity(0.35), lineWidth: 1)
        }
    }

    /// The shine on the top half of a glossy button.
    private var gloss: LinearGradient {
        LinearGradient(colors: [Color.white.opacity(0.5), Color.white.opacity(0)],
                       startPoint: .top, endPoint: .center)
    }
}

struct PillStyle: ButtonStyle {
    var selected = false
    /// For buttons that hold only a symbol.
    var narrow = false

    func makeBody(configuration: Configuration) -> some View {
        let look = Theme.look
        let sides: CGFloat = narrow ? 11 : 14
        return configuration.label
            .font(look.label(15, weight: .semibold))
            .lineLimit(1)
            .padding(.horizontal, sides)
            .frame(minHeight: 40)
            .foregroundStyle(selected ? look.onAccent : look.text)
            .background { Plate(role: selected ? .chosen : .quiet, cut: look.pillCut, look: look) }
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.65 : 1)
    }
}

/// The large buttons along the bottom of a screen.
struct StageButtonStyle: ButtonStyle {
    var filled: Bool

    func makeBody(configuration: Configuration) -> some View {
        let look = Theme.look
        return configuration.label
            .font(look.label(18, weight: .bold))
            .foregroundStyle(filled ? look.onAccent : look.text)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background { Plate(role: filled ? .primary : .quiet, cut: look.buttonCut, look: look) }
            .contentShape(Rectangle())
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
    }
}

/// A segmented control in the house style.
struct SegmentBar<Value: Hashable, Segment: View>: View {
    let values: [Value]
    @Binding var selection: Value
    @ViewBuilder let segment: (Value) -> Segment

    var body: some View {
        let look = Theme.look
        HStack(spacing: 0) {
            ForEach(values, id: \.self) { value in
                Button {
                    selection = value
                } label: {
                    segment(value)
                        .font(look.label(15, weight: .semibold))
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .foregroundStyle(selection == value ? look.onAccent : look.text)
                        .background {
                            if selection == value {
                                Plate(role: .chosen, cut: look.pillCut, look: look)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selection == value ? .isSelected : [])
            }
        }
        .padding(3)
        .background { Plate(role: .quiet, cut: look.pillCut, look: look) }
    }
}
