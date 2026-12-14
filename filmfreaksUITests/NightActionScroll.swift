import CoreGraphics

/// Coordinates relative to the exposed scroll area. Positive travel moves the
/// finger up. The caller checks the actual button again after every gesture.
struct NightActionScroll {
    struct Step {
        let x: CGFloat
        let travel: CGFloat
        let fast: Bool
    }

    private let onClub: Bool
    private var limit: CGFloat
    private var previous: CGFloat?
    private var column: CGFloat = 0.44

    init(onClub: Bool) {
        self.onClub = onClub
        limit = onClub ? 0.44 : 0.78
    }

    mutating func next(offset: CGFloat, height: CGFloat, width: CGFloat) -> Step {
        if let previous {
            if previous * offset < 0 {
                limit = max(0.08, limit / 2)
            } else if !onClub, abs(offset) >= abs(previous) - 2 {
                // A fixed drag on the trailing edge repeatedly sent the rating
                // button back down. If progress stalls, switch interior lanes.
                column = column < 0.5 ? 0.62 : 0.38
            }
        }
        previous = offset
        let distance = max(24, min(limit * height, abs(offset)))
        // Keep the existing Club gesture clear of the card actions. In the
        // detail, stay well inside the content and away from both edges.
        return Step(x: onClub ? width - 12 : width * column,
                    travel: offset > 0 ? distance : -distance,
                    fast: !onClub && distance > height * 0.55)
    }
}
