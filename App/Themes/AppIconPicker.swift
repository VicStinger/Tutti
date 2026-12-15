import SwiftUI
import UIKit

/// The icon on the home screen, and a button for every theme's own.
///
/// Changing it is up to iOS, which shows a short notice when it happens. The choice is the home
/// screen's and has nothing to do with the theme in use, so any icon goes with any theme.
struct AppIconPicker: View {
    /// The theme whose icon is on the home screen now.
    @State private var current: ThemeID = AppIcons.standard
    @State private var problem: String?
    @State private var changing = false
    @State private var supported = true

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // The pictures are always there. If iOS says the icon cannot be changed, a try still tells why not.
            if !supported {
                Text("This device says it can't change the app icon. You can still try one.")
                    .font(Theme.label(13))
                    .foregroundStyle(Theme.textSoft)
            }
            ForEach(ThemeGroup.allCases, id: \.self) { group in
                VStack(alignment: .leading, spacing: 10) {
                    Text(group.title)
                        .font(Theme.display(17, weight: .semibold))
                        .foregroundStyle(Theme.accent)
                        .accessibilityAddTraits(.isHeader)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 76, maximum: 112), spacing: 12, alignment: .top)],
                              alignment: .leading, spacing: 14) {
                        ForEach(group.themes, id: \.self) { id in
                            cell(id)
                        }
                    }
                }
            }
            if let problem {
                Text(problem)
                    .font(Theme.label(13, weight: .semibold))
                    .foregroundStyle(Theme.sharp)
            }
        }
        .onAppear { refresh() }
    }

    /// One icon, with the name of its theme beneath it.
    private func cell(_ id: ThemeID) -> some View {
        let chosen = current == id
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        return Button {
            choose(id)
        } label: {
            VStack(spacing: 6) {
                Image(AppIcons.previewName(for: id))
                    .resizable()
                    .aspectRatio(1, contentMode: .fit)
                    .clipShape(shape)
                    .overlay { shape.strokeBorder(Theme.text.opacity(0.2), lineWidth: 1) }
                    .padding(4)
                    .overlay {
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .strokeBorder(Theme.accent, lineWidth: chosen ? 3 : 0)
                    }
                    .overlay(alignment: .topTrailing) {
                        if chosen {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 22))
                                .symbolRenderingMode(.palette)
                                .foregroundStyle(Theme.look.onAccent, Theme.accent)
                                .offset(x: 3, y: -3)
                        }
                    }
                Text(id.name)
                    .font(Theme.label(12, weight: chosen ? .bold : .regular))
                    .foregroundStyle(chosen ? Theme.text : Theme.textSoft)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.8)
                    .frame(maxWidth: .infinity, minHeight: 30, alignment: .top)
            }
        }
        .buttonStyle(.plain)
        .disabled(changing)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(id.name) icon")
        .accessibilityHint(chosen ? "" : "Changes the app icon on your home screen")
        .accessibilityAddTraits(chosen ? [.isButton, .isSelected] : .isButton)
    }

    /// Reads which icon is on the home screen.
    private func refresh() {
        #if DEBUG
        if let shown = DemoFlags.shownIcon {
            current = shown
            return
        }
        #endif
        supported = UIApplication.shared.supportsAlternateIcons
        current = AppIcons.theme(forAlternateName: UIApplication.shared.alternateIconName) ?? AppIcons.standard
    }

    /// Asks iOS for the icon. The tick moves at once, and goes back if iOS says no.
    private func choose(_ id: ThemeID) {
        guard id != current, !changing else { return }
        let before = current
        changing = true
        problem = nil
        current = id
        let name = AppIcons.alternateName(for: id)
        Task { @MainActor in
            do {
                try await UIApplication.shared.setAlternateIconName(name)
            } catch {
                current = before
                problem = "The icon did not change. \(error.localizedDescription)"
            }
            changing = false
        }
    }
}
