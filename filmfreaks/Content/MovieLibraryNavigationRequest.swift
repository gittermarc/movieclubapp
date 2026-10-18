import Foundation

/// One explicit library action in its original group activation.
nonisolated struct MovieLibraryNavigationRequest: Identifiable, Equatable, Sendable {
    nonisolated enum Purpose: Equatable, Sendable {
        case missingOwnRatings
    }

    let id: UUID
    let context: MovieRatingWriteContext
    let purpose: Purpose

    init(context: MovieRatingWriteContext, purpose: Purpose = .missingOwnRatings) {
        self.id = UUID()
        self.context = context
        self.purpose = purpose
    }
}
