#if DEBUG && targetEnvironment(simulator) && TMC_FILMJAHR_VISUAL
internal import CoreGraphics
import Foundation
@testable import filmfreaks

private extension ImageCacheStore {
    var visualPreparedBytes: Int { prepared.totalBytes }
}

/// Supply local, encoded bytes to an actual ImageCacheStore. Record decoder
/// work separately from lookups, including a rejected, malformed source.
actor YearInReviewVisualBytes: ImagePreparing {
    private let posters: [String: Data]
    private let faults: Bool
    private let decoder = ImagePreparationWorker()
    private(set) var preparations = 0
    private(set) var missing = 0
    private(set) var corrupt = 0
    private(set) var loads = 0

    init(posters: [String: Data], faults: Bool) {
        self.posters = posters
        self.faults = faults
    }

    func read(_ url: URL) throws -> Data {
        try Task.checkCancellation()
        loads += 1
        let name = url.lastPathComponent
        guard let data = posters[name] else { throw URLError(.badURL) }
        if faults && "/" + name == ShellYearPoster.bridge.path {
            missing += 1
            throw URLError(.fileDoesNotExist)
        }
        if faults && "/" + name == ShellYearPoster.harbor.path { return Data([0, 1, 2, 3]) }
        return data
    }

    func prepare(_ data: Data, target: ImagePixelSize) async throws -> PreparedImageBitmap {
        preparations += 1
        do {
            let bitmap = try await decoder.prepare(data, target: target)
            guard bitmap.image.width <= target.width, bitmap.image.height <= target.height else {
                throw URLError(.dataLengthExceedsMaximum)
            }
            return bitmap
        } catch {
            if faults && data == Data([0, 1, 2, 3]) { corrupt += 1 }
            throw error
        }
    }
}

@MainActor
final class YearInReviewVisualSource {
    private let folder: URL
    private let transport: ImageDataSource
    private let images: ImageCacheStore
    private let local: YearInReviewImageClient
    let bytes: YearInReviewVisualBytes
    let gate = SnapshotBuildTestGate()
    var hold = false
    private var active = 0
    private(set) var peak = 0
    private(set) var reads = 0
    private(set) var hits = 0
    private(set) var transfers = 0
    private(set) var liveRequests = 0

    init(posters: [String: Data], faults: Bool = false) {
        let folder = DataSafetyRuntime.makeIsolatedRoot(component: "filmjahr-visual")
        let bytes = YearInReviewVisualBytes(posters: posters, faults: faults)
        let transport = ImageDataSource.local { url in try await bytes.read(url) }
        let images = ImageCacheStore(directory: folder.appendingPathComponent("posters", isDirectory: true),
                                     source: transport, preparer: bytes)
        self.folder = folder
        self.transport = transport
        self.bytes = bytes
        self.images = images
        local = YearInReviewImageClient(images: images, metadata: TMDbMetadataCacheFileStore(baseDirectory: folder),
                                        now: { YearInReviewVisualFixture.now })
    }

    func dispose() {
        gate.release()
        try? FileManager.default.removeItem(at: folder)
    }

    var cachedBytes: Int {
        get async { await images.visualPreparedBytes }
    }

    var client: YearInReviewImageClient {
        YearInReviewImageClient(load: { [self] evidence, spec in
            try await lookup(evidence, spec)
        }, posterLoader: { [self] url, target in
            try await load(url, target)
        })
    }

    private func begin() throws {
        guard DataSafetyRuntime.requiresIsolation, !DataSafetyRuntime.allowsLiveServices,
              !transport.requiresLiveServices else {
            liveRequests += 1
            throw DataSafetyIsolationError.liveServiceDisabled
        }
        active += 1
        peak = max(peak, active)
    }

    private func lookup(_ evidence: YearInReviewImageEvidence,
                        _ spec: YearInReviewImageSpec) async throws -> PreparedImageBitmap? {
        try begin()
        defer { active -= 1 }
        reads += 1
        let result = try await local.load(evidence, spec)
        if result != nil { hits += 1 }
        // Hold the real result, including after cancellation, to exercise
        // the opening's acceptance guard rather than a synthetic failure.
        if hold { await gate.wait() }
        return result
    }

    private func load(_ url: URL, _ target: ImagePixelSize) async throws -> PreparedImageBitmap {
        try begin()
        defer { active -= 1 }
        transfers += 1
        return try await images.preparedImage(for: url, target: target)
    }
}
#endif
