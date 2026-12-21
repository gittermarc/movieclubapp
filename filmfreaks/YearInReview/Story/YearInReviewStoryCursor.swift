import Foundation

/// A bookmark carries only a semantic scene ID. Every accepted transition
/// replaces its controls, even a replay or an immediate A to B to A.
nonisolated struct YearInReviewStoryCursor: Equatable, Sendable {
    typealias Scene = YearInReviewStoryScene

    private(set) var scene: Scene?
    private(set) var chaptersOpen = false
    private(set) var token = UUID()
    private(set) var numbersRequest: UUID?

    mutating func reset(to destination: Scene? = nil, numbers: Bool = false) {
        scene = destination
        chaptersOpen = false
        token = UUID()
        numbersRequest = numbers ? token : nil
    }

    /// The read interruption itself already retired the visible controls.
    /// Re-reading that same failed gate must not retire the new Retry button.
    mutating func clearPosition() {
        if scene != nil || numbersRequest != nil { reset() }
    }

    /// Chapter buttons are also directly available in the regular-width index.
    /// No wraparound, implicit page numbers or transitions behind the index.
    func moving(_ action: YearInReviewStoryAction, in scenes: [Scene],
                token expected: UUID) -> Self? {
        guard token == expected, let scene, let position = scenes.firstIndex(of: scene) else { return nil }
        var result = self
        switch action {
        case .jump(let target):
            guard scenes.contains(target) else { return nil }
            result.reset(to: target)
        case .showChapters where !chaptersOpen:
            result.reset(to: scene)
            result.chaptersOpen = true
        case .hideChapters where chaptersOpen:
            result.reset(to: scene)
        case .next where !chaptersOpen && position + 1 < scenes.count:
            result.reset(to: scenes[position + 1])
        case .previous where !chaptersOpen && position > 0:
            result.reset(to: scenes[position - 1])
        case .restart where !chaptersOpen:
            result.reset(to: scenes.first)
        default:
            return nil
        }
        return result
    }
}
