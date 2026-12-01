//Holds deck list + backend health status
import Foundation
import Observation

@Observable
class HomeViewModel {
    var decks: [Deck] = []
    var isBackendOnline: Bool = false

    init() {
        // Load any decks saved from previous sessions on startup
        decks = StorageService.shared.loadAll()
    }

    /// Pings /health and updates the status indicator in HomeView.
    func checkBackendHealth() async {
        isBackendOnline = await APIService.shared.checkHealth()
    }

    /// Removes a deck from disk and from the in-memory list.
    func deleteDeck(_ deck: Deck) {
        try? StorageService.shared.delete(deck: deck)
        decks.removeAll { $0.deck_id == deck.deck_id }
    }

    /// Re-reads all decks from disk — called after GenerateView is dismissed.
    func reload() {
        decks = StorageService.shared.loadAll()
    }
}
