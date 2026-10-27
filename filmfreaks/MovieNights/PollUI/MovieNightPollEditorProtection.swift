import Combine
import Foundation
internal import SwiftUI

/// An in-memory close decision. It never creates or saves a rating draft.
@MainActor
final class MovieNightPollCloseDecision: ObservableObject {
    @Published private(set) var isAsking = false
    private var decision: CheckedContinuation<Bool, Never>?
    private var hasChanges = false
    private var isSaving = false

    func update(hasChanges: Bool, isSaving: Bool) {
        self.hasChanges = hasChanges
        self.isSaving = isSaving
    }

    func prepareToClose() async -> Bool {
        guard !isSaving, decision == nil else { return false }
        guard hasChanges else { return true }
        return await withCheckedContinuation { continuation in
            decision = continuation
            isAsking = true
        }
    }

    func prepareForHandoff(_ handoff: AppRatingHandoffCoordinator, sessionID: UUID) async -> Bool {
        if isSaving {
            // A poll commit blocks closing; it has no failed rating checkpoint.
            // This check and cancellation have no intervening suspension and
            // only apply while this editor still owns the close registration.
            if handoff.activeSessionID == sessionID { handoff.cancelPending() }
            return false
        }
        return await prepareToClose()
    }

    func resolve(discard: Bool) {
        let continuation = decision
        decision = nil
        isAsking = false
        continuation?.resume(returning: discard && !isSaving)
    }
}

/// Joins the existing window handoff so tabs, global routes, push and shared
/// context changes wait for an explicit discard decision and actual removal.
/// Inline editors report their actual removal here; rating-sheet hosts retain
/// their existing onDismiss contract unchanged.
private struct MovieNightPollEditorProtection: ViewModifier {
    let id: UUID
    let hasChanges: Bool
    let isSaving: Bool
    let enabled: Bool
    let onClose: () -> Void
    @Environment(\.appRatingHandoff) private var handoff
    @StateObject private var decision = MovieNightPollCloseDecision()
    @StateObject private var registration = MovieNightPollHandoffRegistration()

    func body(content: Content) -> some View {
        content
            .onAppear(perform: register)
            .onChange(of: hasChanges) { _, _ in update() }
            .onChange(of: isSaving) { _, _ in update() }
            .onChange(of: enabled) { _, value in
                if value { register() } else { unregister() }
            }
            .onDisappear(perform: unregister)
            .confirmationDialog("Ungespeicherte Eingaben verwerfen?", isPresented: Binding(
                get: { decision.isAsking },
                set: { if !$0 && decision.isAsking { keepEditing() } }
            ), titleVisibility: .visible) {
                Button("Eingaben verwerfen", role: .destructive) {
                    decision.resolve(discard: true)
                }
                Button("Weiter bearbeiten", role: .cancel, action: keepEditing)
            } message: {
                Text("Die noch nicht bestätigten Eingaben bleiben nur in diesem Formular. Bereits lokal gespeicherte Antworten bleiben erhalten.")
            }
    }

    private func update() { decision.update(hasChanges: hasChanges, isSaving: isSaving) }

    private func register() {
        update()
        guard enabled, let handoff else { return }
        registration.activate(id: id, coordinator: handoff,
            close: { [weak handoff] in
                guard let handoff else { return false }
                return await decision.prepareForHandoff(handoff, sessionID: id)
            }, dismiss: { @MainActor in onClose() })
    }

    private func keepEditing() {
        // Cancel the held navigation as well as its dialog. A rejected close is
        // not a failed rating checkpoint and must not leave a retrying request.
        handoff?.cancelPending()
        decision.resolve(discard: false)
    }

    private func unregister() {
        if decision.isAsking { keepEditing() }
        registration.deactivate()
    }
}

extension View {
    func movieNightPollEditorProtection(id: UUID, hasChanges: Bool, isSaving: Bool,
                                        enabled: Bool = true, onClose: @escaping () -> Void) -> some View {
        modifier(MovieNightPollEditorProtection(id: id, hasChanges: hasChanges,
            isSaving: isSaving, enabled: enabled, onClose: onClose))
    }
}
