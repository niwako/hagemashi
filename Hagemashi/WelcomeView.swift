import SwiftUI

/// Explains how the app works. Appears by itself the first time the app opens.
struct WelcomeView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        CenteredScrollView {
            VStack(spacing: 32) {
                VStack(spacing: 8) {
                    Text("Welcome to Hagemashi")
                        .font(.largeTitle.bold())
                        .accessibilityAddTraits(.isHeader)
                    Text("Encouragement for hard moments, in your own words.")
                        .foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 24) {
                    step(
                        "Make the emotions yours",
                        "Common feelings are ready to use. Add your own or delete any.",
                        systemImage: "heart"
                    )
                    step(
                        "Build your collection",
                        "Replace the examples with your own words, accomplishments, values and gratitude. Add photos if you like.",
                        systemImage: "square.stack"
                    )
                    step(
                        "Check in with yourself",
                        "Choose how you're feeling to see something from your collection. If you allow notifications, Hagemashi will ask three times a day, or whenever you choose.",
                        systemImage: "hand.tap"
                    )
                    step(
                        "Say what helped",
                        "Hagemashi learns what helps with each emotion and shows it first more often.",
                        systemImage: "sparkles"
                    )
                }
                .multilineTextAlignment(.leading)

                Text("Hagemashi never shares what you add.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        } actions: {
            VStack(spacing: 16) {
                Button { dismiss() } label: {
                    Text("Got It")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)

                // Someone in crisis shouldn't have to get past the instructions to find help.
                SupportButton()
            }
        }
    }

    private func step(
        _ title: LocalizedStringKey,
        _ detail: LocalizedStringKey,
        systemImage: String
    ) -> some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: systemImage)
                .font(.title2)
                .foregroundStyle(.tint)
                .frame(width: 36)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(detail)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    WelcomeView()
}
