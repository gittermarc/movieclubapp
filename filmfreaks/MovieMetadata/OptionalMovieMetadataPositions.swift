import Foundation

/// Valid only for the synchronous application of one batch after the transport returns.
/// Keep offsets alone. A movie present in both lists is still in transfer.
nonisolated struct OptionalMovieMetadataPositions {
    private let watched: [UUID: Int]
    private let backlog: [UUID: Int]

    init(watched: [Movie], backlog: [Movie]) {
        self.watched = Self.firstPositions(in: watched)
        self.backlog = Self.firstPositions(in: backlog)
    }

    private static func firstPositions(in movies: [Movie]) -> [UUID: Int] {
        var result: [UUID: Int] = [:]
        result.reserveCapacity(movies.count)
        for index in movies.indices {
            let id = movies[index].id
            if result[id] == nil { result[id] = index }
        }
        return result
    }

    func index(for id: UUID, isBacklog: Bool) -> Int? {
        if isBacklog { return watched[id] == nil ? backlog[id] : nil }
        return backlog[id] == nil ? watched[id] : nil
    }
}
