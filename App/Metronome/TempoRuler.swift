import SwiftUI

/// Drag sideways to change tempo; the Italian markings show where you are.
struct TempoRuler: View {
    let bpm: Double
    let onChange: (Double) -> Void

    @State var dragStart: Double? = nil

    private static let spacing = 7.0

    var body: some View {
        Canvas { context, size in
            drawRuler(context, size: size)
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 1)
                .onChanged { value in
                    let start = dragStart ?? bpm
                    if dragStart == nil { dragStart = start }
                    onChange(start - Double(value.translation.width) / Self.spacing)
                }
                .onEnded { _ in dragStart = nil }
        )
        .accessibilityElement()
        .accessibilityLabel("Tempo")
        .accessibilityValue("\(Int(bpm)) beats per minute")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: onChange(bpm + 1)
            case .decrement: onChange(bpm - 1)
            @unknown default: break
            }
        }
    }

    private func drawRuler(_ context: GraphicsContext, size: CGSize) {
        let middle = Double(size.width) / 2
        let reach = Int(middle / Self.spacing) + 2
        let current = Int(bpm.rounded())

        for value in (current - reach)...(current + reach) where Tempo.range.contains(Double(value)) {
            let x = middle + (Double(value) - bpm) * Self.spacing
            let major = value % 10 == 0
            let length = major ? 18.0 : (value % 5 == 0 ? 12.0 : 7.0)
            let fade = max(0, 1 - abs(x - middle) / middle)
            var tick = Path()
            tick.move(to: CGPoint(x: x, y: 8))
            tick.addLine(to: CGPoint(x: x, y: 8 + length))
            context.stroke(tick, with: .color(Theme.text.opacity(0.12 + 0.68 * fade)), lineWidth: major ? 2 : 1)
        }

        var occupied = -1000.0
        for marking in Tempo.markings {
            let x = middle + (marking.from - bpm) * Self.spacing
            let labelWidth = Double(marking.name.count) * 6.5
            guard x > -labelWidth, x < Double(size.width), x > occupied + 8 else { continue }
            context.draw(Text(marking.name).font(Theme.display(12, italic: true)).foregroundColor(Theme.accent),
                         at: CGPoint(x: x, y: Double(size.height) - 8), anchor: .leading)
            occupied = x + labelWidth
        }

        // On paper the pointer is a red pencil mark.
        let mark = Theme.look.id == .sheet ? Theme.sharp : Theme.accent
        var pointer = Path()
        pointer.move(to: CGPoint(x: middle - 7, y: 0))
        pointer.addLine(to: CGPoint(x: middle + 7, y: 0))
        pointer.addLine(to: CGPoint(x: middle, y: 10))
        pointer.closeSubpath()
        context.fill(pointer, with: .color(mark))
        var needle = Path()
        needle.move(to: CGPoint(x: middle, y: 8))
        needle.addLine(to: CGPoint(x: middle, y: 30))
        context.stroke(needle, with: .color(mark), lineWidth: 2)
    }
}
