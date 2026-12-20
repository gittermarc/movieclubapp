#if DEBUG && targetEnvironment(simulator)
import Foundation

extension YearReviewMeasurementRun {
    /// A full 2029 count is different from the comparison cut off on 18 October.
    /// The same single text-only contribution moves with the corrected film.
    func checkPublication(_ model: YearInReviewModel, after step: Step) throws {
        try requireIsolated()
        let shifted = step == .correction ? 1 : 0
        let current = (small ? 64 : 233) - shifted
        let previous = (small ? 0 : 292) + shifted
        let previousToDate = (small ? 0 : 233) + shifted
        let year = step == .previous ? 2029 : 2030
        let years = (small ? 1 + shifted : (request.count == 1_000 ? 3 : 12))
        guard let facts = meter.facts, let page = model.snapshot,
              facts.watched == movies.movies.count, facts.dated == request.count * 16 / 25,
              facts.future == 0, facts.current == current, facts.previous == previous,
              facts.years == years, page.years == (0..<years).map({ 2030 - $0 }),
              page.currentYear == 2030, page.currentMonth == 10, page.currentDay == 18,
              page.report.libraryRevision == movies.libraryRevision,
              (originalRevision == movies.libraryRevision) == (shifted == 0),
              page.report.year == year, page.report.totals.filmCount == (year == 2030 ? current : previous),
              page.report.genres.coveredFilmCount == 0, page.report.genres.frequencies.isEmpty,
              page.report.undatedClubFilmCount == facts.watched - facts.dated,
              let comparison = page.comparison, comparison.selected.filmCount == page.report.totals.filmCount
        else { throw Failure.publication }
        if year == 2030 {
            guard comparison.previous.filmCount == previousToDate,
                  page.report.totals.contributionCount == (small ? 186 : 693) - shifted,
                  page.report.totals.numericCount == (small ? 150 : 560)
            else { throw Failure.counts }
        }

        let reading = meter.reading
        let clubRuns = small || step == .club ? 1 : (step == .previous ? 2 : 3)
        guard reading.clubRuns == clubRuns + shifted, reading.indexBuilds == 1 + shifted,
              reading.renderRuns == ((step == .card || step == .correction) ? 1 : 0)
        else { throw Failure.counts }

        switch step {
        case .club, .previous, .back:
            guard model.perspective == .club, model.personal == nil,
                  reading.personalRuns == 0 else { throw Failure.counts }
        case .personal, .member, .card, .correction:
            try checkMember(model, step: step, shifted: shifted)
        }

        if step == .club {
            guard let duration = meter.indexMS, duration > 0 else { throw Failure.configuration }
            metrics["indexMS"] = duration
            metrics["watched"] = Double(facts.watched)
            metrics["backlog"] = Double(movies.backlogMovies.count)
            metrics["dated"] = Double(facts.dated)
            metrics["members"] = Double(page.report.memberCount)
            metrics["current"] = Double(facts.current)
            metrics["previous"] = Double(facts.previous)
            metrics["genreCoverage"] = Double(page.report.genres.coveredFilmCount)
            metrics["years"] = Double(facts.years)
        } else if step == .correction {
            metrics["correctedCurrent"] = Double(facts.current)
            metrics["correctedPrevious"] = Double(facts.previous)
        }
    }

    private func checkMember(_ model: YearInReviewModel, step: Step, shifted: Int) throws {
        let first = step == .personal
        let member = PerformanceCollection.members[first ? 0 : 1]
        let films = small ? 32 : 116
        let numbers = first ? films : (small ? 22 : 82)
        guard let mine = model.personal, model.perspective == .personal,
              model.profile?.id == member.id, mine.report.memberID == member.id,
              mine.report.libraryRevision == movies.libraryRevision,
              mine.report.filmCount == films - shifted, mine.report.numericCount == numbers,
              mine.report.genres.coveredFilmCount == 0,
              mine.comparison?.selected.filmCount == films - shifted,
              meter.reading.personalRuns == (first ? 1 : 2 + shifted)
        else { throw Failure.publication }
        if step != .card {
            let key = shifted == 1 ? "correctedMember" : step.rawValue
            metrics[key] = Double(mine.report.filmCount)
        }
    }
}
#endif
