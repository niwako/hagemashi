import SwiftData
import SwiftUI

/// Adds a message or reminder, or edits an existing one.
struct NoteEditor: View {
    private let note: Note?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var kind: Note.Kind
    @State private var text: String
    @State private var isConfirmingDiscard = false
    @State private var isShowingSaveError = false
    @FocusState private var isTextFocused: Bool

    init(note: Note? = nil) {
        self.note = note
        _kind = State(initialValue: note?.kind ?? .message)
        _text = State(initialValue: note?.text ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Picker("Type", selection: $kind) {
                    Text("Message").tag(Note.Kind.message)
                    Text("Reminder").tag(Note.Kind.reminder)
                }

                Section {
                    TextField(placeholder, text: $text, axis: .vertical)
                        .focused($isTextFocused)
                } footer: {
                    Text("This can come up for any emotion. Your feedback teaches Hagemashi which ones it helps with.")
                }
            }
            .navigationTitle(note == nil ? "New Words" : "Edit Words")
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
                        .disabled(trimmedText.isEmpty)
                }
            }
            .interactiveDismissDisabled(hasChanges)
            .alert("Couldn't save", isPresented: $isShowingSaveError) {
            } message: {
                Text("Your words are still here. Please try saving again.")
            }
            .onAppear { isTextFocused = note == nil }
        }
    }

    private var placeholder: LocalizedStringKey {
        switch kind {
        case .message: "It's okay to feel this way"
        case .reminder: "You've got through something like this before"
        }
    }

    private var trimmedText: String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var hasChanges: Bool {
        trimmedText != (note?.text ?? "") || (note != nil && kind != note?.kind)
    }

    private func save() {
        if let note {
            note.kind = kind
            note.text = trimmedText
        } else {
            modelContext.insert(Note(kind: kind, text: trimmedText))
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
