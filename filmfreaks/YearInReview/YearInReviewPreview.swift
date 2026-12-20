import CoreGraphics
import Foundation

/// These revisions never become PNG metadata. A change starts a new authorization cycle.
nonisolated struct YearInReviewPreviewVersion: Equatable, Sendable {
    let format: Int
    let layout: Int
    static let current = Self(format: 1, layout: 1)
}

nonisolated enum YearInReviewPreviewError: Error, Equatable, Sendable {
    case titleTooLong
    case unavailable
}

nonisolated enum YearInReviewPreviewState: Sendable {
    case idle
    case rendering
    case failed(YearInReviewPreviewError)
    case ready(YearInReviewPreview)

    var result: YearInReviewPreview? {
        guard case .ready(let preview) = self else { return nil }
        return preview
    }
}

/// Keep the exact PNG that was decoded. No renderer, owner, lease or domain object.
nonisolated final class YearInReviewPreview: Sendable, CustomDebugStringConvertible {
    let png: Data
    let text: String
    private let bitmap: PreparedImageBitmap
    var image: CGImage { bitmap.image }
    var debugDescription: String { "YearInReviewPreview" }

    fileprivate init(png: Data, text: String, bitmap: PreparedImageBitmap) {
        self.png = png
        self.text = text
        self.bitmap = bitmap
    }
}

nonisolated struct YearInReviewPreviewRenderer: Sendable {
    let render: @Sendable (YearInReviewCardContent, YearInReviewPreviewVersion) async throws -> Data

    static let local = Self { content, version in
        try await YearInReviewRasterWorker.shared.encode(content, version: version)
    }

    func preview(_ content: YearInReviewCardContent, version: YearInReviewPreviewVersion) async throws
        -> YearInReviewPreview {
        try Task.checkCancellation()
        let bytes = try await render(content, version)
        try Task.checkCancellation()
        let image = try await YearInReviewRasterWorker.shared.decode(bytes)
        try Task.checkCancellation()
        return YearInReviewPreview(png: bytes, text: YearInReviewCardText.plainText(for: content), bitmap: image)
    }
}
