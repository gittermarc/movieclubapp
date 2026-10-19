import Foundation
import Combine
internal import SwiftUI
internal import UIKit

@MainActor
final class CachedImageLoadModel: ObservableObject {
    @Published private var appliedPhase: AsyncImagePhase = .empty
    private var request: CachedImageRequest?
    private var generation: UInt64 = 0

    /// Hides the old source before SwiftUI starts the next URL/context task.
    func phase(for request: CachedImageRequest,
               isCurrent: @MainActor @Sendable () -> Bool = { true }) -> AsyncImagePhase {
        self.request == request && isCurrent() ? appliedPhase : .empty
    }

    func load(_ request: CachedImageRequest, client: CachedImageClient,
              transaction: Transaction = Transaction(),
              isCurrent: @escaping @MainActor @Sendable () -> Bool = { true }) async {
        guard !Task.isCancelled, isCurrent() else { return }
        generation &+= 1
        let token = generation
        self.request = request
        setPhase(.empty, transaction: transaction)
        guard let url = request.url else {
            client.observe?(request, .empty)
            return
        }
        client.observe?(request, .loading)
        do {
            let result = try await client.load(url, request.target)
            try Task.checkCancellation()
            guard generation == token, self.request == request, isCurrent() else { return }
            let image: Image
            switch result {
            case .bitmap(let bitmap):
                image = Image(decorative: bitmap.image, scale: request.scale, orientation: .up)
            case .data(let data):
                // Size-aware callers never construct a UIImage on this actor.
                guard let decoded = UIImage(data: data, scale: request.scale) else {
                    throw URLError(.cannotDecodeContentData)
                }
                image = Image(uiImage: decoded)
            }
            setPhase(.success(image), transaction: transaction)
            client.observe?(request, .success)
        } catch {
            // View cancellation and obsolete requests never publish. A still
            // current consumer whose cache was cleared gets a stable fallback.
            guard !Task.isCancelled, generation == token, self.request == request, isCurrent() else { return }
            setPhase(.failure(error), transaction: transaction)
            client.observe?(request, .failure)
        }
    }

    func cancel() {
        generation &+= 1
        request = nil
        appliedPhase = .empty
    }

    private func setPhase(_ phase: AsyncImagePhase, transaction: Transaction) {
        withTransaction(transaction) { appliedPhase = phase }
    }
}
