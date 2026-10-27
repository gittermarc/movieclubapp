import Foundation
internal import UIKit
import EventKit
import EventKitUI
internal import SwiftUI

nonisolated enum MovieNightCalendarEditorResult: Equatable, Sendable {
    case saved
    case cancelled

    init(action: EKEventEditViewAction) {
        self = action == .saved ? .saved : .cancelled
    }
}

@MainActor
protocol MovieNightCalendarEditorSession: AnyObject {
    func makeViewController() -> UIViewController
}

/// Constructing a factory performs no EventKit work. The live boundary is checked
/// immediately before allocating the store; fixtures inject their own factory.
@MainActor
struct MovieNightCalendarEditorFactory {
    typealias Completion = @MainActor (UUID, MovieNightCalendarEditorResult) -> Void
    typealias Make = @MainActor (MovieNightCalendarDraft, UUID, @escaping Completion) throws -> any MovieNightCalendarEditorSession

    let make: Make

    static var live: Self {
        Self(make: { draft, token, completion in
            guard DataSafetyRuntime.allowsLiveServices else {
                throw DataSafetyIsolationError.liveServiceDisabled
            }
            return MovieNightNativeCalendarEditorSession(draft: draft, token: token, completion: completion)
        })
    }
}

/// An immutable callback owner. A duplicate or late delegate notification can
/// only report the original token once; it never dismisses a newer presentation.
@MainActor
final class MovieNightCalendarEditorResultRelay {
    let token: UUID
    private var completion: MovieNightCalendarEditorFactory.Completion?

    init(token: UUID, completion: @escaping MovieNightCalendarEditorFactory.Completion) {
        self.token = token
        self.completion = completion
    }

    func complete(_ result: MovieNightCalendarEditorResult) {
        guard let completion else { return }
        self.completion = nil
        completion(token, result)
    }
}

@MainActor
private final class MovieNightNativeCalendarEditorSession: NSObject, MovieNightCalendarEditorSession, EKEventEditViewDelegate {
    private let eventStore: EKEventStore
    private let controller: EKEventEditViewController
    private let relay: MovieNightCalendarEditorResultRelay

    init(draft: MovieNightCalendarDraft, token: UUID,
         completion: @escaping MovieNightCalendarEditorFactory.Completion) {
        let store = EKEventStore()
        eventStore = store
        controller = EKEventEditViewController()
        relay = MovieNightCalendarEditorResultRelay(token: token, completion: completion)
        super.init()

        let event = EKEvent(eventStore: store)
        event.title = draft.title
        event.startDate = draft.start
        event.endDate = draft.end
        event.notes = draft.notes
        // There is no planned location or app URL in the source model.
        event.location = nil
        event.url = nil
        controller.eventStore = store
        controller.event = event
        controller.editViewDelegate = self
    }

    func makeViewController() -> UIViewController { controller }

    func eventEditViewController(_ controller: EKEventEditViewController,
                                 didCompleteWith action: EKEventEditViewAction) {
        guard controller === self.controller else { return }
        // Edits are performed out of process. Only the delegate result proves a
        // save; inspecting event/calendar identifiers cannot prove its contents.
        relay.complete(MovieNightCalendarEditorResult(action: action))
    }
}

struct MovieNightCalendarEditorView: UIViewControllerRepresentable {
    let session: any MovieNightCalendarEditorSession
    var onMount: (@MainActor () -> Void)? = nil

    func makeUIViewController(context: Context) -> UIViewController {
        onMount?()
        return session.makeViewController()
    }

    func updateUIViewController(_ uiViewController: UIViewController, context: Context) {}
}
