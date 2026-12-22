import Foundation
internal import SwiftUI

/// Keep the calendar and time zone of the snapshot's month boundaries.
nonisolated struct StatsMonthLabel {
    let title: String
    let countText: String
    var accessibilityLabel: String { "\(title), \(countText)" }

    init(entry: (date: Date, count: Int), locale: Locale, calendar: Calendar = .current) {
        title = Self.title(for: entry.date, locale: locale, calendar: calendar)
        let number = entry.count.formatted(.number.locale(locale))
        countText = "\(number) \(entry.count == 1 ? "Film" : "Filme")"
    }

    static func title(for date: Date, locale: Locale, calendar: Calendar) -> String {
        date.formatted(Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
            .month(.wide).year())
    }
}

struct StatsMonthActions: View {
    let entries: [(date: Date, count: Int)]
    let onSelect: (Date) -> Void
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.layoutDirection) private var direction

    var body: some View {
        StatsWrappingLayout(spacing: displaySettings.metrics.chipContentSpacing, direction: direction) {
            ForEach(entries, id: \.date) { entry in
                StatsMonthButton(entry: entry) { onSelect(entry.date) }
            }
        }
    }
}

struct StatsMonthButton: View {
    let entry: (date: Date, count: Int)
    let action: () -> Void
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.locale) private var locale
    @StatsTheme private var statsTheme
    @MovieDetailAccessibility private var accessibility

    var body: some View {
        let label = StatsMonthLabel(entry: entry, locale: locale)
        let shape = RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius, style: .continuous)
        let metrics = displaySettings.metrics
        Button(action: action) {
            content(label)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .multilineTextAlignment(.leading)
                .padding(.horizontal, metrics.chipHorizontalPadding)
                .padding(.vertical, metrics.chipVerticalPadding)
                .frame(minWidth: 44, minHeight: 44, alignment: .leading)
                .background(statsTheme.palette?.softAccent ?? Color(.tertiarySystemGroupedBackground), in: shape)
                .overlay {
                    shape.strokeBorder(statsTheme.palette?.controlOutline ?? MovieRatingCardStyle.border(tint: displaySettings.tintColor,
                        accessibility: accessibility), lineWidth: accessibility.increasedContrast ? 1.5 : 1)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: label.accessibilityLabel))
        .accessibilityHint("Zeigt die Filme dieses Monats.")
        .accessibilityIdentifier("stats.month.\(entry.date.timeIntervalSince1970)")
    }

    @ViewBuilder
    private func content(_ label: StatsMonthLabel) -> some View {
        let spacing = displaySettings.metrics.chipContentSpacing
        let stacked = VStack(alignment: .leading, spacing: spacing) { fields(label) }
        if textSize.isAccessibilitySize {
            stacked
        } else {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: spacing) { fields(label) }.fixedSize()
                stacked
            }
        }
    }

    @ViewBuilder
    private func fields(_ label: StatsMonthLabel) -> some View {
        Text(label.title)
            .font(.caption.weight(.semibold))
            .foregroundStyle(statsTheme.palette?.accent ?? .primary)
        Text(label.countText)
            .font(.caption.monospacedDigit())
            .foregroundStyle(accessibility.increasedContrast ? statsTheme.text : statsTheme.metadata)
    }
}
