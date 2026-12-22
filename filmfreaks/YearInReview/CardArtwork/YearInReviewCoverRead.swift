import CoreGraphics
import Foundation

/// One local poster read inside the opening's two-slot image budget.
/// Cancelling wakes the preview immediately. A slow reader retains its
/// image slot until it actually returns.
@MainActor
final class YearInReviewCoverRead {
    private let grant: YearInReviewCoverGrant
    private let year: Int
    private let perspective: YearInReviewPerspective
    private let member: UUID?
    private let current: @MainActor () -> Bool
    private var reply: CheckedContinuation<PreparedImageBitmap?, Never>?
    private var worker: Task<Void, Never>?
    private var cancelled = false

    init(grant: YearInReviewCoverGrant, year: Int, perspective: YearInReviewPerspective,
         member: UUID?, current: @escaping @MainActor () -> Bool) {
        self.grant = grant
        self.year = year
        self.perspective = perspective
        self.member = member
        self.current = current
    }

    func isCurrent() -> Bool {
        !cancelled && !Task.isCancelled && grant.valid && current()
    }

    func start(in session: YearInReviewImageSession, catalog: YearInReviewImageCatalog) async throws
        -> PreparedImageBitmap {
        guard isCurrent() else { throw YearInReviewPreviewError.coverUnavailable }
        let bitmap: PreparedImageBitmap? = await withCheckedContinuation { continuation in
            reply = continuation
            session.enqueueCover(self, catalog: catalog)
        }
        try Task.checkCancellation()
        guard isCurrent(), let bitmap else { throw YearInReviewPreviewError.coverUnavailable }
        return bitmap
    }

    func begin(using client: YearInReviewImageClient, catalog: YearInReviewImageCatalog,
               finished: @escaping @MainActor () -> Void) -> Task<Void, Never> {
        let task = Task { @MainActor in
            let bitmap = try? await lookup(using: client, catalog: catalog)
            complete(bitmap)
            finished()
        }
        worker = task
        return task
    }

    func cancel() {
        cancelled = true
        worker?.cancel()
        complete(nil)
    }

    private func complete(_ result: PreparedImageBitmap?) {
        worker = nil
        let live = reply
        reply = nil
        live?.resume(returning: result)
    }

    private func lookup(using client: YearInReviewImageClient, catalog: YearInReviewImageCatalog) async throws
        -> PreparedImageBitmap? {
        guard isCurrent(), client.supportsLocalPosters,
              let spec = YearInReviewImageSpec(kind: .poster, pointSize: CGSize(width: 480, height: 720),
                                                displayScale: 1) else { return nil }
        let id = grant.filmID
        let rows = try await catalog.evidence(for: [id], year: year, perspective: perspective, memberID: member)
        guard isCurrent(), let row = rows[id], row.filmID == id, row.posterPath == grant.posterPath else { return nil }
        // Strip the metadata lookup key. No alternate artwork from cached
        // details is covered by this particular grant. Never call download.
        let exact = YearInReviewImageEvidence(filmID: id, posterPath: row.posterPath, tmdbID: nil)
        guard let bitmap = try await client.load(exact, spec), isCurrent(),
              bitmap.image.width > 0, bitmap.image.height > 0,
              bitmap.image.width <= spec.target.width, bitmap.image.height <= spec.target.height else { return nil }
        return bitmap
    }
}
