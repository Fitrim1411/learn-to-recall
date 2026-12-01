import Foundation

struct Deck: Codable, Identifiable {
    let deck_id: String
    // Identifiable uses deck_id since the API returns "deck_id", not "id"
    var id: String { deck_id }
    let title: String
    let source_pdf: String
    let language: String
    let page_start: Int
    let page_end: Int
    let cards_per_page: Int
    let model_used: String
    let created_at: String
    var cards: [FlashCard]

    // CodingKeys omits the computed `id` property so it doesn't confuse the JSON decoder
    enum CodingKeys: String, CodingKey {
        case deck_id, title, source_pdf, language
        case page_start, page_end, cards_per_page
        case model_used, created_at, cards
    }
}
