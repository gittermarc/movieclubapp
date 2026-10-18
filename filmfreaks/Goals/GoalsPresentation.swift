import Foundation

/// Sheet callbacks carry the activation that opened them, including A → B → A switches.
struct GoalsPresentation: Identifiable {
    let id = UUID()
    let goal: ViewingCustomGoal
    let context: MovieRatingWriteContext
}
