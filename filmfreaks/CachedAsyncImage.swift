internal import SwiftUI

/// Existing URL/scale/transaction calls keep their original meaning. Explicit
/// physical target pixels opt in to background thumbnail preparation.
struct CachedAsyncImage<Content: View>: View {
    private let url: URL?
    private let scale: CGFloat
    private let transaction: Transaction
    private let targetPixelSize: ImagePixelSize?
    private let requestIdentity: String?
    private let isRequestCurrent: @MainActor @Sendable () -> Bool
    private let content: (AsyncImagePhase) -> Content

    @Environment(\.cachedImageClient) private var client
    @StateObject private var model = CachedImageLoadModel()

    init(url: URL?, scale: CGFloat = 1.0, transaction: Transaction = Transaction(),
         targetPixelSize: ImagePixelSize? = nil, requestIdentity: String? = nil,
         isRequestCurrent: @escaping @MainActor @Sendable () -> Bool = { true },
         @ViewBuilder content: @escaping (AsyncImagePhase) -> Content) {
        self.url = url
        self.scale = scale
        self.transaction = transaction
        self.targetPixelSize = targetPixelSize
        self.requestIdentity = requestIdentity
        self.isRequestCurrent = isRequestCurrent
        self.content = content
    }

    var body: some View {
        let request = CachedImageRequest(url: url, target: targetPixelSize,
                                         scale: scale, identity: requestIdentity)
        content(model.phase(for: request, isCurrent: isRequestCurrent))
            .task(id: request) {
                await model.load(request, client: client, transaction: transaction,
                                 isCurrent: isRequestCurrent)
            }
            .onDisappear { model.cancel() }
    }
}
