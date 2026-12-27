import SwiftData
import SwiftUI

/// Adds a new emotion, or edits an existing one.
struct EmotionEditor: View {
    private let emotion: Emotion?
    private let onDelete: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var name: String
    @State private var emoji: String
    @State private var isConfirmingDelete = false
    @State private var isShowingSaveError = false
    @FocusState private var isNameFocused: Bool

    init(emotion: Emotion? = nil, onDelete: @escaping () -> Void = {}) {
        self.emotion = emotion
        self.onDelete = onDelete
        _name = State(initialValue: emotion?.name ?? "")
        _emoji = State(initialValue: emotion?.emoji ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name, such as Anxious", text: $name)
                        .focused($isNameFocused)
                    TextField("Emoji (optional)", text: $emoji)
                        .onChange(of: emoji) { _, new in
                            // Keep only the most recently typed character.
                            if new.count > 1 { emoji = String(new.suffix(1)) }
                        }
                }

                if emotion != nil {
                    Section {
                        Button("Delete Emotion", role: .destructive) {
                            isConfirmingDelete = true
                        }
                        .confirmationDialog(
                            "Delete this emotion and its feedback? Your words and accomplishments will be kept.",
                            isPresented: $isConfirmingDelete,
                            titleVisibility: .visible
                        ) {
                            Button("Delete", role: .destructive) {
                                onDelete()
                                dismiss()
                            }
                        }
                    }
                }
            }
            .navigationTitle(emotion == nil ? "New Emotion" : "Edit Emotion")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(trimmedName.isEmpty)
                }
            }
            .alert("Couldn't save", isPresented: $isShowingSaveError) {
            } message: {
                Text("Please try saving again.")
            }
            .onAppear { isNameFocused = emotion == nil }
        }
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func save() {
        let trimmedEmoji = emoji.trimmingCharacters(in: .whitespacesAndNewlines)
        if let emotion {
            emotion.name = trimmedName
            emotion.emoji = trimmedEmoji
        } else {
            modelContext.insert(Emotion(name: trimmedName, emoji: trimmedEmoji))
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
    EmotionEditor()
        .modelContainer(for: [Emotion.self, Note.self], inMemory: true)
}
