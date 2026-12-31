import SwiftData
import SwiftUI

/// Everything the user has written. Any of it can come up for any emotion.
struct NotesView: View {
    let onFinish: () -> Void

    @Query(sort: \Note.createdAt) private var notes: [Note]
    @Environment(\.modelContext) private var modelContext
    @State private var addingKind: Note.Kind?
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
            .safeAreaInset(edge: .bottom) {
                Button("I'm done for now", action: onFinish)
                    .buttonStyle(.glass)
                    .controlSize(.large)
                    .padding()
            }
            .navigationTitle("My Collection")
            .toolbar {
                if !notes.isEmpty {
                    Button("Add Entry", systemImage: "plus") { addingKind = .encouragement }
                }
            }
            .sheet(item: $addingKind) { NoteEditor(kind: $0) }
            .sheet(item: $editingNote) { NoteEditor(note: $0) }
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("Start your collection", systemImage: "square.stack")
        } description: {
            Text("Add encouraging words, accomplishments, memories, values, what makes you happy and what you're grateful for. Any of them can come up for any emotion.")
        } actions: {
            Button("Add Entry") { addingKind = .encouragement }
                .buttonStyle(.borderedProminent)
        }
    }

    private var list: some View {
        List {
            ForEach(Note.Kind.allCases) { kind in
                section(kind, notes: notes.filter { $0.kind == kind })
            }
        }
    }

    private func section(_ kind: Note.Kind, notes: [Note]) -> some View {
        Section(kind.title) {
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
            // Keep empty sections visible, so people know they're there.
            if notes.isEmpty {
                Button("Add Entry", systemImage: "plus") { addingKind = kind }
            }
        }
    }
}

#Preview {
    NotesView {}
        .modelContainer(for: [Emotion.self, Note.self], inMemory: true)
}
