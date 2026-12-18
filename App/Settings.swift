import SwiftUI

/// Which side of the baton the conducting pattern is drawn from.
enum ConductorView: String {
    case section
    case podium
}

/// Everything the app remembers between launches.
@Observable
final class AppSettings {
    var instrumentID: String { didSet { store.set(instrumentID, forKey: "instrument") } }
    var a4: Double { didSet { store.set(a4, forKey: "a4") } }
    var spelling: Spelling { didSet { store.set(spelling.rawValue, forKey: "spelling") } }

    var dronePitchClass: Int { didSet { store.set(dronePitchClass, forKey: "dronePitchClass") } }
    var droneOctave: Int { didSet { store.set(droneOctave, forKey: "droneOctave") } }
    var droneChord: Chord { didSet { store.set(droneChord.rawValue, forKey: "droneChord") } }
    var droneTemperament: Temperament { didSet { store.set(droneTemperament.rawValue, forKey: "droneTemperament") } }
    var droneTimbre: Timbre { didSet { store.set(droneTimbre.rawValue, forKey: "droneTimbre") } }

    var bpm: Double { didSet { store.set(bpm, forKey: "bpm") } }
    var meterID: String { didSet { store.set(meterID, forKey: "meter") } }
    var divisions: Int { didSet { store.set(divisions, forKey: "divisions") } }
    var accents: [Accent] { didSet { store.set(accents.map(\.rawValue), forKey: "accents") } }
    var sound: ClickSound { didSet { store.set(sound.rawValue, forKey: "sound") } }
    var haptics: Bool { didSet { store.set(haptics, forKey: "haptics") } }
    var flash: Bool { didSet { store.set(flash, forKey: "flash") } }
    var conductorView: ConductorView { didSet { store.set(conductorView.rawValue, forKey: "conductorView") } }

    /// The speed builder: from the tempo on the dial, every `rampBars` bars the
    /// click moves `rampStep` beats per minute towards `rampGoal`.
    var rampOn: Bool { didSet { store.set(rampOn, forKey: "rampOn") } }
    var rampGoal: Double { didSet { store.set(rampGoal, forKey: "rampGoal") } }
    var rampStep: Int { didSet { store.set(rampStep, forKey: "rampStep") } }
    var rampBars: Int { didSet { store.set(rampBars, forKey: "rampBars") } }

    /// Compose: how big the page is (0 small, 1 medium, 2 large), and how a score plays back.
    var composeZoom: Int { didSet { store.set(composeZoom, forKey: "composeZoom") } }
    var composeClick: Bool { didSet { store.set(composeClick, forKey: "composeClick") } }
    var composeCountIn: Bool { didSet { store.set(composeCountIn, forKey: "composeCountIn") } }
    var composeFollow: Bool { didSet { store.set(composeFollow, forKey: "composeFollow") } }
    /// White paper and black ink in every theme, instead of the theme's own page.
    var composeClassic: Bool { didSet { store.set(composeClassic, forKey: "composeClassic") } }

    @ObservationIgnored private let store: UserDefaults

    init(store: UserDefaults = .standard) {
        self.store = store

        func value<T: RawRepresentable>(_ key: String, _ fallback: T) -> T where T.RawValue == String {
            store.string(forKey: key).flatMap(T.init(rawValue:)) ?? fallback
        }

        instrumentID = store.string(forKey: "instrument") ?? "concert"
        a4 = store.object(forKey: "a4") as? Double ?? 440
        spelling = value("spelling", Spelling.band)

        dronePitchClass = store.object(forKey: "dronePitchClass") as? Int ?? 10
        droneOctave = store.object(forKey: "droneOctave") as? Int ?? 3
        droneChord = value("droneChord", Chord.unison)
        droneTemperament = value("droneTemperament", Temperament.just)
        droneTimbre = value("droneTimbre", Timbre.warm)

        let meter = Meter.with(id: store.string(forKey: "meter") ?? Meter.common.id)
        let savedDivisions = store.object(forKey: "divisions") as? Int ?? 1
        let savedAccents = (store.array(forKey: "accents") as? [Int])?.compactMap(Accent.init(rawValue:)) ?? []
        let tempo = Tempo.clamp(store.object(forKey: "bpm") as? Double ?? 120)
        bpm = tempo
        meterID = meter.id
        divisions = meter.divisionChoices.contains(savedDivisions) ? savedDivisions : 1
        accents = savedAccents.count == meter.beatCount ? savedAccents : meter.defaultAccents
        sound = value("sound", ClickSound.woodblock)
        haptics = store.object(forKey: "haptics") as? Bool ?? true
        flash = store.object(forKey: "flash") as? Bool ?? false
        conductorView = value("conductorView", ConductorView.section)

        // Until the player picks a goal, it sits twenty beats above the dial.
        let savedGoal: Double = store.object(forKey: "rampGoal") as? Double ?? (tempo + 20)
        let savedStep: Int = store.object(forKey: "rampStep") as? Int ?? 4
        let savedBars: Int = store.object(forKey: "rampBars") as? Int ?? 4
        let saved = TempoRamp(goal: savedGoal, step: savedStep, every: savedBars)
        composeZoom = min(2, max(0, store.object(forKey: "composeZoom") as? Int ?? 1))
        composeClick = store.object(forKey: "composeClick") as? Bool ?? false
        composeCountIn = store.object(forKey: "composeCountIn") as? Bool ?? false
        composeFollow = store.object(forKey: "composeFollow") as? Bool ?? true
        composeClassic = store.object(forKey: "composeClassic") as? Bool ?? false
        rampOn = store.object(forKey: "rampOn") as? Bool ?? false
        rampGoal = saved.goal
        rampStep = saved.step
        rampBars = saved.every
    }

    var instrument: Instrument { Instrument.with(id: instrumentID) }
    var meter: Meter { Meter.with(id: meterID) }

    var ramp: TempoRamp { TempoRamp(goal: rampGoal, step: rampStep, every: rampBars) }

    var clickPattern: ClickPattern {
        ClickPattern(bpm: bpm, meter: meter, divisions: divisions, accents: accents, ramp: rampOn ? ramp : nil)
    }
}
