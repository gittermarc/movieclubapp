import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct OptionalTailSourceRestartTests {
    @Test func actualStoreActivationUsesLogicalGroupLedgerWithLegacyNilMovieGroup() throws {
        let resources = DataSafetyResources(component: "optional-source-store-groups")
        defer { try? resources.dispose() }
        let movie = Movie(title: "Identical legacy source", year: "1999", tmdbId: 42)
        for group in ["a", "b"] {
            try resources.persistence.saveMoviesImmediately([movie], groupId: group)
            try resources.persistence.saveBacklogMoviesImmediately([], groupId: group)
        }
        resources.defaults.set("a", forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId)
        func makeStore() -> MovieStore {
            MovieStore(useCloud: false, dependencies: MovieStoreDependencies(
                persistence: resources.persistence, defaults: resources.defaults,
                networkIsAvailable: { false }, automaticallyStartCloudSync: false,
                automaticallyEnrichMovieMetadata: false
            ))
        }
        let first = makeStore()
        let sourceA = first.optionalMetadataSourceID(movieID: movie.id, isBacklog: false)
        let activation = first.ratingWriteContext
        first.activateGroup(id: "b", name: "B", refresh: false)
        let sourceB = first.optionalMetadataSourceID(movieID: movie.id, isBacklog: false)
        #expect(first.movies == [movie])
        #expect(sourceB != sourceA)
        first.activateGroup(id: "a", name: "A", refresh: false)
        #expect(first.optionalMetadataSourceID(movieID: movie.id, isBacklog: false) == sourceA)
        #expect(first.ratingWriteContext != activation)
        let relaunched = makeStore()
        #expect(relaunched.optionalMetadataSourceID(movieID: movie.id, isBacklog: false) == sourceA)
        #expect(relaunched.movies == [movie])
    }

    @Test func relaunchRetainsSourceIdentityButDoesNotRestoreCastPublicationRights() throws {
        let resources = DataSafetyResources(component: "optional-source-restart")
        defer { try? resources.dispose() }
        let movie = Movie(title: "Legacy", year: "1999", tmdbId: 42,
                          cast: [CastMember(personId: -1, name: "Legacy")])
        var first = OptionalMovieMetadataSourceState(defaults: resources.defaults, groupId: "a")
        first.record(oldList: [], newList: [movie], isBacklog: false)
        let identity = try #require(first.sourceID(movieID: movie.id, isBacklog: false))
        let oldCastRight = try #require(first.castID(movieID: movie.id, isBacklog: false))
        var relaunched = OptionalMovieMetadataSourceState(defaults: resources.defaults, groupId: "a")
        relaunched.record(oldList: [], newList: [movie], isBacklog: false)
        #expect(relaunched.sourceID(movieID: movie.id, isBacklog: false) == identity)
        #expect(relaunched.castID(movieID: movie.id, isBacklog: false) != oldCastRight)
        var edited = movie
        edited.watchedDate = Date(timeIntervalSince1970: 123)
        edited.watchedLocation = "Cinema"
        edited.title = "Corrected title"
        relaunched.record(oldList: [movie], newList: [edited], isBacklog: false)
        #expect(relaunched.sourceID(movieID: movie.id, isBacklog: false) == identity)
    }

    @Test func identicalLegacyMovieIDsRemainSeparateAcrossLogicalGroupsAndRelaunch() throws {
        let resources = DataSafetyResources(component: "optional-source-groups")
        defer { try? resources.dispose() }
        let movie = Movie(title: "Shared legacy UUID", year: "1999", tmdbId: 42)
        #expect(movie.groupId == nil)
        let groups: [String?] = [nil, "default", "a", "b"]
        var identities: [UUID] = []
        var state = OptionalMovieMetadataSourceState(defaults: resources.defaults, groupId: nil)
        for group in groups {
            state.selectGroup(group)
            state.record(oldList: [], newList: [movie], isBacklog: false)
            identities.append(try #require(state.sourceID(movieID: movie.id, isBacklog: false)))
        }
        #expect(Set(identities).count == groups.count)
        for (index, group) in groups.enumerated() {
            var restored = OptionalMovieMetadataSourceState(defaults: resources.defaults, groupId: group)
            restored.record(oldList: [], newList: [movie], isBacklog: false)
            #expect(restored.sourceID(movieID: movie.id, isBacklog: false) == identities[index])
        }
    }

    @Test(arguments: ["remove", "list", "tmdb", "movieGroup"])
    func identityRotationPersistsAcrossASecondReconstruction(change: String) throws {
        let resources = DataSafetyResources(component: "optional-source-rotation")
        defer { try? resources.dispose() }
        let movie = Movie(title: "Legacy", year: "1999", tmdbId: 42)
        var state = OptionalMovieMetadataSourceState(defaults: resources.defaults, groupId: "a")
        state.record(oldList: [], newList: [movie], isBacklog: false)
        let original = try #require(state.sourceID(movieID: movie.id, isBacklog: false))
        var latest = movie
        let isBacklog = change == "list"
        switch change {
        case "remove":
            state.record(oldList: [movie], newList: [], isBacklog: false)
            state = OptionalMovieMetadataSourceState(defaults: resources.defaults, groupId: "a")
            #expect(state.sourceID(movieID: movie.id, isBacklog: false) == nil)
            state.record(oldList: [], newList: [movie], isBacklog: false)
        case "list":
            state.record(oldList: [movie], newList: [], isBacklog: false)
            state.record(oldList: [], newList: [movie], isBacklog: true)
        case "tmdb":
            latest.tmdbId = 99
            state.record(oldList: [movie], newList: [latest], isBacklog: false)
        default:
            latest.groupId = "a"
            state.record(oldList: [movie], newList: [latest], isBacklog: false)
        }
        let changed = try #require(state.sourceID(movieID: movie.id, isBacklog: isBacklog))
        #expect(changed != original)
        var restored = OptionalMovieMetadataSourceState(defaults: resources.defaults, groupId: "a")
        restored.record(oldList: [], newList: [latest], isBacklog: isBacklog)
        #expect(restored.sourceID(movieID: movie.id, isBacklog: isBacklog) == changed)
        if isBacklog { #expect(restored.sourceID(movieID: movie.id, isBacklog: false) == nil) }
    }
}
