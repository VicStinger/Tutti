import SwiftUI

/// Pick a theme. Each card is drawn with that theme's own paint.
struct ThemeSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable private var store = ThemeStore.shared

    var body: some View {
        NavigationStack {
            ScrollViewReader { scroller in
                ScrollView {
                    VStack(spacing: 20) {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 160), spacing: 12)], spacing: 12) {
                            ForEach(ThemeID.allCases, id: \.self) { id in
                                card(id)
                            }
                        }
                        if store.theme == .school {
                            schoolColours
                                .id("colours")
                        }
                    }
                    .padding(16)
                }
                .onAppear { reveal(scroller) }
                .onChange(of: store.theme) { _, _ in reveal(scroller) }
            }
            .themedPage("Theme")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .tint(Theme.accent)
        .preferredColorScheme(Theme.look.scheme)
    }

    /// The colour choices appear below the cards, so bring them into view.
    private func reveal(_ scroller: ScrollViewProxy) {
        guard store.theme == .school else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            withAnimation {
                scroller.scrollTo("colours", anchor: .bottom)
            }
        }
    }

    private func card(_ id: ThemeID) -> some View {
        let look = Look(id, primary: store.primary, secondary: store.secondary)
        let chosen = store.theme == id
        let frame = RoundedRectangle(cornerRadius: 14, style: .continuous)
        return Button {
            store.theme = id
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                preview(look)
                VStack(alignment: .leading, spacing: 1) {
                    Text(id.name)
                        .font(look.display(16, weight: .semibold))
                        .foregroundStyle(look.text)
                    Text(id.summary)
                        .font(look.label(12))
                        .foregroundStyle(look.textSoft)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(look.deep)
            }
            .clipShape(frame)
            .overlay {
                frame.strokeBorder(chosen ? Theme.accent : Theme.text.opacity(0.22), lineWidth: chosen ? 3 : 1)
            }
            .overlay(alignment: .topTrailing) {
                if chosen {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 22))
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(look.onAccent, look.accent)
                        .padding(6)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(id.name). \(id.summary)")
        .accessibilityAddTraits(chosen ? [.isButton, .isSelected] : .isButton)
    }

    /// A corner of the stage: scenery, disc, lettering and a button.
    private func preview(_ look: Look) -> some View {
        ZStack {
            BackdropArt(look: look, scale: 0.42)
            HStack(spacing: 8) {
                Canvas { context, size in
                    let state = DiscState(turn: 0.2, needle: -9, active: true, inTune: false)
                    DiscArt.paint(look, context, size: size, state: state)
                }
                .frame(width: 76, height: 76)
                VStack(spacing: 8) {
                    Wordmark(look: look, size: 19)
                        .fixedSize()
                    Plate(role: .primary, cut: look.buttonCut, look: look)
                        .frame(width: 52, height: 17)
                }
            }
        }
        .frame(height: 98)
        .clipped()
    }

    private var schoolColours: some View {
        VStack(alignment: .leading, spacing: 16) {
            swatchRow("First color", selection: $store.primary)
            swatchRow("Second color", selection: $store.secondary)
            Text("The first color fills the room and the second leads the buttons. "
                 + "Pairs that would be hard to read are adjusted.")
                .font(Theme.label(13))
                .foregroundStyle(Theme.textSoft)
        }
        .padding(14)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func swatchRow(_ title: String, selection: Binding<RGB>) -> some View {
        let custom = Binding<Color>(
            get: { Color(selection.wrappedValue) },
            set: { selection.wrappedValue = RGB(color: $0) })
        return VStack(alignment: .leading, spacing: 8) {
            ColorPicker(title, selection: custom, supportsOpacity: false)
                .font(Theme.label(16, weight: .semibold))
                .foregroundStyle(Theme.text)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Palette.swatches.indices, id: \.self) { index in
                        swatch(Palette.swatches[index].name, Palette.swatches[index].colour,
                               selection: selection)
                    }
                }
            }
        }
    }

    private func swatch(_ name: String, _ colour: RGB, selection: Binding<RGB>) -> some View {
        let chosen = selection.wrappedValue == colour
        return Button {
            selection.wrappedValue = colour
        } label: {
            Circle()
                .fill(Color(colour))
                .frame(width: 34, height: 34)
                .overlay { Circle().strokeBorder(Theme.text.opacity(0.35), lineWidth: 1) }
                .padding(4)
                .overlay { Circle().strokeBorder(Theme.accent, lineWidth: chosen ? 2.5 : 0) }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(name)
        .accessibilityAddTraits(chosen ? .isSelected : [])
    }
}
