import CloudKit
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightFilmPollPublicationTests {
    @Test func acceptedPublicationKeepsItsOriginalFilmBaselineAfterAnIndependentTargetEdit() async throws {
        let event = CompletionTestData.event()
        let movies = FilmPollTestSupport.movies(groupID: event.groupId)
        let create = try FilmPollTestSupport.command(event: event, movies: movies)
        let poll = try FilmPollTestSupport.poll(create)
        let receipt = try FilmPollTestSupport.record(create, actor: event.proposerUserId)
        let access = PollCloudRecordAccess()
        var changed = event
        changed.suggestedMovie = MovieNightMovieRef(movie: movies[1])
        changed.updatedAt = PollTestSupport.now
        try FilmPollTestSupport.install(changed, in: access)
        try await MovieNightPollCloudWriter(access: access).save([receipt],
            zoneID: nil, parent: nil, isCurrent: { true })
        let pollID = CKRecord.ID(recordName: MovieNightPollIdentity.pollRecordName(
            groupID: event.groupId, pollID: poll.id))
        let record = try #require(access.records[pollID])
        let uploaded = try MovieNightPollRecordCodec.poll(record, groupID: event.groupId)
        let content = try uploaded.filmContent()
        #expect(uploaded == poll)
        #expect(content.originalSuggestedMovie == event.suggestedMovie)
        let eventRecord = try #require(access.records[CKRecord.ID(recordName: event.id.uuidString)])
        let actualEvent = try MovieNightPlanningRecordCodec.event(eventRecord, groupID: event.groupId)
        #expect(actualEvent == changed)
        #expect(access.saveCount == 1)
    }

    @Test func competingPublicationsForOneEventRetainSeparateIdentitiesAndCannotSelectAnEventFilm() async throws {
        try await withPlanningFixture { f in
            let first = try await FilmPollTestSupport.seed(f)
            let secondCreate = try FilmPollTestSupport.command(event: f.event, movies: f.movies.backlogMovies)
            let second = try FilmPollTestSupport.poll(secondCreate)
            let accepted = await f.nights.performPoll(secondCreate, authority: f.planningAuthority(), now: PollTestSupport.now)
            #expect(accepted == .confirmed(secondCreate.id))
            let saved = try await f.local.loadConfirmed()
            let values = saved.pollsByGroup[f.group] ?? []
            let expectedPollIDs: Set<UUID> = [first.id, second.id]
            #expect(values.count == 2)
            #expect(Set(values.map(\.id)) == expectedPollIDs)
            #expect(first.resultEventID == f.event.id)
            #expect(second.resultEventID == f.event.id)
            #expect(saved.eventsByGroup[f.group] == [f.event])
            #expect(saved.pollFinalizations.isEmpty)
            let firstContent = try first.filmContent()
            let secondContent = try second.filmContent()
            #expect(firstContent.eventID == secondContent.eventID)
            #expect(firstContent.options != secondContent.options)
        }
    }
}
