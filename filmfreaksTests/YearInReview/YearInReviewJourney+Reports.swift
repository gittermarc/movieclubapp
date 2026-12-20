#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
extension YearInReviewJourney {
    /// Hand-counted for movie 93. The two 2023 films and the undated movie
    /// are controls and never belong to either selected year.
    nonisolated enum Stage: Equatable, Sendable {
        case backlog, unrated, text, score, corrected

        var year: Int { self == .corrected ? 2027 : 2026 }
        var month: Int { self == .corrected ? 1 : 12 }
        var films: Int { self == .backlog ? 0 : 1 }
        var authored: Int { self == .text || self == .score ? 1 : 0 }
        var numbers: Int { self == .score ? 1 : 0 }
        var average: Double? { self == .score ? 8 : nil }

        var totals: YearInReviewTotals {
            YearInReviewTotals(filmCount: films, filmsWithContributions: authored,
                contributionCount: authored, numericCount: numbers,
                activeMemberCount: authored, scoreSum: average ?? 0)
        }
    }

    func check(_ stage: Stage, share: YearInReviewPerspective? = nil) async throws {
        await f.nights.flushPendingPersistence()
        let before = try YearInReviewJourneyState(f)
        try await review(stage, share: share, before: before)
        try before.verify("Rückblick geschlossen")
        #expect(transport.sent.isEmpty && f.movieTransport.batches.isEmpty && f.nightTransport.batches == 0)
        #expect(source.details.isEmpty && source.pages.isEmpty && source.plans.isEmpty)
    }

    private func review(_ stage: Stage, share: YearInReviewPerspective?,
                        before: YearInReviewJourneyState) async throws {
        let zone = try #require(TimeZone(secondsFromGMT: 0))
        let moment = YearInReviewMoment(now: f.now, timeZone: zone, locale: Locale(identifier: "de_DE"))
        let context = f.movies.ratingWriteContext
        let opening = YearInReviewOpening(id: UUID(), context: context)
        defer { opening.close() }
        let started = opening.start(movies: f.movies, users: f.users, clock: YearInReviewClock { moment })
        let model = try #require(started)
        let current = try await model.finishedSnapshot()
        let years = try verifyMembership(stage, moment: moment)
        #expect(current.years == years && current.report.year == years.first)
        #expect(current.comparison?.previous.filmCount == 0)
        if current.report.year != stage.year {
            // On 2 January neither the new rating nor last December's film belongs to 2027.
            try #require(current.report.year == 2027 && current.report.totals.filmCount == 0)
            model.select(year: stage.year, generation: model.generation)
        }
        let club = try await model.finishedSnapshot()
        let report = club.report
        #expect(report.year == stage.year && report.memberCount == 2 && report.undatedClubFilmCount == 1)
        #expect(report.totals == stage.totals && report.totals.average == stage.average)
        #expect(report.months.first { $0.month == stage.month }?.totals == stage.totals)
        #expect(report.numericFilmCount == stage.numbers && report.numericMemberCount == stage.numbers)
        #expect(report.bestRated.count == 0 && report.mostDivisive.count == 0)
        #expect(report.mostContributions.examples.first?.id == (stage.authored == 1 ? f.member.id : nil))
        #expect(club.leadingMemberName == nil)
        #expect(club.comparison?.selected.filmCount == stage.films)
        #expect(model.canOpenCard == (stage.films == 1))
        try before.verify("Unser Jahr")
        if share == .club { try await checkCard(model, before: before) }

        let personal = try await model.openPersonalYear()
        let mine = personal.report
        #expect(mine.year == stage.year && mine.memberID == f.member.id)
        #expect(mine.filmCount == stage.authored && mine.numericCount == stage.numbers)
        #expect(mine.average == stage.average)
        #expect(mine.bestRated.examples.first?.filmID == (stage == .score ? f.backlog.id : nil))
        #expect(personal.comparison?.selected.filmCount == stage.authored)
        #expect(model.canOpenCard == (stage.authored == 1))
        try before.verify("Mein Jahr")
        if share == .personal { try await checkCard(model, before: before) }
    }

    private func verifyMembership(_ stage: Stage, moment: YearInReviewMoment) throws -> [Int] {
        let captured = YearInReviewSource.capture(movies: f.movies, users: f.users,
            expected: f.movies.ratingWriteContext, memberActivationID: f.users.groupActivationID)
        let published = try #require(captured)
        let index = published.index(calendar: moment.calendar)
        let id = f.backlog.id
        #expect(f.movies.backlogMovies.filter { $0.id == id }.count == 1 - stage.films)
        let watched = f.movies.movies.filter { $0.id == id }
        #expect(watched.count == stage.films)
        if stage != .backlog {
            #expect(watched.first?.watchedDate == (stage == .corrected ? correction : screening))
            #expect(watched.first?.ratings.count == stage.authored)
        }
        #expect(index.undatedFilmIDs == Set([f.watched.id]) && index.futureFilmIDs.isEmpty)
        #expect(index.years[2023]?.filmIDs.count == 2)
        let selected = try #require(index.years[stage.year])
        let ids: Set<UUID> = stage == .backlog ? [] : [id]
        #expect(selected.filmIDs == ids)
        #expect(selected.byMember[f.namesake.id] == nil)
        #expect(selected.byMember[f.member.id] == (stage.authored == 1 ? Set([id]) : nil))
        if moment.calendar.currentYear == 2026 { return [2026, 2023] }
        return stage == .corrected ? [2027, 2023] : [2027, 2026, 2023]
    }
}
#endif
