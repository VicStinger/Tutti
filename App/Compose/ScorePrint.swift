import SwiftUI

/// Turns a score into pages to print or send: everyone's music, or one player's part.
@MainActor
enum ScorePrint {
    /// US Letter where paper comes that way, A4 everywhere else.
    static var paper: CGSize {
        usesLetter ? CGSize(width: 612, height: 792) : CGSize(width: 595, height: 842)
    }

    static var usesLetter: Bool { Locale.current.measurementSystem == .us }

    static let margin: CGFloat = 40
    fileprivate static let titleBlock: CGFloat = 92
    private static let runningHead: CGFloat = 28
    /// Room for the part names down the left of a full score.
    private static let nameColumn: CGFloat = 70

    struct Row {
        let system: ScoreSystem
        let top: CGFloat
    }

    struct Plan {
        var score: Score
        /// Whose part this is, printed at the top left.
        var label: String?
        var indent: CGFloat
        var sp: CGFloat
        var pages: [[Row]]
    }

    /// Black on white, whatever the theme.
    fileprivate static var ink: ScoreSkin {
        var style = ScoreStyle.of(.hall, classic: true)
        style.paper = RGB(0xFFFFFF)
        style.ink = RGB(0x000000)
        style.staff = RGB(0x222222)
        style.soft = RGB(0x333333)
        style.accent = RGB(0x000000)
        style.finish = .plain
        return ScoreSkin(style: style, theme: .hall)
    }

    nonisolated static func partName(_ part: ScorePart, number: Int) -> String {
        part.name.isEmpty ? "Part \(number + 1)" : part.name
    }

    /// A lone part only needs naming when it is more than "the tune".
    private static func soloName(_ part: ScorePart) -> String? {
        let generic = part.name.isEmpty || part.name == "Melody" || part.name.hasPrefix("Part ")
        if !generic { return part.name }
        return part.instrument == "concert" ? nil : Instrument.with(id: part.instrument).name
    }

    /// What goes on each page. `part` picks one player's part; nil is everyone.
    static func plan(for score: Score, part: Int?, paper: CGSize) -> Plan {
        var shown = score
        var label: String?
        if let part, score.parts.indices.contains(part) {
            shown.parts = [score.parts[part]]
            label = partName(score.parts[part], number: part)
        } else if score.parts.count == 1 {
            label = soloName(score.parts[0])
        }
        let indent: CGFloat = shown.parts.count > 1 ? nameColumn : 0
        let width = paper.width - margin * 2 - indent
        let room = paper.height - margin * 2 - titleBlock

        var sp: CGFloat = shown.parts.count == 1 ? 5.6 : (shown.parts.count <= 4 ? 4.8 : 4.0)
        var systems = ScoreLayout.systems(for: shown, width: Double(width / sp))
        // A tall score shrinks until a whole line of it fits on a page.
        while let tallest = systems.map({ CGFloat($0.height) * sp }).max(), tallest > room, sp > 2.4 {
            sp = max(2.4, sp * min(0.95, room / tallest))
            systems = ScoreLayout.systems(for: shown, width: Double(width / sp))
        }

        var pages: [[Row]] = [[]]
        var y = margin + titleBlock
        for system in systems {
            let height = CGFloat(system.height) * sp
            if !pages[pages.count - 1].isEmpty && y + height > paper.height - margin {
                pages.append([])
                y = margin + runningHead
            }
            pages[pages.count - 1].append(Row(system: system, top: y))
            y += height + sp * 2
        }
        return Plan(score: shown, label: label, indent: indent, sp: sp, pages: pages)
    }

    static func pdf(for score: Score, part: Int?, paper: CGSize) -> Data? {
        let plan = plan(for: score, part: part, paper: paper)
        let data = NSMutableData()
        var box = CGRect(origin: .zero, size: paper)
        let info = [kCGPDFContextTitle: score.title, kCGPDFContextCreator: "Tutti"] as CFDictionary
        guard let consumer = CGDataConsumer(data: data as CFMutableData),
              let pdf = CGContext(consumer: consumer, mediaBox: &box, info) else { return nil }
        for number in plan.pages.indices {
            let renderer = ImageRenderer(content: PrintedPage(plan: plan, number: number, paper: paper))
            renderer.render(rasterizationScale: 4) { _, draw in
                pdf.beginPDFPage(nil)
                draw(pdf)
                pdf.endPDFPage()
            }
        }
        pdf.closePDF()
        return data as Data
    }

    /// Writes the PDF to the temporary folder, for the share sheet.
    static func file(for score: Score, part: Int?) -> URL? {
        guard let data = pdf(for: score, part: part, paper: paper) else { return nil }
        var name = score.title.isEmpty ? "Score" : score.title
        if let part, score.parts.indices.contains(part) {
            let own = partName(score.parts[part], number: part)
            name += " - " + own
            // Two parts with one name must not share a file.
            if score.parts.enumerated().contains(where: { $0.offset != part && partName($0.element, number: $0.offset) == own }) {
                name += " \(part + 1)"
            }
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(ScoreFile.safeName(name) + ".pdf")
        do {
            try data.write(to: url, options: [.atomic])
        } catch {
            return nil
        }
        return url
    }
}

/// One sheet of paper.
private struct PrintedPage: View {
    let plan: ScorePrint.Plan
    let number: Int
    let paper: CGSize

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.white
            Canvas { context, _ in
                drawMusic(context)
            }
            if number == 0 {
                titles
                    .frame(width: paper.width - ScorePrint.margin * 2, height: ScorePrint.titleBlock, alignment: .top)
                    .offset(x: ScorePrint.margin, y: ScorePrint.margin)
            } else {
                runningHead
                    .frame(width: paper.width - ScorePrint.margin * 2)
                    .offset(x: ScorePrint.margin, y: ScorePrint.margin - 8)
            }
        }
        .frame(width: paper.width, height: paper.height, alignment: .topLeading)
        .foregroundStyle(Color.black)
    }

    private var titles: some View {
        let score = plan.score
        return VStack(spacing: 6) {
            ZStack(alignment: .topLeading) {
                Text(score.title.isEmpty ? "Untitled" : score.title)
                    .font(.system(size: 22, weight: .semibold, design: .serif))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .padding(.horizontal, plan.label == nil ? 0 : 96)
                    .frame(maxWidth: .infinity)
                if let label = plan.label {
                    Text(label)
                        .font(.system(size: 12, weight: .semibold, design: .serif))
                        .lineLimit(2)
                        .frame(width: 92, alignment: .leading)
                }
            }
            Spacer(minLength: 0)
            HStack(alignment: .bottom) {
                TempoMark(time: score.time, tempo: score.tempo, sp: 4.4,
                          font: .system(size: 12, weight: .semibold, design: .serif))
                Spacer()
                Text(score.composer)
                    .font(.system(size: 11, design: .serif))
                    .lineLimit(1)
            }
            .padding(.bottom, 10)
        }
    }

    private var runningHead: some View {
        HStack {
            Text([plan.score.title, plan.label].compactMap { $0 }.joined(separator: ", "))
                .lineLimit(1)
            Spacer()
            Text("\(number + 1)")
        }
        .font(.system(size: 9, design: .serif).italic())
    }

    private func drawMusic(_ context: GraphicsContext) {
        let x = ScorePrint.margin + plan.indent
        let sp = plan.sp
        for row in plan.pages[number] {
            var shifted = context
            shifted.translateBy(x: x, y: row.top)
            ScoreDrawing.paintNotation(row.system, in: shifted, sp: sp, skin: ScorePrint.ink, highlight: [])
            guard plan.indent > 0 else { continue }
            for (index, part) in plan.score.parts.enumerated() where row.system.staffTops.indices.contains(index) {
                let name = context.resolve(
                    Text(ScorePrint.partName(part, number: index))
                        .font(.system(size: 8.5, design: .serif).italic())
                        .foregroundColor(.black))
                let size = name.measure(in: CGSize(width: plan.indent - 12, height: 40))
                let middle = row.top + CGFloat(row.system.staffTops[index] + 2) * sp
                context.draw(name, in: CGRect(x: x - 9 - size.width, y: middle - size.height / 2,
                                              width: size.width, height: size.height))
            }
        }
    }
}

#if DEBUG
/// For the screenshot job: the pages of a PDF as a printer would see them.
struct PrintPreview: View {
    let data: Data

    var body: some View {
        let pages = PrintPreview.pictures(data)
        VStack(spacing: 6) {
            Text("\(pages.count) page\(pages.count == 1 ? "" : "s"), \(data.count / 1024) KB")
                .font(.footnote)
                .foregroundStyle(.white)
            ForEach(Array(pages.prefix(2).enumerated()), id: \.offset) { _, page in
                Image(uiImage: page)
                    .resizable()
                    .scaledToFit()
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 6)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(white: 0.45))
    }

    private static func pictures(_ data: Data) -> [UIImage] {
        guard let provider = CGDataProvider(data: data as CFData), let document = CGPDFDocument(provider),
              document.numberOfPages > 0 else { return [] }
        return (1...document.numberOfPages).compactMap { number in
            guard let page = document.page(at: number) else { return nil }
            let box = page.getBoxRect(.mediaBox)
            let format = UIGraphicsImageRendererFormat()
            format.scale = 3
            return UIGraphicsImageRenderer(size: box.size, format: format).image { context in
                UIColor.white.setFill()
                context.fill(CGRect(origin: .zero, size: box.size))
                context.cgContext.translateBy(x: 0, y: box.height)
                context.cgContext.scaleBy(x: 1, y: -1)
                context.cgContext.drawPDFPage(page)
            }
        }
    }
}
#endif
