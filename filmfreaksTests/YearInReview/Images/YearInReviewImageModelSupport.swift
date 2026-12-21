#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import CoreGraphics
import Testing
@testable import filmfreaks

@MainActor
extension YearInReviewModelSetup {
    func openImages(
        _ client: YearInReviewImageClient, work: YearInReviewWork = .local
    ) async throws -> YearInReviewOpening {
        let clock = YearInReviewClock {
            YearInReviewMoment(now: self.now, timeZone: self.zone, locale: Locale(identifier: "de_DE"))
        }
        let opening = YearInReviewOpening(id: UUID(), context: movies.ratingWriteContext)
        let model = try #require(opening.start(movies: movies, users: users, clock: clock,
                                               work: work, imageClient: client))
        _ = try await model.finishedSnapshot()
        #expect(model.imageCatalogForTesting == nil)
        #expect(model.imageWorkersForTesting.isEmpty)
        return opening
    }
}

extension YearInReviewImageRequest {
    static func poster(_ key: UInt8, scale: CGFloat = 1) throws -> Self {
        let spec = try #require(YearInReviewImageSpec(
            kind: .poster, pointSize: CGSize(width: 64, height: 96), displayScale: scale
        ))
        return Self(filmID: YearInReviewHistory.id(key), spec: spec)
    }
}

extension YearInReviewImageState {
    var isHidden: Bool {
        if case .empty = self { return true }
        return false
    }

    var bitmap: PreparedImageBitmap? {
        guard case .ready(let bitmap) = self else { return nil }
        return bitmap
    }
}

@MainActor
extension YearInReviewModel {
    func startImages(
        _ current: [YearInReviewImageRequest], month: Int? = nil, next: YearInReviewImageScene = .init([])
    ) throws -> UUID {
        let plan = YearInReviewImagePlan(current: .init(current, month: month), next: next)
        let access = try #require(imageAccess)
        return try #require(prepareImages(plan, access: access))
    }

    func waitForImages() async throws {
        try await dataSafetyEventually("Die Bildaufträge müssen einschließlich verspäteter Rückgaben enden.") {
            self.imageWorkersForTesting.isEmpty
        }
    }
}

/// A controlled client that can ignore cancellation and return a late success or failure.
@MainActor
final class YearInReviewImageProbe {
    let gate = SnapshotBuildTestGate()
    private let held: Int
    private let failHeld: Bool
    private let bitmap: PreparedImageBitmap
    private(set) var requests: [YearInReviewImageRequest] = []
    private(set) var peak = 0
    private var active = 0

    init(held: Int = 0, failHeld: Bool = false) async throws {
        self.held = held
        self.failHeld = failHeld
        bitmap = try await ImagePreparationWorker().prepare(
            ImageArtworkTestSupport.png, target: ImageArtworkTestSupport.target
        )
    }

    var client: YearInReviewImageClient {
        YearInReviewImageClient { [self] evidence, spec in
            try await answer(.init(filmID: evidence.filmID, spec: spec))
        }
    }

    private func answer(_ request: YearInReviewImageRequest) async throws -> PreparedImageBitmap {
        active += 1
        defer { active -= 1 }
        peak = max(active, peak)
        requests.append(request)
        if requests.count <= held {
            await gate.wait()
            if failHeld { throw URLError(.cannotDecodeContentData) }
        }
        return bitmap
    }

    func waitUntilHeld() async throws {
        try await dataSafetyEventually("Die vorgesehenen Bildanfragen müssen gleichzeitig ausstehen.") {
            self.gate.pendingWaitCount == self.held
        }
    }
}
#endif
