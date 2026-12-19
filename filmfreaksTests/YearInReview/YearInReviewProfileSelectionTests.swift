#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewProfileSelectionTests {
    private typealias Club = YearInReviewHistory

    @Test func aNotificationIdentityOrMatchingNameNeverOpensThePersonalYear() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = nil
        setup.users.notificationIdentity.update(id: Club.a.id, name: Club.a.name)
        let probe = YearInReviewProfileProbe()
        let model = setup.owner(work: probe.work())
        defer { model.close() }
        model.start()
        let first = try await model.finishedSnapshot()
        #expect(model.profile == nil)
        #expect(first.report.totals.filmCount == 5)
        model.select(perspective: .personal, generation: model.generation)
        #expect(model.perspective == .club)
        #expect(setup.users.selectedUser == nil)

        setup.users.selectedUser = User(id: Club.id(99), name: Club.a.name)
        let foreign = try await model.finishedSnapshot()
        #expect(model.profile == nil)
        #expect(foreign.report == first.report)
        model.select(perspective: .personal, generation: model.generation)
        #expect(model.perspective == .club)
        #expect(model.personal == nil)
        #expect(probe.personal.value == 0)
        #expect(probe.shared.indexes.value == 1)
    }

    @Test func theYearSurvivesBothPerspectivesAndChangingProfileReusesTheClubProjection() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.a
        let activation = setup.users.groupActivationID
        let revision = setup.movies.libraryRevision
        let probe = YearInReviewProfileProbe()
        let model = setup.owner(work: probe.work())
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        #expect(model.profile?.id == Club.a.id)
        #expect(model.personal == nil)
        #expect(probe.personal.value == 0)
        model.select(year: 2025, generation: model.generation)
        let club = try await model.finishedSnapshot()
        let mine = try await model.openPersonalYear()
        #expect(mine.report.year == 2025)
        #expect(mine.report.filmCount == 4)
        #expect(mine.report.average == 6.5)
        model.select(perspective: .club, generation: model.generation)
        let restored = try await model.finishedSnapshot()
        #expect(restored == club)
        #expect(setup.users.selectedUser?.id == Club.a.id)

        try await model.openPersonalYear()
        let old = model.generation
        setup.users.selectedUser = Club.b
        #expect(model.generation != old)
        #expect(model.perspective == .club)
        #expect(model.personal == nil)
        let changed = try await model.finishedSnapshot()
        #expect(model.profile?.id == Club.b.id)
        #expect(changed.report == club.report)
        let other = try await model.openPersonalYear()
        #expect(other.report.memberID == Club.b.id)
        #expect(other.report.filmCount == 3)
        #expect(other.report.average == 7)
        #expect(setup.users.groupActivationID == activation)
        #expect(setup.users.selectedUser?.id == Club.b.id)
        #expect(setup.movies.libraryRevision == revision)
        #expect(probe.shared.indexes.value == 1)
        #expect(probe.shared.reports.value == 2)
        #expect(setup.rig.fixture.loader.requestedGroups.isEmpty)
        #expect(setup.rig.fixture.cloud.sent.isEmpty)
    }

    @Test func renamesUseTheRosterEvenWhenTheSelectedCopyStillHasTheOldName() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.a
        let model = setup.owner()
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        let first = try await model.openPersonalYear()
        #expect(first.peerNames[Club.b.id] == "B")
        #expect(first.filmTitles[Club.id(12)] == "Hafen")
        #expect(first.filmTitles[Club.id(13)] == "Flut")
        let oldMenu = model.generation
        let alex = User(id: Club.a.id, name: "Alex")
        let sam = User(id: Club.b.id, name: "Sam")
        setup.users.users = [alex, sam, Club.c]
        #expect(model.personal == nil)
        #expect(model.profile?.name != "A")
        let renamed = try await model.finishedSnapshot()
        #expect(setup.users.selectedUser?.name == "A")
        #expect(model.profile?.name == "Alex")
        #expect(model.personal?.report == first.report)
        #expect(model.personal?.peerNames[Club.b.id] == "Sam")
        setup.users.selectedUser = alex
        model.select(perspective: .club, generation: oldMenu)
        let updated = try await model.finishedSnapshot()
        #expect(updated == renamed)
        #expect(model.perspective == .personal)
        #expect(model.personal?.peerNames[Club.b.id] == "Sam")
    }

    @Test func anotherMembersRenameCanInvalidateAnOtherwiseUniqueLegacyContribution() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.a
        var legacy = Club.film(40, "Archiv", Club.now, [Club.row(41, nil, 7, name: Club.a.name)])
        legacy.groupId = setup.movies.currentGroupId
        setup.movies.movies.append(legacy)
        let revision = setup.movies.libraryRevision
        let model = setup.owner()
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        let before = try await model.openPersonalYear()
        #expect(before.report.filmCount == 5)
        #expect(before.report.scoreSum == 30)

        setup.users.users = [Club.a, User(id: Club.b.id, name: " a "), Club.c]
        #expect(model.personal == nil)
        _ = try await model.finishedSnapshot()
        let after = try #require(model.personal)
        #expect(model.profile?.id == Club.a.id)
        #expect(after.report.memberID == Club.a.id)
        #expect(after.report.filmCount == 4)
        #expect(after.report.scoreSum == 23)
        #expect(after.report.mostSimilar.examples.first?.memberID == Club.b.id)
        #expect(after.peerNames[Club.b.id] == nil)
        #expect(after.report.libraryRevision == revision)
    }
}
#endif
