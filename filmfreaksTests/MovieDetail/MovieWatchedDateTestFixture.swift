import Foundation
internal import SwiftUI
import UIKit
import Combine
import Testing
@testable import filmfreaks

@MainActor
final class MovieWatchedDateTestFixture: ObservableObject {
    let resources: DataSafetyResources
    let store: MovieStore
    let users: UserStore
    private(set) lazy var feedback = MovieFeedbackStore(
        movies: store, users: users,
        disk: MovieFeedbackDisk(root: resources.rootURL, allowsAccess: { DataSafetyRuntime.requiresIsolation })
    )
    let displaySettings: DisplaySettings
    let editor = MovieDetailPersonalInfoEditor()
    let transport: WatchedDateOfflineMovieWriter
    let drafts: RatingDraftStore
    let unknownID: UUID
    let knownID: UUID
    let backlogID: UUID
    let oldDate: Date
    @Published var tab = 0 {
        didSet { nativeHost?.selectTab(tab) }
    }
    private(set) var detailAppearances = 0
    private(set) var detailDisappearances = 0
    var otherTabAppearances = 0
    @Published var width: CGFloat = 360
    @Published var textSize = DynamicTypeSize.large
    private var nativeHost: MovieWatchedDateNativeTabHost?

    var nativeSelectedTab: Int? { nativeHost?.selectedTab }
    var isDetailVisible: Bool { nativeHost?.isDetailVisible == true }
    var detailControllerID: ObjectIdentifier? { nativeHost?.detailControllerID }

    init(groupID: String? = nil) throws {
        let resources = DataSafetyResources(component: "watched-date")
        self.resources = resources
        let unknownID = UUID()
        let knownID = UUID()
        let backlogID = UUID()
        let oldDate = Date(timeIntervalSince1970: 1_500_000_000)
        self.unknownID = unknownID
        self.knownID = knownID
        self.backlogID = backlogID
        self.oldDate = oldDate
        resources.defaults.set(groupID, forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId)
        var unknown = Movie(id: unknownID, title: "Ohne Datum", year: "2020")
        unknown.groupId = groupID
        // Reading must not trim and rewrite historical personal metadata either.
        unknown.watchedLocation = "  Heimkino  "
        unknown.suggestedBy = "  Marc  "
        var known = Movie(id: knownID, title: "Alte Sichtung", year: "2016")
        known.groupId = groupID
        known.watchedDate = oldDate
        var backlog = Movie(id: backlogID, title: "Backlog", year: "2026")
        backlog.groupId = groupID
        try resources.persistence.saveMoviesImmediately([unknown, known], groupId: groupID)
        try resources.persistence.saveBacklogMoviesImmediately([backlog], groupId: groupID)
        let store = MovieStore(useCloud: false, dependencies: MovieStoreDependencies(
            persistence: resources.persistence, defaults: resources.defaults,
            networkIsAvailable: { false }, automaticallyStartCloudSync: false,
            automaticallyLoadInitialCloudData: false
        ))
        self.store = store
        users = UserStore(useCloud: false, persistence: resources.persistence, defaults: resources.defaults)
        displaySettings = DisplaySettings(defaults: resources.defaults)
        drafts = RatingDraftStore(rootURL: resources.rootURL)
        let transport = WatchedDateOfflineMovieWriter()
        self.transport = transport
        let originalContext = store.ratingWriteContext
        store.cloudSyncCoordinator = MovieCloudSyncCoordinator(
            cloudStore: transport, contextProvider: { [weak store] in store?.ratingWriteContext ?? originalContext },
            beginSync: {}, endSync: {}, networkIsAvailable: { false },
            pendingCountDidChange: { [weak store] count, group in store?.applyPendingCount(count, forGroupId: group) },
            batchDidSucceed: { _ in }, batchDidFail: { _, _ in }, dirtyJournal: store.movieDirtyJournal
        )
    }

    func binding(_ id: UUID, isBacklog: Bool = false) -> Binding<Movie> {
        Binding(
            get: { (isBacklog ? self.store.backlogMovies : self.store.movies).first { $0.id == id }
                ?? Movie(id: id, title: "Entfernt", year: "") },
            set: { updated in
                if isBacklog {
                    guard let index = self.store.backlogMovies.firstIndex(where: { $0.id == id }) else { return }
                    self.store.backlogMovies[index] = updated
                } else {
                    guard let index = self.store.movies.firstIndex(where: { $0.id == id }) else { return }
                    self.store.movies[index] = updated
                }
            }
        )
    }

    func activate(_ id: UUID, isBacklog: Bool = false) {
        editor.appear(movie: binding(id, isBacklog: isBacklog), isBacklog: isBacklog, store: store)
    }

    func mount(_ id: UUID, isBacklog: Bool = false, coordinator: MovieDetailLoadCoordinator? = nil) async throws {
        let coordinator = coordinator ?? MovieDetailLoadCoordinator(dependencies: .init(
            repository: TMDbMetadataRepository(dependencies: .init(
                fetchMovieDetails: { id in TMDbMovieDetails(id: id, title: "Lokal", vote_average: 0) },
                fetchMovieWatchProviders: { _, _ in nil }
            )), ingestPopularityFromCredits: { _, _ in }
        ))
        nativeHost?.close()
        let root = AnyView(WatchedDateLifecycleHost(fixture: self, movieID: id,
            isBacklog: isBacklog, coordinator: coordinator))
        let nativeHost = MovieWatchedDateNativeTabHost(detailView: root,
            detailDidAppear: { [weak self] in self?.detailAppearances += 1 },
            detailDidDisappear: { [weak self] in self?.detailDisappearances += 1 },
            otherDidAppear: { [weak self] in self?.otherTabAppearances += 1 })
        self.nativeHost = nativeHost
        nativeHost.show()
        try await dataSafetyEventually("Der echte Detail-Lifecycle wurde nicht aufgerufen.") {
            self.editor.target?.movieID == id && self.detailAppearances > 0 && self.isDetailVisible
        }
    }

    func cleanup() {
        nativeHost?.close()
        nativeHost = nil
        editor.invalidate()
        store.cloudSyncCoordinator?.pause()
        store.persistence.flushPendingWritesForTesting()
        try? resources.dispose()
    }
}

@MainActor
private struct WatchedDateLifecycleHost: View {
    @ObservedObject var fixture: MovieWatchedDateTestFixture
    let movieID: UUID
    let isBacklog: Bool
    let coordinator: MovieDetailLoadCoordinator?

    var body: some View {
        MovieDetailView(
            movie: fixture.binding(movieID, isBacklog: isBacklog), isBacklog: isBacklog,
            draftStore: fixture.drafts, uiDefaults: fixture.resources.defaults,
            loadCoordinator: coordinator, personalInfoEditor: fixture.editor
        )
        .frame(width: fixture.width)
        .environmentObject(fixture.store)
        .environmentObject(fixture.users)
        .environmentObject(fixture.feedback)
        .environmentObject(fixture.displaySettings)
        .environment(\.dynamicTypeSize, fixture.textSize)
    }
}

@MainActor
final class WatchedDateOfflineMovieWriter: MovieCloudBatchWriting {
    private(set) var calls = 0
    func modifyBatch(saveItems: [(Movie, Bool)], deleteIDs: [UUID], groupIdForDeletes: String?) async throws {
        calls += 1
        Issue.record("Eine reine Offline-Datumsprüfung darf keinen Filmtransport ausführen.")
    }
}
