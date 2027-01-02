import SwiftData
import SwiftUI

struct ContentView: View {
    private enum Screen {
        case feelings, collection
    }

    @Environment(CheckIns.self) private var checkIns
    @Environment(\.scenePhase) private var scenePhase
    @State private var screen = Screen.feelings
    @State private var isAddingEntry = false
    @State private var isShowingGoodbye = false

    var body: some View {
        TabView(selection: $screen) {
            Tab("Feelings", systemImage: "heart", value: .feelings) {
                FeelingsView()
            }
            Tab("My Collection", systemImage: "square.stack", value: .collection) {
                NotesView { isShowingGoodbye = true }
            }
        }
        .sheet(isPresented: $isAddingEntry) { NoteEditor() }
        .fullScreenCover(isPresented: $isShowingGoodbye) {
            GoodbyeView { isShowingGoodbye = false }
        }
        .onChange(of: checkIns.destination, initial: true) { _, destination in
            guard let destination else { return }
            switch destination {
            case .feelings:
                screen = .feelings
            case .newEntry:
                screen = .collection
                isAddingEntry = true
            }
            checkIns.destination = nil
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            if phase == .active { Task { await checkIns.refresh() } }
            // After saying goodbye, the next visit starts fresh.
            if phase == .background, isShowingGoodbye {
                isShowingGoodbye = false
                screen = .feelings
            }
        }
    }
}

/// Asks how the user is feeling, using the emotions in their list.
private struct FeelingsView: View {
    @Query(sort: [SortDescriptor(\Emotion.name, comparator: .localizedStandard)]) private var emotions: [Emotion]
    @Environment(CheckIns.self) private var checkIns
    @AppStorage("hasSeenWelcome") private var hasSeenWelcome = false
    @State private var isShowingWelcome = false
    @State private var isShowingCheckIns = false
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
                // Glass keeps the link readable while emotions scroll behind it.
                SupportButton()
                    .buttonStyle(.glass)
                    .padding()
            }
            .toolbar {
                ToolbarItemGroup(placement: .topBarLeading) {
                    Button("How It Works", systemImage: "questionmark") {
                        isShowingWelcome = true
                    }
                    Button("Check-Ins", systemImage: "bell") {
                        isShowingCheckIns = true
                    }
                }
                if !emotions.isEmpty {
                    ToolbarItem(placement: .primaryAction) {
                        Button("Add Emotion", systemImage: "plus") {
                            isAddingEmotion = true
                        }
                    }
                }
            }
            .navigationDestination(for: Emotion.self) { emotion in
                EmotionView(emotion: emotion)
            }
            .sheet(isPresented: $isAddingEmotion) {
                EmotionEditor()
            }
            .sheet(isPresented: $isShowingWelcome, onDismiss: welcomeDismissed) {
                WelcomeView()
            }
            .sheet(isPresented: $isShowingCheckIns) {
                CheckInSettingsView()
            }
            .onAppear {
                if !hasSeenWelcome { isShowingWelcome = true }
            }
        }
    }

    private func welcomeDismissed() {
        // Ask about notifications only the first time, once the instructions have explained them.
        guard !hasSeenWelcome else { return }
        hasSeenWelcome = true
        Task { await checkIns.turnOn() }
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

                let emotionsByGroup = Dictionary(grouping: emotions, by: \.group)
                ForEach(EmotionGroup.allCases) { group in
                    if let members = emotionsByGroup[group] {
                        VStack(alignment: .leading, spacing: 12) {
                            // "Other" means nothing when there's nothing to compare it with.
                            if group != .other || emotionsByGroup.count > 1 {
                                Text(group.title)
                                    .font(.title3.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                    .accessibilityAddTraits(.isHeader)
                            }
                            cards(for: members)
                        }
                    }
                }
            }
            .padding()
        }
    }

    private func cards(for emotions: [Emotion]) -> some View {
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
        .environment(CheckIns())
}
