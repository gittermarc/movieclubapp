//
//  MovieNightEventRow.swift
//  filmfreaks
//
//  Created by Marc Fechner on 13.02.26.
//

import Foundation
internal import SwiftUI

/// Single event row shown inside day list.
struct MovieNightEventRow: View {
    @MovieNightTheme private var theme
    let event: MovieNightEvent
    let responses: [MovieNightResponse]
    var memberIDs: Set<UUID>? = nil

    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.layoutDirection) private var direction

    private var timeLabel: String {
        Self.timeFormatter.string(from: event.proposedStart)
    }

    private var statusMeta: StatusMeta {
        if event.completion != nil { return StatusMeta(title: event.phaseTitle, symbol: "checkmark.circle.fill") }
        if event.completionPayload != nil { return StatusMeta(title: event.phaseTitle, symbol: "exclamationmark.triangle") }
        if event.status != .cancelled, event.schedulingIssue != nil {
            return StatusMeta(title: "Festlegung nicht lesbar", symbol: "exclamationmark.triangle")
        }
        switch MovieNightEffectiveResponses.status(event: event, responses: responses, members: currentMembers) {
        case .open:
            return StatusMeta(title: "Vorschlag", symbol: "hand.raised.fill")
        case .scheduled:
            return StatusMeta(title: event.hasExplicitScheduling ? "Festgelegt" : "Geplant", symbol: "checkmark.seal.fill")
        case .cancelled:
            return StatusMeta(title: "Abgesagt", symbol: "xmark.seal.fill")
        }
    }

    private var counts: ResponseCounts {
        let value = MovieNightEffectiveResponses.counts(event: event, responses: responses, members: currentMembers)
        return ResponseCounts(accepted: value.accepted, declined: value.declined, pending: value.open, needsAnswer: value.needsAnswer)
    }

    private var currentMembers: Set<UUID> { memberIDs ?? Set(responses.map(\.userId)) }

    private var hasNote: Bool {
        let note = event.note?.trimmingCharacters(in: .whitespacesAndNewlines)
        return !(note?.isEmpty ?? true)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            topLine
            metaLine
            responseLine
        }
        .fixedSize(horizontal: false, vertical: true)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }

    private var topLine: some View {
        MovieNightAdaptiveRow(primaryMinimum: 80, spacing: displaySettings.metrics.rowHStackSpacing,
            forceVertical: textSize.isAccessibilitySize, direction: direction) {
            Text(timeLabel)
                .font(.headline)
                .monospacedDigit()
                .foregroundStyle(theme.palette?.accent ?? .primary)

            HStack(spacing: 6) {
                Image(systemName: statusMeta.symbol)
                    .symbolRenderingMode(theme.palette == nil ? .hierarchical : .monochrome)

                Text(statusMeta.title)
                    .font(.caption.weight(.semibold))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .foregroundStyle(theme.metadata)
            .movieNightInsetSurface()
        }
    }

    @ViewBuilder
    private var metaLine: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
            Label(event.proposerName, systemImage: "person.fill")
                .font(.caption)
                .foregroundStyle(theme.metadata)
            if event.completionPayload == nil, event.status != .cancelled,
               let scheduling = event.explicitScheduling {
                Text("Festgelegt von \(scheduling.memberName)")
                    .font(.caption).foregroundStyle(theme.metadata)
            }

            if let m = event.suggestedMovie {
                Label(m.title, systemImage: "film")
                    .font(.caption)
                    .foregroundStyle(theme.metadata)
            }

            if hasNote, let note = event.note?.trimmingCharacters(in: .whitespacesAndNewlines) {
                Text(note)
                    .font(.caption)
                    .foregroundStyle(theme.metadata)
            }

            if let issue = event.completionIssue {
                Text(issue).font(.caption).foregroundStyle(theme.metadata)
            }
            if let issue = event.planningIssue { Text(issue).font(.caption).foregroundStyle(theme.metadata) }
            if let issue = event.schedulingIssue { Text(issue).font(.caption).foregroundStyle(theme.metadata) }
            if counts.needsAnswer > 0, event.planningIssue == nil {
                Text("Erneut antworten: \(counts.needsAnswer) bisherige Antworten gelten nicht für diesen Termin.")
                    .font(.caption).foregroundStyle(theme.metadata)
            }

        }
    }

    @ViewBuilder
    private var responseLine: some View {
        if currentMembers.isEmpty {
            Text("Noch keine Antworten")
                .font(.caption)
                .foregroundStyle(theme.metadata)
                .padding(.top, 2)
        } else {
            MovieNightWrappingLayout(spacing: displaySettings.metrics.chipContentSpacing, direction: direction) {
                responseChip(value: counts.accepted, symbol: "checkmark.circle.fill", label: "Zusagen")
                responseChip(value: counts.declined, symbol: "xmark.circle.fill", label: "Absagen")
                responseChip(value: counts.pending, symbol: "questionmark.circle.fill", label: "Offen")

            }
            .padding(.top, 2)
            .foregroundStyle(theme.metadata)
        }
    }

    private func responseChip(value: Int, symbol: String, label: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: symbol)
                .symbolRenderingMode(theme.palette == nil ? .hierarchical : .monochrome)
            Text("\(value)")
                .font(.caption.weight(.semibold))
        }
        .accessibilityLabel("\(label): \(value)")
    }

    private var accessibilitySummary: String {
        var parts = [MovieNightCalendarDateLabel.full(event.proposedStart), timeLabel,
            statusMeta.title, "Vorgeschlagen von \(event.proposerName)"]
        if let movie = event.suggestedMovie { parts.append(movie.title) }
        if hasNote, let note = event.note { parts.append(note) }
        if let issue = event.completionIssue { parts.append(issue) }
        if event.completionPayload == nil, event.status != .cancelled,
           let scheduling = event.explicitScheduling { parts.append("Festgelegt von \(scheduling.memberName)") }
        if let issue = event.schedulingIssue { parts.append(issue) }
        if counts.needsAnswer > 0 { parts.append("Erneut antworten: \(counts.needsAnswer)") }
        parts.append(currentMembers.isEmpty ? "Noch keine Antworten"
            : "Zusagen: \(counts.accepted), Absagen: \(counts.declined), Offen: \(counts.pending)")
        return parts.joined(separator: ", ")
    }

    private static let timeFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = .current
        df.timeStyle = .short
        df.dateStyle = .none
        return df
    }()
}

private struct StatusMeta {
    let title: String
    let symbol: String
}

private struct ResponseCounts {
    let accepted: Int
    let declined: Int
    let pending: Int
    let needsAnswer: Int
}
