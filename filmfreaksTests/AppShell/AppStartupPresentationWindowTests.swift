import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct AppStartupPresentationWindowTests {
    @Test func twoWindowsAndRepeatedMountsShareOneHeldAnimation() {
        let animation = AppStartupPresentationTestAnimation()
        let presentation = animation.makePresentation()
        let first = UUID(), second = UUID()
        presentation.shellDidMount(windowID: first, reduceMotion: false)
        presentation.shellDidMount(windowID: second, reduceMotion: false)
        presentation.shellDidMount(windowID: first, reduceMotion: false)
        #expect(animation.startCount == 1)
        #expect(!presentation.isReleased)

        animation.complete()

        #expect(presentation.isReleased)
        #expect(animation.immediateCount == 1)
        presentation.shellDidMount(windowID: second, reduceMotion: false)
        presentation.shellDidMount(windowID: UUID(), reduceMotion: false)
        #expect(animation.startCount == 1)
    }

    @Test func nonPresentingWindowDisappearanceCannotBypassHeldCompletion() {
        let animation = AppStartupPresentationTestAnimation()
        let presentation = animation.makePresentation()
        let first = UUID(), second = UUID()
        presentation.shellDidMount(windowID: first, reduceMotion: false)
        presentation.shellDidMount(windowID: second, reduceMotion: false)
        presentation.windowDidDisappear(windowID: second)
        presentation.windowDidDisappear(windowID: UUID())

        #expect(presentation.phase == .fading)
        #expect(!presentation.isReleased)
        #expect(animation.immediateCount == 0)

        animation.complete()
        #expect(presentation.isReleased)
    }

    @Test func disappearingPresenterEndsTheCoverForRemainingAndLaterWindows() {
        let animation = AppStartupPresentationTestAnimation()
        let presentation = animation.makePresentation()
        let first = UUID(), second = UUID()
        presentation.shellDidMount(windowID: first, reduceMotion: false)
        presentation.shellDidMount(windowID: second, reduceMotion: false)
        presentation.windowDidDisappear(windowID: first)

        #expect(presentation.isReleased)
        #expect(presentation.opacity == 0)
        #expect(animation.immediateCount == 1)

        presentation.shellDidMount(windowID: UUID(), reduceMotion: false)
        presentation.windowDidDisappear(windowID: first)
        animation.complete()
        animation.repeatChanges()
        #expect(presentation.isReleased)
        #expect(animation.startCount == 1)
        #expect(animation.immediateCount == 1)
    }

    @Test func closingTheOnlyWindowCannotLeaveTheNextWindowBlocked() {
        let animation = AppStartupPresentationTestAnimation()
        let presentation = animation.makePresentation()
        let first = UUID()
        presentation.shellDidMount(windowID: first, reduceMotion: false)
        presentation.windowDidDisappear(windowID: first)

        #expect(presentation.isReleased)
        presentation.shellDidMount(windowID: UUID(), reduceMotion: false)
        #expect(presentation.isReleased)
        #expect(animation.startCount == 1)
        #expect(animation.immediateCount == 1)
    }

    @Test func reduceMotionInASecondWindowEndsTheSharedPresentation() {
        let animation = AppStartupPresentationTestAnimation()
        let presentation = animation.makePresentation()
        presentation.shellDidMount(windowID: UUID(), reduceMotion: false)
        presentation.shellDidMount(windowID: UUID(), reduceMotion: true)

        #expect(presentation.isReleased)
        #expect(animation.startCount == 1)
        #expect(animation.immediateCount == 1)
        animation.complete()
        #expect(animation.immediateCount == 1)
    }

    @Test func remountAfterReactivationCannotStartAnotherProcessPresentation() {
        let animation = AppStartupPresentationTestAnimation()
        let presentation = animation.makePresentation()
        let window = UUID()
        presentation.shellDidMount(windowID: window, reduceMotion: false)
        animation.complete()
        // The root has no activation reset API. Even a new local appearance,
        // stronger than scenePhase becoming active, inherits the released state.
        presentation.windowDidDisappear(windowID: window)
        presentation.shellDidMount(windowID: window, reduceMotion: false)
        presentation.shellDidMount(windowID: UUID(), reduceMotion: false)
        presentation.reduceMotionChanged(true, windowID: window)

        #expect(presentation.isReleased)
        #expect(animation.startCount == 1)
        #expect(animation.immediateCount == 1)
    }
}
