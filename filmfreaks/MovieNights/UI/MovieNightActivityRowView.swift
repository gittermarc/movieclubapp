//
//  MovieNightActivityRowView.swift
//  filmfreaks
//
//  Created by Marc Fechner on 13.02.26.
//

internal import SwiftUI

/// Row for movie night activity events, used inside group activity.
struct MovieNightActivityRowView: View {

    let event: MovieNightActivityEvent

    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var size
    @ClubHomeTheme private var colors

    private var normalizedNote: String? {
        guard let raw = event.note else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private var actorName: String {
        let trimmed = event.actorName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Jemand" : trimmed
    }

    private var verbText: String {
        if let verb = event.editVerb { return verb }
        switch event.kind {
        case .proposed:
            return "hat einen Filmabend vorgeschlagen"

        case .responded:
            switch event.decision {
            case .accepted:
                return "hat zugesagt"
            case .declined:
                return "hat abgesagt"
            case .pending, .none:
                return "hat geantwortet"
            }

        case .statusChanged:
            if event.newStatus == .scheduled {
                return "hat den Filmabend geplant"
            }
            if event.newStatus == .cancelled {
                return "hat den Filmabend abgesagt"
            }
            return "hat den Filmabend aktualisiert"

        case .deleted:
            return "hat den Vorschlag gelöscht"
        }
    }

    private var eventStartText: String {
        Self.eventStartFormatter.string(from: event.eventStart)
    }

    private var relativeTimeText: String {
        let f = RelativeDateTimeFormatter()
        f.unitsStyle = .abbreviated
        return f.localizedString(for: event.createdAt, relativeTo: Date())
    }

    private var headlineAttributedText: AttributedString {
        var result = AttributedString(actorName)
        result.font = .subheadline.weight(.semibold)

        var rest = AttributedString(" \(verbText) \(eventStartText)")
        rest.font = .subheadline

        result += rest
        return result
    }

    var body: some View {
        let layout = ClubActivityLayout.stack(size)
        layout {
            ActivityAvatarView(
                name: actorName,
                badgeSystemImage: event.systemImage,
                memberId: event.actorUserId
            )

            VStack(alignment: .leading, spacing: 4) {
                Text(headlineAttributedText)
                    .fixedSize(horizontal: false, vertical: true)

                if let summary = event.editSummary() {
                    Text(summary).font(.callout).foregroundStyle(colors.details)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Text(relativeTimeText)
                    .font(.caption)
                    .foregroundStyle(colors.details)

                if let normalizedNote {
                    Text(normalizedNote)
                        .font(.caption)
                        .foregroundStyle(colors.details)
                        .lineLimit(colors.palette == nil && !size.isAccessibilitySize ? 2 : nil)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if !size.isAccessibilitySize {
                Spacer(minLength: 8)
                calendarCard
            }
        }
        .padding(.vertical, 2)
        .contentShape(Rectangle())
        .foregroundStyle(colors.text)
        .accessibilityElement(children: .combine)
    }

    private var calendarCard: some View {
        let day = Calendar.current.component(.day, from: event.eventStart)
        let month = Self.monthFormatter.string(from: event.eventStart).uppercased()

        return VStack(spacing: 2) {
            Text("\(day)")
                .font(.caption.weight(.semibold))
            Text(month)
                .font(.caption2.weight(.semibold))
        }
        .foregroundStyle(colors.palette == nil ? displaySettings.tintColor : colors.dateInk)
        .fixedSize()
        .padding(.horizontal, 4)
        .frame(minWidth: 28, minHeight: 42)
        .background(
            RoundedRectangle(cornerRadius: displaySettings.posterCornerRadius)
                .fill(colors.palette?.dateSurface ?? Color.primary.opacity(0.06))
        )
        .overlay(
            RoundedRectangle(cornerRadius: displaySettings.posterCornerRadius)
                .stroke(colors.palette?.decorativeLine ?? Color.primary.opacity(0.06), lineWidth: 1)
        )
        .accessibilityHidden(true)
    }

    private static let eventStartFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = .current
        df.setLocalizedDateFormatFromTemplate("EEE, d. MMM · HH:mm")
        return df
    }()

    private static let monthFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = .current
        df.setLocalizedDateFormatFromTemplate("MMM")
        return df
    }()
}
