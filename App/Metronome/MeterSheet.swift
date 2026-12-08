import SwiftUI

struct MeterSheet: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(Meter.Kind.allCases, id: \.self) { kind in
                    Text(kind.rawValue)
                        .font(.score(20, weight: .semibold))
                        .foregroundStyle(Theme.brass)
                        .padding(.top, 8)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 10)], spacing: 10) {
                        ForEach(Meter.all.filter { $0.kind == kind }) { meter in
                            tile(meter)
                        }
                    }
                }
            }
            .padding(20)
        }
        .foregroundStyle(Theme.ivory)
        .background(Theme.velvet)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func tile(_ meter: Meter) -> some View {
        let selected = app.settings.meterID == meter.id
        return Button {
            app.metronome.setMeter(meter)
            dismiss()
        } label: {
            VStack(spacing: 8) {
                TimeSignature(top: meter.top, bottom: meter.bottom, height: 50)
                Text(meter.grouping ?? nickname(meter))
                    .font(.system(size: 12, weight: .semibold))
            }
            .frame(maxWidth: .infinity, minHeight: 98)
            .foregroundStyle(selected ? Theme.velvetDeep : Theme.ivory)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(selected ? Theme.brass : Theme.ivory.opacity(0.07)))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func nickname(_ meter: Meter) -> String {
        switch meter.id {
        case "2/4": return "March"
        case "3/4": return "Waltz"
        case "4/4": return "Common"
        case "2/2": return "Cut time"
        default: return "In \(meter.beatCount)"
        }
    }
}
