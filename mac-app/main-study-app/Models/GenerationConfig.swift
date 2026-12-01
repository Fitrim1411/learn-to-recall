import Foundation

// Local-only config — not sent to or received from the API as a named type.
// Fields are passed individually as multipart form fields to POST /flashcard/generate.
struct GenerationConfig {
    var pageStart: Int = 1
    var pageEnd: Int = 10
    var cardsPerPage: Int = 3
    var language: String = "id"
}
