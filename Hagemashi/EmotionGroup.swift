import SwiftUI

/// Families of related feelings, in the order they appear. Harder feelings come first, so
/// nobody has to scroll past the good ones to find them.
enum EmotionGroup: String, CaseIterable, Identifiable {
    // Raw values are saved with the user's emotions, so don't rename them.
    case anger, fear, sadness, shame, joy, calm, strength, other

    var id: Self { self }

    /// Positive feelings are a chance to save something, rather than a time to offer support.
    var isPositive: Bool {
        switch self {
        case .joy, .calm, .strength: true
        case .anger, .fear, .sadness, .shame, .other: false
        }
    }

    var title: LocalizedStringKey {
        switch self {
        case .joy: "Joy and Energy"
        case .calm: "Calm and Contentment"
        case .strength: "Strength and Hope"
        case .anger: "Anger and Dislike"
        case .fear: "Fear and Stress"
        case .sadness: "Sadness and Low Energy"
        case .shame: "Shame and Comparison"
        case .other: "Other Feelings"
        }
    }

    /// The group a ready-made emotion with this name belongs to, if there is one.
    static func suggested(for name: String) -> EmotionGroup? {
        StarterContent.emotions.first { StarterContent.isSameName($0.name, name) }?.group
    }
}
