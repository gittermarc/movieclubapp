//
//  DayEventListView.swift
//  filmfreaks
//
//  Created by Marc Fechner on 13.02.26.
//

import Foundation
internal import SwiftUI

/// Read-only list of all movie nights for a specific day.
struct DayEventListView: View {

    let day: Date
    let groupId: String
    let events: [MovieNightEvent]
    let memberIDs: Set<UUID>?
    let onSelectEvent: ((MovieNightEvent) -> Void)?

    @EnvironmentObject private var movieNightStore: MovieNightStore
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.layoutDirection) private var direction

    private var m: DisplaySettings.LayoutMetrics { displaySettings.metrics }

    private var dayTitle: String { MovieNightCalendarDateLabel.full(day) }

    init(
        day: Date,
        groupId: String,
        events: [MovieNightEvent],
        memberIDs: Set<UUID>? = nil,
        onSelectEvent: ((MovieNightEvent) -> Void)? = nil
    ) {
        self.day = day
        self.groupId = groupId
        self.events = events
        self.memberIDs = memberIDs
        self.onSelectEvent = onSelectEvent
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            MovieNightAdaptiveRow(primaryMinimum: 170, spacing: m.rowHStackSpacing,
                forceVertical: textSize.isAccessibilitySize, direction: direction) {
                Text(dayTitle)
                    .font(.headline)

                if events.count > 0 {
                    Text(events.count == 1 ? "1 Eintrag" : "\(events.count) Einträge")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(
                            Capsule(style: .circular)
                                .fill(Color.primary.opacity(0.06))
                        )
                }
            }

            if events.isEmpty {
                emptyState
            } else {
                VStack(spacing: 0) {
                    ForEach(events) { event in
                        row(for: event)
                            .padding(.vertical, 10)

                        if event.id != events.last?.id {
                            Divider().opacity(0.6)
                        }
                    }
                }
            }
        }
        .padding(m.cardPadding)
        .movieNightCardSurface()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("movieNight.calendar.dayEvents")
    }

    @ViewBuilder
    private func row(for event: MovieNightEvent) -> some View {
        let row = MovieNightEventRow(
            event: event,
            responses: movieNightStore.responses(for: groupId, eventId: event.id),
            memberIDs: memberIDs
        )

        if let onSelectEvent {
            Button {
                onSelectEvent(event)
            } label: {
                row.frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("movieNight.calendar.event.\(event.id.uuidString)")
        } else {
            row
        }
    }

    private var emptyState: some View {
        HStack(spacing: 10) {
            Image(systemName: "popcorn")
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 2) {
                Text("Keine Filmabende")
                    .font(.subheadline.weight(.semibold))
                Text("Für diesen Tag ist noch nichts geplant.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)
        }
        .padding(.top, 4)
    }

}
