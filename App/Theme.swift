import SwiftUI

/// A concert hall: velvet curtain, lacquered brass, ivory parts, and limelight
/// reserved for "in tune".
enum Theme {
    static let velvetDeep = Color(hex: 0x17060B)
    static let velvet = Color(hex: 0x2B0E17)
    static let velvetLit = Color(hex: 0x4B1C29)
    static let brass = Color(hex: 0xE4B15C)
    static let brassDeep = Color(hex: 0x8D5F23)
    static let ivory = Color(hex: 0xF8EFDC)
    static let ivorySoft = Color(hex: 0xF8EFDC, opacity: 0.66)
    static let limelight = Color(hex: 0xAAF37E)
    static let flat = Color(hex: 0x7CCBF7)
    static let sharp = Color(hex: 0xFF9250)
    static let cork = Color(hex: 0xC99A66)

    static let brassSheen = LinearGradient(
        colors: [Color(hex: 0xFFE6AE), brass, brassDeep, brass],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }
}

extension Font {
    /// New York, for anything that would be engraved on a part.
    static func score(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }
}

extension Path {
    static func circle(center: CGPoint, radius: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
    }
}

/// A spotlight on the curtain.
struct StageBackground: View {
    var body: some View {
        RadialGradient(colors: [Theme.velvetLit, Theme.velvet, Theme.velvetDeep],
                       center: UnitPoint(x: 0.5, y: 0.34),
                       startRadius: 0,
                       endRadius: 540)
            .ignoresSafeArea()
    }
}

struct PillStyle: ButtonStyle {
    var selected = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .lineLimit(1)
            .padding(.horizontal, 14)
            .frame(minHeight: 40)
            .foregroundStyle(selected ? Theme.velvetDeep : Theme.ivory)
            .background(Capsule().fill(selected ? Theme.brass : Theme.ivory.opacity(0.07)))
            .overlay(Capsule().strokeBorder(Theme.brass.opacity(selected ? 0 : 0.32), lineWidth: 1))
            .contentShape(Capsule())
            .opacity(configuration.isPressed ? 0.65 : 1)
    }
}

/// The large buttons along the bottom of a screen.
struct StageButtonStyle: ButtonStyle {
    var filled: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 18, weight: .bold))
            .foregroundStyle(filled ? Theme.velvetDeep : Theme.ivory)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background {
                let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
                if filled {
                    shape.fill(Theme.brassSheen)
                } else {
                    shape.fill(Theme.ivory.opacity(0.07))
                    shape.strokeBorder(Theme.brass.opacity(0.4), lineWidth: 1)
                }
            }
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
        HStack(spacing: 0) {
            ForEach(values, id: \.self) { value in
                Button {
                    selection = value
                } label: {
                    segment(value)
                        .font(.system(size: 15, weight: .semibold))
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .foregroundStyle(selection == value ? Theme.velvetDeep : Theme.ivory)
                        .background(Capsule().fill(selection == value ? Theme.brass : Color.clear))
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selection == value ? .isSelected : [])
            }
        }
        .padding(3)
        .background(Capsule().fill(Theme.ivory.opacity(0.07)))
    }
}
