import Foundation

/// A point on the conductor's "stage": x grows to the right, y grows downward,
/// both 0...1.
public struct StagePoint: Equatable, Sendable {
    public var x: Double
    public var y: Double

    public init(_ x: Double, _ y: Double) {
        self.x = x
        self.y = y
    }

    static func + (a: StagePoint, b: StagePoint) -> StagePoint {
        StagePoint(a.x + b.x, a.y + b.y)
    }
}

/// The path a baton tip follows through one bar, using the standard 1 to 5
/// beat patterns. Each beat lands on its "ictus" point.
public struct ConductingPattern: Sendable {
    public let ictus: [StagePoint]
    /// Bézier handle offsets when leaving and when arriving at each ictus.
    private let leave: [StagePoint]
    private let arrive: [StagePoint]

    /// - Parameters:
    ///   - firstGroup: for five beats, 3 for 3+2 or 2 for 2+3.
    ///   - mirrored: true shows the pattern as the players see it.
    public init(beats: Int, firstGroup: Int = 3, mirrored: Bool = false) {
        var points: [StagePoint]
        var out: [StagePoint]
        var into: [StagePoint]
        switch beats {
        case ...1:
            points = [StagePoint(0.5, 0.84)]
            out = [StagePoint(0.2, -0.72)]
            into = [StagePoint(-0.2, -0.72)]
        case 2:
            points = [StagePoint(0.48, 0.84), StagePoint(0.62, 0.64)]
            out = [StagePoint(0.24, 0.04), StagePoint(-0.04, -0.34)]
            into = [StagePoint(0.02, -0.66), StagePoint(0.18, 0.12)]
        case 3:
            points = [StagePoint(0.44, 0.84), StagePoint(0.82, 0.70), StagePoint(0.60, 0.52)]
            out = [StagePoint(0.0, -0.26), StagePoint(0.12, -0.22), StagePoint(-0.04, -0.32)]
            into = [StagePoint(0.04, -0.70), StagePoint(-0.16, -0.18), StagePoint(0.14, -0.08)]
        case 4:
            points = [StagePoint(0.50, 0.84), StagePoint(0.18, 0.66), StagePoint(0.82, 0.66), StagePoint(0.60, 0.50)]
            out = [StagePoint(0.0, -0.28), StagePoint(-0.10, -0.26), StagePoint(0.14, -0.20), StagePoint(-0.06, -0.30)]
            into = [StagePoint(0.04, -0.70), StagePoint(0.18, -0.16), StagePoint(-0.26, -0.24), StagePoint(0.14, -0.08)]
        case 5 where firstGroup == 2:
            points = [StagePoint(0.50, 0.84), StagePoint(0.18, 0.66), StagePoint(0.64, 0.72),
                      StagePoint(0.86, 0.60), StagePoint(0.58, 0.46)]
            out = [StagePoint(0.0, -0.28), StagePoint(-0.10, -0.26), StagePoint(0.04, -0.20),
                   StagePoint(0.08, -0.22), StagePoint(-0.06, -0.28)]
            into = [StagePoint(0.04, -0.68), StagePoint(0.18, -0.16), StagePoint(-0.24, -0.24),
                    StagePoint(-0.10, -0.16), StagePoint(0.16, -0.06)]
        case 5:
            points = [StagePoint(0.50, 0.84), StagePoint(0.32, 0.70), StagePoint(0.14, 0.60),
                      StagePoint(0.84, 0.66), StagePoint(0.62, 0.46)]
            out = [StagePoint(0.0, -0.24), StagePoint(-0.04, -0.20), StagePoint(-0.04, -0.26),
                   StagePoint(0.12, -0.20), StagePoint(-0.06, -0.28)]
            into = [StagePoint(0.04, -0.68), StagePoint(0.08, -0.16), StagePoint(0.10, -0.12),
                    StagePoint(-0.30, -0.26), StagePoint(0.14, -0.08)]
        default:
            // Not used by the built-in meters: zig-zag that still starts with a downbeat.
            points = [StagePoint(0.5, 0.84)]
            for i in 1..<beats {
                let x: Double = i % 2 == 1 ? 0.22 : 0.78
                let rise: Double = 0.28 * Double(i) / Double(beats)
                points.append(StagePoint(x, 0.74 - rise))
            }
            out = Array(repeating: StagePoint(0, -0.24), count: beats)
            into = Array(repeating: StagePoint(0, -0.24), count: beats)
            into[0] = StagePoint(0.04, -0.68)
        }
        if mirrored {
            points = points.map { StagePoint(1 - $0.x, $0.y) }
            out = out.map { StagePoint(-$0.x, $0.y) }
            into = into.map { StagePoint(-$0.x, $0.y) }
        }
        ictus = points
        leave = out
        arrive = into
    }

    /// Where the baton waits before the first downbeat.
    public var rest: StagePoint { StagePoint(ictus[0].x, 0.28) }

    /// Baton tip `fraction` of the way from `beat` to the next one.
    public func position(beat: Int, fraction: Double) -> StagePoint {
        let count = ictus.count
        let from = ((beat % count) + count) % count
        let to = (from + 1) % count
        let t = min(1, max(0, fraction))
        // Quickest at the ictus, floating at the top of the rebound.
        let u = t + 0.55 * sin(2 * Double.pi * t) / (2 * Double.pi)
        let p0 = ictus[from]
        let p1 = p0 + leave[from]
        let p3 = ictus[to]
        let p2 = p3 + arrive[to]
        let m = 1 - u
        let a = m * m * m, b = 3 * m * m * u, c = 3 * m * u * u, d = u * u * u
        return StagePoint(a * p0.x + b * p1.x + c * p2.x + d * p3.x,
                          a * p0.y + b * p1.y + c * p2.y + d * p3.y)
    }
}
