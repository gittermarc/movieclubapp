#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

/// Real local catalog and image queue. Only the two byte sources are synthetic.
@MainActor
final class YearInReviewPosterNetworkProbe {
    private typealias Club = YearInReviewHistory
    typealias Request = YearInReviewImageRequest
    private let context: YearInReviewImageContext
    private let catalog: YearInReviewImageCatalog
    private let bitmap: PreparedImageBitmap
    private let held: Int
    private var active = 0
    private(set) var peak = 0
    private(set) var reads: [UUID] = []
    private(set) var downloads: [URL] = []
    private(set) var notifications = 0
    var valid = true
    var cached: Set<UUID> = []
    var failing: Set<String> = []
    let gate = SnapshotBuildTestGate()

    init(_ paths: [String?] = [], held: Int = 0) async throws {
        self.held = held
        let movies = paths.enumerated().map { index, path in
            var movie = Club.film(UInt8(31 + index), "Film", Club.now)
            movie.posterPath = path
            return movie
        }
        let source = try Club.source(movies)
        let index = source.index(calendar: Club.calendar)
        catalog = try #require(source.imageCatalog(for: index))
        let zone = try #require(TimeZone(secondsFromGMT: 0))
        let moment = YearInReviewMoment(now: Club.now, timeZone: zone, locale: Locale(identifier: "de_DE"))
        context = YearInReviewImageContext(
            generation: UUID(), scope: index.scope, revision: index.libraryRevision, day: moment.day,
            year: 2026, perspective: .club, memberID: nil, profileActivation: UUID(),
            isolated: DataSafetyRuntime.requiresIsolation
        )
        bitmap = try await ImagePreparationWorker().prepare(
            ImageArtworkTestSupport.png, target: ImageArtworkTestSupport.target
        )
    }

    var client: YearInReviewImageClient {
        YearInReviewImageClient(load: { [self] evidence, _ in
            await read(evidence.filmID)
        }, posterLoader: { [self] url, _ in
            try await download(url)
        })
    }

    func makeSession() -> YearInReviewImageSession {
        let session = YearInReviewImageSession(client: client)
        session.catalog = catalog
        return session
    }

    func show(_ session: YearInReviewImageSession, _ current: [Request], next: [Request] = [],
              distinguishPosters: Bool = false) -> UUID {
        let scene = YearInReviewImageScene(current, distinguishPosters: distinguishPosters)
        let plan = YearInReviewImagePlan(current: scene, next: .init(next))
        let scope = PosterImageScope(identity: "fixture") { self.valid }
        return session.replace(with: plan, context: context, scope: scope) {
            self.notifications += 1
        }
    }

    func waitUntilHeld() async throws {
        try await dataSafetyEventually("Die erwarteten Posterabrufe müssen gleichzeitig ausstehen.") {
            self.gate.pendingWaitCount == self.held
        }
    }

    func wait(_ session: YearInReviewImageSession) async throws {
        try await dataSafetyEventually("Auch zurückgezogene Bildaufträge müssen beendet sein.") {
            session.workers.isEmpty
        }
    }

    private func read(_ id: UUID) -> PreparedImageBitmap? {
        reads.append(id)
        peak = max(active + 1, peak)
        return cached.contains(id) ? bitmap : nil
    }

    private func download(_ url: URL) async throws -> PreparedImageBitmap {
        active += 1
        defer { active -= 1 }
        peak = max(active, peak)
        downloads.append(url)
        if downloads.count <= held { await gate.wait() }
        if failing.contains(url.lastPathComponent) { throw URLError(.notConnectedToInternet) }
        return bitmap
    }
}
#endif
