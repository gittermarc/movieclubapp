import Foundation
import Combine
import UIKit
internal import SwiftUI
import Testing
@testable import filmfreaks

/// Actual view tasks run only with local bitmap clients and isolated stores.
@MainActor
final class PosterConsumerTestProbe: ObservableObject {
    @Published var width: CGFloat = 140
    var accepted: [CachedImageRequest] = []
    var phases: [(CachedImageRequest, CachedImageState)] = []
    var gridSize: CGSize = .zero

    func last(_ name: String) -> CachedImageRequest? {
        accepted.last { $0.url?.lastPathComponent == name }
    }
}

@MainActor
final class PosterConsumerTestHost {
    let resources: DataSafetyResources
    let settings: DisplaySettings
    let movies: MovieStore
    let users: UserStore
    let probe = PosterConsumerTestProbe()
    private var window: UIWindow?

    init() {
        let resources = DataSafetyResources(component: "poster-consumer-host")
        self.resources = resources
        let settings = DisplaySettings(defaults: resources.defaults)
        settings.showPosterInCompactList = true
        self.settings = settings
        movies = MovieStore(useCloud: false, dependencies: MovieStoreDependencies(
            persistence: resources.persistence, defaults: resources.defaults,
            networkIsAvailable: { false }, automaticallyStartCloudSync: false))
        users = UserStore(useCloud: false, persistence: resources.persistence, defaults: resources.defaults,
                          automaticallyLoadInitialCloudData: false)
    }

    func show<Content: View>(_ content: Content) async throws {
        let bitmap = try await ImagePreparationWorker.shared.prepare(
            ImageArtworkTestSupport.png, target: ImageArtworkTestSupport.target)
        let client = CachedImageClient(load: { _, target in
            #expect(target != nil)
            return .bitmap(bitmap)
        }, observe: { [probe] request, phase in
            probe.phases.append((request, phase))
            if phase == .success { probe.accepted.append(request) }
        })
        let avatars = MemberAvatarImageClient(fileURL: { _, _ in ImageArtworkTestSupport.url },
            cache: MemberAvatarImageCache(read: { _ in
                Issue.record("This poster fixture must not read an avatar.")
                return ImageArtworkTestSupport.png
            }))
        let host = UIHostingController(rootView: content
            .environmentObject(settings).environmentObject(movies).environmentObject(users)
            .environment(\.dynamicTypeSize, .large)
            .environment(\.displayScale, 3)
            .environment(\.posterImageScope, PosterImageScope(identity: "local-host-activation", isCurrent: { true }))
            .environment(\.cachedImageClient, client)
            .environment(\.memberAvatarImageClient, avatars))
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 600, height: 1_200))
        window.rootViewController = host
        window.isHidden = false
        host.view.layoutIfNeeded()
        self.window = window
    }

    func close() {
        window?.isHidden = true
        window?.rootViewController = nil
        window = nil
        resources.persistence.flushPendingWritesForTesting()
        resources.persistence.cancelPendingWritesForTesting()
        try? resources.dispose()
    }

    func expectTarget(_ name: String, points: CGSize) throws {
        let request = try #require(probe.last(name))
        #expect(request.target == ImagePixelSize(pointSize: points, displayScale: 3))
        #expect(request.scale == 1)
        #expect(request.identity == "local-host-activation")
        #expect(request.url == PosterImageRequest(path: "/" + name, pointSize: points, displayScale: 3).url)
    }
}
