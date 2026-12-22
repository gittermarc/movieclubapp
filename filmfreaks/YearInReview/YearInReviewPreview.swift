import CoreGraphics
import Foundation

/// These revisions never become PNG metadata. A change starts a new authorization cycle.
nonisolated struct YearInReviewPreviewVersion: Equatable, Sendable {
    let format: Int
    let layout: Int
    static let current = Self(format: 1, layout: 2)
}

nonisolated enum YearInReviewPreviewError: Error, Equatable, Sendable {
    case titleTooLong
    case coverUnavailable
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
    let hasCover: Bool
    let geometry: YearInReviewCardGeometry
    private let bitmap: PreparedImageBitmap
    var image: CGImage { bitmap.image }
    var debugDescription: String { "YearInReviewPreview" }

    fileprivate init(png: Data, text: String, bitmap: PreparedImageBitmap, hasCover: Bool,
                     geometry: YearInReviewCardGeometry) {
        self.png = png
        self.text = text
        self.bitmap = bitmap
        self.hasCover = hasCover
        self.geometry = geometry
    }
}

nonisolated struct YearInReviewPreviewRenderer: Sendable {
    typealias Encode = @Sendable (
        YearInReviewCardContent, YearInReviewPreviewVersion, PreparedImageBitmap?, YearInReviewCardGeometry
    ) async throws -> Data
    private let encode: Encode

    init(_ encode: @escaping Encode) { self.encode = encode }

    static let local = Self { content, version, cover, geometry in
        try await YearInReviewRasterWorker.shared.encode(content, version: version, cover: cover, geometry: geometry)
    }

    func render(_ content: YearInReviewCardContent, _ version: YearInReviewPreviewVersion,
                cover: PreparedImageBitmap? = nil, geometry: YearInReviewCardGeometry = .card) async throws -> Data {
        try Task.checkCancellation()
        if cover != nil {
            guard content.highlights.contains(where: {
                if case .title = $0 { return true }
                return false
            }) else { throw YearInReviewPreviewError.coverUnavailable }
        }
        return try await encode(content, version, cover, geometry)
    }

    func preview(_ content: YearInReviewCardContent, version: YearInReviewPreviewVersion,
                 cover: PreparedImageBitmap? = nil, geometry: YearInReviewCardGeometry = .card) async throws
        -> YearInReviewPreview {
        try Task.checkCancellation()
        let bytes = try await render(content, version, cover: cover, geometry: geometry)
        try Task.checkCancellation()
        let image = try await YearInReviewRasterWorker.shared.decode(bytes, geometry: geometry)
        try Task.checkCancellation()
        return YearInReviewPreview(png: bytes, text: YearInReviewCardText.plainText(for: content),
                                   bitmap: image, hasCover: cover != nil, geometry: geometry)
    }
}
