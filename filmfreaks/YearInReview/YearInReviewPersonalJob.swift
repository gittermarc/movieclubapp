import Foundation

nonisolated struct YearInReviewPersonalResult: Sendable {
    let activationID: UUID
    let snapshot: YearInReviewPersonalSnapshot
    let filmCalendar: YearInReviewFilmCalendar
    let scenes: YearInReviewPersonalScenes
    let credits: YearInReviewCredits
}

/// A profile can be retired independently of an in-flight shared projection.
nonisolated struct YearInReviewPersonalJob: Sendable {
    let index: YearInReviewIndex
    let directory: YearInReviewDirectory
    let year: Int
    let memberID: UUID
    let activationID: UUID
    let generation: UUID
    let work: YearInReviewWork

    func run() async -> YearInReviewPersonalSnapshot? {
        let result = await runWithCalendar()
        return result?.snapshot
    }

    func runWithCalendar() async -> YearInReviewPersonalResult? {
        let worker = Task.detached(priority: .userInitiated) { await compute() }
        return await withTaskCancellationHandler {
            await worker.value
        } onCancel: {
            worker.cancel()
        }
    }

    private func compute() async -> YearInReviewPersonalResult? {
        guard !Task.isCancelled, index.memberIDs.contains(memberID),
              let report = await work.personal(index, year, memberID), !Task.isCancelled,
              report.memberID == memberID, report.year == year, report.period == .selected,
              report.scope == index.scope, report.libraryRevision == index.libraryRevision,
              report.range == index.calendar.periods(for: year)?.selected,
              let comparison = try? YearInReviewComparisonCalculator.calculate(
                  index: index, personal: report, checkpoint: { try Task.checkCancellation() }
              ),
              let filmCalendar = try? YearInReviewFilmCalendar.make(
                  index: index, personal: report, checkpoint: { try Task.checkCancellation() }
              ), !Task.isCancelled else { return nil }
        var titles: [UUID: String] = [:]
        for id in report.filmIDs { titles[id] = index.films[id]?.title }
        var peers: [UUID: String] = [:]
        for id in report.peerIDs where id != memberID { peers[id] = directory.uniqueNames[id] }
        let snapshot = YearInReviewPersonalSnapshot(report: report, filmTitles: titles, peerNames: peers,
                                                    comparison: comparison)
        guard let scenes = try? YearInReviewPersonalScenes.make(
            index: index, snapshot: snapshot, calendar: filmCalendar,
            checkpoint: { try Task.checkCancellation() }
        ), let credits = try? YearInReviewCredits.make(
            index: index, report: report, calendar: filmCalendar,
            checkpoint: { try Task.checkCancellation() }
        ), !Task.isCancelled else { return nil }
        return YearInReviewPersonalResult(activationID: activationID, snapshot: snapshot,
                                          filmCalendar: filmCalendar, scenes: scenes, credits: credits)
    }
}
