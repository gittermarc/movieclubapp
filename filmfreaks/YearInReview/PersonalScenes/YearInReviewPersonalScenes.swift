import Foundation

nonisolated struct YearInReviewTwin: Equatable, Sendable {
    let name: String?
    let peer: YearInReviewPersonalPeer
}

nonisolated struct YearInReviewPersonalAward: Equatable, Sendable {
    let film: YearInReviewPosterFilm
    let score: YearInReviewPersonalScore
}

/// A bounded selection from the current personal report. No new ranks,
/// individual peer votes, rating IDs or comments belong in this projection.
nonisolated struct YearInReviewPersonalScenes: Equatable, Sendable {
    let gaps: [YearInReviewMemoryGap]
    let gapCount: Int
    let twins: [YearInReviewTwin]
    let twinCount: Int
    let awards: [YearInReviewPersonalAward]
    let awardCount: Int

    func choices(solutionIndex: Int) -> [Int] {
        gaps.first?.choices(solutionIndex: solutionIndex) ?? []
    }

    /// Only after revealing a memory may the owner request its gap evidence.
    func visible(in scene: YearInReviewStoryScene) -> Self? {
        switch scene {
        case .memory where gapCount > 0:
            Self(gaps: gaps, gapCount: gapCount, twins: [], twinCount: 0, awards: [], awardCount: 0)
        case .twin where twinCount > 0:
            Self(gaps: [], gapCount: 0, twins: twins, twinCount: twinCount, awards: [], awardCount: 0)
        case .personalAward where awardCount > 0:
            Self(gaps: [], gapCount: 0, twins: [], twinCount: 0, awards: awards, awardCount: awardCount)
        default:
            nil
        }
    }

    static func make(
        index: YearInReviewIndex, snapshot: YearInReviewPersonalSnapshot,
        calendar: YearInReviewFilmCalendar, checkpoint: () throws -> Void
    ) rethrows -> Self? {
        try checkpoint()
        let report = snapshot.report
        guard report.period == .selected, report.scope == index.scope,
              report.libraryRevision == index.libraryRevision, index.memberIDs.contains(report.memberID),
              let year = index.selection(for: report.year), year.periods.selected == report.range,
              let posters = try calendar.personalPosters(
                  index: index, slice: year.selected, snapshot: snapshot, checkpoint: checkpoint
              ) else { return nil }

        // With only one number the award is the entire score story.
        let gapCount = report.numericCount > 1 ? report.largestGap.count : 0
        var gaps: [YearInReviewMemoryGap] = []
        if gapCount > 0 {
            for gap in report.largestGap.examples {
                try checkpoint()
                guard let film = posters[gap.filmID],
                      let own = index.films[film.id]?.contributions[report.memberID],
                      own.source != .unscored, own.value == gap.value, gap.otherCount > 0,
                      abs(gap.difference) > YearInReviewClubRules.tolerance else { return nil }
                gaps.append(YearInReviewMemoryGap(film: film, gap: gap, source: own.source))
            }
            // Ask about one eligible example. All tied results retain their evidence.
            if let position = gaps.firstIndex(where: { $0.verdict != nil }), position > 0 {
                let question = gaps.remove(at: position)
                gaps.insert(question, at: 0)
            }
        }

        var twins: [YearInReviewTwin] = []
        guard report.eligiblePeerCount >= report.mostSimilar.count else { return nil }
        for peer in report.mostSimilar.examples {
            try checkpoint()
            guard peer.memberID != report.memberID, index.memberIDs.contains(peer.memberID),
                  peer.sharedFilmCount >= YearInReviewPersonalRules.minimumSharedFilms,
                  peer.sharedFilmCount <= report.numericCount, peer.averageDifference >= 0,
                  peer.averageDifference - YearInReviewPersonalRules.maximumAverageDifference
                    <= YearInReviewClubRules.tolerance else { return nil }
            twins.append(YearInReviewTwin(name: snapshot.peerNames[peer.memberID], peer: peer))
        }

        var awards: [YearInReviewPersonalAward] = []
        for score in report.bestRated.examples {
            try checkpoint()
            guard let film = posters[score.filmID],
                  let own = index.films[film.id]?.contributions[report.memberID],
                  own.source != .unscored, own.source == score.source, own.value == score.value else { return nil }
            awards.append(YearInReviewPersonalAward(film: film, score: score))
        }
        try checkpoint()
        let limit = YearInReviewClubRules.exampleLimit
        guard gaps.count == min(limit, gapCount),
              twins.count == min(limit, report.mostSimilar.count),
              awards.count == min(limit, report.bestRated.count) else { return nil }
        return Self(gaps: gaps, gapCount: gapCount, twins: twins, twinCount: report.mostSimilar.count,
                    awards: awards, awardCount: report.bestRated.count)
    }
}
