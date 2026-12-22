//
//  MovieNightDetailSheet+Header.swift
//  filmfreaks
//
//  P0.3: split out header + group-context banner.
//

import Foundation
internal import SwiftUI

extension MovieNightDetailSheet {

    func headerCard(event: MovieNightEvent) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(headerTitle(for: event))
                        .font(.title3.weight(.semibold))
                    Text("Vorgeschlagen von \(event.proposerName)")
                        .font(.subheadline)
                        .foregroundStyle(theme.metadata)
                }

                HStack(spacing: 6) {
                    Image(systemName: statusSymbol(for: event))
                        .symbolRenderingMode(theme.palette == nil ? .hierarchical : .monochrome)
                    Text(statusText(for: event))
                        .font(.caption.weight(.semibold))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .foregroundStyle(theme.metadata)
                .movieNightInsetSurface()
                if event.completionPayload == nil, event.status != .cancelled,
                   let scheduling = event.explicitScheduling {
                    Text("Festgelegt von \(scheduling.memberName)")
                        .font(.subheadline).foregroundStyle(theme.metadata)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("movieNight.scheduling.author")
                }
            }

            if let suggested = event.suggestedMovie {
                if event.completionPayload != nil { Text("Vorgeschlagener Film").font(.caption).foregroundStyle(theme.metadata) }
                MovieNightSelectedMovieRowView(movie: suggested)
            }

            if let note = normalized(event.note) {
                Text(note)
                    .font(.callout)
                    .foregroundStyle(theme.metadata)
            }
            if let change = movieNightStore.activityEvents(for: groupId).first(where: { $0.eventId == event.id && $0.editPayload != nil }),
               let summary = change.editSummary(locale: dateLocale, calendar: calendar, timeZone: timeZone) {
                Text(change.titleText).font(.subheadline.weight(.semibold))
                Text(change.actorName).font(.caption).foregroundStyle(theme.metadata)
                Text(summary).font(.callout).fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("movieNight.edit.last-change")
            }
            if let issue = event.completionIssue ?? movieNightStore.completionIssuesByEvent[event.id] {
                Text(issue).font(.callout).foregroundStyle(theme.metadata)
            }
            if let issue = event.schedulingIssue ?? event.planningIssue ?? movieNightStore.planningIssuesByEvent[MovieNightEventQueueKey(groupId: groupId, eventId: event.id)]
                ?? movieNightStore.lastCloudSyncErrorByGroup[groupId] ?? planningFeedback {
                Text(issue).font(.callout).foregroundStyle(theme.metadata)
                    .accessibilityIdentifier("movieNight.planning.feedback")
            }
            if planningIdentity?.isRetired == true {
                Text("Gruppe oder Profil wurde geändert. Bitte öffne den Filmabend erneut, um zu antworten.")
                    .font(.callout).foregroundStyle(theme.metadata)
            }
        }
        .padding(displaySettings.metrics.cardPadding)
        .movieNightCardSurface()
    }

    var contextNotReadyCard: some View {
        HStack(alignment: .center, spacing: 10) {
            Image(systemName: "icloud.and.arrow.down")
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(theme.metadata)

            VStack(alignment: .leading, spacing: 2) {
                Text("Gruppe wird noch geladen …")
                    .font(.subheadline.weight(.semibold))
                Text("Aktionen sind kurz blockiert, damit nichts im falschen Cloud-Scope landet.")
                    .font(.caption)
                    .foregroundStyle(theme.metadata)
            }

            Spacer(minLength: 8)

            Button("Neu laden") {
                reloadGroupContextAndNightData()
            }
            .appearanceSecondaryAction(displaySettings)
            .controlSize(.small)
        }
        .padding(displaySettings.metrics.cardPadding)
        .movieNightCardSurface()
    }

    func headerTitle(for event: MovieNightEvent) -> String {
        nightDateLabel(event.proposedStart, template: "EEEE, d. MMM · HH:mm")
    }

    func statusText(for event: MovieNightEvent) -> String {
        if event.completionPayload != nil { return event.phaseTitle }
        if event.status != .cancelled, event.schedulingIssue != nil { return "Festlegung nicht lesbar" }
        switch effectiveStatus(event: event) {
        case .open: return "Vorschlag"
        case .scheduled: return event.hasExplicitScheduling ? "Festgelegt" : "Geplant"
        case .cancelled: return "Abgesagt"
        }
    }

    func statusSymbol(for event: MovieNightEvent) -> String {
        if event.completion != nil { return "checkmark.circle.fill" }
        if event.completionPayload != nil { return "exclamationmark.triangle" }
        if event.status != .cancelled, event.schedulingIssue != nil { return "exclamationmark.triangle" }
        switch effectiveStatus(event: event) {
        case .open: return "sparkles"
        case .scheduled: return "checkmark.seal.fill"
        case .cancelled: return "xmark.seal.fill"
        }
    }

    func effectiveStatus(event: MovieNightEvent) -> MovieNightEvent.Status {
        MovieNightEffectiveResponses.status(event: event,
            responses: movieNightStore.responses(for: groupId, eventId: event.id),
            members: userStore.currentGroupId == groupId ? Set(userStore.users.map(\.id)) : [])
    }

    func normalized(_ value: String?) -> String? {
        guard let raw = value else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    func nightDateLabel(_ date: Date, template: String) -> String {
        let formatter = DateFormatter()
        formatter.locale = dateLocale
        formatter.calendar = calendar
        formatter.timeZone = timeZone
        formatter.setLocalizedDateFormatFromTemplate(template)
        return formatter.string(from: date)
    }
}
