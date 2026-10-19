import Foundation
import Testing
internal import SwiftUI
@testable import filmfreaks

@MainActor
struct AppMovieNavigationTests {
    @Test func nativeReturnToCollectionSurvivesPublicationsAndTabRoundTrips() throws {
        let (state, context) = makeState()
        let movieID = UUID()
        state.apply(.movie(movieID), context: context)
        let selection = try #require(state.movieSelection)
        let binding = state.movieCompactColumnBinding(context: context)

        binding.wrappedValue = .sidebar

        #expect(state.isMovieCollectionPresented)
        #expect(state.movieSelection == selection)
        #expect(state.moviesPath.count == 1)
        for _ in 0..<5 {
            state.feedbackMessage = "A separate publication must not reopen a retained film."
            for tab in AppTab.allCases { state.selectedTab = tab }
            state.selectedTab = .movies
            #expect(state.movieCompactColumnBinding(context: context).wrappedValue == .sidebar)
            #expect(state.isMovieCollectionPresented)
            #expect(state.movieSelection == selection)
            #expect(state.pendingIntent == nil)
            #expect(state.presentation == nil)
        }
    }

    @Test func explicitReopeningOfTheSameFilmPresentsDetailWithoutChangingSelection() throws {
        let (state, context) = makeState()
        let movieID = UUID()
        state.apply(.movie(movieID), context: context)
        let selection = try #require(state.movieSelection)
        state.movieCompactColumnBinding(context: context).wrappedValue = .sidebar

        #expect(state.apply(.movie(movieID), context: context))

        #expect(state.movieSelection == selection)
        #expect(state.movieCompactColumn == .detail)
        #expect(!state.isMovieCollectionPresented)
        for tab in AppTab.allCases { state.selectedTab = tab }
        state.selectedTab = .movies
        #expect(state.movieCompactColumn == .detail)
    }

    @Test func delayedFeedbackCannotOverrideANewerOpenEvenForTheSameFilm() {
        let (state, context) = makeState()
        let movieID = UUID()
        let rootBinding = state.movieCompactColumnBinding(context: context)
        state.apply(.movie(movieID), context: context)
        let firstDetailBinding = state.movieCompactColumnBinding(context: context)
        firstDetailBinding.wrappedValue = .sidebar
        state.apply(.movie(movieID), context: context)

        rootBinding.wrappedValue = .sidebar
        firstDetailBinding.wrappedValue = .sidebar

        #expect(state.movieCompactColumn == .detail)
        #expect(state.movieSelection?.movieID == movieID)
        state.movieCompactColumnBinding(context: context).wrappedValue = .sidebar
        #expect(state.isMovieCollectionPresented)
    }

    @Test func explicitBackClearsSelectionAndRejectsLateDetailFeedback() throws {
        let (state, context) = makeState()
        state.apply(.movie(UUID()), context: context)
        let selection = try #require(state.movieSelection)
        let binding = state.movieCompactColumnBinding(context: context)

        #expect(state.returnToMovieCollection(from: selection, revision: state.movieNavigationRevision))
        binding.wrappedValue = .detail

        #expect(state.moviesPath.isEmpty)
        #expect(state.movieCompactColumn == .sidebar)
        #expect(state.isMovieCollectionPresented)
        state.movieCompactColumnBinding(context: context).wrappedValue = .detail
        #expect(state.movieCompactColumn == .sidebar)
    }

    @Test func delayedCheckpointBackCannotClearANewerOpenOfTheSameFilm() throws {
        let (state, context) = makeState()
        let movieID = UUID()
        state.apply(.movie(movieID), context: context)
        let selection = try #require(state.movieSelection)
        let revision = state.movieNavigationRevision
        state.apply(.movie(movieID), context: context)

        #expect(!state.returnToMovieCollection(from: selection, revision: revision))
        #expect(state.movieSelection == selection)
        #expect(state.movieCompactColumn == .detail)
        #expect(state.returnToMovieCollection(from: selection, revision: state.movieNavigationRevision))
        #expect(state.moviesPath.isEmpty)
    }

    @Test func missingRatingsCommandReturnsToCollectionWithoutReplayingTheOldDetail() {
        let (state, context) = makeState()
        state.apply(.movie(UUID()), context: context)
        let binding = state.movieCompactColumnBinding(context: context)

        state.apply(.moviesMissingOwnRatings, context: context)
        binding.wrappedValue = .detail

        #expect(state.selectedTab == .movies)
        #expect(state.movieSelection == nil)
        #expect(state.movieCompactColumn == .sidebar)
        #expect(state.libraryNavigationRequest?.context == context)
    }

    @Test func groupABAReturnRejectsOldNativeCallbacksAndExplicitBack() throws {
        let (state, original) = makeState()
        state.apply(.movie(UUID()), context: original)
        let selection = try #require(state.movieSelection)
        let revision = state.movieNavigationRevision
        let binding = state.movieCompactColumnBinding(context: original)
        state.activate(context: MovieRatingWriteContext(groupId: "b", activationID: UUID()))
        let returned = MovieRatingWriteContext(groupId: original.groupId, activationID: UUID())
        state.activate(context: returned)
        #expect(state.moviesPath.isEmpty)
        #expect(state.movieCompactColumn == .sidebar)
        state.apply(.movie(selection.movieID), context: returned)

        binding.wrappedValue = .sidebar

        #expect(binding.wrappedValue == .sidebar)
        #expect(state.movieCompactColumn == .detail)
        #expect(state.movieSelection?.context == returned)
        #expect(!state.returnToMovieCollection(from: selection, revision: revision))
    }

    @Test func collapseFeedbackPreservesFilmIdentityAndTheOpenRatingPresentation() throws {
        let (state, context) = makeState()
        let movieID = UUID()
        state.apply(.movie(movieID), context: context)
        let selection = try #require(state.movieSelection)
        let revision = state.movieNavigationRevision
        let rating = MovieRatingFlowRequest(movieId: movieID, writeContext: context, entry: .ownRating)
        state.apply(.rating(rating), context: context)
        let binding = state.movieCompactColumnBinding(context: context)

        for _ in 0..<5 {
            binding.wrappedValue = .sidebar
            #expect(state.isMovieCollectionPresented)
            binding.wrappedValue = .detail
            #expect(!state.isMovieCollectionPresented)
            #expect(state.movieSelection == selection)
            #expect(state.movieNavigationRevision == revision)
            #expect(state.presentation == .rating(rating))
            #expect(state.pendingIntent == nil)
        }
        binding.wrappedValue = .content
        #expect(state.movieCompactColumn == .detail)
    }

    @Test func nativeColumnFeedbackIsWindowLocal() {
        let (first, context) = makeState()
        let second = AppShellState()
        second.activate(context: context)
        first.apply(.movie(UUID()), context: context)
        second.apply(.movie(UUID()), context: context)

        first.movieCompactColumnBinding(context: context).wrappedValue = .sidebar

        #expect(first.isMovieCollectionPresented)
        #expect(!second.isMovieCollectionPresented)
        #expect(second.movieCompactColumn == .detail)
    }

    private func makeState() -> (AppShellState, MovieRatingWriteContext) {
        let state = AppShellState()
        let context = MovieRatingWriteContext(groupId: "a", activationID: UUID())
        state.activate(context: context)
        return (state, context)
    }
}
