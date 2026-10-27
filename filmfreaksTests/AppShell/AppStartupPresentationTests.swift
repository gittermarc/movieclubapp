import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct AppStartupPresentationTests {
    @Test func opacityTargetDoesNotReleaseTheStartGateBeforeHeldCompletion() {
        let animation = AppStartupPresentationTestAnimation()
        let presentation = animation.makePresentation()
        #expect(presentation.phase == .visible)
        #expect(presentation.opacity == 1)
        #expect(!presentation.isReleased)
        #expect(animation.startCount == 0)

        presentation.shellDidMount(windowID: UUID(), reduceMotion: false)

        #expect(presentation.phase == .fading)
        #expect(presentation.opacity == 0)
        #expect(!presentation.isReleased)
        #expect(animation.startCount == 1)
        #expect(animation.immediateCount == 0)

        animation.complete()

        #expect(presentation.phase == .released)
        #expect(presentation.isReleased)
        #expect(animation.immediateCount == 1)
    }

    @Test func duplicateCompletionAndOldOpacityMutationAreIdempotent() {
        let animation = AppStartupPresentationTestAnimation()
        let presentation = animation.makePresentation()
        presentation.shellDidMount(windowID: UUID(), reduceMotion: false)
        animation.complete()
        animation.complete()
        animation.repeatChanges()
        animation.complete()

        #expect(presentation.phase == .released)
        #expect(presentation.opacity == 0)
        #expect(animation.startCount == 1)
        #expect(animation.immediateCount == 1)
    }

    @Test func reduceMotionBeforeLocalAttachmentCannotReleaseTheStartGate() {
        let animation = AppStartupPresentationTestAnimation()
        let presentation = animation.makePresentation()
        let window = UUID()
        presentation.reduceMotionChanged(true, windowID: window)
        presentation.windowDidDisappear(windowID: window)

        #expect(presentation.phase == .visible)
        #expect(presentation.opacity == 1)
        #expect(!presentation.isReleased)
        #expect(animation.startCount == 0)
        #expect(animation.immediateCount == 0)
    }

    @Test func initialReduceMotionReleasesSynchronouslyWithoutAnAnimation() {
        let animation = AppStartupPresentationTestAnimation()
        let presentation = animation.makePresentation()
        presentation.shellDidMount(windowID: UUID(), reduceMotion: true)

        #expect(presentation.phase == .released)
        #expect(presentation.opacity == 0)
        #expect(animation.startCount == 0)
        #expect(animation.immediateCount == 1)
    }

    @Test func changingToReduceMotionEndsTheFadeAndInvalidatesHeldCallbacks() {
        let animation = AppStartupPresentationTestAnimation()
        let presentation = animation.makePresentation()
        let window = UUID()
        presentation.shellDidMount(windowID: window, reduceMotion: false)
        presentation.reduceMotionChanged(false, windowID: window)
        presentation.reduceMotionChanged(true, windowID: UUID())
        #expect(!presentation.isReleased)

        presentation.reduceMotionChanged(true, windowID: window)
        #expect(presentation.isReleased)
        #expect(animation.immediateCount == 1)

        presentation.reduceMotionChanged(false, windowID: window)
        animation.repeatChanges()
        animation.complete()
        presentation.shellDidMount(windowID: window, reduceMotion: false)
        #expect(presentation.phase == .released)
        #expect(presentation.opacity == 0)
        #expect(animation.startCount == 1)
        #expect(animation.immediateCount == 1)
    }

    @Test func heldCallbacksDoNotRetainThePresentationOwner() {
        let animation = AppStartupPresentationTestAnimation()
        weak var releasedOwner: AppStartupPresentation?
        do {
            let presentation = animation.makePresentation()
            releasedOwner = presentation
            presentation.shellDidMount(windowID: UUID(), reduceMotion: false)
            #expect(!presentation.isReleased)
        }

        #expect(releasedOwner == nil)
        animation.repeatChanges()
        animation.complete()
        #expect(animation.startCount == 1)
        #expect(animation.immediateCount == 0)
    }
}
