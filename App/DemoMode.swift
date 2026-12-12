#if DEBUG
import UIKit

/// Debug builds only: things the screenshot job can ask for that the screens themselves have no use for.
enum DemoFlags {
    /// Where the theme picker should start: the id of a part of its list.
    static var pickerAnchor: String?
    /// The last command read from Documents/demo.txt, so each one is only acted on once.
    static var lastCommand = ""
}

extension AppModel {
    /// Debug builds only: `-demo intune|flat|drone|metronome|mixed|picker|pickerholidays|pickerseasons|speed|
    /// speedsheet|credits|widgets` opens a scripted screen so CI can take screenshots without a microphone,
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
            DemoFlags.pickerAnchor = nil
            metronome.stop()
            drone.stop()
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

        switch demo {
        case "intune":
            tab = .tuner
            tuner.showDemo(midi: 58, cents: 0.8)
        case "flat":
            settings.instrumentID = "alto-sax"
            tab = .tuner
            tuner.showDemo(midi: 63, cents: -17)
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
            after(0.6) { self.showingWidgetGallery = true }
        case "picker", "pickerholidays", "pickerseasons":
            tab = .tuner
            tuner.showDemo(midi: 58, cents: 0.8)
            if demo == "pickerholidays" { DemoFlags.pickerAnchor = "seasonal" }
            if demo == "pickerseasons" { DemoFlags.pickerAnchor = "seasons" }
            after(1) { self.choosingTheme = true }
        case "live":
            runAudioSmokeTest()
        default:
            break
        }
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
