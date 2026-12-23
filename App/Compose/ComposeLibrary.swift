import SwiftUI
import UniformTypeIdentifiers

/// The shelf: start a score, or pick one up again.
struct ComposeLibrary: View {
    @Environment(AppModel.self) private var app
    @State private var importing = false
    @State private var asking: Score?

    private static let relative: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        formatter.dateTimeStyle = .named
        return formatter
    }()

    var body: some View {
        let compose = app.compose
        let look = Theme.look
        let skin = ScoreSkin.current(classic: app.settings.composeClassic)
        let asked = Binding<Bool>(get: { asking != nil }, set: { if !$0 { asking = nil } })
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                heading(look)
                startSection(compose, skin: skin, look: look)
                scoresSection(compose, skin: skin, look: look)
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 24)
            .frame(maxWidth: 560, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .overlay(alignment: .top) {
            NoticeBanner(text: compose.notice)
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            if case .success(let url) = result {
                compose.importScore(from: url)
            }
        }
        .confirmationDialog(asking.map { "Delete “\($0.title)”?" } ?? "", isPresented: asked,
                            titleVisibility: .visible, presenting: asking) { item in
            Button("Delete", role: .destructive) {
                compose.delete(item.id)
            }
        } message: { _ in
            Text("This can't be undone.")
        }
        .onAppear {
            compose.reload()
        }
    }

    // MARK: Pieces

    private func heading(_ look: Look) -> some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Compose")
                    .font(look.display(30, weight: .bold))
                    .foregroundStyle(look.text)
                Text("Write music, hear it back, share it.")
                    .font(look.label(14))
                    .foregroundStyle(look.textSoft)
            }
            Spacer(minLength: 8)
            Button {
                importing = true
            } label: {
                Label("Import", systemImage: "square.and.arrow.down")
            }
            .buttonStyle(PillStyle())
            .accessibilityHint("Adds a score someone sent you")
        }
    }

    private func sectionTitle(_ text: String, look: Look) -> some View {
        Text(text)
            .font(look.label(14, weight: .semibold))
            .foregroundStyle(look.textSoft)
            .accessibilityAddTraits(.isHeader)
    }

    private func startSection(_ compose: ComposeModel, skin: ScoreSkin, look: Look) -> some View {
        let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]
        return VStack(alignment: .leading, spacing: 8) {
            sectionTitle("Start a new score", look: look)
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(ScoreSamples.templates) { template in
                    TemplateCard(template: template, skin: skin, look: look) {
                        compose.create(from: template)
                    }
                }
            }
        }
    }

    private func scoresSection(_ compose: ComposeModel, skin: ScoreSkin, look: Look) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionTitle("Your scores", look: look)
            if compose.library.isEmpty {
                Text("Scores you write are kept here on this device.")
                    .font(look.label(14))
                    .foregroundStyle(look.textSoft)
                    .padding(.vertical, 6)
            } else {
                VStack(spacing: 8) {
                    ForEach(compose.library) { score in
                        row(score, compose: compose, skin: skin, look: look)
                    }
                }
            }
        }
    }

    private func row(_ score: Score, compose: ComposeModel, skin: ScoreSkin, look: Look) -> some View {
        HStack(spacing: 8) {
            Button {
                compose.open(score)
            } label: {
                HStack(spacing: 12) {
                    ScoreThumbnail(score: score, skin: skin, look: look)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(score.title.isEmpty ? "Untitled" : score.title)
                            .font(look.label(16, weight: .semibold))
                            .foregroundStyle(look.text)
                            .lineLimit(1)
                        Text(detail(score))
                            .font(look.label(12))
                            .foregroundStyle(look.textSoft)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                        Text("Edited " + Self.relative.localizedString(for: score.modified, relativeTo: Date()))
                            .font(look.label(12))
                            .foregroundStyle(look.textSoft)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(score.title.isEmpty ? "Untitled" : score.title), \(detail(score))")
            .accessibilityHint("Opens the score")

            Menu {
                Button {
                    compose.duplicate(score)
                } label: {
                    Label("Duplicate", systemImage: "plus.square.on.square")
                }
                Button(role: .destructive) {
                    asking = score
                } label: {
                    Label("Delete", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(look.text)
                    .frame(width: 36, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("More for \(score.title.isEmpty ? "Untitled" : score.title)")
        }
        .padding(.vertical, 8)
        .padding(.leading, 8)
        .padding(.trailing, 2)
        .background { Plate(role: .quiet, cut: look.tileCut, look: look) }
    }

    private func detail(_ score: Score) -> String {
        let bars = score.measureCount
        // One player thinks in their own key; a band thinks in concert pitch.
        let key = score.parts.count == 1 ? score.writtenKey(of: 0) : score.key
        var text = score.time.label + " · " + key.name + " · \(bars) bar" + (bars == 1 ? "" : "s")
        if score.parts.count > 1 { text += " · \(score.parts.count) parts" }
        return text
    }
}

/// One way to start: a blank page, or a tune to play with.
private struct TemplateCard: View {
    let template: ScoreTemplate
    let skin: ScoreSkin
    let look: Look
    let open: () -> Void
    @State private var sample: Score

    init(template: ScoreTemplate, skin: ScoreSkin, look: Look, open: @escaping () -> Void) {
        self.template = template
        self.skin = skin
        self.look = look
        self.open = open
        _sample = State(initialValue: template.make())
    }

    var body: some View {
        Button(action: open) {
            VStack(alignment: .leading, spacing: 6) {
                ScoreThumbnail(score: sample, skin: skin, look: look, width: nil, height: 58)
                Text(template.title)
                    .font(look.label(15, weight: .semibold))
                    .foregroundStyle(look.text)
                    .lineLimit(1)
                Text(template.detail)
                    .font(look.label(12))
                    .foregroundStyle(look.textSoft)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2, reservesSpace: true)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background { Plate(role: .quiet, cut: look.tileCut, look: look) }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(template.title). \(template.detail)")
    }
}
