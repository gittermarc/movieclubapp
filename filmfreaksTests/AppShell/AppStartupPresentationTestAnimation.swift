import Foundation
@testable import filmfreaks

/// The opacity mutation happens immediately; only the actual completion is held.
/// Retaining both callbacks also permits explicit late and duplicate delivery.
@MainActor
final class AppStartupPresentationTestAnimation {
    private(set) var startCount = 0
    private(set) var immediateCount = 0
    private var changes: AppStartupPresentation.Completion?
    private var completion: AppStartupPresentation.Completion?

    func makePresentation() -> AppStartupPresentation {
        AppStartupPresentation(animate: { changes, completion in
            self.startCount += 1
            self.changes = changes
            self.completion = completion
            changes()
        }, withoutAnimation: { changes in
            self.immediateCount += 1
            changes()
        })
    }

    func complete() { completion?() }
    func repeatChanges() { changes?() }
}
