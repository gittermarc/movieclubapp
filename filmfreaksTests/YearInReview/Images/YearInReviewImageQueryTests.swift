import Foundation
import Testing
@testable import filmfreaks

struct YearInReviewImageQueryTests {
    private typealias Club = YearInReviewHistory

    @Test func bothActivationsAndTheLibraryRevisionMustMatch() throws {
        let current = try Club.source()
        let index = current.index(calendar: Club.calendar)
        let otherMovie = MovieRatingWriteContext(groupId: Club.group, activationID: Club.id(74))
        let movie = MovieTasteScope(context: otherMovie, memberActivationID: current.scope.memberActivationID)
        let roster = MovieTasteScope(context: current.scope.context, memberActivationID: Club.id(75))
        for (scope, revision) in [(movie, current.libraryRevision), (roster, current.libraryRevision),
                                  (current.scope, current.libraryRevision + 1)] {
            let source = try #require(YearInReviewSource(
                scope: scope, memberGroupID: Club.group, libraryRevision: revision,
                watched: Club.watched, backlog: [], members: Club.members
            ))
            #expect(source.imageCatalog(for: index) == nil)
        }
    }

    @Test func noPartialSelectionEscapesCancellation() throws {
        let index = try Club.source().index(calendar: Club.calendar)
        let query = YearInReviewImageQuery(filmIDs: Set(Club.watched.map(\.id)), year: 2026,
                                           perspective: .club, memberID: nil, month: 3)
        var steps = 0
        do {
            _ = try query.allowed(in: index) {
                steps += 1
                if steps == 3 { throw CancellationError() }
            }
            Issue.record("An interrupted scene cannot return a partial set of IDs.")
        } catch is CancellationError {
            #expect(steps == 3)
        }
    }

    @Test func firstValidRequestStartsOnePassAcrossCancellationYearAndProfileChanges() async throws {
        let source = try Club.source()
        let index = source.index(calendar: Club.calendar)
        let catalog = try #require(source.imageCatalog(for: index))
        let visits = TestEventCounter()
        let probe: @Sendable () throws -> Void = { visits.increment() }
        let empty = try await catalog.evidence(for: [Club.id(16)], year: 2026,
                                               perspective: .club, didVisit: probe)
        #expect(empty.isEmpty)
        #expect(visits.value == 0)
        let all = Set(Club.watched.map(\.id))
        do {
            _ = try await catalog.evidence(for: all, year: 2026, perspective: .club) {
                visits.increment()
                if visits.value == 3 { throw CancellationError() }
            }
            Issue.record("No scene can observe incomplete evidence.")
        } catch is CancellationError {
            #expect(visits.value == 3)
        }

        async let march = catalog.evidence(for: all, year: 2026, perspective: .personal,
                                           memberID: Club.a.id, month: 3, didVisit: probe)
        async let december = catalog.evidence(for: all, year: 2025, perspective: .club,
                                              month: 12, didVisit: probe)
        let (current, previous) = try await (march, december)
        #expect(Set(current.keys) == [Club.id(12), Club.id(13), Club.id(14)])
        #expect(Set(previous.keys) == [Club.id(24)])
        let other = try await catalog.evidence(for: all, year: 2026, perspective: .personal,
                                               memberID: Club.b.id, didVisit: probe)
        #expect(Set(other.keys) == [Club.id(11), Club.id(12), Club.id(13)])
        #expect(visits.value == Club.watched.count)
    }
}
