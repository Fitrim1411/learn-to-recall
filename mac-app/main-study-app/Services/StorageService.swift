//Save/load/delete deck JSON in the app's sandboxed Documents folder
import Foundation

// Saves and loads Deck JSON files from the app's sandboxed Documents directory.
// In a sandboxed macOS app, the Documents folder is:
//   ~/Library/Containers/com.foundation.main-study-app/Data/Documents/StudyMind/
// The app can read/write here freely without extra entitlements.
class StorageService {
    static let shared = StorageService()

    private let studyMindDir: URL

    private init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        studyMindDir = docs.appendingPathComponent("StudyMind", isDirectory: true)
        // Create the folder if it doesn't exist yet
        try? FileManager.default.createDirectory(at: studyMindDir, withIntermediateDirectories: true)
    }

    // MARK: - Save

    func save(deck: Deck) throws {
        let fileURL = studyMindDir.appendingPathComponent("\(deck.deck_id).json")
        let data = try JSONEncoder().encode(deck)
        try data.write(to: fileURL, options: .atomic)
    }

    // MARK: - Load All

    /// Returns all saved decks sorted newest-first by created_at.
    func loadAll() -> [Deck] {
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: studyMindDir,
            includingPropertiesForKeys: nil
        ) else { return [] }

        return files
            .filter { $0.pathExtension == "json" }
            .compactMap { url -> Deck? in
                guard let data = try? Data(contentsOf: url) else { return nil }
                return try? JSONDecoder().decode(Deck.self, from: data)
            }
            .sorted { $0.created_at > $1.created_at }
    }

    // MARK: - Delete

    func delete(deck: Deck) throws {
        let fileURL = studyMindDir.appendingPathComponent("\(deck.deck_id).json")
        try FileManager.default.removeItem(at: fileURL)
    }
}
