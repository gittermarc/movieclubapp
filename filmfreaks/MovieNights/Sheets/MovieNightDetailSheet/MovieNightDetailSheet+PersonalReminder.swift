import Foundation
internal import SwiftUI

extension MovieNightDetailSheet {
    var personalReminderKey: MovieNightReminderKey? {
        guard let key = personalCalendarKey else { return nil }
        return MovieNightReminderKey(groupID: key.groupID, memberID: key.memberID, eventID: key.eventID)
    }

    func observePersonalReminders() {
        personalReminders.observe(groupID: personalReminderKey?.groupID,
            memberID: personalReminderKey?.memberID, services: reminderServices)
    }

    func personalReminderCard(event: MovieNightEvent) -> some View {
        let key = personalReminderKey
        let row = personalReminders.rows.first { $0.key == key }
        let hasLoaded = key.map {
            personalReminders.isLoadedFor(groupID: $0.groupID, memberID: $0.memberID)
        } ?? false
        let issue = key.flatMap { key in
            personalReminders.isObserving(groupID: key.groupID, memberID: key.memberID)
                ? personalReminders.issue : nil
        }
        return VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
            Label("Erinnerung auf diesem Gerät", systemImage: "bell.badge")
                .font(.headline).accessibilityAddTraits(.isHeader)
            if let key, let member = userStore.selectedUser {
                Text("Für \(member.name) auf diesem Gerät")
                    .font(.subheadline.weight(.semibold))
                    .accessibilityIdentifier("movieNight.personalReminder.card.profile")
                Text("Profil \(key.memberID.uuidString) · Gruppe \(movieStore.currentGroupName ?? key.groupID) (\(key.groupID))")
                    .font(.caption).foregroundStyle(theme.metadata)
                if let row {
                    Label(row.status.title, systemImage: row.status.systemImage).font(.subheadline)
                        .accessibilityIdentifier("movieNight.personalReminder.card.status")
                    Text(row.status.detail).font(.callout).foregroundStyle(theme.metadata)
                } else if hasLoaded, issue == nil {
                    Text("Aus. Für diesen Abend ist kein persönlicher Erinnerungswunsch gespeichert.")
                        .font(.callout).foregroundStyle(theme.metadata)
                        .accessibilityIdentifier("movieNight.personalReminder.card.status")
                } else if reminderServices != nil, issue == nil {
                    Text("Der gespeicherte Erinnerungsstatus wird gelesen.")
                        .font(.callout).foregroundStyle(theme.metadata)
                }
                if let issue {
                    Label("Erinnerungsstatus nicht vollständig lesbar", systemImage: "exclamationmark.triangle")
                        .font(.subheadline)
                    Text(issue).font(.callout).foregroundStyle(theme.metadata)
                        .accessibilityIdentifier("movieNight.personalReminder.issue")
                }
                Button { openPersonalReminder(event: event) } label: {
                    Label("Erinnerung wählen", systemImage: "bell")
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .appearanceSecondaryAction(displaySettings)
                .disabled(hasPersonalPresentation || reminderServices == nil)
                .accessibilityIdentifier("movieNight.personalReminder.open")
            } else {
                Text("Wähle ein aktuelles Mitglied dieser Gruppe. Die Erinnerung gehört genau dessen Profil auf diesem Gerät.")
                    .font(.callout).foregroundStyle(theme.metadata)
            }
            Text("Kalenderkopie und App-Mitteilung sind getrennt. Eine Änderung oder das Ausschalten hier entfernt keinen externen Kalendereintrag.")
                .font(.caption).foregroundStyle(theme.metadata)
            if reminderServices == nil {
                Text("Persönliche Erinnerungen sind in dieser Umgebung nicht verfügbar.")
                    .font(.callout).foregroundStyle(theme.metadata)
            }
            if personalReminder.feedbackKey == key, let feedback = personalReminder.feedback {
                Text(feedback).font(.callout)
                    .accessibilityIdentifier("movieNight.personalReminder.feedback")
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(displaySettings.metrics.cardPadding)
        .movieNightCardSurface()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("movieNight.personalReminder.card")
    }

    func openPersonalReminder(event: MovieNightEvent) {
        guard isOpeningContextCurrent, let context = openingContext, let key = personalReminderKey,
              let services = reminderServices, !hasPersonalPresentation,
              completionForm == nil, editForm == nil, schedulingForm == nil,
              filmPollPresentation == nil else { return }
        do {
            let admission = try MovieNightReminderReadLease(expectedEvent: event, context: context,
                memberID: key.memberID, movies: movieStore, users: userStore, nights: movieNightStore,
                groups: groupStore)
            personalReminder.request(admission: admission, services: services, handoff: ratingHandoff,
                contextTransition: contextTransition,
                ownership: { onPersonalCalendarOwnershipChange?($0) },
                canPresent: {
                    isOpeningContextCurrent && completionForm == nil && editForm == nil
                        && schedulingForm == nil && filmPollPresentation == nil && !personalCalendar.isBusy
                }, finishHandoff: onPersonalCalendarHandoff)
        } catch { personalReminder.report(error: error, key: key) }
    }

    func personalReminderDidDismiss(token: UUID) {
        guard personalReminder.dismissalToken == token else { return }
        personalReminder.didDismiss(token: token)
        if !isEmbedded, !isOpeningContextCurrent { dismiss() }
    }
}
