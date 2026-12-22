//
//  MovieNightDetailSheet+Responses.swift
//  filmfreaks
//
//  P0.3: split out response + participant UI.
//

import Foundation
internal import SwiftUI

extension MovieNightDetailSheet {

    func myResponseCard(event: MovieNightEvent) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Deine Antwort")
                .font(.headline)

            if event.status == .cancelled {
                Text("Der Filmabend ist abgesagt. Nach dem Wiederöffnen kannst du erneut antworten.")
                    .font(.subheadline).foregroundStyle(theme.metadata)
            } else if requiresGroupContext && !isGroupContextReady {
                Text("Gruppe wird noch geladen – bitte kurz warten oder neu laden.")
                    .font(.subheadline)
                    .foregroundStyle(theme.metadata)
                Button("Neu laden") {
                    reloadGroupContextAndNightData()
                }
                .appearanceSecondaryAction(displaySettings)
                .controlSize(.small)
            } else if let me = userStore.selectedUser {
                let myDecision = decision(for: me.id)
                let displayedResponse = movieNightStore.response(for: groupId, eventId: event.id, userId: me.id)
                if let issue = displayedResponse?.answerContextIssue(groupID: groupId) {
                    Text(issue).font(.subheadline).foregroundStyle(theme.metadata)
                } else if MovieNightEffectiveResponses.project(event: event, response: displayedResponse).validity == .needsAnswer {
                    Text("Erneut antworten: Deine bisherige Antwort gilt für den früheren Termin.")
                        .font(.subheadline).foregroundStyle(theme.metadata)
                }

                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 10) { responseChoices(for: me, event: event, decision: myDecision, baseline: displayedResponse) }
                        .fixedSize(horizontal: true, vertical: false)
                    VStack(spacing: 10) { responseChoices(for: me, event: event, decision: myDecision, baseline: displayedResponse) }
                }
            } else {
                ContentUnavailableView(
                    "Kein Nutzer ausgewählt",
                    systemImage: "person.crop.circle.badge.questionmark",
                    description: Text("Wähle oben in der App einen Nutzer aus.")
                )
                .padding(.top, 4)
            }
        }
        .padding(displaySettings.metrics.cardPadding)
        .movieNightCardSurface()
    }

    func participantsCard(event: MovieNightEvent) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Teilnehmer")
                .font(.headline)

            if userStore.currentGroupId != groupId {
                Text("Die aktuellen Teilnehmer dieser Gruppe sind gerade nicht verfügbar.")
                    .font(.subheadline).foregroundStyle(theme.metadata)
            } else if userStore.users.isEmpty {
                Text("Noch keine Nutzer in der Gruppe.")
                    .font(.subheadline)
                    .foregroundStyle(theme.metadata)
            } else {
                let counts = MovieNightEffectiveResponses.counts(event: event,
                    responses: movieNightStore.responses(for: groupId, eventId: event.id),
                    members: Set(userStore.users.map(\.id)))
                Text("\(counts.accepted) dabei · \(counts.declined) abgesagt · \(counts.open) offen")
                    .font(.subheadline).foregroundStyle(theme.metadata)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("movieNight.participants.counts")
                VStack(spacing: 6) {
                    ForEach(userStore.users) { user in
                        ParticipantStatusPill(
                            name: user.name,
                            status: statusForPill(userId: user.id)
                        )
                    }
                }
            }
        }
        .padding(displaySettings.metrics.cardPadding)
        .movieNightCardSurface()
    }

    private func responseChoices(for user: User, event: MovieNightEvent, decision: MovieNightResponse.Decision,
                                 baseline: MovieNightResponse?) -> some View {
        Group {
            decisionButton(title: "Dabei", systemImage: "checkmark", isSelected: decision == .accepted) {
                setDecision(.accepted, for: user, event: event, baseline: baseline)
            }
            decisionButton(title: "Nein", systemImage: "xmark", isSelected: decision == .declined) {
                setDecision(.declined, for: user, event: event, baseline: baseline)
            }
            decisionButton(title: "Offen", systemImage: "hourglass", isSelected: decision == .pending) {
                setDecision(.pending, for: user, event: event, baseline: baseline)
            }
        }
        .disabled(actionsDisabled || baseline?.answerContextIssue(groupID: groupId) != nil)
    }

    func statusForPill(userId: UUID) -> ParticipantStatusPill.Status {
        if let event, MovieNightEffectiveResponses.project(event: event,
            response: movieNightStore.response(for: groupId, eventId: eventId, userId: userId)).validity == .needsAnswer {
            return .needsAnswer
        }
        switch decision(for: userId) {
        case .accepted: return .accepted
        case .declined: return .declined
        case .pending: return .pending
        }
    }

    func decision(for userId: UUID) -> MovieNightResponse.Decision {
        movieNightStore.effectiveResponse(for: groupId, eventId: eventId, userId: userId)?.decision ?? .pending
    }

    func setDecision(_ decision: MovieNightResponse.Decision, for user: User, event: MovieNightEvent,
                     baseline: MovieNightResponse?) {
        guard isOpeningContextCurrent, !actionsDisabled,
              movieNightStore.events(for: groupId).first(where: { $0.id == event.id })?.permitsProposalActions == true,
              userStore.selectedUser?.id == user.id,
              userStore.users.contains(where: { $0.id == user.id }) else { return }
        do {
            // Capture the displayed instant before the admission await.
            let change = try MovieNightAnswerChange(term: event.termIdentity(), userID: user.id, userName: user.name,
                decision: decision, expectedResponse: baseline)
            let authority = makePlanningAuthority()
            planningIsSaving = true
            Task { @MainActor in
                defer { planningIsSaving = false }
                let result = await movieNightStore.answer(change, authority: authority)
                guard authority.isCurrent, planningIdentity?.isCurrent == true else { return }
                planningFeedback = result.message
            }
        } catch {
            planningFeedback = error.localizedDescription
        }
    }

    func decisionButton(title: String, systemImage: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if isSelected {
                    Image(systemName: "record.circle.fill")
                        .accessibilityHidden(true)
                }
                Image(systemName: systemImage)
                    .font(.subheadline.weight(.semibold))
                Text(title)
                    .font(.subheadline.weight(.semibold))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .frame(minHeight: 44)
        }
        .movieNightChoiceButton(isSelected, standardTint: isSelected ? displaySettings.tintColor : .secondary)
        .accessibilityLabel(Text(title))
    }
}
