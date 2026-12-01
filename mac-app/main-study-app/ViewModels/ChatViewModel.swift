// ChatViewModel.swift
// Appends messages, processes history sequences, calls local endpoints via APIService
import Foundation
import Observation

// A distinct entity representation of a dialogue interaction element
struct ChatMessage: Identifiable, Codable {
    let id: UUID
    let role: String      // "user" or "assistant"
    let content: String

    init(id: UUID = UUID(), role: String, content: String) {
        self.id = id
        self.role = role
        self.content = content
    }
}

@Observable
class ChatViewModel {
    var messages: [ChatMessage] = []
    var isLoading: Bool = false

    private let deck: Deck?

    init(deck: Deck? = nil) {
        self.deck = deck

        // Context-aware seed presentation matching local parameters
        let greeting = "Halo! Tanya apa saja dari \(deck.map { "buku \"\($0.title)\"" } ?? "buku ini"). " +
            "Aku menjawab dari seluruh halaman buku dan menyebutkan halamannya."
        
        messages.append(ChatMessage(role: "assistant", content: greeting))
    }

    // MARK: - Send Message Engine Iteration Loop

    func sendMessage(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let userMessage = ChatMessage(role: "user", content: trimmed)
        messages.append(userMessage)
        isLoading = true
            
        // Establish clean payload frames mapping everything up to the item just added
        var normalizedHistory: [[String: String]] = []

        for msg in messages.dropLast() {
            let role = msg.role
            let content = msg.content.trimmingCharacters(in: .whitespacesAndNewlines)
            if content.isEmpty { continue }
                
            // Check if consecutive roles exist locally; merge them safely
            if let last = normalizedHistory.last, last["role"] == role {
                if let index = normalizedHistory.indices.last {
                    normalizedHistory[index]["content"] = (last["content"] ?? "") + "\n\n" + content
                }
            } else {
                normalizedHistory.append(["role": role, "content": content])
            }
        }

        Task {
            do {
                let reply = try await APIService.shared.sendChatMessage(
                    message: trimmed,
                    history: normalizedHistory,
                    deckId: self.deck?.deck_id
                )
                
                await MainActor.run {
                    self.messages.append(ChatMessage(role: "assistant", content: reply))
                    self.isLoading = false
                }
            } catch {
                await MainActor.run {
                    self.messages.append(ChatMessage(
                        role: "assistant",
                        content: "⚠️ Gagal terhubung ke server lokal. Pastikan server FastAPI Anda berjalan."
                    ))
                    self.isLoading = false
                }
            }
        }
    }
}
