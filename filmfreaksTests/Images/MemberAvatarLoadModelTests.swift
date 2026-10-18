import Foundation
import Testing
internal import SwiftUI
@testable import filmfreaks

@MainActor
struct MemberAvatarLoadModelTests {
    @Test func aLateOldGroupOrVersionCannotReplaceTheCurrentAvatar() async throws {
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let oldURL = MemberAvatarImageTestSupport.url()
        let cache = MemberAvatarImageCache(read: { url in
            if url == oldURL { await gate.wait() }
            return ImageArtworkTestSupport.png
        })
        let client = client(cache)
        let model = CachedImageLoadModel()
        let old = request(oldURL, identity: "group-a|profile-activation-1")
        let task = Task { await model.load(old, client: client) }
        try await dataSafetyEventually("The old avatar must be held before changing group and version.") { gate.isHolding }
        let groupB = request(MemberAvatarImageTestSupport.url(group: "b"), identity: "group-b|profile-activation-2")
        #expect(isEmpty(model.phase(for: groupB)))
        await model.load(groupB, client: client)
        #expect(isSuccess(model.phase(for: groupB)))
        let current = request(MemberAvatarImageTestSupport.url(version: "v2"), identity: "group-a|profile-activation-3")
        await model.load(current, client: client)
        gate.release()
        await task.value
        #expect(isSuccess(model.phase(for: current)))
        #expect(isEmpty(model.phase(for: old)))
        #expect(isEmpty(model.phase(for: groupB)))
    }

    @Test func aProfileRoundtripSharesTheReadButPublishesOnlyForTheNewPersonalEpoch() async throws {
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let cache = MemberAvatarImageCache(read: { _ in
            await gate.wait()
            return ImageArtworkTestSupport.png
        })
        var publications: [String] = []
        var starts: [String] = []
        var client = client(cache)
        client.observe = { request, state in
            if state == .loading { starts.append(request.identity ?? "none") }
            if state == .success { publications.append(request.identity ?? "none") }
        }
        let url = MemberAvatarImageTestSupport.url()
        let old = request(url, identity: "profile-a-epoch-1")
        let current = request(url, identity: "profile-a-epoch-3")
        let model = CachedImageLoadModel()
        let first = Task { await model.load(old, client: client) }
        try await dataSafetyEventually("The first profile avatar must reach the local gate.") { gate.isHolding }
        #expect(isEmpty(model.phase(for: current)))
        let latest = Task { await model.load(current, client: client) }
        try await dataSafetyEventually("The returned profile must register its new personal epoch.") {
            starts.contains("profile-a-epoch-3")
        }
        gate.release()
        await first.value
        await latest.value
        #expect(publications == ["profile-a-epoch-3"])
        #expect(isSuccess(model.phase(for: current)))
        #expect(isEmpty(model.phase(for: old)))
    }

    @Test(arguments: [false, true])
    func lateFileErrorsAndCancelledAvatarConsumersCannotPublishOverNewContext(cancelConsumer: Bool) async throws {
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let oldURL = MemberAvatarImageTestSupport.url()
        let cache = MemberAvatarImageCache(read: { url in
            if url == oldURL {
                await gate.wait()
                throw CocoaError(.fileReadNoSuchFile)
            }
            return ImageArtworkTestSupport.png
        })
        let client = client(cache)
        let model = CachedImageLoadModel()
        let old = request(oldURL, identity: "cancelled-person")
        let first = Task { await model.load(old, client: client) }
        try await dataSafetyEventually("The avatar file error must be delayed.") { gate.isHolding }
        if cancelConsumer {
            first.cancel()
            model.cancel()
        }
        let current = request(MemberAvatarImageTestSupport.url(group: "b"), identity: "current-person")
        await model.load(current, client: client)
        gate.release()
        await first.value
        #expect(isSuccess(model.phase(for: current)))
        #expect(isEmpty(model.phase(for: old)))
    }

    private func client(_ cache: MemberAvatarImageCache) -> CachedImageClient {
        MemberAvatarImageClient(fileURL: { member, _ in
            MemberAvatarImageTestSupport.root.appendingPathComponent(member.uuidString)
        }, cache: cache).images
    }

    private func request(_ url: URL, identity: String) -> CachedImageRequest {
        CachedImageRequest(url: url, target: ImageArtworkTestSupport.target, scale: 1, identity: identity)
    }

    private func isEmpty(_ phase: AsyncImagePhase) -> Bool {
        if case .empty = phase { return true }; return false
    }

    private func isSuccess(_ phase: AsyncImagePhase) -> Bool {
        if case .success = phase { return true }; return false
    }
}
