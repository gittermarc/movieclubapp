#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct CollectionExportRaceLifetimeTests {
    @Test func aLocalFailureKeepsTheChoiceUntilAnExplicitRetry() async throws {
        let rig = try await CollectionExportRaceSetup()
        defer { try? rig.stores.resources.dispose() }
        let opening = rig.open()
        defer { opening.close() }
        opening.configure(options: rig.sensitive, format: .csv(.semicolon), generation: opening.generation)
        let first = try await rig.startAndHold(opening)
        await rig.gate.release(failure: .encodingFailed)
        await first.value
        #expect(opening.state == .failed(.encodingFailed))
        #expect(opening.options == rig.sensitive)
        #expect(opening.format == .csv(.semicolon))
        #expect(opening.preview == nil)
        #expect(opening.task == nil)
        let failed = opening.generation
        #expect(!opening.confirm(generation: failed))
        await rig.expectCalls([.csv(.semicolon)], peak: 1, cancelledFirst: false)

        opening.prepare(generation: failed)
        await opening.task?.value
        #expect(opening.generation != failed)
        #expect(opening.file(generation: failed) == nil)
        let preview = try #require(opening.preview)
        #expect(preview.format == .csv(.semicolon))
        #expect(preview.ratingCount == 19)
        #expect(preview.selection.comments)
        #expect(opening.state == .ready(preview))
        await rig.expectCalls([.csv(.semicolon), .csv(.semicolon)], peak: 1, cancelledFirst: false)
    }

    @Test func aSecondWindowCanFinishWhileTheClosedFirstWindowReleasesItsOwner() async throws {
        let rig = try await CollectionExportRaceSetup()
        defer { try? rig.stores.resources.dispose() }
        let second = rig.open()
        defer { second.close() }
        weak var held: CollectionExportOpening?
        let firstTask: Task<Void, Never>
        let firstToken: UUID
        do {
            let first = rig.open()
            held = first
            first.configure(options: rig.sensitive, format: .csv(.comma), generation: first.generation)
            firstTask = try await rig.startAndHold(first)
            firstToken = first.generation
            second.prepare(generation: second.generation)
            await second.task?.value
            #expect(second.generation != firstToken)
            #expect(second.preview?.ratingCount == 0)
            #expect(!second.confirm(generation: firstToken))
            #expect(second.confirm(generation: second.generation))
            #expect(first.state == .working)
            first.close()
            #expect(first.state == .unavailable)
            #expect(first.options == CollectionExportOptions())
            first.prepare(generation: firstToken)
        }
        #expect(held == nil)
        let current = second.generation
        let bytes = second.file(generation: current)
        #expect(bytes != nil)
        let reopened = rig.open()
        defer { reopened.close() }
        #expect(reopened.state == .initial)
        #expect(reopened.options == CollectionExportOptions())
        #expect(reopened.generation != firstToken)
        await rig.gate.release()
        await firstTask.value
        #expect(reopened.file(generation: firstToken) == nil)
        #expect(reopened.preview == nil)
        #expect(second.file(generation: current) == bytes)
        #expect(second.generation == current)
        await rig.expectCalls([.csv(.comma), .json], peak: 2, cancelledFirst: true)
    }

    #if DEBUG
    @Test func discardAndCloseReleaseThePreparedPairEvenWhileTheOwnerIsRetained() async throws {
        let rig = try await CollectionExportRaceSetup()
        defer { try? rig.stores.resources.dispose() }
        let opening = rig.open()
        defer { opening.close() }
        let first = try await rig.startAndHold(opening)
        await rig.gate.release()
        await first.value
        let token = opening.generation
        let alive = opening.preparationLifetimeProbe()
        #expect(alive())
        #expect(opening.confirm(generation: token))
        opening.discard(generation: token)
        #expect(!alive())
        #expect(opening.file(generation: token) == nil)
        #expect(opening.preview == nil)
        opening.prepare(generation: opening.generation)
        await opening.task?.value
        let next = opening.generation
        #expect(next != token)
        #expect(opening.file(generation: next) == nil)
        #expect(!opening.confirm(generation: token))
        let replacement = opening.preparationLifetimeProbe()
        #expect(replacement())
        opening.close()
        #expect(!replacement())
        #expect(opening.preview == nil)
        #expect(!opening.confirm(generation: next))
        await rig.expectCalls([.json, .json], peak: 1, cancelledFirst: false)
    }
    #endif
}
#endif
