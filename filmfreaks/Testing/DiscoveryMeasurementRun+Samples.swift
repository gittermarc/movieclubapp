#if DEBUG && targetEnvironment(simulator)
import Foundation

extension DiscoveryMeasurementRun {
    func open(reusing: Bool) async throws -> [String: Double] {
        let baseline = meter.snapshot()
        let previous = model.club.displayed
        if reusing {
            guard request.phase == .disk, previous != nil, !model.discoveryIsVisible else { throw Failure.action }
        } else {
            guard baseline.readings.isEmpty, baseline.seeds.isEmpty, previous == nil,
                  model.currentDiscoveryInput == nil else { throw Failure.preloaded }
        }

        let start = meter.mark()
        await model.loadBoundDiscoveryIfNeeded(isSearchFieldFocused: false)
        meter.record(reusing ? "returnMS" : "openMS", since: start)
        let end = meter.snapshot()
        try validatePublication()

        var values = [
            "watched": Double(movies.movies.count), "backlog": Double(movies.backlogMovies.count),
            "members": Double(users.users.count), "visible": Double(ids.count),
            "sourceCalls": Double(end.seeds.count - baseline.seeds.count),
            "diskHits": end.diskHits - baseline.diskHits, "rankRuns": end.ranks - baseline.ranks
        ]
        if reusing {
            guard let previous, let current = model.club.displayed,
                  current.job.publication == previous.job.publication,
                  current.job.key == previous.job.key, current.ranked == previous.ranked,
                  baseline.subscriptions == end.subscriptions, end.seeds == baseline.seeds,
                  end.ranks == baseline.ranks, end.diskHits == baseline.diskHits,
                  baseline.readings["sourceMS"] == end.readings["sourceMS"],
                  baseline.readings["profileMS"] == end.readings["profileMS"] else { throw Failure.counts }
            values["ramHits"] = 1
            values["openMS"] = try end.duration("returnMS")
        } else {
            guard end.subscriptions == 1, end.ranks == 1,
                  end.seeds == (request.phase == .empty ? pages.seeds : []),
                  end.diskHits == (request.phase == .disk ? 1 : 0) else { throw Failure.counts }
            values["ramHits"] = 0
            for key in ["openMS", "profileMS", "sourceMS", "filterMS", "rankMS"] {
                values[key] = try end.duration(key)
            }
        }
        return values
    }

    /// The duration includes the durable local upsert, publication and
    /// reprojection. Index six has six reviews and is not one of the seeds.
    func localChanges() async throws -> [String: Double] {
        let baseline = meter.snapshot()
        let target = PerformanceCollection.movieID(6)
        guard let initial = model.club.displayed, let member = users.selectedUser,
              let movie = movies.movies.first(where: { $0.id == target }),
              var rating = movie.ratings.first(where: { $0.reviewerId == member.id }),
              rating.fazitScore == 7 else { throw Failure.mutation }
        rating.fazitScore = 1
        let start = meter.mark()
        let save = await movies.upsertRating(for: target, rating: rating, context: movies.ratingWriteContext)
        guard save == .saved else { throw Failure.mutation }
        await model.loadBoundDiscoveryIfNeeded(isSearchFieldFocused: false)
        meter.record("ratingChangeMS", since: start)
        try validatePublication()
        guard let changed = model.club.displayed, changed.evidence != initial.evidence,
              changed.ranked.unfilteredResponse == initial.ranked.unfilteredResponse,
              hasChangedScore(initial.ranked, changed.ranked),
              meter.snapshot().ranks == baseline.ranks + 1,
              movies.movies.first(where: { $0.id == target })?.ratings
                .first(where: { $0.reviewerId == member.id })?.fazitScore == 1 else { throw Failure.mutation }

        let original = Set(ids)
        guard let row = model.discoveryRows.first, let first = row.shelf.results.first,
              let context = feedback.context else { throw Failure.action }
        let item = MovieSearchDiscoveryItem(first, row: row, club: model.clubCards)
        guard model.acceptsCard(item, action: .hide, context: collection.actionContext) else { throw Failure.action }
        let hide = meter.mark()
        guard await feedback.hide(movieID: first.id, title: first.title, context: context) != nil
        else { throw Failure.mutation }
        // The binding can have already scheduled this exact projection.
        // projectClub coalesces the pending job or uses its published value.
        model.projectClub()
        await model.club.task?.value
        meter.record("hideMS", since: hide)
        let end = meter.snapshot()
        try validatePublication()
        let replacements = Set(ids).subtracting(original)
        guard !ids.contains(first.id), replacements.count == 1,
              feedback.entries.map(\.movieID) == [first.id],
              initial.ranked.unfilteredResponse == model.club.displayed?.ranked.unfilteredResponse
        else { throw Failure.replacement }
        guard baseline.subscriptions == end.subscriptions, end.seeds == baseline.seeds,
              end.diskHits == baseline.diskHits, end.ranks == baseline.ranks + 2 else { throw Failure.counts }
        return [
            "ratingChangeMS": try end.duration("ratingChangeMS"), "hideMS": try end.duration("hideMS"),
            "localSourceCalls": Double(end.seeds.count - baseline.seeds.count),
            "localRankRuns": end.ranks - baseline.ranks, "replenished": Double(replacements.count)
        ]
    }

    /// The order can remain stable. Require a changed numeric score for
    /// the same result rather than treating elapsed time as proof of work.
    private func hasChangedScore(_ before: MovieDiscoveryShelfValue, _ after: MovieDiscoveryShelfValue) -> Bool {
        guard let old = before.rankedRecommendations, let new = after.rankedRecommendations else { return false }
        return old.contains { candidate in
            guard let first = candidate.score,
                  let next = new.first(where: { $0.result.id == candidate.result.id })?.score else { return false }
            return abs(first - next) > 1e-12
        }
    }
}

private nonisolated extension DiscoveryMeasurementMeter.Snapshot {
    func duration(_ key: String) throws -> Double {
        guard let value = readings[key], value.isFinite, value > 0 else {
            throw DiscoveryMeasurementRun.Failure.timing
        }
        return value
    }
}
#endif
