// APIService.swift
// All HTTP calls — health check, multipart upload, progress polling, deck fetch, chat
import Foundation

class APIService {
    static let shared = APIService()
    private let baseURL = "http://localhost:8000"
    private let session = URLSession.shared

    private init() {}

    // MARK: - Health Check

    /// Returns true if the backend is reachable and Qwen model is loaded.
    func checkHealth() async -> Bool {
        guard let url = URL(string: "\(baseURL)/health") else { return false }
        do {
            let (data, _) = try await session.data(from: url)
            let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
            return (json?["status"] as? String) == "ok"
        } catch {
            return false
        }
    }

    // MARK: - Generate Flashcards

    /// Uploads the PDF and generation config as multipart form data.
    func generateFlashcards(pdfData: Data, filename: String, config: GenerationConfig) async throws -> String {
        guard let url = URL(string: "\(baseURL)/flashcard/generate") else {
            throw APIError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        
        let boundary = "Boundary-\(UUID().uuidString)"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        
        var body = Data()
        
        // Append PDF File
        body.appendString("--\(boundary)\r\n")
        body.appendString("Content-Disposition: form-data; name=\"file\"; filename=\"\(filename)\"\r\n")
        body.appendString("Content-Type: application/pdf\r\n\r\n")
        body.append(pdfData)
        body.appendString("\r\n")
        
        // Append Form Parameters
        let params = [
            "page_start": String(config.pageStart),
            "page_end": String(config.pageEnd),
            "cards_per_page": String(config.cardsPerPage),
            "language": config.language
        ]
        
        for (key, value) in params {
            body.appendString("--\(boundary)\r\n")
            body.appendString("Content-Disposition: form-data; name=\"\(key)\"\r\n\r\n")
            body.appendString("\(value)\r\n")
        }
        
        body.appendString("--\(boundary)--\r\n")
        request.httpBody = body
        
        let (data, _) = try await session.data(for: request)
        
        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let taskId = json["task_id"] as? String {
            return taskId
        }
        throw APIError.decodingError
    }

    // MARK: - Progress Polling

    func pollProgress(taskId: String) async throws -> GenerationProgress {
        guard let url = URL(string: "\(baseURL)/flashcard/progress/\(taskId)") else {
            throw APIError.invalidURL
        }
        let (data, _) = try await session.data(from: url)
        return try JSONDecoder().decode(GenerationProgress.self, from: data)
    }

    // MARK: - Fetch Deck

    func fetchDeck(taskId: String) async throws -> Deck {
        guard let url = URL(string: "\(baseURL)/flashcard/deck/\(taskId)") else {
            throw APIError.invalidURL
        }
        let (data, _) = try await session.data(from: url)
        return try JSONDecoder().decode(Deck.self, from: data)
    }

    // MARK: - Grounded Chat Execution Router (UPDATED FOR BATCH 3 RE-ROUTING)

    /// Transmits user messages along with chat historical logs to the Python backend layout engine.
    /// Perfectly maps parameters to match the expected Pydantic 'ChatPayload' pattern.
    func sendChatMessage(message: String, history: [[String: String]], deckId: String? = nil) async throws -> String {
        guard let url = URL(string: "\(baseURL)/chatbot/send") else {
            throw APIError.invalidURL
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        // Map keys directly to match backend schema specifications exactly
        // backend expects message_input (str) and chat_history (list of dicts)
        let payload: [String: Any] = [
            "message": message,           // MUST match Pydantic field
            "history": history,           // MUST match Pydantic field
            "deck_id": deckId ?? NSNull()
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, _) = try await session.data(for: request)

        // Decodes the response layout engine fields ("answer", "citations")
        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            if let text = json["answer"] as? String {
                return text
            } else if let reply = json["reply"] as? String {
                // Fallback for earlier router configurations
                return reply
            }
        }
        throw APIError.decodingError
    }
}

// MARK: - Error Handling Layout Matrices

enum APIError: LocalizedError {
    case invalidURL
    case serverError(String)
    case decodingError

    var errorDescription: String? {
        switch self {
        case .invalidURL:           return "Invalid URL connection format setup."
        case .serverError(let msg): return "Server error response captured: \(msg)"
        case .decodingError:        return "Failed to parse system structural contract protocols."
        }
    }
}

private extension Data {
    mutating func appendString(_ string: String) {
        if let data = string.data(using: .utf8) {
            append(data)
        }
    }
}
