import Foundation
internal import SwiftUI

extension MovieNightDetailSheet {
    var personalCalendarServices: MovieNightCalendarServices { calendarServices ?? .live }

    var personalCalendarKey: MovieNightCalendarHistoryKey? {
        guard isOpeningContextCurrent, userStore.currentGroupId == groupId,
              let member = userStore.selectedUser, userStore.users.contains(where: { $0.id == member.id }) else { return nil }
        return MovieNightCalendarHistoryKey(groupID: groupId, memberID: member.id, eventID: eventId)
    }

    func personalCalendarIssue() -> String? {
        guard personalCalendarKey != nil else { return MovieNightCalendarError.invalidContext.localizedDescription }
        do {
            _ = try MovieNightCalendarEligibility.validate(eventID: eventId, groupID: groupId,
                events: movieNightStore.events(for: groupId),
                responses: movieNightStore.responses(for: groupId, eventId: eventId),
                memberIDs: Set(userStore.users.map(\.id)), now: personalCalendarServices.now())
            return nil
        } catch { return error.localizedDescription }
    }

    func personalCalendarCard(event: MovieNightEvent) -> some View {
        let samePersonalScope = personalCalendarKey != nil && personalCalendar.observedHistoryKey == personalCalendarKey
        let lastRecord = samePersonalScope ? personalCalendar.latest : nil
        return VStack(alignment: .leading, spacing: 10) {
            Label("Für deinen Kalender", systemImage: "calendar.badge.plus")
                .font(.headline).accessibilityAddTraits(.isHeader)
            Text("Du erstellst eine persönliche Kalenderkopie. Spätere Änderungen in The Movie Club ändern sie nicht automatisch.")
                .font(.callout).foregroundStyle(theme.metadata)
            Text("Das Ende nach zwei Stunden ist ein Vorschlag, den du im Kalendereditor ändern kannst. Der Ort bleibt frei.")
                .font(.caption).foregroundStyle(theme.metadata)
            if let record = lastRecord {
                Text("Zuletzt übernommen \(nightDateLabel(record.savedAt, template: "d. MMM y HH:mm"))")
                    .font(.subheadline).accessibilityIdentifier("movieNight.personalCalendar.latest")
                Text("Eine erneute Übernahme erstellt eine weitere Kopie. Ob die frühere noch im Kalender existiert, wird nicht geprüft.")
                    .font(.caption).foregroundStyle(theme.metadata)
                if record.source.event != event {
                    Text("Der Filmabend wurde seit der letzten Übernahme geändert.")
                        .font(.caption).foregroundStyle(theme.metadata)
                }
            }
            if samePersonalScope, let issue = personalCalendar.historyIssue {
                Text(issue).font(.callout).foregroundStyle(theme.metadata)
            }
            Button { openPersonalCalendar(event: event) } label: {
                Label(lastRecord == nil ? "Zum Kalender hinzufügen" : "Erneute Kalenderkopie erstellen",
                    systemImage: "calendar.badge.plus")
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .appearanceSecondaryAction(displaySettings)
            .disabled(hasPersonalPresentation || personalCalendarIssue() != nil)
            .accessibilityIdentifier("movieNight.personalCalendar.open")
            if let issue = personalCalendarIssue() {
                Text(issue).font(.caption).foregroundStyle(theme.metadata)
            }
            if samePersonalScope, let feedback = personalCalendar.feedback {
                Text(feedback).font(.callout).fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("movieNight.personalCalendar.feedback")
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(displaySettings.metrics.cardPadding).movieNightCardSurface()
    }

    func observePersonalCalendarHistory() {
        personalCalendar.observeHistory(key: personalCalendarKey, store: personalCalendarServices.history())
    }

    func openPersonalCalendar(event: MovieNightEvent) {
        guard isOpeningContextCurrent, let context = openingContext, let key = personalCalendarKey,
              completionForm == nil, editForm == nil, schedulingForm == nil, filmPollPresentation == nil,
              !hasPersonalPresentation else { return }
        do {
            let services = personalCalendarServices
            let lease = try MovieNightCalendarReadLease(expectedEvent: event, context: context,
                memberID: key.memberID, movies: movieStore, users: userStore, nights: movieNightStore,
                groups: groupStore, now: services.now)
            personalCalendar.request(admission: lease, history: services.history(), factory: services.editor,
                handoff: ratingHandoff, contextTransition: contextTransition, now: services.now,
                ownership: { onPersonalCalendarOwnershipChange?($0) },
                canPresent: {
                    isOpeningContextCurrent && completionForm == nil && editForm == nil
                        && schedulingForm == nil && filmPollPresentation == nil && !personalReminder.isBusy
                }, finishHandoff: onPersonalCalendarHandoff)
        } catch { personalCalendar.report(error: error) }
    }

    func personalCalendarDidDismiss(token: UUID) {
        guard personalCalendar.dismissalToken == token else { return }
        personalCalendar.didDismiss(token: token)
        if !isEmbedded, !isOpeningContextCurrent { dismiss() }
    }
}
