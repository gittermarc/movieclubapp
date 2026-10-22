import Foundation
import Testing
internal import SwiftUI
@testable import filmfreaks

@MainActor
struct ClubHomeActionResolverTests {
    @Test func personalTasksResolveIntoTheExistingShellDestinationsAndRatingHost() throws {
        let fixture = ClubHomeTestFixture()
        let movie = fixture.movie(1, watched: fixture.now)
        let event = fixture.event(2)
        let input = fixture.input(movies: [movie], events: [event])
        let state = AppShellState()
        state.activate(context: fixture.activation)
        let routes: [(ClubHomeAction, AppNavigationIntent)] = [
            (.calendar, .calendar), (.roulette, .roulette), (.activity, .activity),
            (.discover, .discover(focusSearch: true)), (.goals, .statistics(.goals)),
            (.allResponses, .pendingMovieNightResponses),
            (.missingRatings, .moviesMissingOwnRatings), (.movieNight(eventID: event.id), .movieNight(event.id))
        ]
        for (action, expected) in routes {
            let request = ClubHomeActionRequest(context: input.context, action: action)
            let resolution = ClubHomeActionResolver.resolve(request, input: input)
            #expect(resolution == .navigate(expected))
            #expect(state.apply(expected, context: fixture.activation))
        }
        let request = ClubHomeActionRequest(context: input.context, action: .ownRating(movieID: movie.id))
        let resolution = ClubHomeActionResolver.resolve(request, input: input)
        guard case .navigate(.rating(let rating)) = resolution else {
            Issue.record("A missing film must use the existing common rating host")
            return
        }
        #expect(rating.movieId == movie.id)
        #expect(rating.writeContext == fixture.activation)
        #expect(rating.entry == .ownRating)
        #expect(state.apply(.rating(rating), context: fixture.activation))
        #expect(state.presentation == .rating(rating))
        // Raw Home payloads cannot bypass admission by invoking state.apply.
        #expect(!state.apply(.club(request), context: fixture.activation))
    }

    @Test func deletedAndNoLongerEligibleTargetsAreRejectedBeforeNavigation() {
        let fixture = ClubHomeTestFixture()
        let movie = fixture.movie(1, watched: fixture.now)
        let event = fixture.event(2)
        let context = fixture.context()
        let rating = ClubHomeActionRequest(context: context, action: .ownRating(movieID: movie.id))
        let night = ClubHomeActionRequest(context: context, action: .movieNight(eventID: event.id))
        expectUnavailable(ClubHomeActionResolver.resolve(rating, input: fixture.input()))
        expectUnavailable(ClubHomeActionResolver.resolve(night, input: fixture.input()))
        expectUnavailable(ClubHomeActionResolver.resolve(night, input: fixture.input(
            events: [fixture.event(2, status: .cancelled)]
        )))
        expectUnavailable(ClubHomeActionResolver.resolve(night, input: fixture.input(
            events: [event], now: ClubHomeMovieNightFocus.windowEnd(
                start: event.proposedStart, calendar: fixture.calendar)
        )))
        expectUnavailable(ClubHomeActionResolver.resolve(night, input: fixture.input(
            events: [fixture.event(2, group: "another")]
        )))
        let submitted = fixture.movie(1, watched: fixture.now, ratings: [Rating(
            reviewerId: fixture.member.id, reviewerName: fixture.member.name, scores: [:], comment: "Gespeicherte Rezension"
        )])
        expectUnavailable(ClubHomeActionResolver.resolve(rating, input: fixture.input(movies: [submitted])))
    }

    @Test func changesToProfileMembersActivationAndPersonalEpochRejectCapturedActions() {
        let fixture = ClubHomeTestFixture()
        let original = fixture.context()
        let request = ClubHomeActionRequest(context: original, action: .activity)
        let other = User(id: fixture.uuid(50), name: "Andere Person")
        expectUnavailable(ClubHomeActionResolver.resolve(request, input: fixture.input(
            context: fixture.context(selected: other, members: [fixture.member, other])
        )))
        let renamed = User(id: fixture.member.id, name: "Neuer Name")
        expectUnavailable(ClubHomeActionResolver.resolve(request, input: fixture.input(
            context: fixture.context(selected: renamed, members: [renamed])
        )))
        let returned = MovieRatingWriteContext(groupId: "club", activationID: UUID())
        let activationContext = ClubHomeContext(writeContext: returned, personalRatingContext: ContentPersonalRatingContext(
            groupId: "club", userGroupId: "club", selectedUser: fixture.member,
            members: [fixture.member], writeContext: returned
        ))
        expectUnavailable(ClubHomeActionResolver.resolve(request, input: fixture.input(context: activationContext)))
        let before = ClubHomeContext(writeContext: original.writeContext,
                                     personalRatingContext: original.personalRatingContext, personalActivationID: UUID())
        let after = ClubHomeContext(writeContext: original.writeContext,
                                    personalRatingContext: original.personalRatingContext, personalActivationID: UUID())
        expectUnavailable(ClubHomeActionResolver.resolve(
            ClubHomeActionRequest(context: before, action: .calendar), input: fixture.input(context: after)
        ))
    }

    @Test func absentProfileAndUnavailableCollectionAreNotTreatedAsCompletedTasks() {
        let fixture = ClubHomeTestFixture()
        let missingProfile = ClubHomeContext(writeContext: fixture.activation, personalRatingContext: ContentPersonalRatingContext(
            groupId: "club", userGroupId: "club", selectedUser: nil, members: [fixture.member],
            writeContext: fixture.activation
        ))
        let absentInput = fixture.input(context: missingProfile)
        for action in [ClubHomeAction.allResponses, .missingRatings] {
            expectUnavailable(ClubHomeActionResolver.resolve(
                ClubHomeActionRequest(context: missingProfile, action: action), input: absentInput
            ))
        }
        let blocked = ClubHomeSnapshotInput(
            context: fixture.context(), movies: [fixture.movie(1)], events: [], responses: [], goalsByYear: [:],
            sourceState: ClubHomeSourceState(refreshMessage: "Cache nicht lesbar", isCollectionAvailable: false),
            now: fixture.now, calendar: fixture.calendar, timeZone: fixture.calendar.timeZone
        )
        for action in [ClubHomeAction.missingRatings, .ownRating(movieID: fixture.uuid(1)), .tasteDynamics] {
            expectUnavailable(ClubHomeActionResolver.resolve(
                ClubHomeActionRequest(context: blocked.context, action: action), input: blocked
            ))
        }
        #expect(ClubHomeActionResolver.resolve(
            ClubHomeActionRequest(context: blocked.context, action: .goals), input: blocked
        ) == .navigate(.statistics(.goals)))
    }

    @Test func openingAnOpenResponsePreservesTheListForTheExistingDetailBackAction() {
        let fixture = ClubHomeTestFixture()
        let state = AppShellState()
        state.activate(context: fixture.activation)
        #expect(state.apply(.pendingMovieNightResponses, context: fixture.activation))
        #expect(state.apply(.movieNight(fixture.uuid(1)), context: fixture.activation))
        #expect(state.clubPath.count == 2)
        #expect(state.clubPath.first == .pendingMovieNightResponses)
        state.clubPath.removeLast()
        #expect(state.clubPath == [.pendingMovieNightResponses])
        state.clubPath.removeAll()
        #expect(state.apply(.movieNight(fixture.uuid(2)), context: fixture.activation))
        #expect(state.clubPath == [.movieNight(AppMovieNightSelection(eventID: fixture.uuid(2), context: fixture.activation))])
    }

    @Test func aStillMissingMovieOutsideTheNewPreviewRemainsAValidRatingTarget() {
        let fixture = ClubHomeTestFixture()
        let movies = (1...5).map { fixture.movie($0, title: "Film \($0)", watched: fixture.now) }
        let input = fixture.input(movies: movies)
        let request = ClubHomeActionRequest(context: input.context, action: .ownRating(movieID: movies[4].id))
        #expect(!ClubHomeSnapshotBuilder.build(input: input).missingRatingPreview.contains { $0.id == movies[4].id })
        guard case .navigate(.rating(let target)) = ClubHomeActionResolver.resolve(request, input: input) else {
            Issue.record("Current missing eligibility must not depend on the three-item preview")
            return
        }
        #expect(target.movieId == movies[4].id)
    }

    private func expectUnavailable(_ resolution: ClubHomeActionResolver.Resolution) {
        guard case .unavailable(let message) = resolution else {
            Issue.record("An unavailable or stale Home target must not navigate")
            return
        }
        #expect(!message.isEmpty)
    }
}
