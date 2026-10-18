import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MemberAvatarImageCacheTests {
    @Test func repeatedVariantsReuseReadsAndPreparationWhileGroupMemberVersionAndSizeStayDistinct() async throws {
        let reader = MemberAvatarImageTestReader()
        let preparer = ImageArtworkTestPreparer()
        let cache = MemberAvatarImageCache(preparer: preparer, read: { await reader.read($0) })
        let url = MemberAvatarImageTestSupport.url()
        let target = ImageArtworkTestSupport.target
        let first = try await cache.image(for: url, target: target)
        let repeatImage = try await cache.image(for: url, target: target)
        #expect(first.image === repeatImage.image)
        #expect(await reader.count == 1)
        #expect(await preparer.count == 1)
        let urls = [MemberAvatarImageTestSupport.url(group: "b"),
                    MemberAvatarImageTestSupport.url(version: "v2"),
                    MemberAvatarImageTestSupport.url(member: UUID())]
        for variant in urls { _ = try await cache.image(for: variant, target: target) }
        _ = try await cache.image(for: url, target: ImagePixelSize(pixelsWide: 160, pixelsHigh: 160)!)
        #expect(await reader.count == 5)
        #expect(await preparer.count == 5)
        #expect(await reader.readOnMainThread == false)
        #expect(await preparer.preparedOnMainThread == false)
        #expect(MemberAvatarImageRequest.fileURL(from: url)?.query == nil)
    }

    @Test func cancelledConsumerLeavesTheSharedVariantAvailableToAnotherConsumer() async throws {
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let reader = MemberAvatarImageTestReader(gate: gate)
        let cache = MemberAvatarImageCache(read: { await reader.read($0) })
        let url = MemberAvatarImageTestSupport.url()
        let first = Task { try await cache.image(for: url, target: ImageArtworkTestSupport.target) }
        try await dataSafetyEventually("The local avatar read must reach its gate.") { gate.isHolding }
        let second = Task { try await cache.image(for: url, target: ImageArtworkTestSupport.target) }
        first.cancel()
        gate.release()
        let bitmap = try await second.value
        await #expect(throws: CancellationError.self) { try await first.value }
        let cached = try await cache.image(for: url, target: ImageArtworkTestSupport.target)
        #expect(bitmap.image === cached.image)
        #expect(await reader.count == 1)
    }

    @Test func clearingDuringAnUncancellableReadPreventsOldCachePublication() async throws {
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let reader = MemberAvatarImageTestReader(gate: gate)
        let cache = MemberAvatarImageCache(read: { await reader.read($0) })
        let url = MemberAvatarImageTestSupport.url()
        let old = Task { try await cache.image(for: url, target: ImageArtworkTestSupport.target) }
        try await dataSafetyEventually("The old avatar read must be suspended before clearing.") { gate.isHolding }
        await cache.removeAll()
        gate.release()
        await #expect(throws: CancellationError.self) { try await old.value }
        _ = try await cache.image(for: url, target: ImageArtworkTestSupport.target)
        #expect(await reader.count == 2)
    }

    @Test func clearingAlsoRejectsAnAlreadyPreparingLateBitmapAndHonorsTheDecodedBudget() async throws {
        let target = ImageArtworkTestSupport.target
        let bitmap = try await ImagePreparationWorker.shared.prepare(ImageArtworkTestSupport.png, target: target)
        let preparer = ImageArtworkTestPreparer(held: true, suppliedBitmap: bitmap)
        defer { Task { await preparer.release() } }
        let reader = MemberAvatarImageTestReader()
        let cache = MemberAvatarImageCache(preparer: preparer, read: { await reader.read($0) })
        let url = MemberAvatarImageTestSupport.url()
        let old = Task { try await cache.image(for: url, target: target) }
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: .seconds(10))
        while (await preparer.count) == 0 {
            try Task.checkCancellation()
            try #require(clock.now < deadline, "The old avatar preparation must be suspended before clearing.")
            try await Task.sleep(nanoseconds: 10_000_000)
        }
        await cache.removeAll()
        // The shared fixture deliberately returns its bitmap even after cancellation.
        await preparer.release()
        await #expect(throws: CancellationError.self) { try await old.value }
        _ = try await cache.image(for: url, target: target)
        #expect(await reader.count == 2)
        #expect(await preparer.count == 2)
        let tinyReader = MemberAvatarImageTestReader()
        let tiny = MemberAvatarImageCache(maximumBytes: bitmap.byteCost - 1, read: { await tinyReader.read($0) })
        _ = try await tiny.image(for: url, target: target)
        _ = try await tiny.image(for: url, target: target)
        #expect(await tinyReader.count == 2)
    }

    @Test func anOldClearedFlightCannotRemoveTheNewFlightForTheSameAvatar() async throws {
        let first = SnapshotBuildTestGate()
        let second = SnapshotBuildTestGate()
        defer { first.release(); second.release() }
        let source = MemberAvatarImageTestSequence(first: first, second: second)
        let cache = MemberAvatarImageCache(read: { await source.read($0) })
        let url = MemberAvatarImageTestSupport.url()
        let target = ImageArtworkTestSupport.target
        let old = Task { try await cache.image(for: url, target: target) }
        try await dataSafetyEventually("The original avatar read must start.") { first.isHolding }
        await cache.removeAll()
        let current = Task { try await cache.image(for: url, target: target) }
        try await dataSafetyEventually("The new epoch must have its own avatar read.") { second.isHolding }
        first.release()
        await #expect(throws: CancellationError.self) { try await old.value }
        let joined = Task { try await cache.image(for: url, target: target) }
        second.release()
        let bitmap = try await current.value
        let other = try await joined.value
        #expect(bitmap.image === other.image)
        #expect(await source.count == 2)
    }

    @Test func isolatedExistingAvatarFilesUseTheBackgroundReaderAndCorruptOrMissingFilesFailLocally() async throws {
        let directory = try TemporaryDirectory(prefix: "club-avatar-local")
        let storage = MemberAvatarStorage(rootURL: directory.url)
        let member = MemberAvatarImageTestSupport.member
        let file = storage.avatarURL(memberId: member, groupId: "isolated")
        func url(_ version: String) throws -> URL {
            try #require(MemberAvatarImageRequest.url(fileURL: file, groupId: "isolated", memberId: member, version: version))
        }
        try storage.storeAvatar(ImageArtworkTestSupport.png, memberId: member, groupId: "isolated")
        let cache = MemberAvatarImageCache()
        _ = try await cache.image(for: url("v1"), target: ImageArtworkTestSupport.target)
        try storage.storeAvatar(Data([0, 1, 2]), memberId: member, groupId: "isolated")
        await #expect(throws: URLError.self) {
            try await cache.image(for: url("v2"), target: ImageArtworkTestSupport.target)
        }
        try storage.removeAvatar(memberId: member, groupId: "isolated")
        await #expect(throws: CocoaError.self) {
            try await cache.image(for: url("v3"), target: ImageArtworkTestSupport.target)
        }
        #expect(MemberAvatarImageRequest.url(fileURL: file, groupId: "isolated", memberId: member, version: nil) == nil)
        await #expect(throws: URLError.self) {
            try await cache.image(for: ImageArtworkTestSupport.url, target: ImageArtworkTestSupport.target)
        }
    }
}
