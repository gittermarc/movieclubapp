import Foundation
internal import SwiftUI

extension MovieNightDetailSheet {
    @ViewBuilder
    func schedulingMenu(event: MovieNightEvent) -> some View {
        if event.status != .cancelled {
            Button {
                openSchedulingForm(event: event)
            } label: {
                Label(event.hasExplicitScheduling ? "Festlegung aufheben" : "Termin festlegen",
                    systemImage: event.hasExplicitScheduling ? "pin.slash" : "pin")
            }
            .disabled(event.schedulingIssue != nil
                || movieNightStore.editingIssue(for: event, actorID: userStore.selectedUser?.id, checkWorkflow: false) != nil)
            .accessibilityIdentifier(event.hasExplicitScheduling ? "movieNight.scheduling.release" : "movieNight.scheduling.open")
            Divider()
        }
    }

    func openSchedulingForm(event: MovieNightEvent) {
        guard isOpeningContextCurrent, !actionsDisabled, editForm == nil,
              completionForm == nil, schedulingForm == nil else { return }
        do {
            schedulingForm = try MovieNightSchedulingFormModel(event: event,
                releasesScheduling: event.hasExplicitScheduling, movies: movieStore,
                users: userStore, nights: movieNightStore, completion: completionCoordinator,
                authority: makePlanningAuthority(), now: { completionCoordinator?.now() ?? Date() })
        } catch { planningFeedback = error.localizedDescription }
    }
}
