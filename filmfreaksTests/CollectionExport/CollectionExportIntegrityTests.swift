#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct CollectionExportIntegrityTests {
    private typealias Club = YearInReviewHistory
    private typealias History = CollectionExportHistory

    @Test(arguments: [false, true])
    func aForeignFilmOnEitherListStopsTheWholeRequest(inBacklog: Bool) async throws {
        let rig = try CollectionExportTestStores()
        defer { try? rig.resources.dispose() }
        await rig.groups.refresh()
        let watched = inBacklog ? History.watched : History.watched + [History.foreign]
        let backlog = inBacklog ? History.backlog + [History.foreign] : History.backlog
        rig.publish(watched: watched, backlog: backlog)
        let failure = try await rig.validationFailure()
        #expect(failure == .foreignMovie)
        #expect(rig.movies.movies == watched)
        #expect(rig.movies.backlogMovies == backlog)
    }

    @Test func repeatedLocalIDsWithinEitherListAndAcrossListsFailClosed() async throws {
        let rig = try CollectionExportTestStores()
        defer { try? rig.resources.dispose() }
        await rig.groups.refresh()
        rig.publish(watched: History.watched + [History.duplicate], backlog: History.backlog)
        let watchedFailure = try await rig.validationFailure()
        #expect(watchedFailure == .duplicateMovieID)
        rig.publish(watched: History.watched, backlog: History.backlog + History.backlog)
        let backlogFailure = try await rig.validationFailure()
        #expect(backlogFailure == .duplicateMovieID)
        rig.publish(watched: History.watched, backlog: History.backlog + [History.duplicate])
        let intersection = try await rig.validationFailure()
        #expect(intersection == .overlappingLists)
    }

    @Test func repeatedExternalIDsAndUnresolvedRatingPositionsAreNotDeduplicated() async throws {
        let rig = try CollectionExportTestStores()
        defer { try? rig.resources.dispose() }
        await rig.groups.refresh()
        let legacy = Club.row(95, nil, nil, name: "A", comment: "  Eine Zeile\nNoch eine  ")
        var first = Club.film(41, "Doppel", Club.instant("2028-01-01T10:00:00Z"), [legacy, legacy])
        first.tmdbId = 42
        first.watchedLocation = "  Saal 2  "
        var second = first
        second.id = Club.id(42)
        second.watchedDate = nil
        var third = first
        third.id = Club.id(43)
        rig.publish(watched: [second, first], backlog: [third], members: [Club.a, Club.a])
        let inventory = try await rig.capture().get().validated()
        #expect(inventory.watched == [second, first])
        #expect(inventory.backlog == [third])
        #expect(inventory.watched.flatMap(\.ratings).count == 4)
        #expect(inventory.members == [Club.a, Club.a])
        #expect(inventory.selectedUser == nil)
    }

    @Test func onlyTheBoundListsSupplyMissingHistoricalOrigins() async throws {
        let uuid = "AAAAAAAB-1111-4111-8111-111111111111"
        let rig = try CollectionExportTestStores(groupID: uuid)
        defer { try? rig.resources.dispose() }
        await rig.groups.refresh()
        var historical = Club.film(40, "Historisch", nil)
        historical.groupId = nil
        var blank = Club.film(41, "Alt", nil)
        blank.groupId = "  "
        var matching = Club.film(42, "Gebunden", Club.now)
        matching.groupId = " " + uuid.lowercased() + " "
        rig.publish(watched: [historical, matching], backlog: [blank])
        let inventory = try await rig.capture().get().validated()
        #expect(inventory.watched == [historical, matching])
        #expect(inventory.backlog == [blank])
        #expect(inventory.validity.context.groupId == uuid)
        rig.users.currentGroupId = "outside"
        #expect(rig.denial == .unalignedStores)
    }

    @Test func nilAndNamedDefaultUseSeparateOriginsEvenWithTheSameFolderName() async throws {
        let local = try CollectionExportTestStores(groupID: nil)
        defer { try? local.resources.dispose() }
        let named = try CollectionExportTestStores(groupID: "default")
        defer { try? named.resources.dispose() }
        var inherited = Club.film(40, "Historisch", nil)
        inherited.groupId = nil
        var explicit = Club.film(41, "Mit Gruppe", nil)
        explicit.groupId = "default"
        local.publish(watched: [inherited, explicit])
        let failure = try await local.validationFailure()
        #expect(failure == .foreignMovie)
        local.publish(watched: [inherited])
        let localValue = try await local.capture().get().validated()
        #expect(localValue.validity.discoveryTicket == nil)
        named.publish(watched: [inherited, explicit])
        #expect(named.denial == .unverifiedGroup)
        let discovery = await named.groups.refresh()
        let namedValue = try await named.capture().get().validated()
        #expect(namedValue.validity.discoveryTicket == discovery.ticket)
        #expect(namedValue.watched == [inherited, explicit])
        local.users.currentGroupId = "default"
        named.users.currentGroupId = nil
        #expect(local.denial == .unalignedStores)
        #expect(named.denial == .unalignedStores)
        local.users.currentGroupId = " "
        #expect(local.denial == .invalidGroup)
    }
}
#endif
