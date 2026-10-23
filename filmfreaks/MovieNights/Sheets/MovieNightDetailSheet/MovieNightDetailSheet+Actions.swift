//
//  MovieNightDetailSheet+Actions.swift
//  filmfreaks
//
//  P0.3: split out imperative actions.
//

import Foundation
internal import SwiftUI

extension MovieNightDetailSheet {
    func makePlanningAuthority() -> MovieNightPlanningAuthority {
        if let planningAccess { return planningAccess.authority(movies: movieStore, users: userStore, nights: movieNightStore) }
        return MovieNightPlanningAuthority(movies: movieStore, users: userStore, nights: movieNightStore, groups: groupStore)
    }

    func reloadGroupContextAndNightData() {
        guard isOpeningContextCurrent else { return }
        let context = movieStore.ratingWriteContext
        let requestedGroupId = groupId
        Task {
            await groupStore.refresh()
            guard movieStore.ratingWriteContext == context, isOpeningContextCurrent,
                  !Task.isCancelled else { return }
            await movieNightStore.refreshFromCloud(groupId: requestedGroupId, force: true)
            guard movieStore.ratingWriteContext == context, isOpeningContextCurrent,
                  !Task.isCancelled else { return }
            movieNightStore.flushPendingCloudChanges()
        }
    }

    func setEventStatus(_ status: MovieNightEvent.Status, event: MovieNightEvent) {
        guard isOpeningContextCurrent, !actionsDisabled,
              movieNightStore.events(for: groupId).first(where: { $0.id == event.id })?.permitsProposalActions == true else { return }
        let change = MovieNightEventChange(baseline: event, status: status)
        let authority = makePlanningAuthority()
        planningIsSaving = true
        Task { @MainActor in
            defer { planningIsSaving = false }
            let result = await movieNightStore.apply(change, authority: authority)
            guard authority.isCurrent, planningIdentity?.isCurrent == true else { return }
            planningFeedback = result.message
        }
    }

    func deleteEventAndDismiss(_ event: MovieNightEvent) {
        guard isOpeningContextCurrent, !actionsDisabled,
              movieNightStore.events(for: groupId).first(where: { $0.id == event.id })?.permitsProposalActions == true else { return }
        let authority = makePlanningAuthority()
        guard authority.actorID == event.proposerUserId else { return }
        planningIsSaving = true
        Task { @MainActor in
            defer { planningIsSaving = false }
            do {
                try await authority.verifyAccess()
                guard authority.isCurrent, planningIdentity?.isCurrent == true,
                      let current = movieNightStore.events(for: groupId).first(where: { $0.id == event.id }),
                      try MovieNightEventChange.matches(current, event) else { throw MovieNightPlanningError.conflict }
                movieNightStore.deleteEvent(groupId: groupId, eventId: event.id,
                    actorUserId: authority.actorID, actorName: userStore.selectedUser?.name)
                if !movieNightStore.events(for: groupId).contains(where: { $0.id == event.id }) { dismiss() }
                else { planningFeedback = movieNightStore.planningIssuesByEvent[MovieNightEventQueueKey(groupId: groupId, eventId: event.id)] }
            } catch {
                guard authority.isCurrent else { return }
                planningFeedback = error.localizedDescription
            }
        }
    }
}
