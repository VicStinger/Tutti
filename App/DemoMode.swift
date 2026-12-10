#if DEBUG
import UIKit

extension AppModel {
    /// Debug builds only: `-demo intune|flat|drone|metronome|mixed|picker|speed|speedsheet|credits|widgets` opens a
    /// scripted screen so CI can take screenshots without a microphone, and
    /// `-demo live` runs the real audio code and reports to the system log.
    /// `-theme sheet` picks the theme, `-colors 6E1423,FFC629` the school pair.
    func applyDemoArguments() {
        let arguments = ProcessInfo.processInfo.arguments

        func argument(after name: String) -> String? {
            guard let flag = arguments.firstIndex(of: name), flag + 1 < arguments.count else { return nil }
            return arguments[flag + 1]
        }

        guard let demo = argument(after: "-demo") else { return }

        let themes = ThemeStore.shared
        let colours = (argument(after: "-colors") ?? "")
            .split(separator: ",")
            .compactMap { UInt32($0, radix: 16) }
        themes.primary = colours.count == 2 ? RGB(colours[0]) : Palette.defaultPrimary
        themes.secondary = colours.count == 2 ? RGB(colours[1]) : Palette.defaultSecondary
        themes.theme = argument(after: "-theme").flatMap(ThemeID.init(rawValue:)) ?? .hall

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
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                self.editingSpeedBuilder = true
            }
        case "credits":
            tab = .tuner
            tuner.showDemo(midi: 58, cents: 0.8)
            demoShowsCredits = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                self.showingSettings = true
            }
        case "widgets":
            tab = .tuner
            showingWidgetGallery = true
        case "picker":
            tab = .tuner
            tuner.showDemo(midi: 58, cents: 0.8)
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                self.choosingTheme = true
            }
        case "live":
            runAudioSmokeTest()
        default:
            break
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
