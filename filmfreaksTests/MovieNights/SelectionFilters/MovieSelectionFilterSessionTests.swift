import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieSelectionFilterSessionTests {
    @Test func largeDeterministicPoolKeepsDomainValuesAndUnselectedUnknowns() async {
        let probe = MovieSelectionFilterTestProbe()
        let session = MovieSelectionFilterSession(reader: MovieSelectionCacheReader { await probe.read($0) })
        let movies = (1...2000).map { index in
            Movie(id: UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", index))!,
                  title: "Film \(index)", year: "2026", genreIds: index.isMultiple(of: 2) ? [18] : nil)
        }
        let original = movies
        let context = MovieSelectionFilterContext(context: .init(groupId: "club", activationID: UUID()), memberID: UUID())
        session.update(movies: movies, context: context)
        await session.waitForPendingCacheReads()
        #expect(session.poolIDs.count == 2000)
        session.state.genreIDs = [18]
        #expect(session.poolIDs.count == 1000)
        #expect(session.unknownIDs.count == 1000)
        let revision = session.revision
        session.update(movies: movies, context: context)
        #expect(session.revision == revision)
        session.state.includeUnknown = true
        #expect(session.poolIDs.count == 2000)
        #expect(movies == original)
        #expect(await probe.readIDs.isEmpty)
        #expect(await probe.networkCalls == 0)
    }

    @Test func cacheKeysAreReusedAndPreservedRefsRemainUnknown() async {
        let probe = MovieSelectionFilterTestProbe()
        let session = MovieSelectionFilterSession(reader: MovieSelectionCacheReader { await probe.read($0) })
        let movies = (1...80).map { Movie(title: "\($0)", year: "2026", tmdbId: $0) }
        let missingRef = UUID()
        let allIDs = Set(movies.map(\.id)).union([missingRef])
        let context = MovieSelectionFilterContext(context: .init(groupId: "club", activationID: UUID()))
        session.update(movies: movies, context: context, candidateIDs: allIDs)
        await session.waitForPendingCacheReads()
        #expect(await probe.readIDs.isEmpty)
        session.state.maximumRuntimeMinutes = 120
        await session.waitForPendingCacheReads()
        #expect(await probe.readIDs.count == 80)
        #expect(session.poolIDs.count == 80)
        #expect(session.unknownIDs == [missingRef])
        session.state.includeUnknown = true
        #expect(session.poolIDs == allIDs)
        session.update(movies: Array(movies.reversed()), context: context, candidateIDs: allIDs)
        await session.waitForPendingCacheReads()
        #expect(await probe.readIDs.count == 80)
        #expect(await probe.networkCalls == 0)
    }

    @Test func cancelledOldActivationCannotPublishAfterProfileRoundTrip() async {
        let probe = MovieSelectionFilterTestProbe(held: true)
        let reader = MovieSelectionCacheReader { await probe.read($0) }
        let session = MovieSelectionFilterSession(reader: reader)
        let movie = Movie(title: "Held", year: "2026", tmdbId: 42)
        let a = MovieSelectionFilterContext(context: .init(groupId: "club", activationID: UUID()), memberID: UUID(), profileActivationID: UUID())
        let b = MovieSelectionFilterContext(context: a.context, memberID: UUID(), profileActivationID: UUID())
        session.update(movies: [movie], context: a)
        session.state.maximumRuntimeMinutes = 90
        await probe.waitUntilStarted()
        let activation = session.activationRevision
        session.stop()
        session.update(movies: [], context: b)
        session.stop()
        let restoredA = MovieSelectionFilterContext(context: a.context, memberID: a.memberID, profileActivationID: UUID())
        session.update(movies: [], context: restoredA)
        await probe.release()
        await session.waitForPendingCacheReads()
        #expect(session.activationRevision != activation)
        #expect(session.state == MovieSelectionFilterState())
        #expect(session.factsByID.isEmpty)
        #expect(session.poolIDs.isEmpty)
        session.update(movies: [movie], context: restoredA)
        session.state.maximumRuntimeMinutes = 120
        await session.waitForPendingCacheReads()
        #expect(session.factsByID[movie.id]?.runtimeMinutes == 120)
        #expect(await probe.readIDs == [42])
        #expect(await probe.networkCalls == 0)
    }
}
