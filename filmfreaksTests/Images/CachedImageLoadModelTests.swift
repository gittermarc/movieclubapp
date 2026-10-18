import Foundation
import Testing
internal import SwiftUI
@testable import filmfreaks

@MainActor
struct CachedImageLoadModelTests {
    @Test func sourceAndContextChangesHidePreviousImagesBeforeTheNextLoadStarts() async throws {
        let bitmap = try await makeBitmap()
        let client = CachedImageClient(load: { _, _ in .bitmap(bitmap) })
        let model = CachedImageLoadModel()
        let first = request("a", identity: "group-a-activation-1")
        await model.load(first, client: client)
        #expect(isSuccess(model.phase(for: first)))
        #expect(isEmpty(model.phase(for: request("b", identity: "group-b"))))
        #expect(isEmpty(model.phase(for: request("a", identity: "group-a-activation-2"))))
        model.cancel()
        #expect(isEmpty(model.phase(for: first)))
    }

    @Test func lateSuccessCannotReplaceTheNewSourceOrReviveAnEarlierActivation() async throws {
        let bitmap = try await makeBitmap()
        let source = ImageArtworkTestSource(held: true)
        let delayed = CachedImageClient(load: { url, _ in
            _ = await source.load(url)
            return .bitmap(bitmap)
        })
        let immediate = CachedImageClient(load: { _, _ in .bitmap(bitmap) })
        let model = CachedImageLoadModel()
        let first = request("a", identity: "activation-1")
        let old = Task { await model.load(first, client: delayed) }
        await source.waitForRequests(1, url: first.url!)
        let newer = request("a", identity: "activation-3")
        await model.load(request("b", identity: "activation-2"), client: immediate)
        await model.load(newer, client: immediate)
        await source.release()
        await old.value
        #expect(isSuccess(model.phase(for: newer)))
        #expect(isEmpty(model.phase(for: first)))
    }

    @Test func lateFailureCannotReplaceANewerSuccess() async throws {
        let bitmap = try await makeBitmap()
        let source = ImageArtworkTestSource(held: true)
        let model = CachedImageLoadModel()
        let first = request("a", identity: "old")
        let old = Task {
            await model.load(first, client: CachedImageClient(load: { url, _ in
                _ = await source.load(url)
                throw URLError(.cannotDecodeContentData)
            }))
        }
        await source.waitForRequests(1, url: first.url!)
        let current = request("b", identity: "current")
        await model.load(current, client: CachedImageClient(load: { _, _ in .bitmap(bitmap) }))
        await source.release()
        await old.value
        #expect(isSuccess(model.phase(for: current)))
    }

    @Test func cancelledConsumerPublishesNeitherSuccessNorFailure() async throws {
        let source = ImageArtworkTestSource(held: true)
        let model = CachedImageLoadModel()
        let current = request("a", identity: "cancelled")
        let task = Task {
            await model.load(current, client: CachedImageClient(load: { url, _ in
                .data(await source.load(url))
            }))
        }
        await source.waitForRequests(1, url: current.url!)
        task.cancel()
        model.cancel()
        await source.release()
        await task.value
        #expect(isEmpty(model.phase(for: current)))
    }

    @Test func nilSourceNeverCallsTheLoaderAndLegacyScaleRemainsARequestProperty() async {
        let model = CachedImageLoadModel()
        let value = CachedImageRequest(url: nil, target: nil, scale: 2, identity: nil)
        await model.load(value, client: CachedImageClient(load: { _, _ in
            Issue.record("A nil URL must not invoke a transport")
            throw URLError(.badURL)
        }))
        #expect(isEmpty(model.phase(for: value)))
        #expect(value.scale == 2)
        #expect(value.target == nil)
        _ = CachedAsyncImage(url: nil, scale: 2, transaction: Transaction()) { _ in Color.clear }
    }

    private func request(_ path: String, identity: String) -> CachedImageRequest {
        CachedImageRequest(url: ImageArtworkTestSupport.url.appendingPathComponent(path),
                           target: ImageArtworkTestSupport.target, scale: 1, identity: identity)
    }

    private func makeBitmap() async throws -> PreparedImageBitmap {
        try await ImagePreparationWorker.shared.prepare(
            ImageArtworkTestSupport.png, target: ImageArtworkTestSupport.target)
    }

    private func isSuccess(_ phase: AsyncImagePhase) -> Bool {
        if case .success = phase { return true }
        return false
    }

    private func isEmpty(_ phase: AsyncImagePhase) -> Bool {
        if case .empty = phase { return true }
        return false
    }
}
