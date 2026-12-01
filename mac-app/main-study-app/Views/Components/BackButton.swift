import SwiftUI

/// Back to the previous screen. Sheets on macOS don't show a toolbar back button.
struct BackButton: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        HStack {
            Button { dismiss() } label: { Label("Kembali", systemImage: "chevron.left") }
                .buttonStyle(.borderless)
            Spacer()
        }
        .padding(.vertical, 8)
    }
}
