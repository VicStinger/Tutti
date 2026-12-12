import SwiftUI

/// Repeatable randomness, so scenery does not move about.
struct Dice {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed &* 0x9E37_79B9_7F4A_7C15 | 1
    }

    mutating func next() -> Double {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Double(state >> 40) / 16_777_216
    }

    /// A number from `low` up to `high`.
    mutating func between(_ low: Double, _ high: Double) -> Double {
        low + next() * (high - low)
    }
}

/// Small pictures that recur through the seasonal themes: beat markers, the
/// pointer on the tuning disc, scattered scenery, trails behind the baton.
/// Each one is drawn to fill whatever rectangle it is given.
enum Glyph: Equatable {
    case heart
    case star
    case egg
    case pumpkin
    case bauble
    case snowflake
    case hexagon
    case flower
    case sun
    case leaf
    case coin
    case bat
    case drop
    case shamrock
    case sparkle

    /// A snowflake is made of lines; everything else is a filled shape.
    var isLine: Bool { self == .snowflake }

    /// The shape itself.
    func path(in rect: CGRect) -> Path {
        let box = UnitBox(rect: rect)
        switch self {
        case .heart:
            return Glyph.heart(box, x: 0.5, y: 0.5, size: 1, turn: 0)

        case .star:
            var points: [(Double, Double)] = []
            let outer: Double = 0.5
            let inner: Double = outer * 0.46
            for k in 0..<10 {
                let angle: Double = -Double.pi / 2 + Double(k) * Double.pi / 5
                let reach: Double = k % 2 == 0 ? outer : inner
                points.append((0.5 + reach * cos(angle), 0.5 + 0.0478 + reach * sin(angle)))
            }
            return box.polygon(points)

        case .egg:
            var points: [(Double, Double)] = []
            for step in 0..<64 {
                let t: Double = Double(step) / 64 * 2 * Double.pi
                let width: Double = 0.44 * sin(t) * (1 - 0.16 * cos(t))
                points.append((0.5 + width, 0.5 - 0.5 * cos(t)))
            }
            return box.polygon(points)

        case .pumpkin:
            var path = Path()
            path.addPath(box.ellipse(0.27, 0.60, 0.25, 0.35))
            path.addPath(box.ellipse(0.73, 0.60, 0.25, 0.35))
            path.addPath(box.ellipse(0.5, 0.58, 0.22, 0.40))
            let stem: [(Double, Double)] = [(0.44, 0.22), (0.47, 0.06), (0.56, 0.04), (0.54, 0.24)]
            path.addPath(box.polygon(stem))
            return path

        case .bauble:
            var path = Path()
            path.addPath(box.ellipse(0.5, 0.60, 0.40, 0.40))
            let cap: [(Double, Double)] = [(0.38, 0.22), (0.38, 0.12), (0.62, 0.12), (0.62, 0.22)]
            path.addPath(box.polygon(cap))
            path.addPath(box.ellipse(0.5, 0.06, 0.07, 0.06))
            return path

        case .snowflake:
            return Glyph.snowflakeLines(box)

        case .hexagon:
            var points: [(Double, Double)] = []
            for k in 0..<6 {
                let angle: Double = -Double.pi / 2 + Double(k) * Double.pi / 3
                points.append((0.5 + 0.5 * cos(angle), 0.5 + 0.5 * sin(angle)))
            }
            return box.polygon(points)

        case .flower:
            var path = Path()
            for k in 0..<5 {
                let angle: Double = -Double.pi / 2 + Double(k) * 2 * Double.pi / 5
                path.addPath(box.ellipse(0.5 + 0.285 * cos(angle), 0.5 + 0.285 * sin(angle), 0.215, 0.215))
            }
            path.addPath(box.ellipse(0.5, 0.5, 0.22, 0.22))
            return path

        case .sun:
            var path = Path()
            path.addPath(box.ellipse(0.5, 0.5, 0.27, 0.27))
            for k in 0..<12 {
                let angle: Double = Double(k) * 2 * Double.pi / 12
                let near: Double = 0.33
                let far: Double = 0.5
                let wide: Double = 0.14
                let ray: [(Double, Double)] = [
                    (0.5 + near * cos(angle - wide), 0.5 + near * sin(angle - wide)),
                    (0.5 + far * cos(angle), 0.5 + far * sin(angle)),
                    (0.5 + near * cos(angle + wide), 0.5 + near * sin(angle + wide)),
                ]
                path.addPath(box.polygon(ray))
            }
            return path

        case .leaf:
            // A maple leaf: five pointed lobes round a middle, and a stem.
            func polar(_ degrees: Double, _ reach: Double) -> (Double, Double) {
                let angle: Double = (-90 + degrees) * Double.pi / 180
                return (0.5 + 0.46 * reach * cos(angle), 0.46 + 0.46 * reach * sin(angle))
            }
            let order: [(Double, Double)] = [
                (0, 1.0), (24, 0.5), (40, 0.78), (60, 0.9), (84, 0.5),
                (100, 0.62), (124, 0.66), (150, 0.34), (172, 0.28),
            ]
            var outline: [(Double, Double)] = order.map { polar($0.0, $0.1) }
            for (degrees, reach) in order.dropLast().reversed() {
                outline.append(polar(-degrees, reach))
            }
            var path = box.polygon(outline)
            let stem: [(Double, Double)] = [(0.52, 0.80), (0.52, 1.0), (0.48, 1.0), (0.48, 0.80)]
            path.addPath(box.polygon(stem))
            return path

        case .coin:
            var points: [(Double, Double)] = []
            for step in 0..<180 {
                let t: Double = Double(step) / 180 * 2 * Double.pi
                let reach: Double = 0.5 * (0.94 + 0.06 * cos(18 * t))
                points.append((0.5 + reach * cos(t), 0.5 + reach * sin(t)))
            }
            return box.polygon(points)

        case .bat:
            let right: [(Double, Double)] = [
                (0.55, 0.28), (0.60, 0.16), (0.65, 0.30), (0.80, 0.22), (0.96, 0.10), (1.0, 0.22),
                (0.92, 0.36), (0.86, 0.34), (0.84, 0.50), (0.74, 0.42), (0.68, 0.56), (0.60, 0.46),
                (0.55, 0.70), (0.5, 0.78),
            ]
            var outline: [(Double, Double)] = right
            for pair in right.reversed() {
                outline.append((1 - pair.0, pair.1))
            }
            return box.polygon(outline)

        case .drop:
            var points: [(Double, Double)] = []
            for step in 0..<48 {
                let t: Double = Double(step) / 48 * 2 * Double.pi
                let across: Double = sin(t) * sin(t / 2)
                points.append((0.5 + 0.5 * across / 0.77, 0.5 - 0.5 * cos(t)))
            }
            return box.polygon(points)

        case .sparkle:
            let points: [(Double, Double)] = [
                (0.5, 0.0), (0.58, 0.42), (1.0, 0.5), (0.58, 0.58),
                (0.5, 1.0), (0.42, 0.58), (0.0, 0.5), (0.42, 0.42),
            ]
            return box.polygon(points)

        case .shamrock:
            var path = Path()
            for k in 0..<3 {
                let outward: Double = -Double.pi / 2 + Double(k) * 2 * Double.pi / 3
                path.addPath(Glyph.heart(box, x: 0.5 + 0.2 * cos(outward), y: 0.42 + 0.2 * sin(outward),
                                         size: 0.5, turn: outward + Double.pi / 2))
            }
            let stem: [(Double, Double)] = [(0.47, 0.5), (0.53, 0.5), (0.56, 0.8), (0.62, 0.96), (0.56, 0.98), (0.5, 0.82)]
            path.addPath(box.polygon(stem))
            return path
        }
    }

    /// Marks to draw over the shape in a second colour: ribs, veins, a zigzag, a flower's middle.
    func detail(in rect: CGRect) -> (fills: Path, lines: Path) {
        let box = UnitBox(rect: rect)
        var fills = Path()
        var lines = Path()
        switch self {
        case .egg:
            var zigzag: [(Double, Double)] = []
            for k in 0...8 {
                zigzag.append((0.07 + Double(k) * 0.1075, k % 2 == 0 ? 0.56 : 0.68))
            }
            lines.addPath(box.line(zigzag))
        case .pumpkin:
            lines.addPath(box.line([(0.5, 0.2), (0.46, 0.5), (0.5, 0.96)]))
            lines.addPath(box.line([(0.36, 0.28), (0.3, 0.6), (0.36, 0.92)]))
            lines.addPath(box.line([(0.64, 0.28), (0.7, 0.6), (0.64, 0.92)]))
        case .bauble:
            var shine: [(Double, Double)] = []
            for k in 0...10 {
                let angle: Double = Double.pi * (1.05 + 0.4 * Double(k) / 10)
                shine.append((0.5 + 0.27 * cos(angle), 0.60 + 0.27 * sin(angle)))
            }
            lines.addPath(box.line(shine))
        case .flower:
            fills.addPath(box.ellipse(0.5, 0.5, 0.12, 0.12))
        case .leaf:
            lines.addPath(box.line([(0.5, 0.82), (0.5, 0.25)]))
            lines.addPath(box.line([(0.5, 0.6), (0.72, 0.38)]))
            lines.addPath(box.line([(0.5, 0.6), (0.28, 0.38)]))
        case .coin:
            var ring: [(Double, Double)] = []
            for k in 0...48 {
                let angle: Double = Double(k) / 48 * 2 * Double.pi
                ring.append((0.5 + 0.34 * cos(angle), 0.5 + 0.34 * sin(angle)))
            }
            lines.addPath(box.line(ring))
        default:
            break
        }
        return (fills, lines)
    }

    // MARK: Building blocks

    /// A heart through the unit box, `size` wide, turned by `turn` about its middle.
    private static func heart(_ box: UnitBox, x: Double, y: Double, size: Double, turn: Double) -> Path {
        var points: [(Double, Double)] = []
        let count = 72
        let c: Double = cos(turn)
        let s: Double = sin(turn)
        for step in 0..<count {
            let t: Double = Double(step) / Double(count) * 2 * Double.pi
            let sine: Double = sin(t)
            let hx: Double = 16 * sine * sine * sine
            let lobe: Double = 13 * cos(t) - 5 * cos(2 * t)
            let hy: Double = lobe - 2 * cos(3 * t) - cos(4 * t)
            let u: Double = hx / 32 * size
            let v: Double = ((2.5 - hy) / 29 - 0.17) * size
            points.append((x + u * c - v * s, y + u * s + v * c))
        }
        return box.polygon(points)
    }

    private static func snowflakeLines(_ box: UnitBox) -> Path {
        var path = Path()
        let reach: Double = 0.46
        for k in 0..<6 {
            let angle: Double = -Double.pi / 2 + Double(k) * Double.pi / 3
            let dx: Double = cos(angle)
            let dy: Double = sin(angle)
            path.addPath(box.line([(0.5, 0.5), (0.5 + reach * dx, 0.5 + reach * dy)]))
            let branches: [(Double, Double)] = [(0.52, 0.30), (0.76, 0.20)]
            for (along, length) in branches {
                let px: Double = 0.5 + reach * along * dx
                let py: Double = 0.5 + reach * along * dy
                for side in [-1.0, 1.0] {
                    let bend: Double = angle + side * Double.pi / 3
                    let tip = (px + reach * length * cos(bend), py + reach * length * sin(bend))
                    path.addPath(box.line([(px, py), tip]))
                }
            }
        }
        return path
    }
}

/// Points given as fractions of a rectangle, which the shapes above are written in.
private struct UnitBox {
    let rect: CGRect

    func point(_ u: Double, _ v: Double) -> CGPoint {
        CGPoint(x: Double(rect.minX) + u * Double(rect.width),
                y: Double(rect.minY) + v * Double(rect.height))
    }

    /// A closed shape through the points.
    func polygon(_ points: [(Double, Double)]) -> Path {
        var path = Path()
        for (index, pair) in points.enumerated() {
            let here = point(pair.0, pair.1)
            if index == 0 {
                path.move(to: here)
            } else {
                path.addLine(to: here)
            }
        }
        path.closeSubpath()
        return path
    }

    /// An open line through the points.
    func line(_ points: [(Double, Double)]) -> Path {
        var path = Path()
        for (index, pair) in points.enumerated() {
            let here = point(pair.0, pair.1)
            if index == 0 {
                path.move(to: here)
            } else {
                path.addLine(to: here)
            }
        }
        return path
    }

    /// Every outline here runs the same way round, so overlapping shapes merge instead of cancelling.
    func ellipse(_ cx: Double, _ cy: Double, _ rx: Double, _ ry: Double) -> Path {
        var points: [(Double, Double)] = []
        let steps = 40
        for step in 0..<steps {
            let t: Double = Double(step) / Double(steps) * 2 * Double.pi
            points.append((cx + rx * cos(t), cy + ry * sin(t)))
        }
        return polygon(points)
    }
}

/// A glyph as a SwiftUI shape, for lettering and previews.
struct GlyphShape: Shape {
    var glyph: Glyph

    func path(in rect: CGRect) -> Path {
        glyph.path(in: rect)
    }
}

extension GraphicsContext {
    /// Draws a glyph centred on a point, `size` across and turned by `turn` radians.
    func stamp(_ glyph: Glyph, at centre: CGPoint, size: Double, turn: Double = 0,
               colour: Color, detail: Color? = nil) {
        guard size > 0.2 else { return }
        var local = self
        local.translateBy(x: centre.x, y: centre.y)
        if turn != 0 {
            local.rotate(by: .radians(turn))
        }
        let half = CGFloat(size / 2)
        let rect = CGRect(x: -half, y: -half, width: CGFloat(size), height: CGFloat(size))
        let shape = glyph.path(in: rect)
        if glyph.isLine {
            local.stroke(shape, with: .color(colour),
                         style: StrokeStyle(lineWidth: max(0.6, CGFloat(size) * 0.075), lineCap: .round))
            return
        }
        local.fill(shape, with: .color(colour))
        if let detail {
            let marks = glyph.detail(in: rect)
            local.fill(marks.fills, with: .color(detail))
            local.stroke(marks.lines, with: .color(detail),
                         style: StrokeStyle(lineWidth: max(0.5, CGFloat(size) * 0.04), lineCap: .round, lineJoin: .round))
        }
    }
}
