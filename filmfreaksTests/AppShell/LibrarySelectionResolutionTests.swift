import Foundation
import Testing
@testable import filmfreaks

struct LibrarySelectionResolutionTests {
    @Test func selectionResolvesTheCurrentMovieAfterUpdatesAndListMoves() {
        let context = MovieRatingWriteContext(groupId: "A", activationID: UUID())
        let movieID = UUID()
        let selection = AppMovieSelection(movieID: movieID, context: context)
        let movie = Movie(id: movieID, title: "Aktueller Titel", year: "2026")
        let backlog = MovieLibrarySelectionResolver.resolve(
            selection, context: context, watchedMovies: [], backlogMovies: [movie]
        )
        #expect(backlog?.movie.title == "Aktueller Titel")
        #expect(backlog?.isBacklog == true)

        var updated = movie
        updated.title = "Bearbeiteter Titel"
        let watched = MovieLibrarySelectionResolver.resolve(
            selection, context: context, watchedMovies: [updated], backlogMovies: []
        )
        #expect(watched?.movie.title == "Bearbeiteter Titel")
        #expect(watched?.isBacklog == false)
    }

    @Test func removedMoviesDoNotFallBackToAnOldSnapshot() {
        let context = MovieRatingWriteContext(groupId: "A", activationID: UUID())
        let selection = AppMovieSelection(movieID: UUID(), context: context)
        let result = MovieLibrarySelectionResolver.resolve(
            selection, context: context, watchedMovies: [], backlogMovies: []
        )
        #expect(result == nil)
    }

    @Test func sameMovieIDCannotReviveASelectionAfterAGroupRoundTrip() {
        let original = MovieRatingWriteContext(groupId: "A", activationID: UUID())
        let groupB = MovieRatingWriteContext(groupId: "B", activationID: UUID())
        let reactivatedA = MovieRatingWriteContext(groupId: "A", activationID: UUID())
        let movie = Movie(title: "Film", year: "2026")
        let selection = AppMovieSelection(movieID: movie.id, context: original)
        for context in [groupB, reactivatedA] {
            let result = MovieLibrarySelectionResolver.resolve(
                selection, context: context, watchedMovies: [movie], backlogMovies: []
            )
            #expect(result == nil)
        }
    }
}
