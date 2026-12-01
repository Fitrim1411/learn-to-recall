import Foundation

struct GenerationProgress: Codable {
    let task_id: String
    let status: String          // "pending" | "processing" | "done" | "error"
    let current_page: Int
    let total_pages: Int
    let cards_generated: Int
    let error_message: String?
}
