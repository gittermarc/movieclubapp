import Combine
import Foundation

/// One detail host owns one attempt through the real sheet dismissal boundary.
@MainActor
final class MovieNightCalendarPresentationModel: ObservableObject {
    struct Presentation: Identifiable {
        let id: UUID
        let session: any MovieNightCalendarEditorSession
    }

    private final class Attempt {
        let token: UUID
        let admission: any MovieNightCalendarReadAdmission
        let receipt: MovieNightCalendarSaveReceipt
        let handoff: AppRatingHandoffCoordinator?
        let ownership: @MainActor (Bool) -> Void
        let finishHandoff: (@MainActor (UUID, AppRatingHandoffCoordinator) -> Void)?
        var session: (any MovieNightCalendarEditorSession)?
        var observation: AnyCancellable?
        var invalidated = false
        var hasPresented = false
        var isRegistered = false

        init(token: UUID, admission: any MovieNightCalendarReadAdmission,
             receipt: MovieNightCalendarSaveReceipt, handoff: AppRatingHandoffCoordinator?,
             ownership: @escaping @MainActor (Bool) -> Void,
             finishHandoff: (@MainActor (UUID, AppRatingHandoffCoordinator) -> Void)?) {
            self.token = token
            self.admission = admission
            self.receipt = receipt
            self.handoff = handoff
            self.ownership = ownership
            self.finishHandoff = finishHandoff
        }
    }

    @Published private(set) var presentation: Presentation?
    @Published private(set) var isBusy = false
    @Published private(set) var feedback: String?
    @Published private(set) var latest: MovieNightCalendarHistoryRecord?
    @Published private(set) var historyIssue: String?
    private var attempt: Attempt?
    private var historyObservation: AnyCancellable?
    private var historyKey: MovieNightCalendarHistoryKey?
    private var history: MovieNightCalendarHistoryStore?

    var observedHistoryKey: MovieNightCalendarHistoryKey? { historyKey }

    func report(error: Error) { feedback = error.localizedDescription }

    func observeHistory(key: MovieNightCalendarHistoryKey?, store: MovieNightCalendarHistoryStore) {
        guard historyKey != key || history !== store else { return }
        feedback = nil
        historyKey = key
        history = store
        historyObservation = store.$revision.dropFirst().sink { [weak self] _ in self?.refreshHistory() }
        refreshHistory()
    }

    private func refreshHistory() {
        latest = nil
        historyIssue = nil
        guard let historyKey, let history else { return }
        do { latest = try history.latest(for: historyKey) }
        catch { historyIssue = "Die lokale Übernahmehistorie konnte nicht gelesen werden. Eine weitere Kopie kann einen doppelten Kalendereintrag erzeugen." }
    }

    func request(admission: any MovieNightCalendarReadAdmission, history: MovieNightCalendarHistoryStore,
                 factory: MovieNightCalendarEditorFactory, handoff: AppRatingHandoffCoordinator?,
                 contextTransition: AppContextTransitionAction? = nil,
                 now: @escaping @MainActor () -> Date,
                 ownership: @escaping @MainActor (Bool) -> Void = { _ in },
                 canPresent: @escaping @MainActor () -> Bool = { true },
                 finishHandoff: (@MainActor (UUID, AppRatingHandoffCoordinator) -> Void)? = nil) {
        guard attempt == nil, admission.isCurrent else { return }
        let token = UUID()
        let receipt = MovieNightCalendarSaveReceipt(token: token, admission: admission, history: history, now: now)
        let owner = Attempt(token: token, admission: admission, receipt: receipt, handoff: handoff,
            ownership: ownership, finishHandoff: finishHandoff)
        attempt = owner
        isBusy = true
        feedback = nil
        ownership(true)
        owner.observation = admission.retirement.removeDuplicates().sink { [weak self] retired in
            if retired { self?.invalidate(token: token) }
        }
        let open: @MainActor @Sendable () -> Void = { [weak self] in
            guard let self, self.attempt?.token == token, !owner.invalidated, admission.isCurrent, canPresent() else {
                self?.cancelBeforePresentation(token: token)
                return
            }
            do {
                let session = try factory.make(MovieNightCalendarDraft(source: admission.source), token) { [weak self, receipt] token, result in
                    guard let outcome = receipt.complete(token: token, result: result) else { return }
                    self?.receive(token: token, outcome: outcome)
                }
                guard self.attempt?.token == token, !owner.invalidated,
                      admission.isCurrent, !receipt.completed else {
                    self.cancelBeforePresentation(token: token)
                    return
                }
                if let handoff = owner.handoff {
                    guard handoff.register(id: token, close: { [weak self] in
                        self?.invalidate(token: token)
                        return true
                    }, dismiss: { [weak self] in self?.invalidate(token: token) }, isPresented: false) else {
                        self.cancelBeforePresentation(token: token)
                        return
                    }
                    owner.isRegistered = true
                }
                owner.session = session
                self.presentation = Presentation(id: token, session: session)
            } catch {
                if self.attempt?.token == token, !owner.invalidated, admission.isCurrent {
                    self.feedback = error.localizedDescription
                }
                self.cancelBeforePresentation(token: token)
            }
        }
        if let contextTransition {
            // The shell's existing registry secures every window and rechecks
            // hosts opened while another window finishes its checkpoint. Its
            // final callback owns this actual presentation, without a second
            // navigation request between that check and the local reservation.
            contextTransition(open, onCancel: { [weak self] in self?.cancelBeforePresentation(token: token) })
        } else if let handoff {
            handoff.request(open, onCancel: { [weak self] in self?.cancelBeforePresentation(token: token) },
                id: token, admission: { [weak self] in
                    self?.attempt?.token == token && !owner.invalidated && admission.isCurrent && canPresent()
                })
        } else { open() }
    }

    func editorDidAppear(token: UUID) {
        editorDidMount(token: token)
        guard let owner = attempt, owner.token == token else { return }
        guard !owner.invalidated, owner.admission.isCurrent else {
            invalidate(token: token)
            return
        }
        if let handoff = owner.handoff, handoff.activeSessionID != token {
            invalidate(token: token)
        }
    }

    /// Called by the representable before handing its controller to SwiftUI.
    /// This changes no published state during view construction.
    func editorDidMount(token: UUID) {
        guard let owner = attempt, owner.token == token else { return }
        owner.hasPresented = true
        owner.handoff?.presentationDidMount(id: token)
    }

    func invalidate(token: UUID? = nil) {
        guard let owner = attempt, token == nil || owner.token == token, !owner.invalidated else { return }
        owner.invalidated = true
        feedback = nil
        owner.admission.invalidate()
        presentation = nil
        if !owner.hasPresented { cancelBeforePresentation(token: owner.token) }
    }

    /// SwiftUI can clear the binding during an interactive dismissal. This is a
    /// close request only; the owner/session stay retained until didDismiss.
    func requestDismissal() { presentation = nil }

    var dismissalToken: UUID? { attempt?.session != nil ? attempt?.token : nil }

    func didDismiss(token: UUID) {
        guard let owner = attempt, owner.token == token, owner.hasPresented else { return }
        presentation = nil
        attempt = nil
        isBusy = false
        owner.admission.invalidate()
        owner.ownership(false)
        if let handoff = owner.handoff {
            if handoff.hasPendingRequest, let finishHandoff = owner.finishHandoff {
                finishHandoff(token, handoff)
            } else { handoff.didDismiss(id: token) }
        }
    }

    private func cancelBeforePresentation(token: UUID) {
        guard let owner = attempt, owner.token == token, !owner.hasPresented else { return }
        attempt = nil
        isBusy = false
        owner.admission.invalidate()
        owner.ownership(false)
        if owner.isRegistered, let handoff = owner.handoff {
            if handoff.hasPendingRequest, let finishHandoff = owner.finishHandoff {
                finishHandoff(token, handoff)
            } else { handoff.cancelUnpresented(id: token) }
        }
    }

    private func receive(token: UUID, outcome: MovieNightCalendarSaveReceipt.Outcome) {
        guard let owner = attempt, owner.token == token else { return }
        if !owner.invalidated, owner.admission.isCurrent {
            switch outcome {
            case .saved(let historyError):
                feedback = historyError == nil
                    ? "Persönliche Kalenderkopie gespeichert."
                    : "Im Kalender gespeichert. Die lokale Übernahmehistorie konnte nicht bestätigt werden. Der Kalendereintrag wurde nicht rückgängig gemacht."
            case .cancelled: feedback = nil
            }
        }
        presentation = nil
    }
}
