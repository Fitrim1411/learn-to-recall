// HomeView.swift
// Main system index list hub tracking backend configuration integrity
import SwiftUI

struct HomeView: View {
    @State private var vm = HomeViewModel()
    @State private var showGenerateSheet = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                brandHeader
                Divider()
                
                Group {
                    if vm.decks.isEmpty {
                        emptyState
                    } else {
                        deckList
                    }
                }
                
                Divider()
                healthBar
            }
            .navigationTitle("")
        }
        .sheet(isPresented: $showGenerateSheet, onDismiss: {
            vm.reload()
        }) {
            GenerateView()
                .tint(.brand)
        }
        .task {
            await vm.checkBackendHealth()
        }
        .frame(minWidth: 640, minHeight: 480)
    }

    // MARK: - Custom Title Layout Integration

    private var brandHeader: some View {
        HStack(spacing: 14) {
            Spacer().frame(width: 76) // Compensate window control buttons placement bounds

            Image(systemName: "brain.filled.head.profile")
                .font(.system(size: 24))
                .foregroundStyle(.white)

            VStack(alignment: .leading, spacing: 2) {
                Text("LearnToRecall")
                    .font(.headline)
                    .foregroundStyle(.white)
                Text("Local VLM & AIML Inference Suite")
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.8))
            }

            Spacer()

            Button {
                showGenerateSheet = true
            } label: {
                Label("Generate Deck", systemImage: "plus.app.fill")
                    .fontWeight(.medium)
            }
            .buttonStyle(.borderedProminent)
            .tint(.white.opacity(0.2))
            .foregroundStyle(.white)
            .padding(.trailing, 16)
        }
        .padding(.vertical, 14)
        .background(Color.brand)
    }

    // MARK: - Lists & Presenters

    private var deckList: some View {
        List {
            ForEach(vm.decks) { deck in
                NavigationLink(destination: DeckReviewView(deck: deck, isNewDeck: false)) {
                    DeckRow(deck: deck)
                }
                .contextMenu {
                    Button(role: .destructive) {
                        vm.deleteDeck(deck)
                    } label: {
                        Label("Hapus Deck", systemImage: "trash")
                    }
                }
            }
        }
        .listStyle(.sidebar)
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 48))
                .foregroundStyle(.secondary.opacity(0.6))
            Text("Belum Ada Kumpulan Kartu")
                .font(.headline)
            Text("Unggah dokumen textbook atau modul PDF Anda untuk memulai ekstraksi otomatis berbasis AI visual.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 360)
            
            Button(action: { showGenerateSheet = true }) {
                Label("Buat Deck Pertama Anda", systemImage: "plus.circle.fill")
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .tint(.brand)
            
            Spacer()
        }
        .padding()
    }

    private var healthBar: some View {
        HStack {
            Circle()
                .fill(vm.isBackendOnline ? Color.brand : Color.red)
                .frame(width: 8, height: 8)
            Text(vm.isBackendOnline ? "Sistem AI Lokal Aktif (Port 8000)" : "Sistem AI Terputus — Hubungkan Server Lokal")
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
            
            Button(action: { Task { await vm.checkBackendHealth() } }) {
                Image(systemName: "arrow.clockwise")
                    .font(.caption)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Color.secondary.opacity(0.05))
    }
}

// MARK: - Supporting Row Subview Frame

private struct DeckRow: View {
    let deck: Deck
    private var doneCount: Int { deck.cards.filter(\.is_done).count }

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 2)
                .fill(Color.brand)
                .frame(width: 4, height: 40)

            VStack(alignment: .leading, spacing: 4) {
                Text(deck.title)
                    .font(.body)
                    .fontWeight(.medium)
                    .lineLimit(1)
                HStack(spacing: 10) {
                    Label("\(deck.cards.count) Kartu", systemImage: "rectangle.stack")
                    Label("Hal. \(deck.page_start)–\(deck.page_end)", systemImage: "doc.text")
                    if doneCount > 0 {
                        Text("•  \(doneCount) Selesai")
                            .foregroundStyle(Color.brand)
                            .bold()
                    }
                }
                .font(.caption2)
                .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }
}
