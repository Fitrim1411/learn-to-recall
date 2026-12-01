// ChatView.swift
// Chat bubble UI — wired up to the grounded MLX inference pipeline
import SwiftUI

struct ChatView: View {
    @State private var vm: ChatViewModel
    @State private var inputText: String = ""
    @FocusState private var inputFocused: Bool

    init(deck: Deck? = nil) {
        // Correctly passes the deck down to the updated view model initialization layout
        _vm = State(initialValue: ChatViewModel(deck: deck))
    }

    var body: some View {
        VStack(spacing: 0) {
            BackButton().padding(.horizontal)
            messageList
            Divider()
            inputBar
        }
        .navigationTitle("Study Copilot")
        .onAppear { inputFocused = true }
    }

    // MARK: - Message List

    private var messageList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(vm.messages) { message in
                        MessageBubble(message: message)
                            .id(message.id)
                    }

                    if vm.isLoading {
                        HStack(spacing: 8) {
                            ProgressView().scaleEffect(0.75)
                            Text("Thinking…")
                                .font(.callout).foregroundStyle(.secondary)
                            Spacer()
                        }
                        .padding(.horizontal, 20)
                        .id("loading_indicator")
                    }
                }
                .padding(.vertical, 16)
            }
            .onChange(of: vm.messages.count) {
                if let lastId = vm.messages.last?.id {
                    withAnimation { proxy.scrollTo(lastId, anchor: .bottom) }
                }
            }
            .onChange(of: vm.isLoading) { _, loading in
                if loading {
                    withAnimation { proxy.scrollTo("loading_indicator", anchor: .bottom) }
                }
            }
        }
    }

    // MARK: - Input Bar

    private var inputBar: some View {
        HStack(spacing: 10) {
            TextField("Ask a question about this material...", text: $inputText, axis: .vertical)
                .textFieldStyle(.plain)
                .lineLimit(1...5)
                .focused($inputFocused)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.secondary.opacity(0.06))
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .onSubmit {
                    if NSEvent.modifierFlags.contains(.command) {
                        sendMessage()
                    }
                }

            Button(action: sendMessage) {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.title2)
                    .foregroundStyle(canSend ? Color.brand : Color.secondary)
            }
            .buttonStyle(.plain)
            .disabled(!canSend)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    private var canSend: Bool {
        !inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !vm.isLoading
    }

    // MARK: - Actions

    private func sendMessage() {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        inputText = ""
        vm.sendMessage(text)
    }
}

// MARK: - Message Bubble

private struct MessageBubble: View {
    let message: ChatMessage
    private var isUser: Bool { message.role == "user" }

    var body: some View {
        HStack(alignment: .bottom) {
            if isUser { Spacer(minLength: 64) }

            Text(message.content)
                .font(.body)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(isUser ? Color.brand : Color.secondary.opacity(0.12))
                .foregroundStyle(isUser ? .white : .primary)
                .clipShape(RoundedRectangle(cornerRadius: 16))

            if !isUser { Spacer(minLength: 64) }
        }
        .padding(.horizontal, 16)
    }
}
