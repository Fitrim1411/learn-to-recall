//Flip card + keyboard shortcuts (Space flip, ←→ navigate, Return mark done)
import SwiftUI

struct StudyView: View {
    @State private var vm: StudyViewModel
    @FocusState private var isFocused: Bool
    @Environment(\.dismiss) private var dismiss

    init(deck: Deck) {
        _vm = State(initialValue: StudyViewModel(deck: deck))
    }

    var body: some View {
        VStack(spacing: 0) {
            BackButton()
            progressHeader

            Spacer()

            if let card = vm.currentCard {
                FlipCardView(
                    question: card.q,
                    answer: card.a,
                    isFlipped: vm.isFlipped,
                    onTap: { vm.flip() }
                )
                .padding(.horizontal)
            } else {
                completedView
            }

            Spacer()

            if vm.currentCard != nil {
                controlBar
            }
        }
        .navigationTitle(vm.deck.title)
        // Make the VStack focusable so onKeyPress receives keyboard events
        .focusable()
        .focused($isFocused)
        .onAppear { isFocused = true }
        // Keyboard shortcuts (Space and Return are handled by the buttons via keyboardShortcut)
        .onKeyPress(.leftArrow)  { vm.previous(); return .handled }
        .onKeyPress(.rightArrow) { vm.next();     return .handled }
    }

    // MARK: - Subviews

    private var progressHeader: some View {
        VStack(spacing: 4) {
            ProgressView(value: vm.progress)
                .progressViewStyle(.linear)
                .padding(.horizontal)
            HStack {
                Text("\(vm.doneCount) / \(vm.totalCards) done")
                    .font(.caption).foregroundStyle(.secondary)
                Spacer()
                if let card = vm.currentCard {
                    Text("Card \(vm.currentIndex + 1) of \(vm.totalCards)  ·  Page \(card.source_page)")
                        .font(.caption2).foregroundStyle(.tertiary)
                }
            }
            .padding(.horizontal)
        }
        .padding(.top)
    }

    private var controlBar: some View {
        HStack(spacing: 16) {
            Button(action: { vm.previous() }) {
                Label("Previous", systemImage: "arrow.left")
            }
            .buttonStyle(.bordered)
            .disabled(vm.currentIndex == 0)
            .keyboardShortcut(.leftArrow, modifiers: [])

            Spacer()

            Button(action: { vm.flip() }) {
                Label("Flip", systemImage: "arrow.triangle.2.circlepath")
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut(.space, modifiers: [])

            Button(action: { vm.toggleDone() }) {
                // Filled icon when done, outline when not — gives clear visual feedback
                let isDone = vm.currentCard?.is_done ?? false
                Label(
                    isDone ? "Done ✓" : "Mark Done",
                    systemImage: isDone ? "checkmark.circle.fill" : "checkmark.circle"
                )
            }
            .buttonStyle(.bordered)
            .tint(vm.currentCard?.is_done == true ? .secondary : .green)
            .keyboardShortcut(.return, modifiers: [])

            Spacer()

            Button(action: { vm.next() }) {
                Label("Next", systemImage: "arrow.right")
            }
            .buttonStyle(.bordered)
            .disabled(vm.currentIndex == vm.totalCards - 1)
            .keyboardShortcut(.rightArrow, modifiers: [])
        }
        .padding()
    }

    private var completedView: some View {
        VStack(spacing: 0) {
            Spacer()

            // Celebration icon
            ZStack {
                Circle()
                    .fill(Color.brand.opacity(0.10))
                    .frame(width: 120, height: 120)
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 60))
                    .foregroundStyle(Color.brand)
            }
            .padding(.bottom, 24)

            Text("Session Complete!")
                .font(.largeTitle).fontWeight(.bold)
                .padding(.bottom, 8)

            Text("You finished \"\(vm.deck.title)\"")
                .font(.title3)
                .foregroundStyle(.secondary)
                .padding(.bottom, 28)

            // Stats row
            HStack(spacing: 32) {
                statBadge(
                    value: "\(vm.doneCount)",
                    label: "Cards Done",
                    icon: "checkmark.circle.fill",
                    color: .brand
                )
                statBadge(
                    value: "\(vm.totalCards - vm.doneCount)",
                    label: "Skipped",
                    icon: "arrow.right.circle",
                    color: .secondary
                )
                statBadge(
                    value: "\(vm.totalCards > 0 ? Int(vm.progress * 100) : 0)%",
                    label: "Mastered",
                    icon: "star.fill",
                    color: .orange
                )
            }
            .padding(.bottom, 40)

            // Action buttons
            HStack(spacing: 16) {
                // Study Again — replay from card 1, keeping done flags
                Button {
                    vm.resetStudy()
                } label: {
                    Label("Study Again", systemImage: "arrow.counterclockwise")
                        .frame(minWidth: 140)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)

                // Finish — navigate back up the stack
                Button {
                    dismiss()
                } label: {
                    Label("Finish", systemImage: "checkmark")
                        .frame(minWidth: 140)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .tint(.brand)
            }

            Spacer()
        }
        .padding(.horizontal, 32)
    }

    private func statBadge(value: String, label: String, icon: String, color: Color) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)
            Text(value)
                .font(.title2).fontWeight(.bold)
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(minWidth: 80)
        .padding(.vertical, 16)
        .padding(.horizontal, 12)
        .background(Color.secondary.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
