import Combine
import Foundation

/// Keeps the original personal form and handoff until its actual sheet end.
@MainActor
final class MovieNightReminderPresentationModel: ObservableObject {
    struct Presentation: Identifiable {
        let id: UUID
        let session: MovieNightReminderEditorModel
    }
    private final class Attempt {
        let token: UUID
        let admission: any MovieNightReminderAdmission
        let handoff: AppRatingHandoffCoordinator?
        let ownership: @MainActor (Bool) -> Void
        let finishHandoff: (@MainActor (UUID, AppRatingHandoffCoordinator) -> Void)?
        var session: MovieNightReminderEditorModel?
        var observation: AnyCancellable?
        var mounted = false
        var registered = false
        var invalidated = false
        init(token: UUID, admission: any MovieNightReminderAdmission,
             handoff: AppRatingHandoffCoordinator?, ownership: @escaping @MainActor (Bool) -> Void,
             finishHandoff: (@MainActor (UUID, AppRatingHandoffCoordinator) -> Void)?) {
            self.token = token; self.admission = admission; self.handoff = handoff
            self.ownership = ownership; self.finishHandoff = finishHandoff
        }
    }
    @Published private(set) var presentation: Presentation?
    @Published private(set) var isBusy = false
    @Published private(set) var feedback: String?
    private(set) var feedbackKey: MovieNightReminderKey?
    private var attempt: Attempt?

    func report(error: Error, key: MovieNightReminderKey? = nil) {
        feedbackKey = key; feedback = error.localizedDescription
    }

    func request(admission: any MovieNightReminderAdmission, services: MovieNightReminderServices,
                 handoff: AppRatingHandoffCoordinator?,
                 contextTransition: AppContextTransitionAction? = nil,
                 ownership: @escaping @MainActor (Bool) -> Void = { _ in },
                 canPresent: @escaping @MainActor () -> Bool = { true },
                 finishHandoff: (@MainActor (UUID, AppRatingHandoffCoordinator) -> Void)? = nil) {
        guard attempt == nil, admission.isCurrent else { return }
        let owner = Attempt(token: UUID(), admission: admission, handoff: handoff,
            ownership: ownership, finishHandoff: finishHandoff)
        attempt = owner; isBusy = true; feedback = nil; feedbackKey = admission.key
        ownership(true)
        let token = owner.token
        owner.observation = admission.retirement.removeDuplicates().sink { [weak self] value in
            if value { self?.invalidate(token: token) }
        }
        let open: @MainActor () -> Void = { [weak self] in
            guard let self, self.attempt === owner, !owner.invalidated,
                  admission.isCurrent, canPresent() else {
                self?.releaseUnpresented(owner); return
            }
            do {
                let session = try MovieNightReminderEditorModel(admission: admission, services: services)
                if let handoff {
                    guard handoff.register(id: owner.token, close: { [weak session] in
                        session?.requestClose() ?? true
                    }, dismiss: { [weak self] in self?.closeApproved(token: token) }, isPresented: false) else {
                        self.releaseUnpresented(owner); return
                    }
                    owner.registered = true
                }
                session.onClose = { [weak self] in self?.closeFromEditor(token: token) }
                session.onKeepEditing = { [weak handoff] in handoff?.cancelPending() }
                owner.session = session
                self.presentation = Presentation(id: owner.token, session: session)
            } catch {
                if admission.isCurrent, !owner.invalidated { self.feedback = error.localizedDescription }
                self.releaseUnpresented(owner)
            }
        }
        if let contextTransition {
            contextTransition(open, onCancel: { [weak self] in self?.releaseUnpresented(owner) })
        } else if let handoff {
            handoff.request(open, onCancel: { [weak self] in self?.releaseUnpresented(owner) },
                id: owner.token, admission: { [weak self] in
                    self?.attempt === owner && !owner.invalidated && admission.isCurrent && canPresent()
                })
        } else { open() }
    }

    var dismissalToken: UUID? { attempt?.session != nil ? attempt?.token : nil }

    /// Native mounting changes no published state while SwiftUI builds a view.
    func editorDidMount(token: UUID) {
        guard let owner = attempt, owner.token == token else { return }
        owner.mounted = true
        owner.handoff?.presentationDidMount(id: token)
    }

    func editorDidAppear(token: UUID) {
        editorDidMount(token: token)
        guard let owner = attempt, owner.token == token else { return }
        guard owner.admission.isCurrent, !owner.invalidated,
              owner.handoff == nil || owner.handoff?.activeSessionID == token else {
            invalidate(token: token); return
        }
    }

    func requestDismissal() {
        guard let owner = attempt else { return }
        if owner.session?.requestClose() != false { closeFromEditor(token: owner.token) }
    }

    func invalidate(token: UUID? = nil) {
        guard let owner = attempt, token == nil || owner.token == token, !owner.invalidated else { return }
        owner.invalidated = true; owner.session?.invalidate(); owner.admission.invalidate()
        feedback = nil; feedbackKey = nil; presentation = nil
        if !owner.mounted { releaseUnpresented(owner) }
    }

    func didDismiss(token: UUID) {
        guard let owner = attempt, owner.token == token, owner.mounted else { return }
        if !owner.invalidated, owner.admission.isCurrent { feedback = owner.session?.feedback }
        presentation = nil; attempt = nil; isBusy = false
        owner.observation = nil
        owner.admission.invalidate(); owner.ownership(false)
        if let handoff = owner.handoff {
            if handoff.hasPendingRequest, let finish = owner.finishHandoff { finish(token, handoff) }
            else { handoff.didDismiss(id: token) }
        }
    }

    private func closeFromEditor(token: UUID) {
        guard let owner = attempt, owner.token == token, owner.session?.requestClose() != false else { return }
        if let handoff = owner.handoff, handoff.hasPendingRequest { handoff.retry() }
        else { closeApproved(token: token) }
    }

    private func closeApproved(token: UUID) {
        guard let owner = attempt, owner.token == token else { return }
        presentation = nil
        if !owner.mounted { releaseUnpresented(owner) }
    }

    private func releaseUnpresented(_ owner: Attempt) {
        guard attempt === owner, !owner.mounted else { return }
        attempt = nil; presentation = nil; isBusy = false
        owner.observation = nil
        if !owner.registered, owner.handoff?.navigationRevision == owner.token,
           owner.handoff?.hasPendingRequest == true { owner.handoff?.cancelPending() }
        owner.admission.invalidate(); owner.ownership(false)
        if owner.registered, let handoff = owner.handoff {
            if handoff.hasPendingRequest, let finish = owner.finishHandoff { finish(owner.token, handoff) }
            else { handoff.cancelUnpresented(id: owner.token) }
        }
    }
}
