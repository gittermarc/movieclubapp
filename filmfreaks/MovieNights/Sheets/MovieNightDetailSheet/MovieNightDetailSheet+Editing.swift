import Foundation
internal import SwiftUI

extension MovieNightDetailSheet {
    @ViewBuilder
    func editingEntry(event: MovieNightEvent) -> some View {
        if event.permitsProposalActions, event.status != .cancelled,
           userStore.selectedUser?.id == event.proposerUserId {
            Button { openEditForm(event: event) } label: {
                Label("Filmabend bearbeiten", systemImage: "pencil")
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .appearanceSecondaryAction(displaySettings)
            .disabled(actionsDisabled || movieNightStore.editingIssue(for: event, actorID: userStore.selectedUser?.id, checkWorkflow: false) != nil)
            .accessibilityIdentifier("movieNight.edit.open")
        }
    }

    func openEditForm(event: MovieNightEvent) {
        guard isOpeningContextCurrent, !actionsDisabled, editForm == nil, completionForm == nil, schedulingForm == nil else { return }
        let movies = movieStore
        let users = userStore
        let nights = movieNightStore
        let groups = groupStore
        let access = planningAccess
        let coordinator = completionCoordinator
        do {
            editForm = try MovieNightEditFormModel(event: event, movies: movies, users: users,
                nights: nights, completion: coordinator, authority: {
                    if let access { return access.authority(movies: movies, users: users, nights: nights) }
                    return MovieNightPlanningAuthority(movies: movies, users: users, nights: nights, groups: groups)
                }, now: { coordinator?.now() ?? Date() })
        } catch { planningFeedback = error.localizedDescription }
    }
}
