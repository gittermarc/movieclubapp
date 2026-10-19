import Foundation
import Testing
internal import SwiftUI
@testable import filmfreaks

@MainActor
struct PosterImageAdmissionTests {
    @Test(arguments: [false, true])
    func profileRoundtripRejectsLateSuccessAndFailureBeforeAnyReplacementTask(fails: Bool) async throws {
        let fixture = try MovieRatingIntegrationFixture(groupId: "poster-admission")
        defer { fixture.cleanup() }
        let movies = fixture.makeStore(useCloud: false)
        let users = UserStore(useCloud: false, persistence: fixture.persistence, defaults: fixture.defaults)
        users.users = [User(name: "A"), User(name: "B")]
        users.selectedUser = users.users[0]
        let collection = MovieSearchCollection(store: movies, userStore: users)
        let scope = collection.posterImageScope(for: collection.actionContext)
        let request = CachedImageRequest(url: ImageArtworkTestSupport.url,
            target: ImageArtworkTestSupport.target, scale: 1, identity: scope.identity)
        let bitmap = try await ImagePreparationWorker.shared.prepare(
            ImageArtworkTestSupport.png, target: ImageArtworkTestSupport.target)
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        var accepted: [CachedImageState] = []
        let client = CachedImageClient(load: { _, _ in
            await gate.wait()
            if fails { throw URLError(.cannotDecodeContentData) }
            return .bitmap(bitmap)
        }, observe: { _, phase in
            if phase == .success || phase == .failure { accepted.append(phase) }
        })
        let model = CachedImageLoadModel()
        let old = Task { await model.load(request, client: client, isCurrent: scope.isCurrent) }
        try await dataSafetyEventually("The image must reach its local gate before the profile changes.") { gate.isHolding }
        users.selectedUser = users.users[1]
        users.selectedUser = users.users[0]
        // No cancellation or newer model.load is needed to retire this result.
        #expect(!scope.isCurrent())
        #expect(collection.posterImageScope(for: collection.actionContext).identity != scope.identity)
        gate.release()
        await old.value
        #expect(accepted.isEmpty)
        if case .empty = model.phase(for: request, isCurrent: scope.isCurrent) {} else {
            Issue.record("A superseded profile must expose no image or error.")
        }
    }

    @Test func shellGroupRoundtripHidesAnAlreadyLoadedBitmapSynchronously() async throws {
        let fixture = try MovieRatingIntegrationFixture(groupId: "poster-group-a")
        defer { fixture.cleanup() }
        let movies = fixture.makeStore(useCloud: false)
        let users = UserStore(useCloud: false, persistence: fixture.persistence, defaults: fixture.defaults)
        let home = ClubHomeModel()
        let scope = home.posterImageScope(movieStore: movies, userStore: users)
        let request = CachedImageRequest(url: ImageArtworkTestSupport.url,
            target: ImageArtworkTestSupport.target, scale: 1, identity: scope.identity)
        let bitmap = try await ImagePreparationWorker.shared.prepare(
            ImageArtworkTestSupport.png, target: ImageArtworkTestSupport.target)
        let model = CachedImageLoadModel()
        await model.load(request, client: CachedImageClient(load: { _, _ in .bitmap(bitmap) }),
                         isCurrent: scope.isCurrent)
        if case .success = model.phase(for: request, isCurrent: scope.isCurrent) {} else {
            Issue.record("The initial local bitmap must load.")
        }
        movies.currentGroupId = "poster-group-b"
        movies.currentGroupId = "poster-group-a"
        #expect(!scope.isCurrent())
        #expect(home.posterImageScope(movieStore: movies, userStore: users).identity != scope.identity)
        if case .empty = model.phase(for: request, isCurrent: scope.isCurrent) {} else {
            Issue.record("A group roundtrip must hide the old bitmap before the view task runs.")
        }
    }

    @Test func aRejectedConsumerNeverStartsItsLocalSource() async {
        let model = CachedImageLoadModel()
        let request = CachedImageRequest(url: ImageArtworkTestSupport.url,
            target: ImageArtworkTestSupport.target, scale: 1, identity: "expired")
        await model.load(request, client: CachedImageClient(load: { _, _ in
            Issue.record("An expired consumer must not start image work.")
            throw URLError(.cancelled)
        }), isCurrent: { false })
        if case .empty = model.phase(for: request) {} else { Issue.record("Expected an empty phase.") }
    }
}
