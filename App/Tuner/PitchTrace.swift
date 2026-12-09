import SwiftUI

/// The last six seconds of intonation, for long-tone practice.
struct PitchTrace: View {
    let points: [TracePoint]

    private static let span = 6.0

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30)) { timeline in
            Canvas { context, size in
                drawTrace(context, size: size, now: timeline.date)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Pitch history")
    }

    private func drawTrace(_ context: GraphicsContext, size: CGSize, now: Date) {
        let width = Double(size.width)
        let height = Double(size.height)
        let middle = height / 2
        let scale = (height / 2 - 4) / 50

        if Theme.look.id == .sheet {
            // The history is written on a staff.
            var staff = Path()
            for line in -2...2 {
                let y = middle + Double(line) * (height / 2 - 4) / 2
                staff.move(to: CGPoint(x: 0, y: y))
                staff.addLine(to: CGPoint(x: width, y: y))
            }
            context.stroke(staff, with: .color(Theme.text.opacity(0.22)), lineWidth: 0.7)
        }

        // The in-tune lane, five cents either side.
        context.fill(Path(CGRect(x: 0, y: middle - 5 * scale, width: width, height: 10 * scale)),
                     with: .color(Theme.inTune.opacity(0.14)))
        var centre = Path()
        centre.move(to: CGPoint(x: 0, y: middle))
        centre.addLine(to: CGPoint(x: width, y: middle))
        context.stroke(centre, with: .color(Theme.inTune.opacity(0.4)), lineWidth: 1)

        var previous: (point: CGPoint, sample: TracePoint)?
        for sample in points {
            let age = now.timeIntervalSince(sample.time)
            if age > Self.span {
                previous = nil
                continue
            }
            let x = 20 + (width - 20) * (1 - max(0, age) / Self.span)
            let y = middle - max(-50, min(50, sample.cents)) * scale
            let here = CGPoint(x: x, y: y)
            if let last = previous,
               sample.time.timeIntervalSince(last.sample.time) < 0.3,
               sample.midi == last.sample.midi {
                var segment = Path()
                segment.move(to: last.point)
                segment.addLine(to: here)
                let colour = abs(sample.cents) <= 5 ? Theme.inTune : (sample.cents < 0 ? Theme.flat : Theme.sharp)
                context.stroke(segment, with: .color(colour), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
            }
            previous = (here, sample)
        }

        let symbol = Font.system(size: 13, weight: .semibold)
        context.draw(Text("♯").font(symbol).foregroundColor(Theme.sharp), at: CGPoint(x: 8, y: 10))
        context.draw(Text("♭").font(symbol).foregroundColor(Theme.flat), at: CGPoint(x: 8, y: height - 10))
    }
}
