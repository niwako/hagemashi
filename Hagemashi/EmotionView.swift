import SwiftData
import SwiftUI

/// Shows the user's messages and reminders one at a time, starting with those most likely to
/// help with an emotion.
struct EmotionView: View {
    let emotion: Emotion

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var notes: [Note]
    @State private var currentID: PersistentIdentifier?
    @State private var upcoming: [PersistentIdentifier] = []
    /// Ratings given since this screen opened. Each note counts once per visit.
    @State private var ratings: [PersistentIdentifier: Rating] = [:]
    @State private var isEditing = false
    @State private var isAddingNote = false
    @State private var isDeleting = false
    @State private var isShowingSaveError = false

    /// Looked up by ID so this screen never holds on to a deleted note.
    private var current: Note? {
        notes.first { $0.persistentModelID == currentID }
    }

    var body: some View {
        Group {
            if let current {
                noteView(current)
            } else {
                emptyState
            }
        }
        .navigationTitle(emotion.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button("Edit") { isEditing = true }
        }
        .sheet(isPresented: $isEditing, onDismiss: editorDismissed) {
            EmotionEditor(emotion: emotion) { isDeleting = true }
        }
        .sheet(isPresented: $isAddingNote, onDismiss: showNextIfNeeded) {
            NoteEditor()
        }
        .toolbarVisibility(.hidden, for: .tabBar)
        .alert("Couldn't save your feedback", isPresented: $isShowingSaveError) {
        } message: {
            Text("Please try again.")
        }
        .onAppear(perform: showNextIfNeeded)
        .onDisappear {
            // Delete only once this screen is gone, so it never reads a deleted emotion.
            if isDeleting {
                modelContext.delete(emotion)
                try? modelContext.save()
            }
        }
    }

    private func noteView(_ note: Note) -> some View {
        ScrollView {
            VStack(spacing: 24) {
                EmotionIcon(emoji: emotion.emoji)
                    .font(.system(size: 72))
                VStack(spacing: 12) {
                    Text(note.kind == .message ? "Message" : "Reminder")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(note.text)
                        .font(.title2.weight(.medium))
                }
                .multilineTextAlignment(.center)

                RatingPicker(rating: ratings[note.persistentModelID]) { rate(note, $0) }
                    .padding(.top, 16)
            }
            .id(note.persistentModelID)
            .transition(.opacity)
            .padding(24)
            .frame(maxWidth: .infinity)
        }
        .defaultScrollAnchor(.center, for: .alignment)
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) {
            if notes.count > 1 {
                Button {
                    withAnimation { showNext() }
                } label: {
                    Text("Show another")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding()
            }
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("Nothing written yet", systemImage: "text.bubble")
        } description: {
            Text("Add a message or reminder. It can come up for any emotion.")
        } actions: {
            Button("Add Words") { isAddingNote = true }
                .buttonStyle(.borderedProminent)
        }
    }

    /// Starts with what's likely to help most, and shows every note before repeating any.
    private func showNext() {
        if upcoming.isEmpty {
            upcoming = emotion.ranked(notes).map(\.persistentModelID)
            if upcoming.count > 1, upcoming.first == currentID {
                upcoming.swapAt(0, 1)
            }
        }
        currentID = upcoming.isEmpty ? nil : upcoming.removeFirst()
    }

    private func rate(_ note: Note, _ rating: Rating) {
        let id = note.persistentModelID
        emotion.rate(note, rating, replacing: ratings[id])
        do {
            try modelContext.save()
            ratings[id] = rating
        } catch {
            modelContext.rollback()
            isShowingSaveError = true
        }
    }

    private func editorDismissed() {
        if isDeleting { dismiss() }
    }

    private func showNextIfNeeded() {
        guard current == nil else { return }
        upcoming = []
        showNext()
    }
}

private struct RatingPicker: View {
    let rating: Rating?
    let onRate: (Rating) -> Void

    var body: some View {
        VStack(spacing: 12) {
            Text("Did this help?")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            ViewThatFits(in: .horizontal) {
                HStack { buttons }
                VStack { buttons }
            }
        }
    }

    private var buttons: some View {
        ForEach(Rating.allCases) { option in
            let isSelected = option == rating
            Button {
                if !isSelected { onRate(option) }
            } label: {
                Text(title(for: option))
                    .fixedSize()
                    .foregroundStyle(isSelected ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
            }
            .buttonStyle(.bordered)
            .tint(isSelected ? .accentColor : .secondary)
            .fontWeight(isSelected ? .semibold : .regular)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
        }
    }

    private func title(for rating: Rating) -> LocalizedStringKey {
        switch rating {
        case .notReally: "Not really"
        case .aLittle: "A little"
        case .aLot: "A lot"
        }
    }
}
