import Foundation

struct FlashCard: Codable, Identifiable {
    let id: String
    let q: String
    let a: String
    let source_page: Int
    var is_done: Bool
}
