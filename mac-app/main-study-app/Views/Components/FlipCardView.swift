//3D card flip with rotation3DEffect
import SwiftUI

// A card that flips between a question face and an answer face with a 3D rotation animation.
// The key trick: the back face is pre-rotated 180° so it reads normally after the flip.
struct FlipCardView: View {
    let question: String
    let answer: String
    let isFlipped: Bool
    let onTap: () -> Void

    var body: some View {
        ZStack {
            // Question face — blue signals "this is a question, think about it"
            CardFace(text: question, label: "Question", accentColor: .blue)
                .opacity(isFlipped ? 0 : 1)
                .rotation3DEffect(.degrees(isFlipped ? -180 : 0), axis: (x: 0, y: 1, z: 0))

            // Answer face — green signals "revealed / correct"
            CardFace(text: answer, label: "Answer", accentColor: .brand)
                .opacity(isFlipped ? 1 : 0)
                // Pre-rotate 180° so it's face-down initially, then flip to readable
                .rotation3DEffect(.degrees(isFlipped ? 0 : 180), axis: (x: 0, y: 1, z: 0))
        }
        .animation(.easeInOut(duration: 0.45), value: isFlipped)
        .onTapGesture { onTap() }
    }
}

// MARK: - Card Face

private struct CardFace: View {
    let text: String
    let label: String
    let accentColor: Color

    var body: some View {
        RoundedRectangle(cornerRadius: 20)
            .fill(.background)
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .strokeBorder(accentColor.opacity(0.25), lineWidth: 2)
            )
            .shadow(color: .black.opacity(0.08), radius: 16, y: 6)
            .overlay(cardContent)
            .frame(maxWidth: 560, minHeight: 280)
    }

    private var cardContent: some View {
        VStack(spacing: 20) {
            Text(label.uppercased())
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(accentColor)
                .tracking(1.8)

            Text(text)
                .font(.title3)
                .multilineTextAlignment(.center)
                .foregroundStyle(.primary)
                .padding(.horizontal, 24)
        }
    }
}

#Preview {
    FlipCardView(
        question: "What is photosynthesis?",
        answer: "The process by which plants convert light into energy.",
        isFlipped: false,
        onTap: {}
    )
    .padding()
}
