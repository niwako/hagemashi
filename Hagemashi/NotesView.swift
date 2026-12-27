import SwiftData
import SwiftUI

/// Everything the user has written. Any of it can come up for any emotion.
struct NotesView: View {
    @Query(sort: \Note.createdAt) private var notes: [Note]
    @Environment(\.modelContext) private var modelContext
    @State private var isAdding = false
    @State private var editingNote: Note?

    var body: some View {
        NavigationStack {
            Group {
                if notes.isEmpty {
                    emptyState
                } else {
                    list
                }
            }
            .navigationTitle("My Words")
            .toolbar {
                if !notes.isEmpty {
                    Button("Add Words", systemImage: "plus") { isAdding = true }
                }
            }
            .sheet(isPresented: $isAdding) { NoteEditor() }
            .sheet(item: $editingNote) { NoteEditor(note: $0) }
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("Write something kind", systemImage: "text.bubble")
        } description: {
            Text("Add words and accomplishments you'd want to see. Any of them can come up for any emotion.")
        } actions: {
            Button("Add Words") { isAdding = true }
                .buttonStyle(.borderedProminent)
        }
    }

    private var list: some View {
        List {
            section("Words", notes: notes.filter { !$0.isAccomplishment })
            section("Accomplishments", notes: notes.filter(\.isAccomplishment))
        }
    }

    @ViewBuilder
    private func section(_ title: LocalizedStringKey, notes: [Note]) -> some View {
        if !notes.isEmpty {
            Section(title) {
                ForEach(notes) { note in
                    Button { editingNote = note } label: {
                        HStack(spacing: 12) {
                            if let photo = note.photo, let image = UIImage(data: photo) {
                                Image(uiImage: image)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 48, height: 48)
                                    .clipShape(.rect(cornerRadius: 8))
                                    .accessibilityHidden(true)
                            }
                            Text(note.text)
                                .foregroundStyle(Color.primary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
                .onDelete { offsets in
                    for index in offsets { modelContext.delete(notes[index]) }
                    try? modelContext.save()
                }
            }
        }
    }
}

#Preview {
    NotesView()
        .modelContainer(for: [Emotion.self, Note.self], inMemory: true)
}
