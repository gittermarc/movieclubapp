import Foundation
import Combine

/// One presentation per process. This owner knows only local shell attachment,
/// never domain, refresh, CloudKit or onboarding readiness.
@MainActor
final class AppStartupPresentation: ObservableObject {
    nonisolated enum Phase: Equatable, Sendable {
        case visible
        case fading
        case released
    }

    typealias Completion = @MainActor @Sendable () -> Void
    typealias Animation = @MainActor (_ changes: @escaping Completion,
                                     _ completion: @escaping Completion) -> Void
    typealias Immediate = @MainActor (_ changes: Completion) -> Void

    @Published private(set) var phase: Phase = .visible
    @Published private(set) var opacity: Double = 1
    var isReleased: Bool { phase == .released }
    #if DEBUG
    var didReleaseForMeasurement: (() -> Void)?
    #endif

    private let animate: Animation
    private let withoutAnimation: Immediate
    private var attachedWindows: Set<UUID> = []
    private var presentingWindow: UUID?
    private var generation: UUID?

    init(animate: @escaping Animation,
         withoutAnimation: @escaping Immediate = { $0() }) {
        self.animate = animate
        self.withoutAnimation = withoutAnimation
    }

    /// Called only after the existing shell has bound its local models,
    /// registered handoffs and connected its window navigation.
    func shellDidMount(windowID: UUID, reduceMotion: Bool) {
        guard !isReleased else { return }
        attachedWindows.insert(windowID)
        if reduceMotion {
            release()
        } else if phase == .visible {
            beginFade(windowID: windowID)
        }
    }

    func reduceMotionChanged(_ reduceMotion: Bool, windowID: UUID) {
        guard reduceMotion, attachedWindows.contains(windowID), !isReleased else { return }
        release()
    }

    func windowDidDisappear(windowID: UUID) {
        attachedWindows.remove(windowID)
        // A native animation's host can disappear before its completion arrives.
        // End every remaining cover without animation rather than depend on it.
        // A later window inherits the released process state immediately.
        guard presentingWindow == windowID, !isReleased else { return }
        release()
    }

    private func beginFade(windowID: UUID) {
        let token = UUID()
        generation = token
        presentingWindow = windowID
        phase = .fading
        animate({ [weak self] in
            guard let self, generation == token, phase == .fading else { return }
            opacity = 0
        }, { [weak self] in
            guard let self, generation == token, phase == .fading else { return }
            release()
        })
    }

    private func release() {
        guard !isReleased else { return }
        // Invalidate callbacks before publishing. Late/double native completions
        // cannot restart this presentation or release a different generation.
        generation = nil
        presentingWindow = nil
        attachedWindows.removeAll()
        withoutAnimation { [weak self] in
            guard let self else { return }
            opacity = 0
            phase = .released
            #if DEBUG
            didReleaseForMeasurement?()
            #endif
        }
    }
}
