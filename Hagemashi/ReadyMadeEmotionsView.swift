import SwiftData
import SwiftUI

/// Lets the user pick from the ready-made emotions that aren't in their list yet.
struct ReadyMadeEmotionsView: View {
    /// Called once the chosen emotions are saved.
    let onAdd: () -> Void

    @Environment(\.modelContext) private var modelContext
    @Query private var emotions: [Emotion]
    @State private var selection: Set<String> = []
    @State private var isShowingSaveError = false

    var body: some View {
        let missing = StarterContent.missingEmotions(from: emotions)
        List {
            ForEach(EmotionGroup.allCases) { group in
                let members = missing.filter { $0.group == group }
                if !members.isEmpty {
                    Section(group.title) {
                        ForEach(members, id: \.name) { emotion in
                            row(name: emotion.name, emoji: emotion.emoji)
                        }
                    }
                }
            }
        }
        .navigationTitle("Ready-Made Emotions")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Add", action: add)
                    .disabled(selection.isEmpty)
            }
            ToolbarItem(placement: .bottomBar) {
                if selection.count < missing.count {
                    Button("Select All") { selection = Set(missing.map(\.name)) }
                } else {
                    Button("Deselect All") { selection = [] }
                }
            }
        }
        .alert("Couldn't save", isPresented: $isShowingSaveError) {
        } message: {
            Text("Please try adding them again.")
        }
    }

    private func row(name: String, emoji: String) -> some View {
        let isSelected = selection.contains(name)
        return Button {
            if isSelected { selection.remove(name) } else { selection.insert(name) }
        } label: {
            HStack {
                EmotionIcon(emoji: emoji)
                Text(name)
                    .foregroundStyle(Color.primary)
                Spacer()
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                    .accessibilityHidden(true)
            }
        }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func add() {
        for (name, emoji, group) in StarterContent.missingEmotions(from: emotions)
        where selection.contains(name) {
            modelContext.insert(Emotion(name: name, emoji: emoji, group: group))
        }
        do {
            try modelContext.save()
            onAdd()
        } catch {
            modelContext.rollback()
            isShowingSaveError = true
        }
    }
}

#Preview {
    NavigationStack {
        ReadyMadeEmotionsView {}
    }
    .modelContainer(for: [Emotion.self, Note.self], inMemory: true)
}
