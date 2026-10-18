import Foundation
import Testing
internal import SwiftUI
@testable import filmfreaks

@MainActor
struct AppShellStateTests {
    @Test func defaultWindowStartsInClubAndOrdinaryTabChangesPreserveDestinations() {
        let state = AppShellState()
        let context = MovieRatingWriteContext(groupId: "a", activationID: UUID())
        state.activate(context: context)
        #expect(state.selectedTab == .club)
        let id = UUID()
        #expect(state.apply(.movie(id), context: context))
        let originalSelection = state.movieSelection
        state.clubPath = [.calendar]
        state.statsPath.append(AppStatisticsDestination.goals)
        state.statsPath.append(TimelineMovieDestination(movieID: UUID(), context: context))
        let originalStatsPath = state.statsPath

        for _ in 0..<12 {
            for tab in AppTab.allCases { state.selectedTab = tab }
        }

        #expect(state.movieSelection == originalSelection)
        #expect(state.clubPath == [.calendar])
        #expect(state.statsPath == originalStatsPath)
        #expect(state.statsPath.count == 2)
        #expect(state.context == context)
    }

    @Test func activationChangeClearsScopedTargetsAndRejectsOldWorkAfterReturn() {
        let state = AppShellState()
        let first = MovieRatingWriteContext(groupId: "a", activationID: UUID())
        let second = MovieRatingWriteContext(groupId: "b", activationID: UUID())
        let returned = MovieRatingWriteContext(groupId: "a", activationID: UUID())
        state.activate(context: first)
        state.apply(.movie(UUID()), context: first)
        state.clubPath = [.activity]
        state.statsPath.append(AppStatisticsDestination.timeline)
        state.presentation = .users
        state.request(.calendar)

        state.activate(context: second)

        #expect(state.selectedTab == .movies)
        #expect(state.clubPath.isEmpty)
        #expect(state.moviesPath.isEmpty)
        #expect(state.statsPath.isEmpty)
        #expect(state.presentation == nil)
        #expect(state.pendingIntent == nil)
        state.activate(context: returned)
        #expect(!state.apply(.movie(UUID()), context: first))
        #expect(!state.apply(.activity, context: second))
        #expect(state.selectedTab == .movies)
        #expect(state.moviesPath.isEmpty)
    }

    @Test func redundantActivationPreservesWindowAndRepeatedRequestsHaveDistinctIdentity() throws {
        let state = AppShellState()
        let context = MovieRatingWriteContext(groupId: "a", activationID: UUID())
        state.activate(context: context)
        state.apply(.roulette, context: context)
        state.request(.activity)
        let original = try #require(state.pendingIntent)
        state.activate(context: context)
        #expect(state.clubPath == [.roulette])
        #expect(state.pendingIntent == original)
        state.request(.activity)
        let next = try #require(state.pendingIntent)
        #expect(next.id != original.id)
        state.acknowledge(commandID: original.id)
        #expect(state.pendingIntent == next)
        state.acknowledge(commandID: next.id)
        #expect(state.pendingIntent == nil)
    }

    @Test func allTypedFeatureRoutesTargetTheExistingMainSections() throws {
        let state = AppShellState()
        let context = MovieRatingWriteContext(groupId: "a", activationID: UUID())
        state.activate(context: context)
        let nightID = UUID()
        for (intent, destination) in [
            (AppNavigationIntent.calendar, AppClubDestination.calendar),
            (.roulette, .roulette), (.activity, .activity),
            (.movieNight(nightID), .movieNight(AppMovieNightSelection(eventID: nightID, context: context)))
        ] {
            #expect(state.apply(intent, context: context))
            #expect(state.selectedTab == .club)
            #expect(state.clubPath == [destination])
        }
        state.apply(.discover(focusSearch: true), context: context)
        #expect(state.selectedTab == .discover)
        let focus = try #require(state.discoverFocusRequestID)
        state.apply(.discover(focusSearch: true), context: context)
        #expect(state.discoverFocusRequestID != focus)
        state.apply(.moviesMissingOwnRatings, context: context)
        #expect(state.selectedTab == .movies)
        #expect(state.libraryNavigationRequest?.context == context)
        for destination in [AppStatisticsDestination.overview, .tasteDynamics, .timeline, .goals] {
            state.apply(.statistics(destination), context: context)
            #expect(state.selectedTab == .stats)
            if destination == .overview || destination == .tasteDynamics {
                #expect(state.statsPath.isEmpty)
                #expect(state.statsScrollRequest?.target == destination)
            } else {
                #expect(state.statsPath == NavigationPath([destination]))
            }
        }
        let request = MovieRatingFlowRequest(movieId: UUID(), writeContext: context, entry: .ownRating)
        state.apply(.rating(request), context: context)
        #expect(state.presentation == .rating(request))
        let stale = MovieRatingFlowRequest(
            movieId: request.movieId,
            writeContext: MovieRatingWriteContext(groupId: "a", activationID: UUID()), entry: .ownRating
        )
        #expect(!state.apply(.rating(stale), context: context))
        #expect(state.presentation == .rating(request))
    }

    @Test func separateWindowsShareNoNavigationOrPresentation() {
        let first = AppShellState()
        let second = AppShellState()
        let context = MovieRatingWriteContext(groupId: "a", activationID: UUID())
        first.activate(context: context)
        second.activate(context: context)
        first.apply(.movie(UUID()), context: context)
        first.presentation = .settings
        #expect(second.selectedTab == .club)
        #expect(second.movieSelection == nil)
        #expect(second.presentation == nil)
    }

    @Test func retainedFilmabendSelectionCannotAcquireANewActivation() throws {
        let state = AppShellState()
        let initial = MovieRatingWriteContext(groupId: "a", activationID: UUID())
        state.activate(context: initial)
        let eventID = UUID()
        state.apply(.movieNight(eventID), context: initial)
        let destination = try #require(state.clubPath.last)
        guard case .movieNight(let selection) = destination else {
            Issue.record("Filmabend must retain its original activation")
            return
        }
        let returned = MovieRatingWriteContext(groupId: "a", activationID: UUID())
        state.activate(context: MovieRatingWriteContext(groupId: "b", activationID: UUID()))
        state.activate(context: returned)
        #expect(selection.eventID == eventID)
        #expect(selection.context == initial)
        #expect(!selection.isCurrent(in: returned))
        #expect(state.clubPath.isEmpty)
    }
}
