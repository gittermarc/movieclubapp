import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct FilmPollTargetRuleTests {
    @Test func dateNoteAndOtherMovieChangesKeepFilmFavoritesWhileCancelAndCompletionBlockNewActions() throws {
        let event = FilmPollModelSupport.event()
        let poll = try FilmPollModelSupport.poll(event: event)
        let content = try poll.filmContent()
        let ballot = try FilmPollModelSupport.ballot(poll: poll, favorites: [content.options[0].id])
        var changed = event
        changed.proposedStart = event.proposedStart.addingTimeInterval(86_400)
        changed.note = "Neue Information"
        changed.suggestedMovie = content.options[1].movieRef
        try content.validateTarget(changed, creatorID: poll.creatorID, creating: false)
        #expect(try ballot.filmContent(for: poll).favoriteOptionIDs == [content.options[0].id])
        #expect(throws: MovieNightPollError.conflict) {
            try content.validateTarget(changed, creatorID: poll.creatorID, creating: true)
        }
        var cancelled = changed
        cancelled.status = .cancelled
        #expect(throws: MovieNightPollError.conflict) {
            try content.validateTarget(cancelled, creatorID: poll.creatorID, creating: false)
        }
        var quarantined = changed
        quarantined.completionPayload = .init(cloudString: "{\"schemaVersion\":99,\"future\":true}")
        #expect(throws: MovieNightPollError.conflict) {
            try content.validateTarget(quarantined, creatorID: poll.creatorID, creating: false)
        }
        #expect(try poll.status() == .open)
        #expect(try ballot.filmContent(for: poll).favoriteOptionIDs == [content.options[0].id])
        #expect(throws: MovieNightPollError.permissionDenied) {
            try content.validateTarget(event, creatorID: FilmPollModelSupport.member, creating: true)
        }
    }
}
