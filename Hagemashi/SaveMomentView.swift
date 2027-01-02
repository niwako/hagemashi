import SwiftUI

/// Offers to save a good moment, so it's there on a harder day.
struct SaveMomentView: View {
    let emotion: Emotion
    let onAdd: () -> Void
    let onDecline: () -> Void

    var body: some View {
        CenteredScrollView {
            VStack(spacing: 24) {
                EmotionIcon(emoji: emotion.emoji)
                    .font(.system(size: 72))
                VStack(spacing: 12) {
                    Text("Want to save this moment?")
                        .font(.title2.weight(.medium))
                        .accessibilityAddTraits(.isHeader)
                    Text("Add what's behind this feeling to My Collection, and it can encourage you on a harder day.")
                        .foregroundStyle(.secondary)
                }
            }
        } actions: {
            VStack(spacing: 12) {
                Button(action: onAdd) {
                    Text("Add to My Collection")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                Button(action: onDecline) {
                    Text("Not now")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
            .controlSize(.large)
        }
    }
}
