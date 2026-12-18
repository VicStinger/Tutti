import Foundation

/// Keeps each score as a file in the app's Documents folder, so scores survive updates and restarts.
final class ScoreStore {
    let folder: URL

    init(folder: URL? = nil) {
        if let folder {
            self.folder = folder
        } else {
            let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            self.folder = documents.appendingPathComponent("Scores", isDirectory: true)
        }
        try? FileManager.default.createDirectory(at: self.folder, withIntermediateDirectories: true)
    }

    private func url(for id: UUID) -> URL {
        folder.appendingPathComponent(id.uuidString).appendingPathExtension("json")
    }

    /// Every score on the shelf, the most recently changed first. Files that can't be read are skipped.
    func loadAll() -> [Score] {
        let urls = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        var scores: [Score] = []
        for url in urls where url.pathExtension == "json" {
            guard let data = try? Data(contentsOf: url), let score = try? ScoreFile.decode(data) else { continue }
            scores.append(score)
        }
        return scores.sorted { $0.modified > $1.modified }
    }

    func save(_ score: Score) throws {
        let data = try ScoreFile.encode(score)
        try data.write(to: url(for: score.id), options: [.atomic])
    }

    func delete(_ id: UUID) {
        try? FileManager.default.removeItem(at: url(for: id))
    }
}
