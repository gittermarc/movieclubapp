import Foundation

/// Local negative observations only. No film payload, person value or cloud
/// intention is persisted here; the existing movie journals remain separate.
@MainActor
final class OptionalMovieMetadataReceiptStorage {
    nonisolated private struct Snapshot: Codable {
        let version: Int
        let entries: [Entry]
    }

    nonisolated private enum Outcome: String, Codable {
        case failure, emptyCredits, emptyDetails
    }

    nonisolated private struct Entry: Codable {
        let endpoint: String
        let movieID: Int
        let sourceID: UUID
        let outcome: Outcome
        let observedAt: Date
        let retryAfter: Date
    }

    private let defaults: UserDefaults
    private let key = "FilmFreaks.optionalMovieMetadataReceipts.v1"

    init(defaults: UserDefaults) { self.defaults = defaults }

    func load(at now: Date) -> [OptionalMovieMetadataService.Request: OptionalMovieMetadataService.Observation] {
        guard let data = defaults.data(forKey: key),
              let snapshot = try? JSONDecoder().decode(Snapshot.self, from: data),
              snapshot.version == 1 else { return [:] }
        var observations: [OptionalMovieMetadataService.Request: OptionalMovieMetadataService.Observation] = [:]
        for entry in snapshot.entries {
            guard entry.movieID > 0, entry.retryAfter > now,
                  entry.retryAfter >= entry.observedAt.addingTimeInterval(
                    entry.outcome == .failure ? 15 * 60 : 24 * 60 * 60
                  ) else { continue }
            let endpoint: OptionalMovieMetadataService.Key
            switch entry.endpoint {
            case "credits" where entry.outcome != .emptyDetails: endpoint = .credits(entry.movieID)
            case "details" where entry.outcome != .emptyCredits: endpoint = .details(entry.movieID)
            default: continue
            }
            let request = OptionalMovieMetadataService.Request(key: endpoint, sourceID: entry.sourceID)
            let payload: OptionalMovieMetadataService.Payload?
            switch entry.outcome {
            case .failure: payload = nil
            case .emptyCredits: payload = .credits(.init(cast: [], crew: []))
            case .emptyDetails: payload = .details(.init(id: entry.movieID, title: "", vote_average: 0))
            }
            observations[request] = .init(
                payload: payload,
                observedAt: entry.observedAt, retryAfter: entry.retryAfter
            )
        }
        return observations
    }

    func save(_ observations: [OptionalMovieMetadataService.Request: OptionalMovieMetadataService.Observation],
              at now: Date) {
        var entries: [Entry] = []
        for (request, observation) in observations {
            guard let retryAfter = observation.retryAfter, retryAfter > now else { continue }
            let outcome: Outcome
            switch observation.payload {
            case nil: outcome = .failure
            case .credits(let credits)? where credits.cast.isEmpty: outcome = .emptyCredits
            case .details(let details)?:
                let patch = MovieMetadataLoadedMoviePatch(details: details)
                guard patch.genres == nil, patch.genreIds == nil, patch.keywords == nil,
                      patch.keywordIds == nil, patch.directors == nil else { continue }
                outcome = .emptyDetails
            default: continue
            }
            let endpoint: String
            switch request.key {
            case .credits: endpoint = "credits"
            case .details: endpoint = "details"
            }
            entries.append(Entry(endpoint: endpoint, movieID: request.key.movieID, sourceID: request.sourceID,
                                 outcome: outcome,
                                 observedAt: observation.observedAt, retryAfter: retryAfter))
        }
        let snapshot = Snapshot(version: 1, entries: entries.sorted {
            if $0.sourceID != $1.sourceID { return $0.sourceID.uuidString < $1.sourceID.uuidString }
            if $0.movieID != $1.movieID { return $0.movieID < $1.movieID }
            return $0.endpoint < $1.endpoint
        })
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        let previous = defaults.data(forKey: key)
        guard data != previous, !entries.isEmpty || previous != nil else { return }
        defaults.set(data, forKey: key)
    }
}
