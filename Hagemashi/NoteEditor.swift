import PhotosUI
import SwiftData
import SwiftUI

/// Adds words or an accomplishment, or edits an existing one.
struct NoteEditor: View {
    private let note: Note?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var isAccomplishment: Bool
    @State private var text: String
    @State private var photo: Data?
    @State private var pickedItem: PhotosPickerItem?
    @State private var isLoadingPhoto = false
    @State private var isShowingPhotoError = false
    @State private var isConfirmingDiscard = false
    @State private var isShowingSaveError = false
    @FocusState private var isTextFocused: Bool

    init(note: Note? = nil) {
        self.note = note
        _isAccomplishment = State(initialValue: note?.isAccomplishment ?? false)
        _text = State(initialValue: note?.text ?? "")
        _photo = State(initialValue: note?.photo)
    }

    var body: some View {
        NavigationStack {
            Form {
                Picker("Type", selection: $isAccomplishment) {
                    Text("Words").tag(false)
                    Text("Accomplishment").tag(true)
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())

                Section {
                    TextField(placeholder, text: $text, axis: .vertical)
                        .focused($isTextFocused)
                } footer: {
                    Text("This can come up for any emotion. Your feedback teaches Hagemashi which ones it helps with.")
                }

                if isAccomplishment {
                    photoSection
                }
            }
            .navigationTitle(title)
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
                Text("Your words are still here. Please try saving again.")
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

    private var title: LocalizedStringKey {
        if isAccomplishment {
            note == nil ? "New Accomplishment" : "Edit Accomplishment"
        } else {
            note == nil ? "New Words" : "Edit Words"
        }
    }

    private var placeholder: LocalizedStringKey {
        isAccomplishment ? "I passed the CPA exam" : "It's okay to feel this way"
    }

    /// Leaves the photo out if the user switched to a type that doesn't have one.
    private var photoToSave: Data? {
        isAccomplishment ? photo : nil
    }

    private var trimmedText: String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var hasChanges: Bool {
        trimmedText != (note?.text ?? "") || photoToSave != note?.photo
            || (note != nil && isAccomplishment != note?.isAccomplishment)
    }

    private func save() {
        if let note {
            note.isAccomplishment = isAccomplishment
            note.text = trimmedText
            note.photo = photoToSave
        } else {
            modelContext.insert(Note(text: trimmedText, isAccomplishment: isAccomplishment, photo: photoToSave))
        }

        // Save now rather than waiting for autosave, so closing the app can't lose it.
        do {
            try modelContext.save()
            dismiss()
        } catch {
            modelContext.rollback()
            isShowingSaveError = true
        }
    }
}

#Preview {
    NoteEditor()
        .modelContainer(for: [Emotion.self, Note.self], inMemory: true)
}
