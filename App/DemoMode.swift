#if DEBUG
import UIKit

/// Debug builds only: things the screenshot job can ask for that the screens themselves have no use for.
enum DemoFlags {
    /// Where the theme picker should start: the id of a part of its list.
    static var pickerAnchor: String?
    /// The theme whose icon the picker shows as the one in use, in place of the real one.
    static var shownIcon: ThemeID?
    /// The last command read from Documents/demo.txt, so each one is only acted on once.
    static var lastCommand = ""

    /// Tells the screenshot job that the screen it asked for is up, by writing the command's number
    /// into Documents/ack.txt. A slow simulator can take a long time to get there, so the job waits for it.
    static func acknowledge(_ serial: String, in folder: URL) {
        try? serial.write(to: folder.appendingPathComponent("ack.txt"), atomically: true, encoding: .utf8)
    }

    /// Says how the icon test went, into the system log and as a line of Documents/icons.txt.
    /// The system log of a simulator is slow to read back, so the screenshot job reads the file.
    static func noteIcons(_ text: String) {
        NSLog("TUTTI-SMOKE icons %@", text)
        guard let folder = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        let file = folder.appendingPathComponent("icons.txt")
        let line = Data((text + "\n").utf8)
        if let handle = try? FileHandle(forWritingTo: file) {
            _ = try? handle.seekToEnd()
            try? handle.write(contentsOf: line)
            try? handle.close()
        } else {
            try? line.write(to: file)
        }
    }
}

extension AppModel {
    /// Debug builds only: `-demo intune|flat|drone|metronome|mixed|picker|pickerholidays|pickerseasons|pickerlate|pickericons|speed|
    /// speedsheet|credits|widgets|composeshelf|composetype|composestaff|composeedit|composeplay|composetriplet|composemarks|composedynamics|composespans|composeshare|composepdf|composepdfpart|composepdflong|tunerreport|tunerreportempty|linkmetronome|linkdrone` opens a scripted screen so CI can take screenshots without a microphone,
    /// `-demo watch` opens the app and then follows commands written to Documents/demo.txt, one line each,
    /// as `NUMBER SCREEN THEME [COLORS]`, so a single launch can be photographed on many screens,
    /// and `-demo live` runs the real audio code and reports to the system log.
    /// `-theme sheet` picks the theme, `-colors 6E1423,FFC629` the school pair.
    func applyDemoArguments() {
        let arguments = ProcessInfo.processInfo.arguments

        func argument(after name: String) -> String? {
            guard let flag = arguments.firstIndex(of: name), flag + 1 < arguments.count else { return nil }
            return arguments[flag + 1]
        }

        guard let demo = argument(after: "-demo") else { return }
        if demo == "watch" {
            showDemo("intune", theme: "hall", colours: nil, reset: false)
            watchForDemoCommands()
        } else {
            showDemo(demo, theme: argument(after: "-theme"), colours: argument(after: "-colors"), reset: false)
        }
    }

    /// Puts the app on a scripted screen. With `reset`, everything is put back first, so that
    /// one launch can be taken through many screens.
    func showDemo(_ demo: String, theme: String?, colours: String?, reset: Bool) {
        if reset {
            choosingTheme = false
            choosingInstrument = false
            showingSettings = false
            editingSpeedBuilder = false
            showingWidgetGallery = false
            demoShowsCredits = false
            demoShowsShare = false
            demoPDF = nil
            showingPitchReport = false
            DemoFlags.pickerAnchor = nil
            DemoFlags.shownIcon = nil
            metronome.stop()
            drone.stop()
            compose.demoShelf(seeded: false)
        }

        let themes = ThemeStore.shared
        let pair = (colours ?? "")
            .split(separator: ",")
            .compactMap { UInt32($0, radix: 16) }
        themes.primary = pair.count == 2 ? RGB(pair[0]) : Palette.defaultPrimary
        themes.secondary = pair.count == 2 ? RGB(pair[1]) : Palette.defaultSecondary
        themes.theme = theme.flatMap(ThemeID.init(rawValue:)) ?? .hall

        settings.instrumentID = "bb-clarinet"
        settings.spelling = .band
        settings.a4 = 440
        settings.haptics = false
        settings.flash = false
        settings.conductorView = .section
        settings.rampOn = false
        settings.composeZoom = 1
        settings.composeClick = false
        settings.composeCountIn = false
        settings.composeFollow = true
        settings.composeClassic = false

        switch demo {
        case "intune":
            tab = .tuner
            tuner.showDemo(midi: 58, cents: 0.8)
        case "flat":
            settings.instrumentID = "alto-sax"
            tab = .tuner
            tuner.showDemo(midi: 63, cents: -17)
        case "tunerreport", "tunerreportempty":
            settings.instrumentID = "alto-sax"
            tab = .tuner
            tuner.showDemo(midi: 61, cents: 4)
            if demo == "tunerreport" {
                tuner.showDemoReport()
            } else {
                tuner.clearReport()
            }
            // Long enough for a report that was already up to go away first.
            after(2.2) { self.showingPitchReport = true }
        case "drone":
            tab = .drone
            settings.droneChord = .major
            settings.droneTemperament = .just
            settings.dronePitchClass = 10
            settings.droneOctave = 3
            settings.droneTimbre = .warm
            drone.showDemo()
        case "metronome":
            tab = .metronome
            settings.bpm = 120
            settings.meterID = Meter.common.id
            settings.accents = Meter.common.defaultAccents
            settings.divisions = 2
            metronome.showDemo(beat: 2, fraction: 0.2)
        case "mixed":
            let seven = Meter.with(id: "7/8 2+2+3")
            tab = .metronome
            settings.bpm = 138
            settings.meterID = seven.id
            settings.accents = seven.defaultAccents
            settings.divisions = 2
            metronome.showDemo(beat: 1, fraction: 0.55)
        case "speed":
            setUpSpeedBuilderDemo()
            metronome.showDemo(beat: 1, fraction: 0.4, tempo: 108)
        case "speedsheet":
            setUpSpeedBuilderDemo()
            after(1) { self.editingSpeedBuilder = true }
        case "credits":
            tab = .tuner
            tuner.showDemo(midi: 58, cents: 0.8)
            demoShowsCredits = true
            after(1) { self.showingSettings = true }
        case "widgets":
            tab = .tuner
            // After the one before has finished going away: a cover asked for too soon is dropped.
            after(1.4) { self.showingWidgetGallery = true }
        case "picker", "pickerholidays", "pickerseasons", "pickericons", "pickerlate":
            tab = .tuner
            tuner.showDemo(midi: 58, cents: 0.8)
            if demo == "pickerholidays" { DemoFlags.pickerAnchor = "seasonal" }
            if demo == "pickerseasons" { DemoFlags.pickerAnchor = "seasons" }
            // The cards of the holidays that come late in the year: the picker scrolls to a theme's own card.
            if demo == "pickerlate" { DemoFlags.pickerAnchor = ThemeID.hanukkah.rawValue }
            if demo == "pickericons" {
                DemoFlags.pickerAnchor = "icons"
                // The icon in use is the one that goes with the theme, so the tick shows on a themed icon.
                DemoFlags.shownIcon = ThemeID(rawValue: theme ?? "hall")
            }
            // After the sheet before it has finished going away: one asked for too soon is dropped.
            after(1.8) { self.choosingTheme = true }
        case "composeshelf":
            tab = .compose
            compose.demoShelf(seeded: true)
        case "composetype":
            // Ode to Joy with the cursor at the start of the fifth bar.
            tab = .compose
            compose.demo(template: "ode", mode: .type, cursorAt: 4 * 1920)
        case "composestaff":
            tab = .compose
            compose.demo(template: "frere", mode: .staff, cursorAt: 2 * 1920)
        case "composeedit":
            // The first note of the third bar picked.
            tab = .compose
            compose.demo(template: "ode", mode: .edit, selecting: 2 * 1920)
        case "composetriplet":
            // The fourth bar, which is made of triplets, with the triplet key down.
            tab = .compose
            compose.demoTriplet(at: 3 * 1920)
        case "composemarks":
            // The trill in the seventh bar picked, with the articulations showing.
            tab = .compose
            compose.demoMarks(.articulations, from: 6 * 1920 + 960, to: 7 * 1920)
        case "composedynamics":
            tab = .compose
            compose.demoMarks(.dynamics, from: 0, to: 480)
        case "composespans":
            // The fifth bar picked, which has a diminuendo over it.
            tab = .compose
            compose.demoMarks(.spans, from: 4 * 1920, to: 5 * 1920)
        case "composeplay":
            tab = .compose
            compose.demoPlaying(template: "ode", atTick: 1920 * 2 + 700)
        case "composeshare":
            tab = .compose
            compose.demo(template: "band", mode: .type)
            after(1.8) { self.demoShowsShare = true }
        case "composepdf", "composepdfpart", "composepdflong":
            // The pages themselves: the full band score, the alto sax's part, and a tune long enough to turn over.
            tab = .compose
            var score = ScoreSamples.bandWarmUp()
            if demo == "composepdflong", let ode = ScoreSamples.templates.first(where: { $0.id == "ode" })?.make() {
                score = ode
                for p in score.parts.indices {
                    score.parts[p].measures = Array([[ScoreMeasure]](repeating: score.parts[p].measures, count: 8).joined())
                }
                score.normalizeSpans()
            }
            let part: Int? = demo == "composepdfpart" ? 2 : nil
            let music = score
            // A cover asked for while the one before is going away is dropped.
            after(1.4) {
                Task { @MainActor in
                    self.demoPDF = ScorePrint.pdf(for: music, part: part, paper: CGSize(width: 612, height: 792))
                }
            }
        case "icontest":
            runIconSmokeTest()
        case "linkmetronome":
            tab = .tuner
            tuner.showDemo(midi: 58, cents: 0.8)
            after(0.8) { self.openDemoLink("tutti://metronome?bpm=96&meter=3/4&goal=120&step=4&every=4") }
        case "linkdrone":
            tab = .tuner
            tuner.showDemo(midi: 58, cents: 0.8)
            after(0.8) { self.openDemoLink("tutti://drone?pitch=10&octave=3") }
        case "live":
            runAudioSmokeTest()
        default:
            break
        }
    }

    /// Does what the system does with a `tutti://` link. Opening one from outside the app asks
    /// "Open in Tutti?" first, and nobody is there to answer.
    private func openDemoLink(_ text: String) {
        guard let url = URL(string: text), let link = DeepLink(url: url) else { return }
        open(link)
    }

    private func after(_ seconds: Double, _ work: @escaping () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: work)
    }

    /// Follows the commands the screenshot job writes into Documents/demo.txt.
    private func watchForDemoCommands() {
        guard let folder = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        let file = folder.appendingPathComponent("demo.txt")
        Timer.scheduledTimer(withTimeInterval: 0.4, repeats: true) { [weak self] _ in
            guard let self, let text = try? String(contentsOf: file, encoding: .utf8) else { return }
            let line = text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !line.isEmpty, line != DemoFlags.lastCommand else { return }
            DemoFlags.lastCommand = line
            let words = line.split(separator: " ").map(String.init)
            guard words.count >= 3 else { return }
            let colours: String? = words.count > 3 ? words[3] : nil
            self.showDemo(words[1], theme: words[2], colours: colours, reset: true)
            // Sheets open after a second or two and the picker scrolls a moment later, so this waits for them.
            let serial = words[0]
            let slow = words[1].hasPrefix("picker") || words[1] == "composeshare" || words[1].hasPrefix("tunerreport")
            let wait: Double = words[1] == "widgets" || words[1].hasPrefix("composepdf") ? 3.6 : (slow ? 4.0 : 2.8)
            self.after(wait) { DemoFlags.acknowledge(serial, in: folder) }
        }
    }

    private func setUpSpeedBuilderDemo() {
        let meter = Meter.common
        tab = .metronome
        settings.bpm = 96
        settings.meterID = meter.id
        settings.accents = meter.defaultAccents
        settings.divisions = 1
        settings.rampGoal = 132
        settings.rampStep = 4
        settings.rampBars = 4
        settings.rampOn = true
    }

    /// Asks the system to change the icon, as the picker does, and reports how that went: what the
    /// app's own Info.plist says about its icons, then each change and how long it took to answer.
    private func runIconSmokeTest() {
        let app = UIApplication.shared
        let icons = Bundle.main.object(forInfoDictionaryKey: "CFBundleIcons") as? [String: Any]
        let listed: Int = (icons?["CFBundleAlternateIcons"] as? [String: Any])?.count ?? 0
        let keys: String = icons?.keys.sorted().joined(separator: ",") ?? "none"
        DemoFlags.noteIcons("os=\(UIDevice.current.systemVersion) supported=\(app.supportsAlternateIcons) "
            + "listed=\(listed) keys=\(keys) alternates=\(AppIcons.alternateNames.count) "
            + "now=\(app.alternateIconName ?? "none")")
        let name = AppIcons.alternateName(for: .christmas) ?? "none"
        after(8) { DemoFlags.noteIcons("8 seconds on, now=\(app.alternateIconName ?? "none")") }
        Task { @MainActor in
            do {
                try await app.setAlternateIconName(name)
                DemoFlags.noteIcons("changed to=\(name) now=\(app.alternateIconName ?? "none")")
            } catch {
                DemoFlags.noteIcons("change to=\(name) FAILED \(error)")
            }
            do {
                try await app.setAlternateIconName(nil)
                DemoFlags.noteIcons("changed back now=\(app.alternateIconName ?? "none")")
            } catch {
                DemoFlags.noteIcons("change back FAILED \(error)")
            }
        }
    }

    /// Starts the metronome, drone and microphone for real.
    private func runAudioSmokeTest() {
        let missing = Look.fontNames.filter { UIFont(name: $0, size: 12) == nil }
        NSLog("TUTTI-SMOKE fonts missing=%@", missing.isEmpty ? "none" : missing.joined(separator: ","))
        tab = .metronome
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            self.metronome.start()
            self.drone.play()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
            NSLog("TUTTI-SMOKE metronome beats=%ld failure=%@",
                  self.metronome.beatsPlayed, self.metronome.failure ?? "none")
            NSLog("TUTTI-SMOKE drone playing=%ld failure=%@",
                  self.drone.isPlaying ? 1 : 0, self.drone.failure ?? "none")
            self.drone.stop()
            self.metronome.stop()
            self.tab = .tuner
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 8) {
            NSLog("TUTTI-SMOKE tuner status=%@", String(describing: self.tuner.status))
        }
    }
}
#endif
