import SwiftUI
import QuartzCore

/// How notes are put in.
enum ComposeMode: String, CaseIterable {
    /// Note names on a keyboard of letters.
    case type
    /// Taps on the staff.
    case staff
    /// Pick notes and change them.
    case edit

    var title: String {
        switch self {
        case .type: return "Type"
        case .staff: return "Staff"
        case .edit: return "Edit"
        }
    }
}

/// Which page of the Edit panel is showing.
enum EditPage: String, CaseIterable {
    case pitch
    case length
    case marks
    case bars

    var title: String {
        switch self {
        case .pitch: return "Pitch"
        case .length: return "Length"
        case .marks: return "Marks"
        case .bars: return "Bars"
        }
    }
}

/// The groups of marks on the Marks page.
enum MarkPage: String, CaseIterable {
    case articulations
    case dynamics
    case spans

    var title: String {
        switch self {
        case .articulations: return "Articulation"
        case .dynamics: return "Dynamics"
        case .spans: return "Hairpins & slurs"
        }
    }
}

/// A stretch of one part, in ticks from the start of the score.
struct ScoreSelection: Equatable {
    var part: Int
    var from: Int
    var to: Int
}

/// Everything about the score being written: the shelf of saved scores, the one that is open, the cursor and
/// selection, undo, and playback.
@Observable
final class ComposeModel {
    // MARK: The shelf

    private(set) var library: [Score] = []
    private(set) var isOpen = false
    private(set) var score = Score.blank()
    /// Goes up with every change, so drawings know when to start again.
    private(set) var revision = 0

    // MARK: Putting notes in

    var mode: ComposeMode = .type
    var editPage: EditPage = .pitch
    var markPage: MarkPage = .articulations
    private(set) var part = 0
    /// Where the next note goes, in ticks from the start of the score.
    private(set) var cursor = 0
    /// The note value to enter: ticks without the dot.
    private(set) var value = ScoreTicks.quarter
    private(set) var dotted = false
    /// Three notes in the time of two: an eighth entered as a triplet lasts a third of a beat.
    private(set) var triplet = false
    /// Notes entered join the one before as a chord.
    private(set) var chord = false
    /// An accidental waiting for the next note: 1 sharp, -1 flat, 0 natural.
    private(set) var accidental: Int?
    /// The last note entered. The letter keys pick the octave nearest to it.
    private(set) var reference = NotePitch(letter: 4, octave: 4)
    private(set) var selection: ScoreSelection?
    /// While on, picking another note stretches the selection to it.
    var extending = false
    private(set) var clipboard: [ScoreEvent] = []
    /// The transposition of the part the clipboard came from, so pasting elsewhere keeps the sound.
    @ObservationIgnored private var clipboardTransposition = 0
    /// A short message for the person, shown for a moment.
    private(set) var notice: String?
    private(set) var canUndo = false
    private(set) var canRedo = false

    // MARK: Playing

    private(set) var isPlaying = false
    var looping = false
    /// The bar being heard, so the page can scroll to it.
    private(set) var playheadMeasure = -1

    @ObservationIgnored private let audio: AudioController
    @ObservationIgnored private let settings: AppSettings
    @ObservationIgnored private let store: ScoreStore
    @ObservationIgnored private var undoStack: [Score] = []
    @ObservationIgnored private var redoStack: [Score] = []
    @ObservationIgnored private var saveTask: Task<Void, Never>?
    @ObservationIgnored private var noticeTask: Task<Void, Never>?
    @ObservationIgnored private var watcher: Timer?
    @ObservationIgnored private var timeline: ScoreTimeline?
    @ObservationIgnored private var runStart = 0.0
    @ObservationIgnored private var cache: (revision: Int, width: Int, systems: [ScoreSystem])?

    init(audio: AudioController, settings: AppSettings, store: ScoreStore = ScoreStore()) {
        self.audio = audio
        self.settings = settings
        self.store = store
        library = store.loadAll()
    }

    // MARK: - The shelf

    func reload() {
        library = store.loadAll()
    }

    /// Starts a new score from a template and opens it.
    func create(from template: ScoreTemplate) {
        let fresh = template.make()
        try? store.save(fresh)
        library.insert(fresh, at: 0)
        open(fresh)
    }

    func open(_ chosen: Score) {
        stopPlayback()
        score = chosen
        undoStack = []
        redoStack = []
        syncHistory()
        part = 0
        cursor = 0
        selection = nil
        extending = false
        chord = false
        accidental = nil
        reference = score.parts[0].clef.home
        mode = .type
        editPage = .pitch
        isOpen = true
        revision += 1
    }

    func close() {
        stopPlayback()
        saveNow()
        isOpen = false
        reload()
    }

    func delete(_ id: UUID) {
        if isOpen && score.id == id { isOpen = false }
        store.delete(id)
        library.removeAll { $0.id == id }
    }

    func duplicate(_ original: Score) {
        var copy = original
        copy.id = UUID()
        copy.title = original.title + " copy"
        copy.created = Date()
        copy.modified = Date()
        try? store.save(copy)
        library.insert(copy, at: 0)
    }

    /// Adds a score from a file someone shared. Returns whether it could be read.
    @discardableResult
    func importScore(from url: URL) -> Bool {
        let access = url.startAccessingSecurityScopedResource()
        defer {
            if access { url.stopAccessingSecurityScopedResource() }
        }
        guard let data = try? Data(contentsOf: url), var imported = try? ScoreFile.decode(data) else {
            say("That file isn't a Tutti score.")
            return false
        }
        imported.id = UUID()
        imported.modified = Date()
        try? store.save(imported)
        library.insert(imported, at: 0)
        say("Added “\(imported.title)” to your scores.")
        return true
    }

    // MARK: - Saving

    private func scheduleSave() {
        saveTask?.cancel()
        saveTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 800_000_000)
            guard !Task.isCancelled else { return }
            self?.saveNow()
        }
    }

    func saveNow() {
        saveTask?.cancel()
        saveTask = nil
        guard isOpen else { return }
        do {
            try store.save(score)
        } catch {
            say("This score couldn't be saved. \(error.localizedDescription)")
        }
        if let index = library.firstIndex(where: { $0.id == score.id }) {
            library[index] = score
        } else {
            library.insert(score, at: 0)
        }
    }

    func say(_ text: String) {
        notice = text
        noticeTask?.cancel()
        noticeTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 3_500_000_000)
            guard !Task.isCancelled else { return }
            self?.notice = nil
        }
    }

    // MARK: - Changing the score

    /// Every change to the music goes through here, so it can be undone and saved, and so that playback stops.
    private func commit(_ change: (inout Score) -> Void) {
        stopPlayback()
        undoStack.append(score)
        if undoStack.count > 100 { undoStack.removeFirst() }
        redoStack = []
        change(&score)
        touched()
        syncHistory()
    }

    /// For changes that come in many small steps, like dragging a slider: saved, but not one undo each.
    private func adjust(_ change: (inout Score) -> Void) {
        change(&score)
        touched()
    }

    /// Tries a change on a copy of the score and keeps it only when `change` says it came to something, so a note
    /// that has no room leaves no step to undo.
    @discardableResult
    private func attempt(_ change: (inout Score) -> Bool) -> Bool {
        var trial = score
        guard change(&trial) else { return false }
        commit { $0 = trial }
        return true
    }

    private func touched() {
        score.modified = Date()
        revision += 1
        scheduleSave()
    }

    private func syncHistory() {
        canUndo = !undoStack.isEmpty
        canRedo = !redoStack.isEmpty
    }

    func undo() {
        guard let previous = undoStack.popLast() else { return }
        stopPlayback()
        redoStack.append(score)
        score = previous
        keepPositionsValid()
        touched()
        syncHistory()
    }

    func redo() {
        guard let next = redoStack.popLast() else { return }
        stopPlayback()
        undoStack.append(score)
        score = next
        keepPositionsValid()
        touched()
        syncHistory()
    }

    private func keepPositionsValid() {
        part = min(part, score.parts.count - 1)
        cursor = min(cursor, score.totalTicks)
        if let current = selection {
            if current.part >= score.parts.count || current.to > score.totalTicks || current.from >= current.to {
                selection = nil
            }
        }
    }

    // MARK: - Layout

    /// The systems of the page, kept until the score or the page width changes.
    func systems(widthSp: Double) -> [ScoreSystem] {
        let key = Int((widthSp * 10).rounded())
        if let cache, cache.revision == revision, cache.width == key { return cache.systems }
        let made = ScoreLayout.systems(for: score, width: widthSp)
        cache = (revision, key, made)
        return made
    }

    // MARK: - Reading the state

    var activeClef: Clef { score.parts[min(part, score.parts.count - 1)].clef }

    /// The length of the note that will be entered.
    var ticks: Int {
        if triplet, let length = ScoreDuration.tripletLength(of: value) { return length }
        return dotted && value >= 60 ? value * 3 / 2 : value
    }

    /// Whether there is a triplet of the chosen value.
    var canTriplet: Bool { ScoreDuration.tripletLength(of: value) != nil }

    /// Nothing but rests so far.
    var isBlank: Bool {
        score.parts.allSatisfy { part in
            part.measures.allSatisfy { bar in
                bar.events.allSatisfy { $0.isRest }
            }
        }
    }

    var cursorMeasure: Int {
        guard score.measureCount > 0 else { return 0 }
        return min(score.locate(cursor).measure, score.measureCount - 1)
    }

    private func previousEvent() -> PlacedEvent? {
        guard cursor > 0 else { return nil }
        return score.event(atTick: cursor - 1, part: part)
    }

    private func lastPitch(before tick: Int, part index: Int) -> NotePitch {
        guard score.parts.indices.contains(index) else { return NotePitch(letter: 4, octave: 4) }
        let earlier = score.placedEvents(part: index).last { $0.start < tick && !$0.event.isRest }
        return earlier?.event.pitches.last ?? score.parts[index].clef.home
    }

    /// The pitch a letter key will enter now.
    func pitch(forLetter letter: Int) -> NotePitch {
        let alter = accidental ?? score.writtenKey(of: part).alter(letter: letter)
        return NotePitch.nearest(letter: letter, to: reference, alter: alter)
    }

    // MARK: - Choosing what to enter

    func choose(mode newMode: ComposeMode) {
        if newMode != .edit, let current = selection {
            part = current.part
            cursor = current.to
            reference = lastPitch(before: cursor, part: part)
        }
        if newMode != .edit { selection = nil }
        extending = false
        mode = newMode
    }

    func choose(part index: Int) {
        guard score.parts.indices.contains(index) else { return }
        part = index
        reference = lastPitch(before: cursor, part: index)
        if let current = selection, current.part != index { selection = nil }
    }

    func choose(value newValue: Int) {
        value = newValue
        if newValue < 60 { dotted = false }
        if ScoreDuration.tripletLength(of: newValue) == nil { triplet = false }
    }

    func toggleDot() {
        guard value >= 60 else { return }
        dotted.toggle()
        if dotted { triplet = false }
    }

    func toggleTriplet() {
        guard canTriplet else { return }
        triplet.toggle()
        if triplet { dotted = false }
    }

    func toggleChord() {
        chord.toggle()
    }

    /// Arms a sharp, flat or natural for the next note, or takes it back.
    func arm(accidental alter: Int) {
        accidental = accidental == alter ? nil : alter
    }

    func shiftReference(octaves: Int) {
        reference = NotePitch(step: reference.step + 7 * octaves, alter: reference.alter)
        if reference.step < 0 || reference.step > 62 {
            reference = NotePitch(step: min(62, max(0, reference.step)), alter: 0)
        }
        audition([reference])
    }

    // MARK: - Typing notes

    func enter(letter: Int) {
        enter(pitch: pitch(forLetter: letter))
    }

    private func enter(pitch: NotePitch) {
        let length = ticks
        if chord, let previous = previousEvent(), !previous.event.isRest {
            join(pitch, to: previous)
            return
        }
        let at = startForEntry(of: length)
        var end = at
        let done = attempt { draft in
            end = draft.put(part: part, at: at, pitches: [pitch], ticks: length)
            return end > at
        }
        guard done else {
            say(noRoomText(for: length))
            return
        }
        cursor = end
        reference = pitch
        accidental = nil
        audition([pitch])
    }

    /// Where a note of this length goes. A plain note starts where a triplet under the cursor ends.
    private func startForEntry(of length: Int) -> Int {
        ScoreDuration.isTriplet(length) ? cursor : score.settledPosition(part: part, at: cursor)
    }

    private func noRoomText(for length: Int) -> String {
        ScoreDuration.isTriplet(length)
            ? "That triplet doesn't fit in the bar. Try a shorter one."
            : "The score is full. Delete a bar to make room."
    }

    private func join(_ pitch: NotePitch, to target: PlacedEvent) {
        guard !target.event.pitches.contains(pitch) else { return }
        let joined: [NotePitch] = (target.event.pitches + [pitch]).sorted()
        let index = part
        commit { draft in
            draft.put(part: index, at: target.start, pitches: joined, ticks: target.event.ticks, tie: target.event.tie,
                      marks: target.event.marks, dynamic: target.event.dynamic)
        }
        reference = pitch
        accidental = nil
        audition(joined)
    }

    func enterRest() {
        let length = ticks
        let at = startForEntry(of: length)
        var end = at
        let done = attempt { draft in
            end = draft.put(part: part, at: at, pitches: [], ticks: length)
            return end > at
        }
        if done {
            cursor = end
        } else if ScoreDuration.isTriplet(length) {
            say(noRoomText(for: length))
        }
    }

    /// Deletes the note before the cursor, leaving a rest, and steps back.
    func backspace() {
        guard let previous = previousEvent() else { return }
        if previous.event.isRest {
            cursor = max(previous.start, cursor - ticks)
            return
        }
        let index = part
        commit { draft in
            draft.clear(part: index, from: previous.start, to: previous.end)
        }
        cursor = previous.start
        reference = lastPitch(before: cursor, part: part)
    }

    func moveCursor(by direction: Int) {
        if direction < 0 {
            guard cursor > 0, let previous = score.event(atTick: cursor - 1, part: part) else { return }
            cursor = previous.event.isRest ? max(previous.start, cursor - ticks) : previous.start
        } else {
            guard cursor < score.totalTicks, let current = score.event(atTick: cursor, part: part) else { return }
            cursor = current.event.isRest ? min(current.end, cursor + ticks) : current.end
        }
        reference = lastPitch(before: cursor, part: part)
    }

    /// Ties the note before the cursor to the one that comes next, if it has the same pitch.
    func tieBack() {
        guard let previous = previousEvent(), !previous.event.isRest else { return }
        let index = part
        let on = !previous.event.tie
        commit { draft in
            draft.setTie(part: index, atTick: previous.start, on)
        }
    }

    // MARK: - Tapping the page

    func tap(on system: ScoreSystem, x: Double, y: Double) {
        guard isOpen, !score.parts.isEmpty else { return }
        let tappedPart = min(system.staff(atY: y), score.parts.count - 1)
        switch mode {
        case .type: moveCaret(system, x: x, part: tappedPart)
        case .staff: place(system, x: x, y: y, part: tappedPart)
        case .edit: pick(system, x: x, y: y, part: tappedPart)
        }
    }

    private func absoluteTick(_ system: ScoreSystem, x: Double) -> Int? {
        guard let spot = system.position(atX: x) else { return nil }
        return score.measureStart(spot.measure) + spot.tick
    }

    private func moveCaret(_ system: ScoreSystem, x: Double, part tappedPart: Int) {
        guard let tick = absoluteTick(system, x: x) else { return }
        part = tappedPart
        if let hit = score.event(atTick: tick, part: tappedPart), !hit.event.isRest {
            cursor = hit.start
        } else if let hit = score.event(atTick: tick, part: tappedPart) {
            let grid = max(ScoreTicks.smallest, ticks)
            cursor = hit.start + ((tick - hit.start) / grid) * grid
        } else {
            cursor = min(tick, score.totalTicks)
        }
        reference = lastPitch(before: cursor, part: part)
    }

    /// A tap on the staff puts a note of the chosen length where the finger is.
    private func place(_ system: ScoreSystem, x: Double, y: Double, part tappedPart: Int) {
        guard let spot = system.position(atX: x), score.parts.indices.contains(tappedPart),
              system.staffTops.indices.contains(tappedPart) else { return }
        let length = ticks
        let capacity = score.capacity(ofMeasure: spot.measure)
        var inBar: Int
        if ScoreDuration.isTriplet(length) {
            // Triplet slots count from the start of a full bar, so a pickup lines up with them too.
            let offset = score.restOffset(spot.measure)
            let slot: Int = Int((Double(spot.tick + offset) / Double(length)).rounded()) * length - offset
            inBar = max(0, min(slot, capacity - length))
        } else {
            let grid = max(ScoreTicks.smallest, min(value, ScoreTicks.quarter))
            inBar = Int((Double(spot.tick) / Double(grid)).rounded()) * grid
            inBar = max(0, min(inBar, capacity - grid))
        }
        let tick = score.measureStart(spot.measure) + inBar

        let clef = score.parts[tappedPart].clef
        let relative = min(max(y - system.staffTops[tappedPart], -5.5), 9.5)
        let step = clef.step(forY: relative)
        let letter = ((step % 7) + 7) % 7
        let alter = accidental ?? score.writtenKey(of: tappedPart).alter(letter: letter)
        let pitch = NotePitch(step: step, alter: alter)

        part = tappedPart
        cursor = tick
        if chord, let existing = score.event(atTick: tick, part: tappedPart), existing.start == tick, !existing.event.isRest {
            join(pitch, to: existing)
            selection = ScoreSelection(part: tappedPart, from: existing.start, to: existing.end)
            return
        }
        var end = tick
        let done = attempt { draft in
            end = draft.put(part: tappedPart, at: tick, pitches: [pitch], ticks: length)
            return end > tick
        }
        guard done else {
            say(noRoomText(for: length))
            return
        }
        let began = ScoreDuration.isTriplet(length) ? end - length : tick
        selection = ScoreSelection(part: tappedPart, from: began, to: end)
        cursor = end
        reference = pitch
        accidental = nil
        audition([pitch])
    }

    private func pick(_ system: ScoreSystem, x: Double, y: Double, part tappedPart: Int) {
        var found: PlacedEvent?
        var owner = tappedPart
        if let box = system.event(atX: x, y: y) {
            owner = box.ref.part
            found = score.event(atTick: box.start, part: owner)
        } else if let tick = absoluteTick(system, x: x) {
            found = score.event(atTick: tick, part: tappedPart)
        }
        guard let item = found else { return }
        select(item, part: owner)
    }

    /// The first and last tick of the notes tied together with this one.
    private func chain(around item: PlacedEvent, part index: Int) -> (start: Int, end: Int) {
        guard !item.event.isRest else { return (item.start, item.end) }
        let sequence = score.placedEvents(part: index)
        guard let k = sequence.firstIndex(where: { $0.start == item.start }) else { return (item.start, item.end) }
        var first = k
        while first > 0 {
            let before = sequence[first - 1]
            if before.event.tie && before.end == sequence[first].start && before.event.pitches == item.event.pitches {
                first -= 1
            } else {
                break
            }
        }
        var last = k
        while last + 1 < sequence.count {
            let now = sequence[last]
            let next = sequence[last + 1]
            if now.event.tie && now.end == next.start && next.event.pitches == item.event.pitches {
                last += 1
            } else {
                break
            }
        }
        return (sequence[first].start, sequence[last].end)
    }

    private func select(_ item: PlacedEvent, part owner: Int) {
        let span = chain(around: item, part: owner)
        if extending, let current = selection, current.part == owner {
            selection = ScoreSelection(part: owner, from: min(current.from, span.start), to: max(current.to, span.end))
        } else {
            selection = ScoreSelection(part: owner, from: span.start, to: span.end)
        }
        part = owner
        cursor = selection?.from ?? span.start
        reference = lastPitch(before: cursor, part: owner)
        if !item.event.isRest { audition(item.event.pitches) }
    }

    /// A tap that found a note in a particular part (the page knows which staff it is on).
    func select(tick: Int, part owner: Int) {
        guard let item = score.event(atTick: tick, part: owner) else { return }
        select(item, part: owner)
    }

    // MARK: - Working on the selection

    /// Notes and rests in the selection, in order.
    var selectedEvents: [PlacedEvent] {
        guard let current = selection else { return [] }
        return score.placedEvents(part: current.part).filter { $0.start >= current.from && $0.start < current.to }
    }

    private var selectedNotes: [PlacedEvent] {
        selectedEvents.filter { !$0.event.isRest }
    }

    /// The events that begin a note: pieces of a tied note after the first are left out.
    private var selectedHeads: [PlacedEvent] {
        guard let current = selection else { return [] }
        let sequence = score.placedEvents(part: current.part)
        var out: [PlacedEvent] = []
        for k in sequence.indices {
            let item = sequence[k]
            guard item.start >= current.from, item.start < current.to, !item.event.isRest else { continue }
            if k > 0 {
                let before = sequence[k - 1]
                if before.event.tie && before.end == item.start && before.event.pitches == item.event.pitches { continue }
            }
            out.append(item)
        }
        return out
    }

    var hasSelection: Bool { selection != nil }

    /// A single note or rest (with anything tied to it) is selected.
    var selectsOneEvent: Bool {
        guard selection != nil else { return false }
        let heads = selectedEvents
        guard let first = heads.first else { return false }
        if heads.count == 1 { return true }
        // A tied note is several events but one thing.
        return !first.event.isRest && heads.allSatisfy { $0.event.pitches == first.event.pitches } && selectedHeads.count == 1
    }

    var selectionSummary: String {
        guard let current = selection else { return "Tap a note to pick it." }
        let items = selectedEvents
        guard let first = items.first else { return "Tap a note to pick it." }
        let bar = score.barNumber(ofMeasure: first.measure)
        let lastBar = score.barNumber(ofMeasure: items.last?.measure ?? first.measure)
        let barText = lastBar > bar ? "Bars \(bar)–\(lastBar)" : "Bar \(bar)"
        if selectsOneEvent {
            let total = current.to - current.from
            var length = "tied note"
            if let known = ScoreDuration.valueAndDots(total) {
                let name = ScoreDuration.name(of: known.value).lowercased()
                if known.dots > 0 {
                    length = "dotted \(name)"
                } else {
                    length = ScoreDuration.isTriplet(total) ? "\(name) triplet" : name
                }
            }
            if first.event.isRest { return "\(barText) · \(length) rest" }
            let names = first.event.pitches.map(\.name).joined(separator: " ")
            return "\(barText) · \(names) \(length)"
        }
        let notes = items.filter { !$0.event.isRest }.count
        return "\(barText) · \(notes) \(notes == 1 ? "note" : "notes")"
    }

    func clearSelection() {
        selection = nil
        extending = false
    }

    func selectBar() {
        let measure = selection.map { score.locate($0.from).measure } ?? cursorMeasure
        selection = ScoreSelection(part: part, from: score.measureStart(measure), to: score.measureStart(measure + 1))
    }

    func selectAll() {
        guard score.totalTicks > 0 else { return }
        selection = ScoreSelection(part: part, from: 0, to: score.totalTicks)
    }

    func deleteSelection() {
        guard let current = selection else { return }
        commit { draft in
            draft.clear(part: current.part, from: current.from, to: current.to)
        }
        cursor = current.from
        selection = nil
    }

    func copySelection() {
        guard let current = selection else { return }
        clipboard = score.clip(part: current.part, from: current.from, to: current.to)
        clipboardTransposition = score.parts[current.part].transposition
        say(clipboard.isEmpty ? "Nothing to copy." : "Copied.")
    }

    func cutSelection() {
        guard let current = selection else { return }
        clipboard = score.clip(part: current.part, from: current.from, to: current.to)
        clipboardTransposition = score.parts[current.part].transposition
        deleteSelection()
    }

    func paste() {
        guard !clipboard.isEmpty else { return }
        let index = selection?.part ?? part
        let at = selection?.from ?? cursor
        // Into another instrument's part the notes are rewritten, so they sound as they did.
        let shift = score.parts[index].transposition - clipboardTransposition
        let pieces = Score.moved(clipboard, by: shift, in: score.writtenKey(of: index))
        var end = at
        commit { draft in
            end = draft.paste(pieces, part: index, at: at)
        }
        part = index
        cursor = end
        selection = end > at ? ScoreSelection(part: index, from: at, to: end) : nil
    }

    // Pitch

    func nudge(semitones: Int) {
        guard let current = selection else { return }
        let midis = selectedNotes.flatMap { $0.event.pitches.map(\.midi) }
        guard let low = midis.min(), let high = midis.max() else { return }
        guard low + semitones >= 12, high + semitones <= 120 else {
            say("That's as far as the notes can go.")
            return
        }
        commit { draft in
            draft.transpose(part: current.part, from: current.from, to: current.to, semitones: semitones)
        }
        if let first = selectedNotes.first { audition(first.event.pitches) }
    }

    /// Sets a sharp, flat or natural on the picked notes, or takes it off again when it is already there.
    func respell(_ alter: Int) {
        guard let current = selection else { return }
        let key = score.writtenKey(of: current.part)
        commit { draft in
            for item in draft.placedEvents(part: current.part)
            where item.start >= current.from && item.start < current.to && !item.event.isRest {
                var pitches: [NotePitch] = []
                for pitch in item.event.pitches {
                    let normal = key.alter(letter: pitch.letter)
                    pitches.append(NotePitch(step: pitch.step, alter: pitch.alter == alter ? normal : alter))
                }
                draft.parts[current.part].measures[item.measure].events[item.index].pitches = pitches.sorted()
            }
            draft.cleanTies(part: current.part)
        }
        if let first = selectedNotes.first { audition(first.event.pitches) }
    }

    /// Moves the picked notes up or down the staff by whole lines and spaces, keeping the key.
    func nudge(steps: Int) {
        guard let current = selection else { return }
        let key = score.writtenKey(of: current.part)
        let steps0 = steps
        let stepsOK = selectedNotes.allSatisfy { item in
            item.event.pitches.allSatisfy { $0.step + steps0 >= 7 && $0.step + steps0 <= 55 }
        }
        guard stepsOK else {
            say("That's as far as the notes can go.")
            return
        }
        commit { draft in
            for item in draft.placedEvents(part: current.part)
            where item.start >= current.from && item.start < current.to && !item.event.isRest {
                var pitches: [NotePitch] = []
                for pitch in item.event.pitches {
                    let step = pitch.step + steps0
                    let letter = ((step % 7) + 7) % 7
                    pitches.append(NotePitch(step: step, alter: key.alter(letter: letter)))
                }
                draft.parts[current.part].measures[item.measure].events[item.index].pitches = pitches.sorted()
            }
            draft.cleanTies(part: current.part)
        }
        if let first = selectedNotes.first { audition(first.event.pitches) }
    }

    // Length

    /// Gives the picked note (and everything tied to it) a new length. A triplet makes its own room, so it writes
    /// over what is in the triplet, the way a longer note writes over what follows it.
    func changeLength(value newValue: Int, dotted wantsDot: Bool, triplet wantsTriplet: Bool = false) {
        guard let current = selection, selectsOneEvent, let first = selectedEvents.first else { return }
        var target = wantsDot && newValue >= 60 ? newValue * 3 / 2 : newValue
        if wantsTriplet, let length = ScoreDuration.tripletLength(of: newValue) { target = length }
        let total = current.to - current.from
        let event = first.event
        let index = current.part
        let isTriplet = ScoreDuration.isTriplet(target)
        var end = current.from
        let done = attempt { draft in
            if isTriplet {
                draft.clear(part: index, from: current.from, to: current.to)
            } else if target < total {
                draft.clear(part: index, from: current.from + target, to: current.to)
            }
            end = draft.put(part: index, at: current.from, pitches: event.pitches, ticks: target, tie: false,
                            marks: event.marks, dynamic: event.dynamic)
            return end > current.from
        }
        guard done else {
            say(noRoomText(for: target))
            return
        }
        let began = isTriplet ? end - target : current.from
        selection = ScoreSelection(part: index, from: began, to: end)
        cursor = end
    }

    /// The value and dot of the picked note, when it is a single plain or dotted note.
    var selectedValue: (value: Int, dots: Int)? {
        guard let current = selection, selectsOneEvent else { return nil }
        return ScoreDuration.valueAndDots(current.to - current.from)
    }

    /// The picked note is a triplet note.
    var selectedTriplet: Bool {
        guard let current = selection, selectsOneEvent else { return false }
        return ScoreDuration.isTriplet(current.to - current.from)
    }

    // Marks and dynamics

    func has(mark: ScoreMarks) -> Bool {
        let heads = selectedHeads
        return !heads.isEmpty && heads.allSatisfy { $0.event.marks.contains(mark) }
    }

    /// Turns a mark on or off for the picked notes. Turning one on takes off the marks in `replacing`, which say the
    /// same thing in another way.
    func toggle(mark: ScoreMarks, replacing others: ScoreMarks = []) {
        guard let current = selection else { return }
        let heads = selectedHeads
        guard !heads.isEmpty else { return }
        let on = !has(mark: mark)
        commit { draft in
            for item in heads {
                if on {
                    draft.parts[current.part].measures[item.measure].events[item.index].marks.subtract(others)
                    draft.parts[current.part].measures[item.measure].events[item.index].marks.formUnion(mark)
                } else {
                    draft.parts[current.part].measures[item.measure].events[item.index].marks.subtract(mark)
                }
            }
        }
    }

    var selectedDynamic: ScoreDynamic? {
        selectedHeads.first?.event.dynamic
    }

    func set(dynamic: ScoreDynamic?) {
        guard let current = selection, let first = selectedHeads.first else { return }
        commit { draft in
            draft.setDynamic(part: current.part, atTick: first.start, dynamic)
        }
    }

    // Hairpins and slurs

    /// How many notes are picked, not counting the pieces of a tied note after the first.
    var pickedNoteCount: Int { selectedHeads.count }

    func has(hairpin kind: ScoreSpan.Kind) -> Bool {
        guard let current = selection else { return false }
        return score.hasHairpin(kind, part: current.part, from: current.from, to: current.to)
    }

    var hasSlur: Bool {
        guard let current = selection else { return false }
        return score.hasSlur(part: current.part, from: current.from, to: current.to)
    }

    /// Puts a crescendo or diminuendo over the picked notes, or takes it off.
    func toggle(hairpin kind: ScoreSpan.Kind) {
        guard let current = selection else { return }
        let on = !has(hairpin: kind)
        let done = attempt { draft in
            draft.setHairpin(kind, part: current.part, from: current.from, to: current.to, on: on)
        }
        if !done { say("Pick two or more notes to put a hairpin over them.") }
    }

    /// Puts a slur over the picked notes, or takes it off.
    func toggleSlur() {
        guard let current = selection else { return }
        let on = !hasSlur
        let done = attempt { draft in
            draft.setSlur(part: current.part, from: current.from, to: current.to, on: on)
        }
        if !done { say("Pick two or more notes to slur them together.") }
    }

    /// Takes every hairpin and slur off the picked notes.
    func clearSpans() {
        guard let current = selection else { return }
        commit { draft in
            draft.clearSpans(part: current.part, from: current.from, to: current.to)
        }
    }

    /// From the entry panels: picks the note just entered and opens its marks.
    func markLastNote() {
        guard let previous = previousEvent(), !previous.event.isRest else {
            say("Enter a note first, then add marks to it.")
            return
        }
        select(previous, part: part)
        mode = .edit
        editPage = .marks
    }

    // Ties

    /// Whether the picked note can be tied to the note after it.
    var canTie: Bool {
        guard let current = selection, selectsOneEvent, let first = selectedEvents.first, !first.event.isRest else { return false }
        guard let next = score.event(atTick: current.to, part: current.part) else { return false }
        return !next.event.isRest && next.event.pitches == first.event.pitches
    }

    var isTied: Bool {
        guard let current = selection, let last = selectedEvents.last, !last.event.isRest else { return false }
        return last.event.tie && last.end == current.to
    }

    func toggleTie() {
        guard let current = selection, let last = selectedEvents.last else { return }
        let on = !last.event.tie
        commit { draft in
            draft.setTie(part: current.part, atTick: last.start, on)
        }
    }

    // Bars

    private var focusMeasure: Int {
        if let current = selection { return min(score.locate(current.from).measure, max(0, score.measureCount - 1)) }
        return cursorMeasure
    }

    var focusBar: Int { score.barNumber(ofMeasure: focusMeasure) }

    func insertBar(after: Bool) {
        let at = focusMeasure + (after ? 1 : 0)
        commit { draft in
            draft.insertMeasure(at: at)
        }
    }

    func addBarAtEnd() {
        commit { draft in
            draft.addMeasures(1)
        }
    }

    func deleteBar() {
        let measure = focusMeasure
        commit { draft in
            draft.deleteMeasure(measure)
        }
        selection = nil
        cursor = min(cursor, score.totalTicks)
    }

    func clearBar() {
        let measure = focusMeasure
        let index = part
        commit { draft in
            draft.clear(part: index, from: draft.measureStart(measure), to: draft.measureStart(measure + 1))
        }
        selection = nil
    }

    // MARK: - Score settings

    func setTitle(_ text: String) {
        adjust { $0.title = text }
    }

    func setComposer(_ text: String) {
        adjust { $0.composer = text }
    }

    func setTempo(_ bpm: Double) {
        let clamped = min(Score.tempoRange.upperBound, max(Score.tempoRange.lowerBound, bpm.rounded()))
        adjust { $0.tempo = clamped }
    }

    func setKey(_ key: ScoreKey, movingNotes: Bool) {
        guard key != score.key else { return }
        commit { draft in
            draft.changeKey(to: key, transposing: movingNotes)
        }
        reference = lastPitch(before: cursor, part: part)
    }

    func setTime(_ time: ScoreTime, pickup: Int) {
        guard time != score.time || pickup != score.pickup else { return }
        commit { draft in
            draft.reflow(time: time, pickup: pickup)
        }
        cursor = min(cursor, score.totalTicks)
        selection = nil
    }

    func addPart() {
        let number = score.parts.count + 1
        commit { draft in
            draft.addPart(name: "Part \(number)", instrument: "concert", clef: .treble, sound: .piano)
        }
    }

    func removePart(_ index: Int) {
        guard score.parts.count > 1 else { return }
        commit { draft in
            draft.removePart(at: index)
        }
        keepPositionsValid()
        part = min(part, score.parts.count - 1)
        reference = lastPitch(before: cursor, part: part)
    }

    /// Changes what a part is called, its instrument, clef or sound.
    func changePart(_ index: Int, _ change: (inout ScorePart) -> Void) {
        guard score.parts.indices.contains(index) else { return }
        commit { draft in
            change(&draft.parts[index])
        }
        reference = lastPitch(before: cursor, part: part)
    }

    /// Gives a part another instrument, with the clef and sound that go with it.
    func changeInstrument(_ index: Int, to id: String, keepingSound: Bool) {
        guard score.parts.indices.contains(index), score.parts[index].instrument != id else { return }
        let chosen = Instrument.with(id: id)
        let before = Instrument.with(id: score.parts[index].instrument).name
        let name = score.parts[index].name
        let generic = name.isEmpty || name == before || name == "Melody" || name.hasPrefix("Part ")
        commit { draft in
            draft.changeInstrument(part: index, to: id, clef: chosen.suggestedClef, keepingSound: keepingSound)
            draft.parts[index].sound = chosen.suggestedSound
            if generic { draft.parts[index].name = chosen.name }
        }
        reference = lastPitch(before: cursor, part: part)
    }

    /// Writes a part out again for another instrument, below the others.
    func copyPart(_ source: Int, for instrument: Instrument) {
        guard score.parts.indices.contains(source), score.parts.count < 8 else { return }
        var name = instrument.name
        var number = 2
        while score.parts.contains(where: { $0.name == name }) {
            name = "\(instrument.name) \(number)"
            number += 1
        }
        commit { draft in
            draft.addPart(copying: source, for: instrument.id, name: name, clef: instrument.suggestedClef,
                          sound: instrument.suggestedSound)
        }
    }

    /// For sliders and text fields: saved as it changes, without an undo step each time.
    func tunePart(_ index: Int, _ change: (inout ScorePart) -> Void) {
        guard score.parts.indices.contains(index) else { return }
        adjust { draft in
            change(&draft.parts[index])
        }
    }

    // MARK: - Hearing it

    /// One note or chord, to hear what was just entered.
    private func audition(_ pitches: [NotePitch]) {
        guard score.parts.indices.contains(part), !isPlaying else { return }
        let sound = score.parts[part].sound
        let shift = score.parts[part].transposition
        for pitch in pitches {
            audio.auditionNote(midi: pitch.midi - shift, sound: sound)
        }
    }

    func togglePlay() {
        if isPlaying {
            stopPlayback()
        } else {
            startPlayback()
        }
    }

    func startPlayback() {
        guard isOpen, !isPlaying else { return }
        let built = ScoreTimeline(score)
        guard !built.notes.isEmpty else {
            say("Add a few notes, then press play.")
            return
        }
        let startTick = selection?.from ?? 0
        let startSeconds = built.seconds(forTick: Double(startTick))
        var loop: (start: Double, end: Double)?
        if looping {
            if let current = selection {
                loop = (built.seconds(forTick: Double(current.from)), built.seconds(forTick: Double(current.to)))
            } else {
                loop = (0, built.duration)
            }
        }
        let countIn = settings.composeCountIn ? built.beatsPerBar : 0
        do {
            try audio.playScore(built, from: startSeconds, countIn: countIn, click: settings.composeClick, loop: loop)
        } catch {
            say("The score couldn't play. \(error.localizedDescription)")
            return
        }
        timeline = built
        runStart = startSeconds
        playheadMeasure = score.locate(startTick).measure
        isPlaying = true
        let timer = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in
            self?.poll()
        }
        RunLoop.main.add(timer, forMode: .common)
        watcher = timer
    }

    func stopPlayback() {
        guard isPlaying else { return }
        watcher?.invalidate()
        watcher = nil
        audio.stopScore()
        isPlaying = false
        timeline = nil
        playheadMeasure = -1
        #if DEBUG
        demoHead = nil
        #endif
    }

    private func poll() {
        guard isPlaying else { return }
        guard audio.scoreIsRunning else {
            stopPlayback()
            return
        }
        if let tick = playheadTick() {
            let measure = min(score.locate(Int(tick)).measure, max(0, score.measureCount - 1))
            if measure != playheadMeasure { playheadMeasure = measure }
        }
    }

    /// Where the music being heard is, in ticks from the start, or nil when nothing is playing.
    func playheadTick(at time: Double = CACurrentMediaTime()) -> Double? {
        #if DEBUG
        if isPlaying, let demoHead { return demoHead }
        #endif
        guard isPlaying, let timeline else { return nil }
        let head = audio.scoreHead(at: time)
        guard head.running else { return nil }
        let seconds = min(max(head.seconds, runStart), timeline.duration)
        return timeline.tick(forSeconds: seconds)
    }

    // MARK: - Files

    private func fileName(_ extensionName: String) -> String {
        var name = ""
        for character in score.title {
            if character.isLetter || character.isNumber || character == " " || character == "." || character == "_" || character == "-" {
                name.append(character)
            }
        }
        name = name.trimmingCharacters(in: .whitespaces)
        if name.isEmpty { name = "Score" }
        return name + "." + extensionName
    }

    /// A MIDI file of the score in the temporary folder, to hand to the share sheet.
    func midiFile() -> URL? {
        write(ScoreMIDI.data(for: score), named: fileName("mid"))
    }

    func scoreFile() -> URL? {
        guard let data = try? ScoreFile.encode(score) else { return nil }
        return write(data, named: fileName("json"))
    }

    private func write(_ data: Data, named name: String) -> URL? {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        do {
            try data.write(to: url, options: [.atomic])
            return url
        } catch {
            return nil
        }
    }

    // MARK: - Screenshots

    #if DEBUG
    /// While a demo screen pretends the music is playing: how many ticks in.
    @ObservationIgnored private var demoHead: Double?

    /// For the demo screens: open a template and put the app in a given state.
    func demo(template id: String, mode demoMode: ComposeMode, selecting tick: Int? = nil, cursorAt cursorTick: Int? = nil) {
        guard let template = ScoreSamples.templates.first(where: { $0.id == id }) else { return }
        let fresh = template.make()
        open(fresh)
        editPage = .pitch
        markPage = .articulations
        value = ScoreTicks.quarter
        dotted = false
        triplet = false
        choose(mode: demoMode)
        if let tick, let item = score.event(atTick: tick, part: 0) {
            select(item, part: 0)
            mode = .edit
        }
        if let cursorTick { cursor = cursorTick }
    }

    /// The expression study with the notes in [from, to) picked and one group of marks showing.
    func demoMarks(_ group: MarkPage, from: Int, to: Int) {
        demo(template: "expression", mode: .edit)
        selection = ScoreSelection(part: 0, from: from, to: to)
        cursor = from
        editPage = .marks
        markPage = group
    }

    /// Typing eighth-note triplets into the expression study.
    func demoTriplet(at tick: Int) {
        demo(template: "expression", mode: .type, cursorAt: tick)
        value = ScoreTicks.quarter / 2
        triplet = true
    }

    /// The same, with the music playing: the playhead stands still at `tick`.
    func demoPlaying(template id: String, atTick tick: Double) {
        demo(template: id, mode: .type)
        demoHead = tick
        isPlaying = true
        playheadMeasure = min(score.locate(Int(tick)).measure, max(0, score.measureCount - 1))
    }

    /// Back to the shelf. With `seeded`, a few saved scores are put on it if it is empty.
    func demoShelf(seeded: Bool) {
        stopPlayback()
        isOpen = false
        guard seeded, library.isEmpty else { return }
        let ages: [Double] = [5 * 3600, 2 * 86400, 9 * 86400]
        for (number, id) in ["ode", "frere", "jingle"].enumerated() {
            guard let template = ScoreSamples.templates.first(where: { $0.id == id }) else { continue }
            var made = template.make()
            made.modified = Date().addingTimeInterval(-ages[number])
            try? store.save(made)
            library.append(made)
        }
    }
    #endif
}
