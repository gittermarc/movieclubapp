import Foundation

/// A retained sheet closure must never apply an old selection to a new group's data.
struct StatsScopedSelection<Value>: Identifiable {
    let id = UUID()
    let value: Value
    let context: MovieRatingWriteContext

    func isCurrent(in activeContext: MovieRatingWriteContext) -> Bool {
        context == activeContext
    }
}
