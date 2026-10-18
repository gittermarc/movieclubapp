import Foundation
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct ClubHomeImageLayoutTransitionTests {
    @Test func returningToEarlierPosterAndAvatarSizesReusesPreparedVariantsAndClearingInvalidatesBoth() async throws {
        let directory = ImageArtworkTestSupport.directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let source = ImageArtworkTestSource()
        let posterPreparer = ImageArtworkTestPreparer()
        let posters = ImageCacheStore(directory: directory, source: .local { await source.load($0) },
            preparer: posterPreparer)
        let reader = MemberAvatarImageTestReader()
        let avatarPreparer = ImageArtworkTestPreparer()
        let avatars = MemberAvatarImageCache(preparer: avatarPreparer, read: { await reader.read($0) })
        let normal = PosterImageRequest(path: "/local-layout.png",
            pointSize: CGSize(width: 48, height: 72), displayScale: 2)
        let large = PosterImageRequest(path: "/local-layout.png",
            pointSize: CGSize(width: 72, height: 108), displayScale: 2)
        let url = try #require(normal.url)
        #expect(url == large.url)
        let targets = [try #require(normal.target), try #require(large.target)]
        let avatarURL = MemberAvatarImageTestSupport.url()
        let avatarTargets = [try #require(ImagePixelSize(pointSize: CGSize(width: 34, height: 34), displayScale: 2)),
                             try #require(ImagePixelSize(pointSize: CGSize(width: 51, height: 51), displayScale: 2))]
        var firstPoster: PreparedImageBitmap?
        var firstAvatar: PreparedImageBitmap?
        for index in [0, 1, 0, 1, 0] {
            let poster = try await posters.preparedImage(for: url, target: targets[index])
            let avatar = try await avatars.image(for: avatarURL, target: avatarTargets[index])
            if index == 0 {
                if let firstPoster { #expect(poster.image === firstPoster.image) } else { firstPoster = poster }
                if let firstAvatar { #expect(avatar.image === firstAvatar.image) } else { firstAvatar = avatar }
            }
        }
        #expect(await source.count(url) == 1)
        #expect(await posterPreparer.count == 2)
        #expect(await reader.count == 2)
        #expect(await avatarPreparer.count == 2)
        await posters.removeAll()
        await avatars.removeAll()
        #expect(try FileManager.default.contentsOfDirectory(atPath: directory.path).isEmpty)
        _ = try await posters.preparedImage(for: url, target: targets[0])
        _ = try await avatars.image(for: avatarURL, target: avatarTargets[0])
        #expect(await source.count(url) == 2)
        #expect(await posterPreparer.count == 3)
        #expect(await reader.count == 3)
        #expect(await avatarPreparer.count == 3)
    }

    @Test func aResizeSharesTheDelayedDownloadButOnlyTheLatestTargetCanPublish() async throws {
        let directory = ImageArtworkTestSupport.directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let source = ImageArtworkTestSource()
        let store = ImageCacheStore(directory: directory, source: .local { url in
            let bytes = await source.load(url)
            await gate.wait()
            return bytes
        })
        let url = ImageArtworkTestSupport.url
        let small = ImageArtworkTestSupport.target
        let large = try #require(ImagePixelSize(pixelsWide: 160, pixelsHigh: 240))
        var starts: [ImagePixelSize] = []
        var publications: [ImagePixelSize] = []
        var client = CachedImageClient(store: store)
        client.observe = { request, state in
            guard let target = request.target else { return }
            if state == .loading { starts.append(target) }
            if state == .success || state == .failure { publications.append(target) }
        }
        let model = CachedImageLoadModel()
        let old = CachedImageRequest(url: url, target: small, scale: 1, identity: "same-club-context")
        let current = CachedImageRequest(url: url, target: large, scale: 1, identity: "same-club-context")
        let first = Task { await model.load(old, client: client) }
        try await dataSafetyEventually("The initial poster must reach its local download gate.") { gate.isHolding }
        if case .empty = model.phase(for: current) {} else { Issue.record("A changed target must hide the old phase immediately.") }
        let latest = Task { await model.load(current, client: client) }
        try await dataSafetyEventually("The larger target must start before releasing the old download.") { starts.contains(large) }
        first.cancel()
        gate.release()
        await first.value
        await latest.value
        #expect(publications == [large])
        #expect(await source.count(url) == 1)
        if case .success = model.phase(for: current) {} else { Issue.record("The latest resized poster must succeed.") }
        await model.load(old, client: client)
        #expect(await source.count(url) == 1)
        if case .success = model.phase(for: old) {} else { Issue.record("Returning to the original size must remain usable.") }
    }
}
