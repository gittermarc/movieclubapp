import Foundation

nonisolated struct YearInReviewWork: Sendable {
    let index: @Sendable (YearInReviewSource, YearInReviewCalendar) async -> YearInReviewIndex?
    let report: @Sendable (YearInReviewIndex, Int) async -> YearInReviewClubReport?
    var personal: @Sendable (YearInReviewIndex, Int, UUID) async -> YearInReviewPersonalReport? = { index, year, id in
        try? YearInReviewPersonalCalculator.calculate(index: index, year: year, memberID: id,
                                                      checkpoint: { try Task.checkCancellation() })
    }

    static let local = Self(
        index: { source, calendar in
            try? source.index(calendar: calendar, checkpoint: { try Task.checkCancellation() })
        },
        report: { index, year in
            try? YearInReviewClubCalculator.calculate(index: index, year: year, period: .selected,
                                                       checkpoint: { try Task.checkCancellation() })
        }
    )
}

nonisolated struct YearInReviewResult: Sendable {
    let index: YearInReviewIndex
    let snapshot: YearInReviewSnapshot
    let directory: YearInReviewDirectory
    let filmCalendar: YearInReviewFilmCalendar
    let clubScenes: YearInReviewClubScenes
}

/// The detached job owns no store, observer, view or window.
nonisolated struct YearInReviewJob: Sendable {
    let source: YearInReviewSource
    let moment: YearInReviewMoment
    let cached: YearInReviewIndex?
    let explicitYear: Int?
    let fallbackFromYear: Int?
    let work: YearInReviewWork

    func run() async -> YearInReviewResult? {
        let task = Task.detached(priority: .userInitiated) { await compute() }
        return await withTaskCancellationHandler {
            await task.value
        } onCancel: {
            task.cancel()
        }
    }

    private func compute() async -> YearInReviewResult? {
        guard !Task.isCancelled else { return nil }
        let index: YearInReviewIndex
        if let cached {
            index = cached
        } else {
            guard let fresh = await work.index(source, moment.calendar),
                  fresh.calendar == moment.calendar else { return nil }
            index = fresh
        }
        guard !Task.isCancelled, index.scope == source.scope,
              index.libraryRevision == source.libraryRevision else { return nil }
        let current = moment.calendar.currentYear
        let choice = explicitYear ?? current
        let unavailable = index.years[choice] == nil
        let year = unavailable ? current : choice
        guard let report = await work.report(index, year), !Task.isCancelled,
              report.year == year, report.period == .selected, report.scope == source.scope,
              report.libraryRevision == source.libraryRevision,
              report.range == moment.calendar.periods(for: year)?.selected,
              let comparison = try? YearInReviewComparisonCalculator.calculate(
                  index: index, club: report, checkpoint: { try Task.checkCancellation() }
              ),
              let filmCalendar = try? YearInReviewFilmCalendar.make(
                  index: index, club: report, checkpoint: { try Task.checkCancellation() }
              ),
              let clubScenes = try? YearInReviewClubScenes.make(
                  index: index, report: report, calendar: filmCalendar, source: source,
                  checkpoint: { try Task.checkCancellation() }
              ), !Task.isCancelled else { return nil }

        var titles: [UUID: String] = [:]
        for example in report.bestRated.examples + report.mostDivisive.examples {
            titles[example.filmID] = index.films[example.filmID]?.title
        }
        // A later correction can restore the missing year. Keep the current
        // selection, but retire the explanation as soon as it ceases to apply.
        let previousNotice = fallbackFromYear.flatMap { index.years[$0] == nil ? $0 : nil }
        let snapshot = YearInReviewSnapshot(
            report: report, years: index.availableYears, currentYear: current,
            currentMonth: moment.calendar.currentMonth, currentDay: moment.day.number,
            fallbackFromYear: unavailable ? choice : previousNotice,
            leadingMemberName: source.leadingMemberName(for: report), filmTitles: titles,
            comparison: comparison
        )
        return YearInReviewResult(index: index, snapshot: snapshot, directory: source.directory,
                                  filmCalendar: filmCalendar, clubScenes: clubScenes)
    }
}
