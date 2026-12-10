import Foundation

/// The links that widgets use to open the app on the right screen.
///
///     tutti://tuner
///     tutti://drone?pitch=10&octave=3
///     tutti://metronome?bpm=96&meter=3/4&goal=120&step=4&every=4
public enum DeepLink: Equatable, Sendable {
    case tuner
    /// Plays one of the notes a band tunes to, in concert pitch.
    case drone(pitchClass: Int, octave: Int)
    /// Sets the metronome and starts it. A ramp turns on the speed builder.
    case metronome(bpm: Double, meterID: String?, ramp: TempoRamp?)

    public static let scheme = "tutti"

    private static let home = URL(string: "tutti://tuner")!

    public var url: URL {
        var parts = URLComponents()
        parts.scheme = Self.scheme
        switch self {
        case .tuner:
            parts.host = "tuner"
        case let .drone(pitchClass, octave):
            parts.host = "drone"
            parts.queryItems = [
                URLQueryItem(name: "pitch", value: String(pitchClass)),
                URLQueryItem(name: "octave", value: String(octave)),
            ]
        case let .metronome(bpm, meterID, ramp):
            parts.host = "metronome"
            var items = [URLQueryItem(name: "bpm", value: String(Int(Tempo.clamp(bpm))))]
            if let meterID {
                items.append(URLQueryItem(name: "meter", value: meterID))
            }
            if let ramp {
                items.append(URLQueryItem(name: "goal", value: String(Int(ramp.goal))))
                items.append(URLQueryItem(name: "step", value: String(ramp.step)))
                items.append(URLQueryItem(name: "every", value: String(ramp.every)))
            }
            parts.queryItems = items
        }
        return parts.url ?? Self.home
    }

    /// Reads a link. Anything else, including nonsense values, is refused or
    /// pulled back into range, because any app or web page can open this one.
    public init?(url: URL) {
        guard url.scheme?.lowercased() == Self.scheme,
              let parts = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let route = parts.host?.lowercased()
        else { return nil }

        var values: [String: String] = [:]
        for item in parts.queryItems ?? [] {
            if let value = item.value { values[item.name] = value }
        }

        /// A whole number out of a value, if it is a sensible one.
        func whole(_ name: String) -> Int? {
            guard let text = values[name], let number = Double(text), number.isFinite else { return nil }
            return Int(min(1_000_000, max(-1_000_000, number)))
        }

        switch route {
        case "tuner":
            self = .tuner
        case "drone":
            guard let pitch = whole("pitch"), let octave = whole("octave") else { return nil }
            self = .drone(pitchClass: ((pitch % 12) + 12) % 12, octave: min(5, max(1, octave)))
        case "metronome":
            guard let bpm = whole("bpm") else { return nil }
            var ramp: TempoRamp?
            if let goal = whole("goal") {
                ramp = TempoRamp(goal: Double(goal), step: whole("step") ?? 4, every: whole("every") ?? 4)
            }
            self = .metronome(bpm: Tempo.clamp(Double(bpm)), meterID: values["meter"], ramp: ramp)
        default:
            return nil
        }
    }
}
