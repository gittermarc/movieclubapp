import Foundation

nonisolated struct MovieNightCompletionDraft: Equatable {
    nonisolated enum Choice: Equatable { case unresolved, withoutMovie, movie(UUID) }
    var choice: Choice
    var watchedDate: Date
    var location: String

    var movieID: UUID? {
        if case .movie(let id) = choice { return id }
        return nil
    }

    var normalizedLocation: String? {
        let value = location.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }
}
