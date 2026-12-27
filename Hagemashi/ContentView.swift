import SwiftData
import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            Tab("Feelings", systemImage: "heart") {
                FeelingsView()
            }
            Tab("My Collection", systemImage: "square.stack") {
                NotesView()
            }
        }
    }
}

/// Asks how the user is feeling, using the emotions they added.
private struct FeelingsView: View {
    @Query(sort: \Emotion.createdAt) private var emotions: [Emotion]
    @State private var isAddingEmotion = false
    @ScaledMetric private var minimumCardWidth = 140.0

    var body: some View {
        NavigationStack {
            Group {
                if emotions.isEmpty {
                    emptyState
                } else {
                    picker
                }
            }
            .safeAreaInset(edge: .bottom) {
                SupportButton()
                    .padding()
            }
            .toolbar {
                if !emotions.isEmpty {
                    Button("Add Emotion", systemImage: "plus") {
                        isAddingEmotion = true
                    }
                }
            }
            .navigationDestination(for: Emotion.self) { emotion in
                EmotionView(emotion: emotion)
            }
            .sheet(isPresented: $isAddingEmotion) {
                EmotionEditor()
            }
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("Add your first emotion", systemImage: "heart")
        } description: {
            Text("Name a feeling you'd like some support with.")
        } actions: {
            Button("Add Emotion") {
                isAddingEmotion = true
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private var picker: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("How are you feeling?")
                    .font(.largeTitle.bold())
                    .accessibilityAddTraits(.isHeader)

                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: minimumCardWidth), spacing: 12)],
                    spacing: 12
                ) {
                    ForEach(emotions) { emotion in
                        NavigationLink(value: emotion) {
                            EmotionCard(emotion: emotion)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding()
        }
    }
}

private struct EmotionCard: View {
    let emotion: Emotion

    var body: some View {
        VStack(spacing: 8) {
            EmotionIcon(emoji: emotion.emoji)
                .font(.largeTitle)
            Text(emotion.name)
                .font(.headline)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 20)
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 20))
        .contentShape(.rect(cornerRadius: 20))
    }
}

struct EmotionIcon: View {
    let emoji: String

    var body: some View {
        Group {
            if emoji.isEmpty {
                Image(systemName: "heart.fill")
                    .foregroundStyle(.tint)
            } else {
                Text(emoji)
            }
        }
        .accessibilityHidden(true)
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [Emotion.self, Note.self], inMemory: true)
}
