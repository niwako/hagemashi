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
                for (name, emoji) in emotions {
                    context.insert(Emotion(name: name, emoji: emoji))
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

    /// The emotions Apple offers for State of Mind (`HKStateOfMind.Label`).
    private static let emotions = [
        ("Amazed", "🤩"), ("Amused", "😄"), ("Angry", "😠"), ("Annoyed", "🙄"),
        ("Anxious", "😰"), ("Ashamed", "🫣"), ("Brave", "🦁"), ("Calm", "😌"),
        ("Confident", "😎"), ("Content", "🙂"), ("Disappointed", "😕"), ("Discouraged", "😔"),
        ("Disgusted", "🤢"), ("Drained", "🪫"), ("Embarrassed", "😳"), ("Excited", "🎉"),
        ("Frustrated", "😤"), ("Grateful", "🙏"), ("Guilty", "😣"), ("Happy", "😊"),
        ("Hopeful", "🌱"), ("Hopeless", "😞"), ("Indifferent", "😐"), ("Irritated", "😑"),
        ("Jealous", "😒"), ("Joyful", "😁"), ("Lonely", "🥺"), ("Overwhelmed", "🤯"),
        ("Passionate", "❤️‍🔥"), ("Peaceful", "🕊️"), ("Proud", "💪"), ("Relieved", "😮‍💨"),
        ("Sad", "😢"), ("Satisfied", "👍"), ("Scared", "😨"), ("Stressed", "😖"),
        ("Surprised", "😮"), ("Worried", "😟"),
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
