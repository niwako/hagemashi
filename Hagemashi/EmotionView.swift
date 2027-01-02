import SwiftData
import SwiftUI

/// For a positive emotion, offers to save the moment. Otherwise, shows what the user has
/// collected, one at a time, starting with what's most likely to help.
struct EmotionView: View {
    let emotion: Emotion

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var notes: [Note]
    @State private var currentID: PersistentIdentifier?
    @State private var upcoming: [PersistentIdentifier] = []
    /// Ratings given since this screen opened. Each note counts once per visit.
    @State private var ratings: [PersistentIdentifier: Rating] = [:]
    /// Rated notes, most recent last.
    @State private var ratedIDs: [PersistentIdentifier] = []
    @State private var ending: SessionEnding?
    @State private var isEditing = false
    @State private var isAddingNote = false
    @State private var isSavingMoment = false
    @State private var hasSavedMoment = false
    @State private var isDeleting = false
    @State private var isShowingSaveError = false

    /// Looked up by ID so this screen never holds on to a deleted note.
    private var current: Note? {
        notes.first { $0.persistentModelID == currentID }
    }

    var body: some View {
        Group {
            if let ending {
                ClosingView(ending: ending) { dismiss() }
                    .transition(.opacity)
            } else if emotion.group.isPositive {
                SaveMomentView(emotion: emotion) {
                    isSavingMoment = true
                } onDecline: {
                    end(with: .notRated)
                }
            } else if let current {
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
        .sheet(isPresented: $isSavingMoment, onDismiss: momentEditorDismissed) {
            NoteEditor(kind: emotion.name == "Grateful" ? .gratitude : .accomplishmentOrMemory) {
                hasSavedMoment = true
            }
        }
        .toolbarVisibility(.hidden, for: .tabBar)
        .toolbarVisibility(ending == nil ? .automatic : .hidden, for: .navigationBar)
        .sensoryFeedback(.impact(flexibility: .soft), trigger: ending)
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
        CenteredScrollView {
            VStack(spacing: 24) {
                if let photo = note.photo {
                    NotePhoto(data: photo)
                        .frame(maxHeight: 320)
                } else {
                    EmotionIcon(emoji: emotion.emoji)
                        .font(.system(size: 72))
                }
                VStack(spacing: 12) {
                    // Encouraging words speak for themselves.
                    if note.kind != .encouragement {
                        Text(note.kind.title)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Text(note.text)
                        .font(.title2.weight(.medium))
                }

                RatingPicker(rating: ratings[note.persistentModelID]) { rate(note, $0) }
                    .padding(.top, 16)
            }
            .id(note.persistentModelID)
            .transition(.opacity)
        } actions: {
            sessionButtons(suggestsFinishing: ratings[note.persistentModelID] == .aLot)
        }
    }

    /// The buttons stay in place, and only their emphasis changes once something has helped a lot.
    private func sessionButtons(suggestsFinishing: Bool) -> some View {
        VStack(spacing: 12) {
            if notes.count > 1 {
                sessionButton("Show another", isProminent: !suggestsFinishing) {
                    withAnimation { showNext() }
                }
            }
            sessionButton("I'm done for now", isProminent: suggestsFinishing) {
                end(with: sessionEnding())
            }
        }
        .controlSize(.large)
    }

    @ViewBuilder
    private func sessionButton(
        _ title: LocalizedStringKey,
        isProminent: Bool,
        action: @escaping () -> Void
    ) -> some View {
        let button = Button(action: action) {
            Text(title)
                .frame(maxWidth: .infinity)
        }
        if isProminent {
            button.buttonStyle(.borderedProminent)
        } else {
            button.buttonStyle(.bordered)
        }
    }

    private func end(with ending: SessionEnding) {
        withAnimation(.easeInOut(duration: 0.8)) { self.ending = ending }
    }

    private func sessionEnding() -> SessionEnding {
        let rated = ratedIDs.reversed().compactMap { id in
            notes.first { $0.persistentModelID == id }
        }
        guard !rated.isEmpty else { return .notRated }

        // Prefer the highest rating, then the most recent.
        for rating in [Rating.aLot, .aLittle] {
            if let note = rated.first(where: { ratings[$0.persistentModelID] == rating }) {
                return .helped(note.text, photo: note.photo)
            }
        }
        return .nothingHelped
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("Nothing written yet", systemImage: "text.bubble")
        } description: {
            Text("Add something you'd want to see. It can come up whenever you need encouragement.")
        } actions: {
            Button("Add Entry") { isAddingNote = true }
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
            ratedIDs.removeAll { $0 == id }
            ratedIDs.append(id)
        } catch {
            modelContext.rollback()
            isShowingSaveError = true
        }
    }

    private func editorDismissed() {
        if isDeleting { dismiss() }
    }

    private func momentEditorDismissed() {
        if hasSavedMoment { end(with: .savedMoment) }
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
