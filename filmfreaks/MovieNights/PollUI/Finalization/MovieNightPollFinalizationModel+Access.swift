import Foundation

extension MovieNightPollFinalizationModel {
    var baseline: MovieNightPoll { read.poll }
    var comparison: MovieNightPollComparison? { read.comparison }
    var readAt: Date { read.readAt }
    var selectedOption: MovieNightPollDateOption? {
        comparison?.content.options.first { $0.id == selectedOptionID }
    }

    var isCurrent: Bool {
        identity.isCurrent && matchesOpening(openingAuthority)
    }

    func matches(_ authority: MovieNightPlanningAuthority) -> Bool {
        isCurrent && matchesOpening(authority)
    }

    private func matchesOpening(_ authority: MovieNightPlanningAuthority) -> Bool {
        authority.isCurrent && authority.context == identity.context &&
            authority.context.groupId == baseline.groupId && authority.storeRevision == nights.activationRevision &&
            authority.profileActivationID == openingAuthority.profileActivationID &&
            authority.actorID == openingAuthority.actorID && authority.actorID == baseline.creatorID
    }

    var latest: MovieNightPoll? {
        let polls = (nights.pollsByGroup[baseline.groupId] ?? []).filter { $0.id == baseline.id }
        guard polls.count == 1, let live = polls.first, live.groupId == baseline.groupId,
              live.resultEventID == baseline.resultEventID, live.creatorID == baseline.creatorID,
              live.createdAt == baseline.createdAt, live.payload == baseline.payload else { return nil }
        return live
    }

    var isComplete: Bool {
        guard isCurrent, let latest, (try? latest.status()) == .resolved,
              let resolved = try? latest.finalizationPlan() else { return false }
        return submission == nil || submission == resolved
    }

    var protectsDismissal: Bool {
        isSaving || isRefreshing || (!isComplete && (selectedOptionID != nil || submission != nil))
    }

    var canSelect: Bool {
        submission == nil && !requiresReview && !isSaving && !isRefreshing && availabilityIssue == nil
    }

    var canRetire: Bool {
        guard isCurrent, !permissionWasDenied, !isSaving, !isRefreshing,
              let record = submissionRecord, !record.isRetired, record.phase == .intent,
              let latest, latest.issue == nil, (try? latest.status()) == .open else { return false }
        return true
    }

    var canRefresh: Bool {
        isCurrent && !permissionWasDenied && !isSaving && !isRefreshing && submission == nil && !isComplete
    }

    var canConfirm: Bool {
        guard !isSaving, !isRefreshing, availabilityIssue == nil, !isComplete,
              nights.cloudSyncCoordinator == nil || nights.pollFinalizationCloud != nil else { return false }
        if isResuming { return submission != nil }
        return !requiresReview && selectedOption.map { $0.startDate > now() } == true
    }

    var availabilityIssue: String? {
        guard openingAuthority.actorID == baseline.creatorID else {
            return "Nur das aktuelle erstellende Mitglied darf einen Termin festlegen."
        }
        guard !permissionWasDenied else {
            return "Der Schreibzugang wurde abgelehnt. Prüfe die Gruppenrechte und öffne die Abstimmung erneut."
        }
        guard isCurrent else {
            return "Gruppe, Profil, Mitglieder oder Schreibzugang haben sich geändert. Öffne die Abstimmung erneut."
        }
        guard let latest, latest.issue == nil, !sourceBlocked, comparison?.evaluation != nil else {
            return "Die Abstimmung ist nicht mehr eindeutig lesbar. Ein neuer Abend kann nicht angelegt werden."
        }
        if isResuming, let submission {
            if (try? latest.finalizationPlan()) == submission { return nil }
            if latest == submission.baseline { return nil }
            return "Der aktuelle Stand passt nicht mehr zu diesem Auftrag. Öffne die Abstimmung erneut."
        }
        guard (try? latest.status()) == .open else { return "Diese Abstimmung ist bereits beendet." }
        if let submission, submission.resultEvent.proposedStart <= now() {
            return "Der gewählte Termin ist inzwischen vergangen. Brich die Bestätigung ab und prüfe einen anderen Termin."
        }
        if latest != baseline || requiresReview {
            return "Lade den Stimmenstand neu und prüfe die Auswahl erneut."
        }
        return nil
    }

    var syncMessage: String? {
        let blocked = nights.cloudSyncCoordinator != nil && nights.pollFinalizationCloud == nil
        let requirement = "Zum verbindlichen Festlegen muss die Synchronisierung verfügbar sein."
        let suffix = blocked ? " " + requirement : ""
        if let record = submissionRecord, record.cloudPending {
            return "Filmabend lokal gespeichert · Synchronisierung ausstehend."
        }
        if nights.pollRecords.contains(where: {
            $0.groupID == baseline.groupId && $0.pollID == baseline.id && $0.cloudPending && $0.sourceRemoved != true
        }) {
            if let error = nights.lastCloudSyncErrorByGroup[baseline.groupId] {
                return "Lokal gespeichert. Synchronisierung fehlgeschlagen. " + MovieNightPollCloudIssue.displayMessage(for: error) + suffix
            }
            return "Lokal gespeichert · Synchronisierung ausstehend." + suffix
        }
        return blocked ? requirement : nil
    }

    var submissionRecord: MovieNightPollFinalizationRecord? {
        guard let submission else { return nil }
        let matches = nights.pollFinalizations.filter { $0.plan == submission && !$0.isRetired }
        return matches.count == 1 ? matches.first : nil
    }

    var sourceBlocked: Bool {
        let group = baseline.groupId
        let key = MovieNightPollIdentity.pollRecordName(groupID: group, pollID: baseline.id)
        return !nights.isLoaded || nights.pollRemovedKeys.contains(key) ||
            nights.pollStoredIssues.contains { $0.blocks(groupID: group, pollID: baseline.id) } ||
            nights.pollCloudOpaqueRecords.contains { $0.groupID == group && $0.recordName == key }
    }
}
