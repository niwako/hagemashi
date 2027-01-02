import Foundation
import SwiftData

/// Emotions and entries that are ready the first time the app opens. The user can edit or delete
/// any of them.
enum StarterContent {
    private static let hasAddedKey = "hasAddedStarterContent"

    /// Adds the starter content once, so anything the user deletes stays deleted.
    static func addIfNeeded(to context: ModelContext, defaults: UserDefaults = .standard) {
        guard !defaults.bool(forKey: hasAddedKey) else { return }
        do {
            // People who already have emotions or entries keep exactly what they have.
            if try context.fetchCount(FetchDescriptor<Emotion>()) == 0 {
                for (name, emoji, group) in emotions {
                    context.insert(Emotion(name: name, emoji: emoji, group: group))
                }
            }
            if try context.fetchCount(FetchDescriptor<Note>()) == 0 {
                for (kind, text) in notes {
                    context.insert(Note(kind: kind, text: text))
                }
            }
            try context.save()
            defaults.set(true, forKey: hasAddedKey)
        } catch {
            // Try again the next time the app opens.
            context.rollback()
        }
    }

    /// The ready-made emotions that aren't in the user's list, whatever group they're in.
    static func missingEmotions(
        from existing: [Emotion]
    ) -> [(name: String, emoji: String, group: EmotionGroup)] {
        emotions.filter { emotion in
            !existing.contains { isSameName($0.name, emotion.name) }
        }
    }

    static func isSameName(_ first: String, _ second: String) -> Bool {
        first.compare(second, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
    }

    /// Based on the emotions Apple offers for State of Mind (`HKStateOfMind.Label`).
    static let emotions: [(name: String, emoji: String, group: EmotionGroup)] = [
        ("Amazed", "🤩", .joy), ("Amused", "😄", .joy), ("Excited", "🎉", .joy), ("Happy", "😊", .joy),

        ("Calm", "😌", .calm), ("Content", "🙂", .calm), ("Peaceful", "🕊️", .calm),
        ("Relieved", "😮‍💨", .calm),

        ("Brave", "🦁", .strength), ("Confident", "😎", .strength), ("Grateful", "🙏", .strength),
        ("Hopeful", "🌱", .strength), ("Proud", "💪", .strength),

        ("Angry", "😠", .anger), ("Annoyed", "🙄", .anger), ("Frustrated", "😤", .anger),
        ("Irritated", "😑", .anger),

        ("Anxious", "😰", .fear), ("Overwhelmed", "🤯", .fear), ("Stressed", "😖", .fear),
        ("Worried", "😟", .fear),

        ("Disappointed", "😕", .sadness), ("Discouraged", "😔", .sadness), ("Drained", "🪫", .sadness),
        ("Hopeless", "😞", .sadness), ("Lonely", "🥺", .sadness), ("Sad", "😢", .sadness),

        ("Ashamed", "🫣", .shame), ("Embarrassed", "😳", .shame), ("Guilty", "😣", .shame),
        ("Jealous", "😒", .shame),

        ("Surprised", "😮", .other),
    ]

    private static let notes: [(Note.Kind, String)] = [
        (.encouragement, "Relax!"),
        (.encouragement, "Remember a growth mindset"),
        (.accomplishmentOrMemory, "I've come a long way"),
        (.accomplishmentOrMemory, "I got through a hard week"),
        (.identityValueOrHappiness, "I'm a good friend"),
        (.identityValueOrHappiness, "Kindness is important to me"),
        (.identityValueOrHappiness, "Sharing good food with family"),
    ]
}
