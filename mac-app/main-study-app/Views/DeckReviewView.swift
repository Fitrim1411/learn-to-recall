// DeckReviewView.swift
// Scrollable Q&A list with navigation pathways into Study and Chat views
import SwiftUI

struct DeckReviewView: View {
    let deck: Deck
    let isNewDeck: Bool
    let onSave: (() -> Void)?

    @State private var navigateToStudy = false
    @State private var navigateToChat  = false
    @State private var showDeleteConfirm = false
    @Environment(\.dismiss) private var dismiss

    init(deck: Deck, isNewDeck: Bool = false, onSave: (() -> Void)? = nil) {
        self.deck = deck
        self.isNewDeck = isNewDeck
        self.onSave = onSave
    }

    var body: some View {
        VStack(spacing: 0) {
            List {
                ForEach(deck.cards) { card in
                    DisclosureGroup {
                        Text(card.a)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .padding(.vertical, 4)
                    } label: {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(card.q)
                                .font(.body)
                            Text("Page \(card.source_page)")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                        .padding(.vertical, 3)
                    }
                }
            }
            .listStyle(.inset)

            Divider()
            bottomActionBar
        }
        .navigationTitle("\(deck.title) — \(deck.cards.count) cards")
        .toolbar {
            ToolbarItem(placement: .destructiveAction) {
                Button(role: .destructive) {
                    showDeleteConfirm = true
                } label: {
                    Label("Delete Deck", systemImage: "trash")
                }
                .tint(.red)
            }
        }
        .confirmationDialog(
            "Delete \"\(deck.title)\"?",
            isPresented: $showDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                try? StorageService.shared.delete(deck: deck)
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will permanently remove the deck and all \(deck.cards.count) cards.")
        }
        // Correctly mapped explicit router target bindings
        .navigationDestination(isPresented: $navigateToStudy) {
            StudyView(deck: deck)
        }
        .navigationDestination(isPresented: $navigateToChat) {
            ChatView(deck: deck)
        }
    }

    // MARK: - Bottom Action Bar

    private var bottomActionBar: some View {
        HStack {
            if isNewDeck {
                Button("Save & Exit") {
                    try? StorageService.shared.save(deck: deck)
                    onSave?()
                }
                .buttonStyle(.bordered)
            }
            Button {
                navigateToChat = true
            } label: {
                Label("Ask Assistant", systemImage: "bubble.left.and.bubble.right.fill")
            }
            .buttonStyle(.bordered)

            Spacer()

            Button("Start Studying") {
                navigateToStudy = true
            }
            .buttonStyle(.borderedProminent)
            .tint(.brand)
        }
        .padding()
        .background(.background)
    }
}
