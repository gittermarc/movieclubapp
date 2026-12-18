import Foundation
@testable import filmfreaks

/// Jan and Mira prefer action, Lea prefers drama. Noa has no numeric
/// evidence. Jan proposes the evening but does not automatically accept.
enum MovieNightRecommendationExample {
    typealias Club = MovieTasteClubFixture

    static var event: MovieNightEvent {
        MovieNightEvent(id: Club.id(30), groupId: Club.group, proposedStart: Club.date.addingTimeInterval(3600),
            createdAt: Club.date, updatedAt: Club.date, proposerUserId: Club.strict.id, proposerName: Club.strict.name)
    }

    static var watched: [Movie] {
        [
            Club.film(11, [Club.row(51, Club.strict, 9), Club.row(52, Club.generous, 9),
                           Club.row(53, Club.frequent, 1)]),
            Club.film(12, [Club.row(54, Club.strict, 1), Club.row(55, Club.generous, 1),
                           Club.row(56, Club.frequent, 9)], genre: 18)
        ]
    }

    static var candidates: [Movie] {
        [Movie(id: Club.id(21), title: "A", year: "2025", genreIds: [28]),
         Movie(id: Club.id(22), title: "B", year: "2025", genreIds: [18])]
    }

    static func response(_ member: User, _ decision: MovieNightResponse.Decision = .accepted,
                         after seconds: Double = 0) -> MovieNightResponse {
        MovieNightResponse(eventId: event.id, userId: member.id, userName: member.name, decision: decision,
                           respondedAt: Club.date.addingTimeInterval(seconds))
    }

    static func bound(_ member: User, to evening: MovieNightEvent,
                      decision: MovieNightResponse.Decision = .accepted, after seconds: Double = 0) throws
        -> MovieNightResponse {
        var value = response(member, decision, after: seconds)
        let context = try MovieNightAnswerContext(operationID: Club.id(40), term: evening.termIdentity(),
            userID: member.id, decision: decision, respondedAt: value.respondedAt)
        value.answerContextPayload = try MovieNightPlanningPayload(context)
        return value
    }

    static func input(_ responses: [MovieNightResponse], evening: MovieNightEvent = event,
                      members: [User] = Club.members, history: [Movie] = watched,
                      backlog: [Movie] = candidates, visible: [Movie] = candidates,
                      sourceMembers: [User]? = nil) -> MovieNightRecommendationInput {
        let scope = MovieTasteScope(context: .init(groupId: Club.group, activationID: Club.id(6)),
                                    memberActivationID: Club.id(7))
        let source = MovieTasteSource(scope: scope, memberGroupID: Club.group,
                                      watched: history, backlog: backlog, members: sourceMembers ?? members)
        return .init(event: evening, members: members, responses: responses, source: source,
                     watched: history, backlog: backlog, candidates: visible)
    }
}
