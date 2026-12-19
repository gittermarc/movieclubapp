#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

/// Count the real projections. The optional gate deliberately returns the first
/// personal result even when a selection change cancelled the waiting task.
@MainActor
struct YearInReviewProfileProbe {
    let shared = YearInReviewBuildProbe()
    let personal = TestEventCounter()

    func work(holding gate: SnapshotBuildTestGate? = nil) -> YearInReviewWork {
        let club = shared.work()
        let count = personal
        return YearInReviewWork(index: club.index, report: club.report, personal: { index, year, memberID in
            count.increment()
            let report = YearInReviewPersonalCalculator.calculate(index: index, year: year, memberID: memberID)
            await gate?.holdFirstBuild()
            return report
        })
    }
}

@MainActor
extension YearInReviewModel {
    @discardableResult
    func openPersonalYear() async throws -> YearInReviewPersonalSnapshot {
        select(perspective: .personal, generation: generation)
        let page = try await finishedSnapshot()
        let result = try #require(personal)
        #expect(perspective == .personal)
        #expect(result.report.memberID == profile?.id)
        #expect(result.report.year == page.report.year)
        #expect(result.report.scope == page.report.scope)
        #expect(result.report.libraryRevision == page.report.libraryRevision)
        return result
    }
}
#endif
