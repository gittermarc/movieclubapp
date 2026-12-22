#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import CoreGraphics
import Testing
@testable import filmfreaks

/// Real September index, role admission, catalog and scheduling. The injected
/// endpoints never have access to production caches or transport.
@MainActor
final class YearInReviewPortraitProbe {
    typealias Request = YearInReviewImageRequest
    private typealias Club = YearInReviewHistory
    let context: YearInReviewImageContext
    let index: YearInReviewIndex
    let catalog: YearInReviewImageCatalog
    private let bitmap: PreparedImageBitmap
    private let held: Int
    private var active = 0
    private(set) var peak = 0
    private(set) var reads: [UUID] = []
    private(set) var people: [Int] = []
    private(set) var images: [URL] = []
    private(set) var targets: [ImagePixelSize] = []
    let gate = SnapshotBuildTestGate()
    var valid = true
    var failures: Set<String> = []
    var special: [Int: YearInReviewPortraitSource] = [:]
    var failDetails = false

    static func movies() -> [Movie] {
        Club.watched.map { movie in
            var copy = movie
            copy.cast = [601, 602, 603, 604].map { CastMember(personId: $0, name: "Liv") }
            copy.directors = [CastMember(personId: 701, name: "Ada"), CastMember(personId: 601, name: "Liv")]
            copy.tmdbId = Int(movie.id.uuid.15)
            copy.posterPath = "/cover-\(movie.id.uuid.15).jpg"
            return copy
        }
    }

    init(held: Int = 0) async throws {
        self.held = held
        let source = try Club.source(Self.movies())
        let index = source.index(calendar: Club.calendar)
        self.index = index
        catalog = try #require(source.imageCatalog(for: index))
        let zone = try #require(TimeZone(secondsFromGMT: 0))
        let moment = YearInReviewMoment(now: Club.now, timeZone: zone, locale: Locale(identifier: "de_DE"))
        context = YearInReviewImageContext(
            generation: UUID(), scope: index.scope, revision: index.libraryRevision, day: moment.day,
            year: 2026, perspective: .personal, memberID: Club.a.id, profileActivation: UUID(),
            isolated: DataSafetyRuntime.requiresIsolation
        )
        bitmap = try await ImagePreparationWorker().prepare(
            ImageArtworkTestSupport.png, target: ImageArtworkTestSupport.target
        )
    }

    func face(_ person: Int, role: YearInReviewCreditRole? = .cast, film: UInt8 = 11,
              more: [UInt8] = [], size: CGFloat = 110) throws -> Request {
        let spec = try #require(YearInReviewImageSpec(
            kind: .portrait(personID: person), pointSize: CGSize(width: size, height: size), displayScale: 2
        ))
        return Request(filmID: Club.id(film), spec: spec, role: role, otherFilmIDs: more.map { Club.id($0) })
    }

    func client(local: YearInReviewImageClient = .empty) -> YearInReviewImageClient {
        YearInReviewImageClient(lookup: { [self] evidence, spec in
            await record(evidence.filmID)
            if spec.kind == .poster { return YearInReviewImageLookup(poster: evidence.posterPath) }
            return try await local.lookup(evidence, spec)
        }, posterLoader: { [self] url, target in
            try await image(url, target)
        }, personLoader: { [self] id in
            try await details(id)
        })
    }

    func makeSession(local: YearInReviewImageClient = .empty) -> YearInReviewImageSession {
        let session = YearInReviewImageSession(client: client(local: local))
        session.catalog = catalog
        return session
    }

    func show(_ session: YearInReviewImageSession, _ current: [Request], next: [Request] = [],
              context overrideContext: YearInReviewImageContext? = nil) -> UUID {
        let context = overrideContext ?? self.context
        let scene = YearInReviewImageScene(current).admitted(in: index, context: context)
        let upcoming = YearInReviewImageScene(next).admitted(in: index, context: context)
        let scope = PosterImageScope(identity: "test") { self.valid }
        return session.replace(with: .init(current: scene, next: upcoming), context: context, scope: scope) {}
    }

    func waitUntilHeld() async throws {
        try await dataSafetyEventually("Die beiden Abrufarten teilen sich zwei Plätze.") {
            self.gate.pendingWaitCount == self.held
        }
    }

    func wait(_ session: YearInReviewImageSession) async throws {
        try await dataSafetyEventually("Auch widerrufene Antworten müssen zurückgekehrt sein.") {
            session.workers.isEmpty
        }
    }

    private func record(_ id: UUID) { reads.append(id) }

    private func details(_ id: Int) async throws -> YearInReviewPortraitSource? {
        active += 1
        defer { active -= 1 }
        peak = max(active, peak)
        people.append(id)
        if images.count + people.count <= held { await gate.wait() }
        if failDetails { throw URLError(.notConnectedToInternet) }
        return special[id] ?? YearInReviewPortraitSource(id: id, path: "/p\(id).jpg")
    }

    private func image(_ url: URL, _ target: ImagePixelSize) async throws -> PreparedImageBitmap {
        active += 1
        defer { active -= 1 }
        peak = max(active, peak)
        images.append(url)
        targets.append(target)
        if images.count + people.count <= held { await gate.wait() }
        if failures.contains(url.lastPathComponent) { throw URLError(.notConnectedToInternet) }
        return bitmap
    }
}
#endif
