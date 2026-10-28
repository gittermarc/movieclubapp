import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightReminderOverviewTests {
    @Test func openingCapturesTheActualSelectedNamesakeUUID() async throws {
        try await withPlanningFixture { f in
            f.users.selectedUser = f.namesake
            let request = try #require(MovieNightReminderOverviewRequest(movies: f.movies,
                users: f.users, nights: f.nights))
            #expect(request.identity.isCurrent)
            #expect(request.scope.memberID == f.namesake.id)
            #expect(request.scope.groupID == f.group)
            #expect(request.scope.contains(MovieNightReminderKey(groupID: f.group,
                memberID: f.namesake.id, eventID: f.event.id)))
            #expect(!request.scope.contains(MovieNightReminderKey(groupID: f.group,
                memberID: f.member.id, eventID: f.event.id)))
            #expect(!request.scope.contains(MovieNightReminderKey(groupID: "another-club",
                memberID: f.namesake.id, eventID: f.event.id)))
        }
    }

    @Test(arguments: [false, true])
    func profileAndGroupRoundTripsCannotRestoreTheOldOverview(changeGroup: Bool) async throws {
        try await withPlanningFixture { f in
            let request = try #require(MovieNightReminderOverviewRequest(movies: f.movies,
                users: f.users, nights: f.nights))
            let originalScope = request.scope
            if changeGroup {
                f.activate("another-club")
                f.activate(f.group)
            } else {
                f.users.selectedUser = f.namesake
                f.users.selectedUser = f.member
            }
            #expect(!request.identity.isCurrent)
            #expect(request.scope == originalScope)
        }
    }

    @Test func anUnselectedOrNoLongerActualMemberCannotOpenAnotherProfilesWishes() async throws {
        try await withPlanningFixture { f in
            f.users.selectedUser = nil
            #expect(MovieNightReminderOverviewRequest(movies: f.movies, users: f.users, nights: f.nights) == nil)
            f.users.users = [f.member]
            f.users.selectedUser = f.namesake
            #expect(MovieNightReminderOverviewRequest(movies: f.movies, users: f.users, nights: f.nights) == nil)
        }
    }
}
