import Foundation
import SwiftData

/// An emotion the user added.
@Model
final class Emotion {
    var name: String
    var emoji: String
    var createdAt: Date
    /// How `group` is stored. Empty for emotions saved before groups existed.
    private var groupName: String?
    @Relationship(deleteRule: .cascade, inverse: \NoteScore.emotion) private var scores: [NoteScore] = []

    init(name: String, emoji: String = "", group: EmotionGroup) {
        self.name = name
        self.emoji = emoji
        self.createdAt = .now
        self.groupName = group.rawValue
    }

    var group: EmotionGroup {
        get {
            groupName.flatMap(EmotionGroup.init) ?? EmotionGroup.suggested(for: name) ?? .other
        }
        set { groupName = newValue.rawValue }
    }

    /// The given notes, with those likely to help most with this emotion first.
    func ranked(_ notes: [Note]) -> [Note] {
        var generator = SystemRandomNumberGenerator()
        return notes
            .map { note in
                let helpfulness = score(for: note)?.helpfulness ?? Helpfulness()
                return (note: note, sample: helpfulness.sample(using: &generator))
            }
            .sorted { $0.sample > $1.sample }
            .map(\.note)
    }

    /// Records how much a note helped with this emotion, replacing `previous` if the user
    /// changed their mind.
    func rate(_ note: Note, _ rating: Rating, replacing previous: Rating?) {
        let score = score(for: note) ?? addScore(for: note)
        if let previous {
            score.points -= previous.points
            score.ratingCount -= 1
        }
        score.points += rating.points
        score.ratingCount += 1
    }

    private func score(for note: Note) -> NoteScore? {
        scores.first { $0.note == note }
    }

    private func addScore(for note: Note) -> NoteScore {
        let score = NoteScore()
        modelContext?.insert(score)
        score.note = note
        score.emotion = self
        return score
    }
}

/// Something the user wrote to see later. It can be shown for any emotion that isn't positive.
@Model
final class Note {
    enum Kind: CaseIterable, Identifiable {
        case encouragement, accomplishmentOrMemory, identityValueOrHappiness, gratitude

        var id: Self { self }
    }

    var text: String
    // How `kind` is stored. Kept as separate values so notes saved before a kind was added
    // still load without a migration.
    private var isAccomplishment: Bool = false
    private var isHappiness: Bool = false
    private var isGratitude: Bool = false
    @Attribute(.externalStorage) var photo: Data?
    var createdAt: Date = Date.now
    @Relationship(deleteRule: .cascade, inverse: \NoteScore.note) private var scores: [NoteScore] = []

    init(kind: Kind, text: String, photo: Data? = nil) {
        self.text = text
        self.photo = photo
        self.kind = kind
    }

    var kind: Kind {
        get {
            if isGratitude { .gratitude }
            else if isHappiness { .identityValueOrHappiness }
            else if isAccomplishment { .accomplishmentOrMemory }
            else { .encouragement }
        }
        set {
            isAccomplishment = newValue == .accomplishmentOrMemory
            isHappiness = newValue == .identityValueOrHappiness
            isGratitude = newValue == .gratitude
        }
    }
}

/// How much one note has helped with one emotion.
@Model
final class NoteScore {
    var emotion: Emotion?
    var note: Note?
    var points = 0
    var ratingCount = 0

    init() {}

    var helpfulness: Helpfulness {
        Helpfulness(points: points, ratingCount: ratingCount)
    }
}
