#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewImageQueueTests {
    private typealias Request = YearInReviewImageRequest

    @Test func currentAndNextShareRequestsAndKeepOnlyContinuouslyAdmittedWork() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let probe = try await YearInReviewImageProbe(held: 2)
        defer { probe.gate.release() }
        let opening = try await setup.openImages(probe.client)
        defer { opening.close() }
        let model = try #require(opening.model)
        let a = try Request.poster(11)
        let b = try Request.poster(12)
        let c = try Request.poster(13)
        let larger = try Request.poster(13, scale: 2)
        let next = YearInReviewImageScene([b, c, larger], month: 3)
        let first = try model.startImages([a, a, b], next: next)
        try await probe.waitUntilHeld()
        #expect(Set(probe.requests) == [a, b])
        let repeated = try model.startImages([a, a, b], next: next)
        #expect(first == repeated)
        let staleAction = try #require(model.imageAccess)
        let current = try model.startImages([b, c, larger], month: 3)
        #expect(first != current)
        model.cancelImages(ticket: first)
        #expect(model.imageState(for: b, in: .next, ticket: first).isHidden)
        #expect(model.imageState(for: a, ticket: current).isHidden)
        let superseded = YearInReviewImagePlan(current: .init([a]))
        #expect(model.prepareImages(superseded, access: staleAction) == nil)
        let running = model.imageWorkersForTesting
        #expect(running.count == 2)
        let cancelled = running.filter { $0.isCancelled }
        #expect(cancelled.count == 1)
        probe.gate.release()
        try await model.waitForImages()
        #expect(probe.requests.count == 4)
        #expect(Set(probe.requests) == [a, b, c, larger])
        #expect(probe.peak == 2)
        for request in [b, c, larger] {
            #expect(model.imageState(for: request, ticket: current).bitmap != nil)
        }
        let same = try model.startImages([larger])
        #expect(model.imageState(for: larger, ticket: same).bitmap != nil)
        #expect(model.imageWorkersForTesting.isEmpty)
        model.cancelImages(ticket: same)
        #expect(model.imageState(for: larger, ticket: same).isHidden)
    }

    @Test(arguments: [false, true])
    func supersededDecodersCountAgainstTheLimitAndNeverPublish(fail: Bool) async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let probe = try await YearInReviewImageProbe(held: 2, failHeld: fail)
        defer { probe.gate.release() }
        let opening = try await setup.openImages(probe.client)
        defer { opening.close() }
        let model = try #require(opening.model)
        let a = try Request.poster(11)
        let b = try Request.poster(12)
        let c = try Request.poster(13)
        let d = try Request.poster(14)
        let first = try model.startImages([a, b], next: .init([c]))
        try await probe.waitUntilHeld()
        let retired = model.imageWorkersForTesting
        _ = try model.startImages([d])
        let latest = try model.startImages([a, b])
        #expect(retired.count == 2)
        #expect(retired.allSatisfy { $0.isCancelled })
        #expect(model.imageWorkersForTesting.count == 2)
        #expect(model.imageState(for: a, ticket: first).isHidden)
        probe.gate.release()
        try await model.waitForImages()
        #expect(probe.requests.count == 4)
        #expect(Set(probe.requests) == [a, b])
        #expect(probe.peak == 2)
        #expect(model.imageState(for: a, ticket: first).isHidden)
        #expect(model.imageState(for: a, ticket: latest).bitmap != nil)
        #expect(model.imageState(for: b, ticket: latest).bitmap != nil)
    }

    @Test func closingOneOpeningNeverCancelsOrAuthorizesAnotherOnTheSameStores() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let probe = try await YearInReviewImageProbe(held: 2)
        defer { probe.gate.release() }
        let left = try await setup.openImages(probe.client)
        let right = try await setup.openImages(probe.client)
        defer { left.close(); right.close() }
        let a = try #require(left.model)
        let b = try #require(right.model)
        let request = try Request.poster(11)
        let action = try #require(a.imageAccess)
        let plan = YearInReviewImagePlan(current: .init([request]))
        #expect(b.prepareImages(plan, access: action) == nil)
        let first = try #require(a.prepareImages(plan, access: action))
        let second = try b.startImages([request])
        try await probe.waitUntilHeld()
        let heldLeft = try #require(a.imageWorkersForTesting.first)
        let heldRight = try #require(b.imageWorkersForTesting.first)
        left.close()
        #expect(heldLeft.isCancelled)
        #expect(!heldRight.isCancelled)
        #expect(a.imageAccess == nil)
        #expect(a.imageCatalogForTesting == nil)
        probe.gate.release()
        await heldLeft.value
        await heldRight.value
        #expect(a.imageState(for: request, ticket: first).isHidden)
        #expect(b.imageState(for: request, ticket: first).isHidden)
        #expect(b.imageState(for: request, ticket: second).bitmap != nil)
    }
}
#endif
