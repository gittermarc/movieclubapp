import Foundation

/// Pure value transformations executed on the store's actor for legacy identity resolution.
@MainActor
enum MovieRatingCloudMerge {
    static func reviewerID(_ rating: Rating, groupId: String?) -> UUID {
        rating.reviewerId ?? StableID.deterministicUUID(
            forName: rating.reviewerName,
            groupId: GroupScopedStorage.syncGroupKey(for: groupId)
        )
    }

    static func overlay(movies: [Movie], mutations: [RatingCloudMutation], groupId: String?) -> [Movie] {
        let group = GroupScopedStorage.syncGroupKey(for: groupId)
        let changes = Dictionary(grouping: mutations.filter {
            GroupScopedStorage.syncGroupKey(for: $0.key.groupId) == group
        }, by: { $0.key.movieId })
        return movies.map { movie in
            guard let entries = changes[movie.id] else { return movie }
            var copy = movie
            for entry in entries {
                copy.ratings.removeAll { reviewerID($0, groupId: groupId) == entry.key.reviewerId }
                if entry.operation == .upsert, let rating = entry.rating { copy.ratings.append(rating) }
            }
            return copy
        }
    }

    static func applying(
        _ snapshot: MovieStoreCloudRatingSnapshot, to movies: [Movie],
        localBaseline: [Movie], groupId: String?
    ) -> [Movie] {
        let baseline = Dictionary(localBaseline.map { ($0.id, $0.ratings) }, uniquingKeysWith: { _, last in last })
        let deletes = RatingDeleteKeyIndex(deletedKeys: snapshot.deletedKeys)
        return movies.map { movie in
            var copy = movie
            if snapshot.isFullSnapshot {
                copy.ratings = snapshot.ratingsByMovieId[movie.id] ?? []
            } else {
                copy.ratings = baseline[movie.id] ?? []
                for rating in snapshot.ratingsByMovieId[movie.id] ?? [] {
                    let identity = reviewerID(rating, groupId: groupId)
                    copy.ratings.removeAll { reviewerID($0, groupId: groupId) == identity }
                    copy.ratings.append(rating)
                }
            }
            copy.ratings = deletes.removingDeletedRatings(
                from: copy.ratings, movieId: movie.id,
                reviewerKey: { reviewerID($0, groupId: groupId).uuidString }
            )
            return copy
        }
    }
}
