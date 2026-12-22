import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct ContentActivitySourceBindingTests {
    @Test func sharedObservationProjectsStoreChangesAndRebindDoesNotRebuild() async throws {
        try await withActivitySources { sources in
            let calls = ActivityBuildCounter()
            let model = ContentActivityPreviewModel(snapshotBuilder: { inputs in
                calls.record()
                return ContentActivityPreviewSnapshotBuilder.build(input: .init(
                    watchedMovies: inputs.watchedMovies, backlogMovies: inputs.backlogMovies,
                    movieNightEvents: inputs.movieNightEvents, ratingDisplayMode: inputs.ratingDisplayMode
                ))
            })
            sources.bind(model)
            try await dataSafetyEventually("Shared activity did not publish.") { !model.isBuilding }
            let initialCalls = calls.count
            sources.bind(model)
            #expect(calls.count == initialCalls)
            #expect(!calls.ranOnMainThread)

            sources.movies.movies = [Movie(title: "New", year: "2026", addedAt: Date())]
            try await dataSafetyEventually("Store change did not update shared activity.") {
                model.snapshot(for: sources.context)?.allItems.first?.movieEvent?.movieTitle == "New"
            }
            #expect(calls.count > initialCalls)

            sources.users.selectedUser = User(name: "Removed profile")
            let invalidProfile = sources.context
            #expect(!invalidProfile.isAvailable)
            #expect(model.snapshot(for: invalidProfile) == nil)
            try await dataSafetyEventually("Invalid-profile activity did not reproject.") {
                model.snapshot(for: invalidProfile) != nil
            }
            #expect(model.snapshot(for: invalidProfile)?.allItems.count == 1)
        }
    }

    @Test func coalescedAppearanceChangesDoNotRebuildActivityButRatingModeDoes() async throws {
        try await withActivitySources { sources in
            let calls = ActivityBuildCounter()
            let model = ContentActivityPreviewModel(snapshotBuilder: { inputs in
                calls.record()
                return ContentActivityPreviewSnapshotBuilder.build(input: .init(
                    watchedMovies: inputs.watchedMovies, backlogMovies: inputs.backlogMovies,
                    movieNightEvents: inputs.movieNightEvents, ratingDisplayMode: inputs.ratingDisplayMode
                ))
            })
            var received: [RatingDisplayMode] = []
            var update: Task<Void, Never>?
            let binding = ContentActivitySourceBinding(
                movieStore: sources.movies, movieNightStore: sources.nights,
                userStore: sources.users, displaySettings: sources.display
            ) { inputs in
                update = model.update(inputs)
                received.append(inputs.ratingDisplayMode)
            }
            defer { withExtendedLifetime(binding) {} }
            binding.refresh()
            await update?.value
            let revision = model.revision
            let deliveries = received.count
            try #require(calls.count == 1)

            sources.display.surfaceStyle = .redCarpet
            sources.display.colorScheme = .dark
            sources.display.accentColor = .brown
            try await dataSafetyEventually("Appearance observation did not settle.") {
                received.count > deliveries
            }
            await update?.value
            #expect(received.count == deliveries + 1)
            #expect(received.last == .ratingAverage)
            #expect(sources.resources.defaults.string(forKey: DisplaySettings.Keys.surfaceStyle) == "redCarpet")
            #expect(calls.count == 1)
            #expect(model.revision == revision)

            sources.display.ratingDisplayMode = .fazitAverage
            try await dataSafetyEventually("The rating change did not reach the activity model.") {
                received.last == .fazitAverage
            }
            await update?.value
            #expect(calls.count == 2)
            #expect(model.revision == revision + 1)
        }
    }

    @Test func bindingAndSnapshotReadsDoNotWriteDomainFilesPreferencesOrViewedState() async throws {
        try await withActivitySources { sources in
            sources.movies.movies = [Movie(title: "Film", year: "2026", addedAt: Date())]
            sources.resources.persistence.flushPendingWritesForTesting()
            let filesBefore = try sources.fileBytes()
            let defaultsBefore = sources.resources.defaults.persistentDomain(forName: sources.resources.suiteName)
            let model = ContentActivityPreviewModel()
            sources.bind(model)
            try await dataSafetyEventually("Activity did not publish.") { !model.isBuilding }
            let snapshot = try #require(model.snapshot(for: sources.context))
            #expect(snapshot.items.count == 1)
            _ = ContentActivityPreviewSnapshotBuilder.newEventsCount(
                in: snapshot.allItems, currentUserId: sources.users.selectedUser?.id,
                currentUserName: sources.users.selectedUser?.name, unseenThreshold: .distantPast
            )
            sources.resources.persistence.flushPendingWritesForTesting()
            #expect(try sources.fileBytes() == filesBefore)
            #expect(NSDictionary(dictionary: sources.resources.defaults.persistentDomain(
                forName: sources.resources.suiteName) ?? [:]).isEqual(to: defaultsBefore ?? [:]))
            #expect(GroupActivitySessionStateStore.lastViewedAt(
                groupId: sources.context.groupId, userId: sources.users.selectedUser?.id,
                userName: sources.users.selectedUser?.name, defaults: sources.resources.defaults
            ) == nil)
        }
    }
}

@MainActor
private struct ActivityTestSources {
    let resources: DataSafetyResources
    let movies: MovieStore
    let nights: MovieNightStore
    let users: UserStore
    let display: DisplaySettings

    var context: ContentPersonalRatingContext {
        .init(groupId: movies.currentGroupId, userGroupId: users.currentGroupId,
              selectedUser: users.selectedUser, members: users.users, writeContext: movies.ratingWriteContext)
    }

    func bind(_ model: ContentActivityPreviewModel) {
        model.bind(movieStore: movies, movieNightStore: nights, userStore: users, displaySettings: display)
    }

    func fileBytes() throws -> [String: Data] {
        guard let files = FileManager.default.enumerator(at: resources.rootURL,
            includingPropertiesForKeys: [.isRegularFileKey]) else { return [:] }
        var result: [String: Data] = [:]
        for case let url as URL in files where try url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true {
            result[url.path] = try Data(contentsOf: url)
        }
        return result
    }
}

@MainActor
private func withActivitySources(_ operation: (ActivityTestSources) async throws -> Void) async throws {
    let resources = DataSafetyResources(component: "activity-source-tests")
    let movies = MovieStore(useCloud: false, dependencies: .init(
        persistence: resources.persistence, defaults: resources.defaults,
        networkIsAvailable: { false }, automaticallyStartCloudSync: false
    ))
    let nights = MovieNightStore(useCloud: false,
        persistence: MovieNightLocalPersistence(baseDirectory: resources.rootURL), defaults: resources.defaults)
    let users = UserStore(useCloud: false, persistence: resources.persistence, defaults: resources.defaults)
    let member = User(name: "Marc")
    users.users = [member]
    users.selectedUser = member
    let display = DisplaySettings(defaults: resources.defaults)
    let sources = ActivityTestSources(resources: resources, movies: movies, nights: nights, users: users, display: display)
    do {
        await nights.initialLoadTask?.value
        try await operation(sources)
        await nights.flushPendingPersistence()
        try resources.dispose()
    } catch {
        await nights.flushPendingPersistence()
        try? resources.dispose()
        throw error
    }
}

nonisolated private final class ActivityBuildCounter: @unchecked Sendable {
    private let lock = NSLock()
    private var value = 0
    private var mainThread = false
    var count: Int { lock.withLock { value } }
    var ranOnMainThread: Bool { lock.withLock { mainThread } }
    /// Sample the thread synchronously, at the same instant as the builder call.
    func record() {
        let isMainThread = Thread.isMainThread
        lock.withLock {
            value += 1
            mainThread = mainThread || isMainThread
        }
    }
}
