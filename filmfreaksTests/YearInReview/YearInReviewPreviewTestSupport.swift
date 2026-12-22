#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

/// Delay the first reply *after* rasterization. Even if the caller cancels,
/// the gate still delivers those bytes (or the chosen failure) on release.
@MainActor
final class YearInReviewPreviewProbe {
    enum FirstReply {
        case png, invalidPNG, tooLong
    }

    let gate = SnapshotBuildTestGate()
    private let first: FirstReply
    private(set) var inputs: [YearInReviewCardContent] = []
    private(set) var versions: [YearInReviewPreviewVersion] = []
    private(set) var geometries: [YearInReviewCardGeometry] = []
    private(set) var lastPNG: Data?

    init(_ first: FirstReply = .png) {
        self.first = first
    }

    var renderer: YearInReviewPreviewRenderer {
        YearInReviewPreviewRenderer { content, version, cover, geometry in
            try await self.reply(content, version: version, cover: cover, geometry: geometry)
        }
    }

    private func reply(_ content: YearInReviewCardContent, version: YearInReviewPreviewVersion,
                       cover: PreparedImageBitmap?, geometry: YearInReviewCardGeometry) async throws -> Data {
        inputs.append(content)
        versions.append(version)
        geometries.append(geometry)
        let response = inputs.count == 1 ? first : .png
        let png: Data
        switch response {
        case .png:
            png = try await YearInReviewPreviewRenderer.local.render(content, version, cover: cover, geometry: geometry)
            lastPNG = png
        case .invalidPNG:
            png = Data([137, 80, 78, 71, 13, 10, 26, 10])
        case .tooLong:
            await gate.holdFirstBuild()
            throw YearInReviewPreviewError.titleTooLong
        }
        await gate.holdFirstBuild()
        return png
    }

    func holdFirst(in model: YearInReviewModel, cardID: UUID) async throws -> Task<Void, Never> {
        model.configurePreview(renderer)
        model.requestPreview(cardID: cardID)
        let first = try #require(model.previewTask)
        try await dataSafetyEventually("Die erste Bildantwort muss auf die Freigabe warten.") { self.gate.isHolding }
        if case .rendering = model.cardPreview {
            #expect(inputs.count == 1)
        } else {
            Issue.record("Vor der ersten Antwort muss die Vorschau in Arbeit bleiben.")
        }
        return first
    }
}

@MainActor
extension YearInReviewModel {
    func expectIdlePreview() {
        if case .idle = cardPreview {
            #expect(previewTask == nil)
        } else {
            Issue.record("Die Vorschau muss einschließlich möglicher Fehler verworfen sein.")
        }
    }

    func generateTestPreview(cardID: UUID) async throws -> YearInReviewPreview {
        requestPreview(cardID: cardID)
        let started = try #require(previewTask)
        await started.value
        #expect(previewTask == nil)
        return try #require(cardPreview.result)
    }
}
#endif
