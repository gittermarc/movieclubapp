import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieSearchActionContextTests {
    typealias Fixture = MovieSearchLifecycleTestSupport

    @Test func aHiddenSuggestionCanBeSearchedAndAddedAndUndoStillRespectsTheBacklog() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let store = rig.makeStore()
        let profile = try await rig.loadedContext(store)
        let hidden = await store.hide(movieID: 201, context: profile)
        let entry = try #require(hidden)
        let collection = MovieSearchCollection(store: rig.movies, userStore: rig.users)
        let model = Fixture.model(search: { _, _ in Fixture.response(id: 201) })
        defer { model.suspend() }
        model.bindDiscovery(to: collection, defaults: rig.resources.defaults, feedback: store)
        let action = collection.actionContext
        model.startSearch(query: "Film 201", reset: true)
        try await dataSafetyEventually("A direct title search must still return the hidden suggestion.") {
            model.results.map(\.id) == [201]
        }
        let result = try #require(model.results.first)
        let added = try #require(collection.add(MovieSearchMapper.convertToMovie(result),
                                                to: .backlog, actionContext: action))
        #expect(added.didInsert)
        #expect(added.movie.addedById == MovieTasteClubFixture.strict.id)
        #expect(store.entries == [entry])
        let restored = await store.undo(entry, context: profile)
        #expect(restored)
        #expect(store.entries.isEmpty)
        #expect(collection.backlog.compactMap(\.tmdbId) == [201])
        let request = MovieDiscoveryOriginFixture.request(backlog: collection.backlog)
        let response = try MovieRecommendationFixture.response([[result, Fixture.result(id: 202)]])
        let pool = MovieRecommendationPool(response, request: request,
            hiddenIDs: store.visibility(for: action.writeContext).hiddenIDs)
        #expect(pool.candidates.map(\.result.id) == [202])
    }

    @Test func staleCardAndDetailCannotAddAfterAnImmediateProfileRoundtrip() throws {
        try withStores { movies, users in
            let collection = MovieSearchCollection(store: movies, userStore: users)
            let original = collection.actionContext
            let detail = SearchResultDetailView(result: Fixture.result(id: 81), collection: collection,
                                                context: original.writeContext, actionContext: original)
            let first = users.selectedUser
            users.selectedUser = users.users[1]
            #expect(!collection.isCurrent(original))
            users.selectedUser = first
            // No await or observer turn between the roundtrip and either action.
            #expect(!collection.isCurrent(original))
            #expect(!detail.isCurrentContext)
            #expect(collection.add(Fixture.movie(id: 81), to: .backlog, actionContext: original) == nil)
            #expect(detail.addMetadataMovieToWatched(Fixture.movie(id: 81)) == nil)
            #expect(movies.movies.isEmpty && movies.backlogMovies.isEmpty)
            #expect(collection.actionContext.writeContext == original.writeContext)
        }
    }

    @Test func groupRoundtripCannotReviveAnOldActionEvenWithTheSameProfile() throws {
        try withStores { movies, users in
            let collection = MovieSearchCollection(store: movies, userStore: users)
            let original = collection.actionContext
            movies.currentGroupId = "other-group"
            movies.currentGroupId = original.writeContext.groupId
            #expect(!collection.isCurrent(original))
            #expect(collection.add(Fixture.movie(id: 82), to: .watched, actionContext: original) == nil)
            #expect(movies.movies.isEmpty && movies.backlogMovies.isEmpty)
        }
    }

    @Test func onlyOneCurrentMemberInTheActivatedGroupCanSupplyPersonalEvidence() throws {
        try withStores { movies, users in
            let context = movies.ratingWriteContext
            let collection = MovieSearchCollection(store: movies, userStore: users)
            let profile = collection.profileGuard
            let first = try #require(users.selectedUser)
            #expect(context.groupId == nil)
            #expect(profile.memberID(for: context) == nil)
            users.activate(context: context)
            #expect(profile.memberID(for: context) == first.id)

            let initial = collection.actionContext
            users.currentGroupId = "default"
            #expect(profile.memberID(for: context) == nil)
            users.currentGroupId = nil
            #expect(profile.memberID(for: context) == first.id)
            #expect(!collection.isCurrent(initial))

            let stale = movies.ratingWriteContext
            movies.ratingGroupActivationID = UUID()
            #expect(profile.memberID(for: stale) == nil)
            #expect(profile.memberID(for: movies.ratingWriteContext) == nil)
            users.activate(context: movies.ratingWriteContext)
            #expect(profile.memberID(for: movies.ratingWriteContext) == first.id)
        }
    }

    @Test func namesAndAvatarsDoNotInvalidateIdentityButRemovalAndDuplicateIDsDo() throws {
        try withStores { movies, users in
            users.activate(context: movies.ratingWriteContext)
            let collection = MovieSearchCollection(store: movies, userStore: users)
            let original = collection.actionContext
            let profile = collection.profileGuard
            var first = try #require(users.selectedUser)
            let second = users.users[1]
            first.name = second.name
            first.avatarVersion = "updated"
            users.users = [second, first]
            users.selectedUser = first
            #expect(collection.isCurrent(original))
            #expect(profile.memberID(for: original.writeContext) == first.id)

            users.users = [second]
            let removed = collection.actionContext
            #expect(original != removed)
            #expect(profile.memberID(for: original.writeContext) == nil)
            users.users = [first, second]
            let restored = collection.actionContext
            #expect(restored != removed && restored != original)
            #expect(profile.memberID(for: original.writeContext) == first.id)
            #expect(collection.add(Fixture.movie(id: 86), to: .backlog, actionContext: original) == nil)

            users.users = [first, first, second]
            #expect(profile.memberID(for: original.writeContext) == nil)
            users.users = [first, second]
            #expect(!collection.isCurrent(restored))
            #expect(profile.memberID(for: original.writeContext) == first.id)
            users.selectedUser = nil
            #expect(profile.memberID(for: original.writeContext) == nil)
        }
    }

    @Test func windowGuardSurvivesClosedSheetAndRecognizesTheSameStoresOnReopen() throws {
        try withStores { movies, users in
            users.activate(context: movies.ratingWriteContext)
            let window = MovieSearchProfileGuard()
            var changes = 0
            weak var oldSheet: MovieSearchCollection?
            do {
                let sheet = MovieSearchCollection(store: movies, userStore: users)
                oldSheet = sheet
                let bound = window.bind(to: sheet.profileGuard) { changes += 1 }
                #expect(bound)
            }
            #expect(oldSheet == nil)
            let previous = window.activationID
            let first = users.users[0]
            users.selectedUser = users.users[1]
            users.selectedUser = first
            #expect(window.activationID != previous)
            #expect(changes == 2)
            users.users = [users.users[1]]
            users.users = [first]
            #expect(changes == 4)
            let current = window.activationID

            let reopened = MovieSearchCollection(store: movies, userStore: users)
            let changed = window.bind(to: reopened.profileGuard) { changes += 1 }
            #expect(!changed)
            #expect(window.activationID == current)
            #expect(window.memberID(for: movies.ratingWriteContext) == first.id)
            let open = reopened.actionContext
            users.users = []
            users.users = [first]
            #expect(window.activationID != current)
            #expect(changes == 6)
            #expect(!reopened.isCurrent(open))
        }
    }

    @Test func acceptedBacklogImmediatelyUsesExistingMembershipAndDuplicateRules() throws {
        try withStores { movies, users in
            let collection = MovieSearchCollection(store: movies, userStore: users)
            let context = collection.actionContext
            let result = Fixture.result(id: 83)
            let first = try #require(collection.add(MovieSearchMapper.convertToMovie(result),
                                                    to: .backlog, actionContext: context))
            #expect(first.didInsert && first.destination == .backlog)
            #expect(MovieDiscoveryMembershipResolver.isKnown(result, watched: collection.watched,
                backlog: collection.backlog, localWatchedKeys: [], localBacklogKeys: []))
            let second = try #require(collection.add(MovieSearchMapper.convertToMovie(result),
                                                     to: .backlog, actionContext: context))
            #expect(!second.didInsert)
            #expect(collection.backlog.count == 1)
            let moved = try #require(collection.add(MovieSearchMapper.convertToMovie(result),
                                                    to: .watched, actionContext: context))
            #expect(moved.destination == .watched)
            #expect(collection.backlog.isEmpty && collection.watched.count == 1)
            #expect(collection.add(MovieSearchMapper.convertToMovie(result),
                                   to: .backlog, actionContext: context) == nil)
            #expect(collection.backlog.isEmpty)
        }
    }

    @Test func sameProfileMetadataKeepsActionsValidAndTitleYearFallbackStillDeduplicates() throws {
        try withStores { movies, users in
            let collection = MovieSearchCollection(store: movies, userStore: users)
            let context = collection.actionContext
            var renamed = try #require(users.selectedUser)
            renamed.name = "Neuer Anzeigename"
            users.selectedUser = renamed
            #expect(collection.isCurrent(context))
            let result = Fixture.result(id: 84)
            movies.backlogMovies = [Movie(title: result.title, year: "2024")]
            let accepted = try #require(collection.add(MovieSearchMapper.convertToMovie(result),
                                                       to: .backlog, actionContext: context))
            #expect(!accepted.didInsert)
            #expect(collection.backlog.count == 1)
            #expect(MovieDiscoveryMembershipResolver.matches(result, movie: collection.backlog[0]))
        }
    }

    @Test func delayedActionCannotAttributeAnAddToANewlySelectedProfile() async throws {
        let resources = DataSafetyResources(component: "search-delayed-action")
        defer { try? resources.dispose() }
        let movies = MovieStore(useCloud: false, dependencies: MovieStoreDependencies(
            persistence: resources.persistence, defaults: resources.defaults,
            networkIsAvailable: { false }, automaticallyStartCloudSync: false))
        let users = UserStore(useCloud: false, persistence: resources.persistence, defaults: resources.defaults)
        users.users = [User(name: "Profil A"), User(name: "Profil B")]
        users.selectedUser = users.users[0]
        let collection = MovieSearchCollection(store: movies, userStore: users)
        let original = collection.actionContext
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let pending = Task { @MainActor in
            await gate.wait()
            return collection.add(Fixture.movie(id: 85), to: .backlog, actionContext: original)
        }
        try await dataSafetyEventually("The captured action must be held before switching profiles.") { gate.isHolding }
        users.selectedUser = users.users[1]
        gate.release()
        let result = await pending.value
        #expect(result == nil)
        #expect(movies.movies.isEmpty && movies.backlogMovies.isEmpty)
        let current = try #require(collection.add(Fixture.movie(id: 85), to: .backlog,
                                                  actionContext: collection.actionContext))
        #expect(current.movie.addedById == users.users[1].id)
    }

    private func withStores(_ operation: (MovieStore, UserStore) throws -> Void) throws {
        try #require(DataSafetyRuntime.requiresIsolation && !DataSafetyRuntime.allowsLiveServices)
        let resources = DataSafetyResources(component: "search-actions")
        defer { try? resources.dispose() }
        let movies = MovieStore(useCloud: false, dependencies: MovieStoreDependencies(
            persistence: resources.persistence, defaults: resources.defaults,
            networkIsAvailable: { false }, automaticallyStartCloudSync: false,
            automaticallyLoadInitialCloudData: false, quickAddNow: { Date(timeIntervalSince1970: 10_000) },
            automaticallyEnrichMovieMetadata: false))
        let users = UserStore(useCloud: false, persistence: resources.persistence, defaults: resources.defaults,
                              automaticallyLoadInitialCloudData: false,
                              notificationIdentity: CompletionNotificationIdentity())
        users.users = [User(name: "Profil A"), User(name: "Profil B")]
        users.selectedUser = users.users[0]
        movies.movies = []
        movies.backlogMovies = []
        try operation(movies, users)
    }
}
