import SwiftUI

/// Who made the app. These lines are the credits at the bottom of Settings:
/// change them here and nowhere else.
enum Credits {
    static let maker = "VicStinger"
    static let assistant = "Claude, from Anthropic"
    static let sourceCode = "https://github.com/VicStinger/Tutti"

    /// "Version 1.2 (3)", read from the app itself so it never goes stale.
    static var versionLine: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "1.2"
        let build = info?["CFBundleVersion"] as? String ?? "3"
        return "Version \(version) (\(build))"
    }
}

/// The last section of Settings.
struct CreditsSection: View {
    var body: some View {
        Section {
            row("Made by", Credits.maker)
            row("Built with", Credits.assistant)
            row("Tutti", Credits.versionLine)
            if let address = URL(string: Credits.sourceCode) {
                Link(destination: address) {
                    HStack {
                        Text("Source code on GitHub")
                        Spacer()
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 12, weight: .semibold))
                    }
                }
                .id("end")
            }
        } header: {
            Text("Credits")
        }
        .listRowBackground(Theme.surface)
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label)
            Spacer(minLength: 12)
            Text(value)
                .foregroundStyle(Theme.textSoft)
                .multilineTextAlignment(.trailing)
        }
        .accessibilityElement(children: .combine)
    }
}
