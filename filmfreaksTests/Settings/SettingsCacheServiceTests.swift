import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct SettingsCacheServiceTests {
    @Test func clearInvalidatesHeldReadAndOldCompletionCannotRemoveNewFlight() async throws {
        let fixture = SettingsCacheLifecycleFixture()
        let service = fixture.service
        let oldRequest = try #require(service.beginMeasurement())
        let old = Task { await service.result(for: oldRequest) }
        await fixture.reads.waitForCall(1)
        let before = service.generation

        #expect(service.startClear())
        #expect(service.generation != before)
        #expect(service.isClearing)
        let duringClear = await service.measure()
        #expect(duringClear == nil)
        await fixture.finishClear()
        let newRequest = try #require(service.beginMeasurement())
        let newer = Task { await service.result(for: newRequest) }
        await fixture.reads.waitForCall(2)

        await fixture.reads.finish(1, with: .complete(bytes: 999))
        let oldResult = await old.value
        #expect(oldResult == nil)
        #expect(!service.isClearing)

        let joinedRequest = try #require(service.beginMeasurement())
        #expect(joinedRequest.id == newRequest.id)
        let joined = Task { await service.result(for: joinedRequest) }
        await fixture.reads.finish(2, with: .complete(bytes: 37))
        let newResult = await newer.value
        let joinedResult = await joined.value
        #expect(newResult == .complete(bytes: 37))
        #expect(joinedResult == .complete(bytes: 37))
        let calls = await fixture.reads.callCount
        #expect(calls == 2)
    }

    @Test func readThatEndsLastCannotPublishAfterClearAndNewRead() async throws {
        let fixture = SettingsCacheLifecycleFixture()
        let oldRequest = try #require(fixture.service.beginMeasurement())
        let old = Task { await fixture.service.result(for: oldRequest) }
        await fixture.reads.waitForCall(1)
        #expect(fixture.service.startClear())
        await fixture.finishClear()

        let newRequest = try #require(fixture.service.beginMeasurement())
        let newer = Task { await fixture.service.result(for: newRequest) }
        await fixture.reads.waitForCall(2)
        await fixture.reads.finish(2, with: .complete(bytes: 41))
        let newResult = await newer.value
        #expect(newResult == .complete(bytes: 41))
        await fixture.reads.finish(1, with: .complete(bytes: 8_000))
        let oldResult = await old.value
        #expect(oldResult == nil)
        #expect(!fixture.service.isClearing)
    }

    @Test func duplicateClearAdmissionIsLockedBeforeFirstSuspension() async {
        let fixture = SettingsCacheLifecycleFixture()
        #expect(fixture.service.startClear())
        #expect(!fixture.service.startClear())
        #expect(!fixture.service.startClear())
        await fixture.clears.waitForCall(1)
        let count = await fixture.clears.callCount
        #expect(count == 1)
        await fixture.finishClear()
        #expect(!fixture.service.isClearing)
    }
}
