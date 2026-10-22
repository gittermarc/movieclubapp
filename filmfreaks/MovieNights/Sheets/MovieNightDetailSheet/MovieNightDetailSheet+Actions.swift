//
//  MovieNightDetailSheet+Actions.swift
//  filmfreaks
//
//  P0.3: split out imperative actions.
//

import Foundation
internal import SwiftUI

extension MovieNightDetailSheet {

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
        movieNightStore.updateEvent(
            groupId: groupId,
            eventId: event.id,
            status: status,
            actorUserId: userStore.selectedUser?.id,
            actorName: userStore.selectedUser?.name
        )
    }

    func deleteEventAndDismiss(_ event: MovieNightEvent) {
        guard isOpeningContextCurrent, !actionsDisabled,
              movieNightStore.events(for: groupId).first(where: { $0.id == event.id })?.permitsProposalActions == true else { return }
        movieNightStore.deleteEvent(
            groupId: groupId,
            eventId: event.id,
            actorUserId: userStore.selectedUser?.id,
            actorName: userStore.selectedUser?.name
        )
        dismiss()
    }
}
