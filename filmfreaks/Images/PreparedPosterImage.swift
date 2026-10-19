internal import SwiftUI

/// Shared presentation adapter. Callers retain all framing, phases and actions.
/// The legacy image scale stays at 1; displayScale only determines target pixels.
struct PreparedPosterImage<Content: View>: View {
    private enum Source {
        case path(String?)
        case url(URL?)
    }
    private let source: Source
    private let pointSize: CGSize
    private let transaction: Transaction
    private let content: (AsyncImagePhase) -> Content
    @Environment(\.displayScale) private var displayScale
    @Environment(\.posterImageScope) private var scope

    init(path: String?, pointSize: CGSize, transaction: Transaction = Transaction(),
         @ViewBuilder content: @escaping (AsyncImagePhase) -> Content) {
        self.source = .path(path)
        self.pointSize = pointSize
        self.transaction = transaction
        self.content = content
    }

    init(url: URL?, pointSize: CGSize, transaction: Transaction = Transaction(),
         @ViewBuilder content: @escaping (AsyncImagePhase) -> Content) {
        self.source = .url(url)
        self.pointSize = pointSize
        self.transaction = transaction
        self.content = content
    }

    private var request: PosterImageRequest {
        switch source {
        case .path(let path):
            return PosterImageRequest(path: path, pointSize: pointSize, displayScale: displayScale, fillsBounds: true)
        case .url(let url):
            return PosterImageRequest(posterURL: url, pointSize: pointSize, displayScale: displayScale, fillsBounds: true)
        }
    }

    var body: some View {
        let request = self.request
        let scope = self.scope
        // Invalid/initial zero geometry never falls through to original-data decoding.
        CachedAsyncImage(url: request.target == nil ? nil : request.url,
                         transaction: transaction, targetPixelSize: request.target,
                         requestIdentity: scope?.identity,
                         isRequestCurrent: { scope?.isCurrent() ?? true }, content: content)
    }
}
