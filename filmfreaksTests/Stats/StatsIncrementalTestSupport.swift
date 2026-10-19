import Foundation
@testable import filmfreaks

extension StatsPopularityClient {
    static var statsTestEmpty: StatsPopularityClient {
        StatsPopularityClient(snapshot: { [:] }, preload: { _ in .available })
    }
}

@MainActor
enum StatsIncrementalTestSupport {
    static let users = Array(StatsRatingRegressionFixtures.users.prefix(2))
    static let movies: [Movie] = {
        var first = StatsRatingRegressionFixtures.movie(title: "Kino", ratings: [
            StatsRatingRegressionFixtures.rating(user: 0, fazit: 8),
            StatsRatingRegressionFixtures.rating(user: 1, comment: "Nur Text")
        ])
        first.watchedLocation = "Kino"
        first.cast = [CastMember(personId: 1, name: "Alpha"), CastMember(personId: 2, name: "Beta"),
                      CastMember(personId: 3, name: "Gamma")]
        var second = StatsRatingRegressionFixtures.movie(title: "Zuhause", ratings: [
            StatsRatingRegressionFixtures.rating(user: 0, fazit: 6)
        ])
        second.watchedLocation = "Zuhause"
        second.cast = [CastMember(personId: 1, name: "Alpha"), CastMember(personId: 2, name: "Beta")]
        return [first, second]
    }()

    static func context(_ group: String = "A") -> MovieRatingWriteContext {
        MovieRatingWriteContext(groupId: group, activationID: UUID())
    }

    static func inputs(context: MovieRatingWriteContext, location: String? = nil,
                       range: StatsTimeRange = .all) -> StatsViewModel.Inputs {
        StatsViewModel.Inputs(movies: movies, users: users, ratingDisplayMode: .fazitAverage,
            selectedRange: range, selectedLocationFilter: location, context: context)
    }

    nonisolated static func build(_ inputs: StatsViewModel.Inputs) -> StatsSnapshot {
        StatsSnapshotBuilder.computeSnapshot(movies: inputs.movies, users: inputs.users,
            ratingDisplayMode: inputs.ratingDisplayMode, selectedRange: inputs.selectedRange,
            selectedLocationFilter: inputs.selectedLocationFilter)
    }
}

/// Suspended local popularity responses deliberately ignore cancellation.
@MainActor
final class StatsPopularityTestSource {
    struct Call {
        let ids: [Int]
        var continuation: CheckedContinuation<StatsPopularityClient.Outcome, any Error>?
    }

    var values: [Int: Double] = [:]
    private(set) var snapshotReads = 0
    private(set) var calls: [Call] = []
    private var isClosed = false

    var client: StatsPopularityClient {
        StatsPopularityClient(snapshot: {
            self.snapshotReads += 1
            return self.values
        }, preload: { ids in try await self.preload(ids) })
    }

    private func preload(_ ids: [Int]) async throws -> StatsPopularityClient.Outcome {
        guard !isClosed else { throw CancellationError() }
        return try await withCheckedThrowingContinuation { continuation in
            calls.append(Call(ids: ids, continuation: continuation))
        }
    }

    func finish(_ index: Int, values: [Int: Double] = [:], outcome: StatsPopularityClient.Outcome = .available) {
        guard calls.indices.contains(index), let continuation = calls[index].continuation else { return }
        self.values.merge(values) { _, newest in newest }
        calls[index].continuation = nil
        continuation.resume(returning: outcome)
    }

    func fail(_ index: Int) {
        guard calls.indices.contains(index), let continuation = calls[index].continuation else { return }
        calls[index].continuation = nil
        continuation.resume(throwing: URLError(.notConnectedToInternet))
    }

    func close() {
        isClosed = true
        for index in calls.indices {
            guard let continuation = calls[index].continuation else { continue }
            calls[index].continuation = nil
            continuation.resume(throwing: CancellationError())
        }
    }
}
