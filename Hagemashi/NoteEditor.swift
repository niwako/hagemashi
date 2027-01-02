import PhotosUI
import SwiftData
import SwiftUI

/// Adds a note of any kind, or edits an existing one.
struct NoteEditor: View {
    private let note: Note?
    private let onSave: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var kind: Note.Kind
    @State private var text: String
    @State private var photo: Data?
    @State private var pickedItem: PhotosPickerItem?
    @State private var isLoadingPhoto = false
    @State private var isShowingPhotoError = false
    @State private var isConfirmingDiscard = false
    @State private var isShowingSaveError = false
    @FocusState private var isTextFocused: Bool

    /// Pass a kind to start a new note of that kind.
    init(note: Note? = nil, kind: Note.Kind = .encouragement, onSave: @escaping () -> Void = {}) {
        self.note = note
        self.onSave = onSave
        _kind = State(initialValue: note?.kind ?? kind)
        _text = State(initialValue: note?.text ?? "")
        _photo = State(initialValue: note?.photo)
    }

    var body: some View {
        NavigationStack {
            Form {
                Picker("Type", selection: $kind) {
                    ForEach(Note.Kind.allCases) { Text($0.title) }
                }
                .pickerStyle(.inline)
                .labelsHidden()

                Section {
                    TextField(kind.example, text: $text, axis: .vertical)
                        .focused($isTextFocused)
                } footer: {
                    Text("This can come up whenever you need encouragement. Your feedback teaches Hagemashi which emotions it helps with.")
                }

                photoSection
            }
            .navigationTitle(note == nil ? "New Entry" : "Edit Entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        if hasChanges { isConfirmingDiscard = true } else { dismiss() }
                    }
                    .confirmationDialog(
                        "Discard your changes?",
                        isPresented: $isConfirmingDiscard,
                        titleVisibility: .visible
                    ) {
                        Button("Discard Changes", role: .destructive) { dismiss() }
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(trimmedText.isEmpty || isLoadingPhoto)
                }
            }
            .interactiveDismissDisabled(hasChanges)
            .alert("Couldn't save", isPresented: $isShowingSaveError) {
            } message: {
                Text("Your entry is still here. Please try saving again.")
            }
            .alert("Couldn't add that photo", isPresented: $isShowingPhotoError) {
            } message: {
                Text("Please try again or choose a different one.")
            }
            .onAppear { isTextFocused = note == nil }
            .task(id: pickedItem) { await loadPickedPhoto() }
        }
    }

    private var photoSection: some View {
        Section {
            if let photo {
                NotePhoto(data: photo)
                    .frame(maxWidth: .infinity, maxHeight: 240)
            }
            PhotosPicker(selection: $pickedItem, matching: .images) {
                HStack {
                    Label(photo == nil ? "Add Photo" : "Change Photo", systemImage: "photo")
                    if isLoadingPhoto {
                        Spacer()
                        ProgressView()
                    }
                }
            }
            if photo != nil {
                Button("Remove Photo", systemImage: "trash", role: .destructive) {
                    photo = nil
                    pickedItem = nil
                }
            }
        } footer: {
            Text("Optional. Hagemashi keeps a copy in the app and never shares it.")
        }
    }

    private func loadPickedPhoto() async {
        guard let pickedItem else { return }
        isLoadingPhoto = true
        defer { isLoadingPhoto = false }

        let original = try? await pickedItem.loadTransferable(type: Data.self)
        var prepared: Data?
        if let original { prepared = await PhotoProcessor.prepare(original) }

        // A newer choice, or removing the photo, cancels this one.
        guard !Task.isCancelled else { return }
        if let prepared {
            photo = prepared
        } else {
            self.pickedItem = nil
            isShowingPhotoError = true
        }
    }

    private var trimmedText: String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var hasChanges: Bool {
        trimmedText != (note?.text ?? "") || photo != note?.photo
            || (note != nil && kind != note?.kind)
    }

    private func save() {
        if let note {
            note.kind = kind
            note.text = trimmedText
            note.photo = photo
        } else {
            modelContext.insert(Note(kind: kind, text: trimmedText, photo: photo))
        }

        // Save now rather than waiting for autosave, so closing the app can't lose it.
        do {
            try modelContext.save()
            onSave()
            dismiss()
        } catch {
            modelContext.rollback()
            isShowingSaveError = true
        }
    }
}

extension Note.Kind {
    var title: LocalizedStringKey {
        switch self {
        case .encouragement: "Encouraging Words"
        case .accomplishmentOrMemory: "Accomplishments and Memories"
        case .identityValueOrHappiness: "My Identity, Values, and Sources of Happiness"
        case .gratitude: "I'm Grateful For"
        }
    }

    var example: LocalizedStringKey {
        switch self {
        case .encouragement: "It's okay to feel this way"
        case .accomplishmentOrMemory: "I passed the CPA exam"
        case .identityValueOrHappiness: "Sharing good food"
        case .gratitude: "A friend who always listens"
        }
    }
}

#Preview {
    NoteEditor()
        .modelContainer(for: [Emotion.self, Note.self], inMemory: true)
}
