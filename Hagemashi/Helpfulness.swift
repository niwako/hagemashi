import Foundation

/// How much a message or reminder helped, as rated by the user.
enum Rating: Int, CaseIterable, Identifiable {
    case notReally, aLittle, aLot

    var id: Self { self }

    /// Points out of `maximumPoints`.
    var points: Int { rawValue }

    static let maximumPoints = 2
}

/// What the ratings so far say about one message or reminder.
struct Helpfulness {
    var points = 0
    var ratingCount = 0

    /// A plausible helpfulness from 0 to 1, given the ratings so far (Thompson sampling).
    ///
    /// Notes with few ratings vary widely, so they still get a chance to be seen. Notes with
    /// many ratings stay close to their average, so the ones that help come first more often.
    func sample(using generator: inout some RandomNumberGenerator) -> Double {
        let helped = gamma(1 + points, using: &generator)
        let didNotHelp = gamma(
            1 + ratingCount * Rating.maximumPoints - points,
            using: &generator
        )
        return helped / (helped + didNotHelp)
    }

    private func gamma(_ shape: Int, using generator: inout some RandomNumberGenerator) -> Double {
        (0..<max(shape, 1)).reduce(0) { sum, _ in
            sum - log(1 - Double.random(in: 0..<1, using: &generator))
        }
    }
}
