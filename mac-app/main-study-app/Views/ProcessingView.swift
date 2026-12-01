//Live progress bar; auto-navigates to DeckReviewView when done
import SwiftUI

struct ProcessingView: View {
    // vm is owned by GenerateView — we observe it here without taking ownership
    let vm: GenerateViewModel
    let onDismiss: () -> Void

    @State private var navigateToDeck = false

    var body: some View {
        VStack(spacing: 28) {
            Spacer()

            Image(systemName: "brain.filled.head.profile")
                .font(.system(size: 56))
                .foregroundStyle(.tint)
                .symbolEffect(.pulse)

            Text("Generating Flashcards")
                .font(.title2).fontWeight(.semibold)

            progressSection

            if case .error(let message) = vm.state {
                Label(message, systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.red)
                    .font(.callout)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }

            Spacer()

            Button("Cancel", role: .destructive) {
                vm.cancelGeneration()
                onDismiss()
            }
            .buttonStyle(.bordered)
            .padding(.bottom)
        }
        .padding()
        .navigationTitle("Processing…")
        .navigationBarBackButtonHidden(true)
        // Navigate to DeckReviewView as soon as the deck is ready
        .onChange(of: vm.state) { _, newState in
            if newState == .done { navigateToDeck = true }
        }
        .navigationDestination(isPresented: $navigateToDeck) {
            if let deck = vm.deck {
                DeckReviewView(deck: deck, isNewDeck: true, onSave: onDismiss)
            }
        }
    }

    private var progressSection: some View {
        VStack(spacing: 10) {
            ProgressView(
                value: Double(vm.progress?.current_page ?? 0),
                total: Double(max(vm.progress?.total_pages ?? 1, 1))
            )
            .progressViewStyle(.linear)
            .frame(maxWidth: 380)

            if let p = vm.progress {
                Text("Processing page \(p.current_page) of \(p.total_pages)…")
                    .font(.callout)
                Text("\(p.cards_generated) cards generated so far")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text(vm.state == .uploading ? "Uploading PDF…" : "Starting…")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
