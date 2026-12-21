import SwiftUI

/// The score as a sheet of paper: a title, then each system of music. It scrolls, follows the cursor and the
/// playhead, and takes taps.
struct ScorePageView: View {
    @Environment(AppModel.self) private var app
    /// The width on offer, margins included.
    let width: CGFloat
    var onTitleTap: () -> Void = {}

    @State private var followedSystem = -1

    private let outer: CGFloat = 12
    private let sidePadding: CGFloat = 14
    private let headerHeight: CGFloat = 100
    private let footerHeight: CGFloat = 28

    private struct Geometry {
        var sp: CGFloat
        var pageWidth: CGFloat
        var gap: CGFloat
        var height: CGFloat
        var systems: [ScoreSystem]
    }

    private func geometry(_ compose: ComposeModel, zoom: Int) -> Geometry {
        let sp = ScoreDrawing.spacing(zoom: zoom)
        let pageWidth: CGFloat = min(760, max(220, width - outer * 2))
        let widthSp = Double((pageWidth - sidePadding * 2) / sp)
        let systems = compose.systems(widthSp: widthSp)
        let gap: CGFloat = sp * 1.2
        var height: CGFloat = headerHeight + footerHeight
        for system in systems {
            height += CGFloat(system.height) * sp + gap
        }
        return Geometry(sp: sp, pageWidth: pageWidth, gap: gap, height: height, systems: systems)
    }

    var body: some View {
        let compose = app.compose
        let settings = app.settings
        let look = Theme.look
        let skin = ScoreSkin.current(classic: settings.composeClassic)
        let page = geometry(compose, zoom: settings.composeZoom)
        ScrollViewReader { proxy in
            ScrollView {
                ZStack(alignment: .top) {
                    Canvas { context, size in
                        ScoreDrawing.paintPaper(context, size: size, skin: skin, look: look)
                    }
                    .frame(width: page.pageWidth, height: page.height)
                    .shadow(color: Color.black.opacity(0.3), radius: 8, x: 0, y: 3)

                    LazyVStack(spacing: 0) {
                        ScoreHeader(score: compose.score, skin: skin, look: look, hint: hint(compose))
                            .frame(width: page.pageWidth, height: headerHeight)
                            .contentShape(Rectangle())
                            .onTapGesture { onTitleTap() }
                        ForEach(page.systems, id: \.index) { system in
                            row(system, page: page, compose: compose, skin: skin)
                                .padding(.bottom, page.gap)
                                .id(system.index)
                        }
                    }
                    .frame(width: page.pageWidth, height: page.height, alignment: .top)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
            }
            .onChange(of: compose.playheadMeasure) { _, measure in
                guard settings.composeFollow, compose.isPlaying, measure >= 0 else { return }
                guard let system = page.systems.first(where: { measure >= $0.firstMeasure && measure <= $0.lastMeasure }),
                      system.index != followedSystem else { return }
                followedSystem = system.index
                withAnimation(.easeInOut(duration: 0.35)) {
                    proxy.scrollTo(system.index, anchor: UnitPoint(x: 0.5, y: 0.3))
                }
            }
            .onChange(of: compose.isPlaying) { _, playing in
                if !playing { followedSystem = -1 }
            }
            // Switching pages in the editor changes the panel's height, which can hide the picked note.
            .task(id: "\(compose.mode) \(compose.selection != nil) \(compose.editPage) \(compose.markPage)") {
                // Give the panel a moment to settle at its new height.
                try? await Task.sleep(for: .milliseconds(150))
                guard !Task.isCancelled, compose.mode == .edit, !compose.isPlaying,
                      let selection = compose.selection else { return }
                let measure = compose.score.locate(selection.from).measure
                guard let system = page.systems.first(where: { measure >= $0.firstMeasure && measure <= $0.lastMeasure }) else { return }
                withAnimation(.easeInOut(duration: 0.25)) {
                    proxy.scrollTo(system.index, anchor: nil)
                }
            }
            .onChange(of: compose.cursor) { _, _ in
                guard compose.mode != .edit, !compose.isPlaying else { return }
                let measure = compose.cursorMeasure
                guard let system = page.systems.first(where: { measure >= $0.firstMeasure && measure <= $0.lastMeasure }) else { return }
                withAnimation(.easeInOut(duration: 0.25)) {
                    proxy.scrollTo(system.index, anchor: nil)
                }
            }
        }
    }

    private func hint(_ compose: ComposeModel) -> String? {
        guard compose.isBlank else { return nil }
        switch compose.mode {
        case .type: return "Pick a note length, then tap the letters below."
        case .staff: return "Tap the staff to place a note."
        case .edit: return "Add some notes, then come back to change them."
        }
    }

    // MARK: Rows

    private func row(_ system: ScoreSystem, page: Geometry, compose: ComposeModel, skin: ScoreSkin) -> some View {
        let sp = page.sp
        return ZStack(alignment: .topLeading) {
            SystemUnderlay(system: system, sp: sp, skin: skin, selection: compose.selection,
                           caret: caret(compose), playing: compose.isPlaying, playhead: { playheadSpot(compose) })
            SystemNotation(system: system, revision: compose.revision, sp: sp, skin: skin,
                           highlight: highlight(in: system, compose: compose))
                .equatable()
        }
        .frame(width: CGFloat(system.width) * sp, height: CGFloat(system.height) * sp)
        .contentShape(Rectangle())
        .onTapGesture(count: 1, coordinateSpace: .local) { location in
            compose.tap(on: system, x: Double(location.x / sp), y: Double(location.y / sp))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Music, line \(system.index + 1)")
        .frame(width: page.pageWidth)
    }

    private func highlight(in system: ScoreSystem, compose: ComposeModel) -> Set<ScoreRef> {
        guard let selection = compose.selection else { return [] }
        var refs = Set<ScoreRef>()
        for box in system.events where box.ref.part == selection.part && box.start >= selection.from && box.start < selection.to {
            refs.insert(box.ref)
        }
        return refs
    }

    private func caret(_ compose: ComposeModel) -> (part: Int, spot: ScoreSpot)? {
        guard compose.mode != .edit, !compose.isPlaying else { return nil }
        let score = compose.score
        guard score.measureCount > 0 else { return nil }
        if compose.cursor >= score.totalTicks {
            let last = score.measureCount - 1
            return (compose.part, ScoreSpot(measure: last, tick: score.capacity(ofMeasure: last)))
        }
        let located = score.locate(compose.cursor)
        return (compose.part, ScoreSpot(measure: located.measure, tick: located.tick))
    }

    private func playheadSpot(_ compose: ComposeModel) -> ScoreSpot? {
        guard let tick = compose.playheadTick() else { return nil }
        let score = compose.score
        guard score.measureCount > 0 else { return nil }
        let located = score.locate(Int(tick))
        let measure = min(located.measure, score.measureCount - 1)
        return ScoreSpot(measure: measure, tick: located.tick)
    }
}

/// The title, composer and tempo at the top of the first page.
private struct ScoreHeader: View {
    let score: Score
    let skin: ScoreSkin
    let look: Look
    let hint: String?

    var body: some View {
        VStack(spacing: 5) {
            Text(score.title.isEmpty ? "Untitled" : score.title)
                .font(look.display(26, weight: .semibold))
                .foregroundStyle(skin.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            HStack(alignment: .center, spacing: 0) {
                tempoMark
                Spacer(minLength: 8)
                if !score.composer.isEmpty {
                    Text(score.composer)
                        .font(look.label(13, weight: .medium))
                        .foregroundStyle(skin.soft)
                        .lineLimit(1)
                }
            }
            if let hint {
                Text(hint)
                    .font(look.label(12, weight: .medium))
                    .foregroundStyle(skin.soft)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 20)
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private var tempoMark: some View {
        TempoMark(time: score.time, tempo: score.tempo, sp: 5, font: look.display(14, weight: .semibold))
            .foregroundStyle(skin.ink)
    }
}
