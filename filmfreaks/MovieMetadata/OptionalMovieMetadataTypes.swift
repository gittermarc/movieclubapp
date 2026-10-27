import Foundation

/// Endpoint identity is deliberately separate from a caller's source identity.
/// Two surviving films may share a transport without sharing publication rights.
@MainActor
extension OptionalMovieMetadataService {
    nonisolated enum Key: Hashable, Sendable {
        case credits(Int)
        case details(Int)

        var movieID: Int {
            switch self {
            case .credits(let id), .details(let id): return id
            }
        }
    }

    nonisolated struct Request: Hashable, Sendable {
        let key: Key
        let sourceID: UUID
    }

    nonisolated enum Payload: Sendable {
        case credits(TMDbCredits)
        case details(TMDbMovieDetails)

        var credits: TMDbCredits? {
            switch self {
            case .credits(let value): return value
            case .details(let value): return value.credits
            }
        }
    }

    nonisolated struct Observation: Sendable {
        let payload: Payload?
        /// The time the transport actually returned, preserved by receipt reuse.
        let observedAt: Date
        let retryAfter: Date?

        @MainActor var popularitySeeds: [PersonPopularityStore.Seed] {
            guard let credits = payload?.credits else { return [] }
            return credits.cast.compactMap { person in
                person.popularity.map { .init(personId: person.id, popularity: $0) }
            } + credits.crew.compactMap { person in
                person.popularity.map { .init(personId: person.id, popularity: $0) }
            }
        }
    }

    struct Transport {
        let credits: @MainActor (Int) async throws -> TMDbCredits
        let details: @MainActor (Int) async throws -> TMDbMovieDetails

        static var live: Self {
            .init(credits: { try await TMDbAPI.shared.fetchMovieCredits(id: $0) },
                  details: { try await TMDbAPI.shared.fetchMovieDetails(id: $0) })
        }
    }
}
