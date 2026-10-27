import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct SettingsCacheViewModelTests {
    @Test func oldReadFinishingLastPreservesNewValueAndLoader() async {
        let fixture = SettingsCacheLifecycleFixture()
        let model = SettingsCacheViewModel(service: fixture.service)
        let old = model.appear()
        await fixture.reads.waitForCall(1)
        #expect(model.clear())
        #expect(model.isClearing)
        #expect(!model.isLoading)
        await fixture.finishClear()

        let newer = model.refresh()
        await fixture.reads.waitForCall(2)
        await fixture.reads.finish(2, with: .complete(bytes: 47))
        await newer?.value
        #expect(model.measurement == .complete(bytes: 47))
        #expect(!model.isLoading)
        #expect(!model.isClearing)

        await fixture.reads.finish(1, with: .complete(bytes: 9_999))
        await old?.value
        #expect(model.measurement == .complete(bytes: 47))
        #expect(!model.isLoading)
        #expect(model.clearCompletion != nil)
        model.disappear()
    }

    @Test func obsoleteReadCannotStopLoaderOfPendingPostClearRead() async {
        let fixture = SettingsCacheLifecycleFixture()
        let model = SettingsCacheViewModel(service: fixture.service)
        let old = model.appear()
        await fixture.reads.waitForCall(1)
        #expect(model.clear())
        await fixture.finishClear()
        let newer = model.refresh()
        await fixture.reads.waitForCall(2)

        await fixture.reads.finish(1, with: .complete(bytes: 999))
        await old?.value
        #expect(model.isLoading)
        #expect(model.measurement == nil)
        await fixture.reads.finish(2, with: .complete(bytes: 12))
        await newer?.value
        #expect(model.measurement == .complete(bytes: 12))
        #expect(!model.isLoading)
        model.disappear()
    }

    @Test func disappearanceAndReopenRevokeOldPublicationRights() async {
        let fixture = SettingsCacheLifecycleFixture()
        let model = SettingsCacheViewModel(service: fixture.service)
        let old = model.appear()
        await fixture.reads.waitForCall(1)
        model.disappear()
        #expect(!model.isLoading)
        #expect(model.measurement == nil)
        #expect(!model.clear())

        let reopened = model.appear()
        await fixture.reads.waitForCall(2)
        await fixture.reads.finish(1, with: .complete(bytes: 400))
        await old?.value
        #expect(model.isLoading)
        #expect(model.measurement == nil)

        await fixture.reads.finish(2, with: .complete(bytes: 23))
        await reopened?.value
        #expect(model.measurement == .complete(bytes: 23))
        #expect(!model.isLoading)
        #expect(model.clearCompletion == nil)
        model.disappear()
    }

    @Test func twoWindowsShareReadAndSynchronousClearTapLock() async {
        let fixture = SettingsCacheLifecycleFixture()
        let first = SettingsCacheViewModel(service: fixture.service)
        let second = SettingsCacheViewModel(service: fixture.service)
        let oldFirst = first.appear()
        let oldSecond = second.appear()
        await fixture.reads.waitForCall(1)

        #expect(first.clear())
        #expect(!first.clear())
        #expect(!second.clear())
        #expect(first.isClearing && second.isClearing)
        #expect(!first.isLoading && !second.isLoading)
        await fixture.finishClear()
        let newFirst = first.refresh()
        let newSecond = second.refresh()
        await fixture.reads.waitForCall(2)
        await fixture.reads.finish(2, with: .complete(bytes: 31))
        await newFirst?.value
        await newSecond?.value
        await fixture.reads.finish(1, with: .complete(bytes: 1_000))
        await oldFirst?.value
        await oldSecond?.value

        #expect(first.measurement == .complete(bytes: 31))
        #expect(second.measurement == .complete(bytes: 31))
        #expect(!first.isLoading && !second.isLoading)
        let readCount = await fixture.reads.callCount
        let clearCount = await fixture.clears.callCount
        #expect(readCount == 2)
        #expect(clearCount == 1)
        first.disappear()
        second.disappear()
    }

    @Test func departingConsumerDoesNotCancelOtherWindowsSharedRead() async {
        let fixture = SettingsCacheLifecycleFixture()
        let first = SettingsCacheViewModel(service: fixture.service)
        let second = SettingsCacheViewModel(service: fixture.service)
        let departed = first.appear()
        let retained = second.appear()
        await fixture.reads.waitForCall(1)
        first.disappear()
        await fixture.reads.finish(1, with: .complete(bytes: 18))
        await departed?.value
        await retained?.value
        #expect(first.measurement == nil)
        #expect(!first.isLoading)
        #expect(second.measurement == .complete(bytes: 18))
        #expect(!second.isLoading)
        let readCount = await fixture.reads.callCount
        #expect(readCount == 1)
        second.disappear()
    }

    @Test func clearContinuesAfterInitiatingWindowDisappears() async {
        let fixture = SettingsCacheLifecycleFixture()
        let first = SettingsCacheViewModel(service: fixture.service)
        let old = first.appear()
        await fixture.reads.waitForCall(1)
        #expect(first.clear())
        first.disappear()
        let second = SettingsCacheViewModel(service: fixture.service)
        let duringClear = second.appear()
        #expect(duringClear == nil)
        #expect(second.isClearing)
        await fixture.finishClear()
        let newer = second.refresh()
        await fixture.reads.waitForCall(2)
        await fixture.reads.finish(2, with: .complete(bytes: 19))
        await newer?.value
        await fixture.reads.finish(1, with: .complete(bytes: 900))
        await old?.value
        #expect(first.clearCompletion == nil)
        #expect(first.measurement == nil)
        #expect(second.clearCompletion != nil)
        #expect(second.measurement == .complete(bytes: 19))
        #expect(!second.isClearing && !second.isLoading)
        second.disappear()
    }

    @Test func partialAndFailedReadsRemainVisibleAsDifferentStates() async {
        let fixture = SettingsCacheLifecycleFixture()
        let model = SettingsCacheViewModel(service: fixture.service)
        let partial = model.appear()
        await fixture.reads.waitForCall(1)
        await fixture.reads.finish(1, with: .init(bytes: 12, status: .partial, failedReads: 1))
        await partial?.value
        #expect(model.sizeText.hasPrefix("Mindestens "))
        #expect(model.measurementNote?.contains("teilweise") == true)
        #expect(!model.isLoading)

        let failed = model.refresh()
        await fixture.reads.waitForCall(2)
        await fixture.reads.finish(2, with: .failed)
        await failed?.value
        #expect(model.sizeText == "Nicht verfügbar")
        #expect(model.measurementNote?.contains("erneut versuchen") == true)
        #expect(!model.isLoading)
        model.disappear()
    }
}
