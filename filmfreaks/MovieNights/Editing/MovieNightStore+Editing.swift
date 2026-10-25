import Foundation

extension MovieNightStore {
    /// Read-only presentation gate. The PR-01 API repeats every check at commit.
    func editingIssue(for event: MovieNightEvent, actorID: UUID?, checkWorkflow: Bool = true) -> String? {
        guard isLoaded else { return localPersistenceError ?? "Die Filmabende sind noch nicht vollständig geladen." }
        guard actorID == event.proposerUserId else { return "Nur das aktuell ausgewählte vorschlagende Mitglied darf diesen Filmabend bearbeiten." }
        guard let current = eventsByGroup[event.groupId]?.first(where: { $0.id == event.id }),
              (try? MovieNightEventChange.matches(current, event)) == true else {
            return MovieNightPlanningError.conflict.localizedDescription
        }
        if current.completionPayload != nil { return "Ein abgeschlossener oder nicht lesbarer Abschluss kann nicht bearbeitet werden." }
        if current.status == .cancelled { return "Öffne den abgesagten Filmabend zuerst ausdrücklich wieder." }
        if let issue = current.planningIssue { return issue }
        if let issue = current.schedulingIssue { return issue }
        if planningRecords.contains(where: { $0.groupID == event.groupId && $0.eventID == event.id && $0.sourceRemoved == true }) {
            return "Dieser Filmabend wurde entfernt."
        }
        let key = MovieNightEventQueueKey(groupId: event.groupId, eventId: event.id)
        if planningBusy.contains(key) { return "Eine andere Änderung wird gerade gesichert. Bitte prüfe danach den aktuellen Stand." }
        do {
            var blocked = false
            if checkWorkflow { blocked = try planningIsBlocked?(event.groupId, event.id) == true }
            if !completionPermits.isEmpty || blocked {
                return MovieNightPlanningError.completionInProgress.localizedDescription
            }
        } catch { return error.localizedDescription }
        return nil
    }
}
