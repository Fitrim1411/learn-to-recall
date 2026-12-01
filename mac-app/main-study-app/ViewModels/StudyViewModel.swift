//Flip/next/prev/markDone logic; auto-saves is_done changes
import Foundation
import Observation

@Observable
class StudyViewModel {
    var deck: Deck
    var currentIndex: Int = 0
    var isFlipped: Bool = false

    init(deck: Deck) {
        self.deck = deck
    }

    // MARK: - Computed

    var currentCard: FlashCard? {
        deck.cards.indices.contains(currentIndex) ? deck.cards[currentIndex] : nil
    }

    var totalCards: Int { deck.cards.count }

    var doneCount: Int { deck.cards.filter(\.is_done).count }

    /// 0.0 → 1.0 — drives the progress bar at the top of StudyView.
    var progress: Double {
        guard totalCards > 0 else { return 0 }
        return Double(doneCount) / Double(totalCards)
    }

    // MARK: - Actions

    func flip() {
        isFlipped.toggle()
    }

    func next() {
        guard currentIndex < totalCards - 1 else { return }
        currentIndex += 1
        isFlipped = false   // Always show the question face on a new card
    }

    func previous() {
        guard currentIndex > 0 else { return }
        currentIndex -= 1
        isFlipped = false
    }

    /// Toggles the current card's done state and saves.
    /// If marking done → advances to next card automatically.
    /// If un-marking done → stays on the same card (accidental tap recovery).
    func toggleDone() {
        guard deck.cards.indices.contains(currentIndex) else { return }
        let wasAlreadyDone = deck.cards[currentIndex].is_done
        deck.cards[currentIndex].is_done.toggle()
        try? StorageService.shared.save(deck: deck)
        if !wasAlreadyDone { next() }   // only advance when marking done, not when undoing
    }

    /// Resets to card 1 without clearing any is_done flags.
    /// Used by "Study Again" on the completion screen.
    func resetStudy() {
        currentIndex = 0
        isFlipped = false
    }
}
