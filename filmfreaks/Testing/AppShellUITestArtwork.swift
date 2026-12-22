#if DEBUG
import Foundation
import Combine

@MainActor
final class AppShellUITestArtwork: ObservableObject {
    @Published private(set) var state = "not-requested"
    @Published private(set) var publicationIdentity = "none"
    @Published private(set) var publicationURL = "none"
    @Published private(set) var publicationTarget = "none"
    @Published private(set) var cacheClearCount = 0
    private(set) var posterRequestCount = 0
    let source: AppShellUITestArtworkSource
    private let store: ImageCacheStore

    init() {
        let source = AppShellUITestArtworkSource(scenario: AppShellUITestConfiguration.clubArtworkScenario ?? "success")
        self.source = source
        store = ImageCacheStore(
            directory: AppShellUITestConfiguration.rootURL.appendingPathComponent("ArtworkCache", isDirectory: true),
            source: .local { try await source.load($0) }
        )
    }

    lazy var client: CachedImageClient = {
        var client = CachedImageClient(store: store)
        client.observe = { [weak self] request, state in
            guard let self, let identity = request.identity,
                  identity.hasSuffix(AppShellUITestClubData.nextNightID.uuidString) else { return }
            // Count starts even if the request has no URL or is served from the local cache.
            if state == .loading || state == .empty { self.posterRequestCount += 1 }
            self.state = state.rawValue
            self.publicationIdentity = identity
            self.publicationURL = request.url?.absoluteString ?? "none"
            self.publicationTarget = request.target.map { "\($0.width)x\($0.height)" } ?? "none"
        }
        return client
    }()

    func clearImages() async {
        await store.removeAll()
        cacheClearCount += 1
    }
}

/// This transport cannot perform network I/O. Its delayed reply deliberately
/// ignores consumer cancellation so stale-publication checks are exercised.
actor AppShellUITestArtworkSource {
    private let scenario: String
    private var held: Bool
    private var waiters: [CheckedContinuation<Void, Never>] = []

    init(scenario: String) {
        self.scenario = scenario
        held = scenario == "delayed"
    }

    func load(_ url: URL) async throws -> Data {
        if held { await withCheckedContinuation { waiters.append($0) } }
        if scenario == "failure" { throw URLError(.notConnectedToInternet) }
        if scenario == "corrupt" { return Data("Invalid local image".utf8) }
        if scenario == "browsing" { return AppShellUITestBrowsingArtwork.png }
        return AppShellUITestArtworkData.png
    }

    func release() {
        held = false
        let pending = waiters
        waiters.removeAll()
        pending.forEach { $0.resume() }
    }
}

nonisolated enum AppShellUITestArtworkData {
    /// A tiny local two-tone 120x180 PNG, unrelated to TMDb or user files.
    static let png = Data(base64Encoded:
        "iVBORw0KGgoAAAANSUhEUgAAAHgAAAC0CAIAAADQLH9KAAABWklEQVR4nO3QQQ2AQBDAwPOCD14oQAu60HgulqRMUgHNrOO8NdD6/OAngQbdCjToVqBBtwINuhVo0K1Ag24FGnQr0KBbgQbdCjToVqBBtwINuhVo0K1Ag24FGnQr0KBbgQbdCjToVqBBtwINuhVo0K1Ag24FGnQr0KBbgQbdCjToVqBBtwINuhVo0K1Ag24FGnQr0KBbgQbdCjToVqBBtwINuhVo0K1Ag24FGnQr0KBbgQbdCjToVqBBtwINutV6n0sDgQbdCjToVqBBtwINuhVo0K1Ag24FGnQr0KBbgQbdCjToVqBBtwINuhVo0K1Ag24FGnQr0KBbgQbdCjToVqBBtwINuhVo0K1Ag24FGnQr0KBbgQbdCjToVqBBtwINuhVo0K1Ag24FGnQr0KBbgQbdCjToVqBBtwINuhVo0K1Ag24FGnQr0KBbgQbdCjToVqBBtwINuhXooTbuN4PZJRXdLQAAAABJRU5ErkJggg=="
    )!
}
#endif
