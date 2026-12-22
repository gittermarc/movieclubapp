internal import SwiftUI

/// Selection belongs to the draft. Only the month binding changes on paging.
struct MovieNightPollCalendarView: View {
    @Binding var month: MovieNightPollDay
    let today: MovieNightPollDay
    let counts: [MovieNightPollDay: Int]
    let issueDay: MovieNightPollDay?
    let issue: String?
    let onDay: (MovieNightPollDay) -> Void
    let onCorrect: (MovieNightPollDay) -> Void
    @EnvironmentObject private var display: DisplaySettings
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric(relativeTo: .body) private var dayWidth: CGFloat = 44
    @MovieNightTheme private var theme

    private let gap: CGFloat = 2

    var body: some View {
        let page = MovieNightPollMonth(month: month, today: today, counts: counts)
        let gridWidth = 7 * max(44, dayWidth) + 6 * gap
        VStack(spacing: display.metrics.cardInnerSpacing) {
            header(page)
            if textSize.isAccessibilitySize {
                dayList(page)
            } else {
                ViewThatFits(in: .horizontal) {
                    MovieNightPollWeekLayout(minimumWidth: gridWidth) {
                        grid(page)
                    }
                    dayList(page)
                }
            }
        }
        .padding(8)
        .movieNightInsetSurface()
    }

    @ViewBuilder
    private func header(_ page: MovieNightPollMonth) -> some View {
        let title = Text(page.title)
            .font(.headline)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("movieNight.poll.calendar.month")
        let previous = navigation(page.previous, forward: false)
        let next = navigation(page.next, forward: true)
        if textSize.isAccessibilitySize {
            VStack(spacing: 4) {
                title
                HStack {
                    previous
                    Spacer()
                    next
                }
            }
        } else {
            HStack(spacing: 4) {
                previous
                title
                next
            }
        }
    }

    private func navigation(_ target: MovieNightPollDay?, forward: Bool) -> some View {
        Button {
            if let target { month = target }
        } label: {
            Image(systemName: forward ? "chevron.right" : "chevron.left")
                .font(.headline)
                .foregroundStyle(theme.accent)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(target == nil)
        .accessibilityLabel(forward ? "Nächster Monat" : "Vorheriger Monat")
        .accessibilityIdentifier("movieNight.poll.calendar." + (forward ? "next" : "previous"))
    }

    private func grid(_ page: MovieNightPollMonth) -> some View {
        VStack(spacing: gap) {
            HStack(spacing: gap) {
                ForEach(MovieNightPollMonth.weekdays, id: \.self) { symbol in
                    Text(symbol).font(.caption.weight(.semibold))
                        .foregroundStyle(theme.metadata)
                        .frame(minWidth: 44, maxWidth: .infinity)
                        .accessibilityHidden(true)
                }
            }
            ForEach(page.weeks.indices, id: \.self) { week in
                HStack(spacing: gap) {
                    ForEach(page.weeks[week]) { slot in
                        if let day = slot.day {
                            MovieNightPollCalendarDayButton(day: day, inGrid: true, onDay: onDay)
                        } else {
                            Color.clear
                                .frame(minWidth: 44, maxWidth: .infinity, minHeight: 44, maxHeight: 44)
                                .accessibilityHidden(true)
                        }
                    }
                }
                if let issueDay, let day = page.weeks[week].first(where: { $0.day?.date == issueDay })?.day {
                    correction(day)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("movieNight.poll.calendar.grid")
    }

    private func dayList(_ page: MovieNightPollMonth) -> some View {
        VStack(spacing: display.metrics.cardInnerSpacing) {
            ForEach(page.days) { day in
                MovieNightPollCalendarDayButton(day: day, inGrid: false, onDay: onDay)
                if day.date == issueDay { correction(day) }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("movieNight.poll.calendar.list")
    }

    @ViewBuilder
    private func correction(_ day: MovieNightPollMonth.Day) -> some View {
        if let issue {
            VStack(alignment: .leading, spacing: display.metrics.cardInnerSpacing) {
                Text("\(day.label) · \(issue)")
                    .font(.subheadline.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("movieNight.poll.calendar.issue.\(day.date.key)")
                if !day.isPast && (day.selected || counts.values.reduce(0, +) < MovieNightPollLimits.maximumOptions) {
                    Button { onCorrect(day.date) } label: {
                        Text("Uhrzeit wählen")
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .movieNightChoiceButton(false, standardTint: display.tintColor)
                    .accessibilityValue(day.label)
                    .accessibilityHint("Öffnet die Zeitwahl für diesen Tag.")
                    .accessibilityIdentifier("movieNight.poll.calendar.correct.\(day.date.key)")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 6)
            .id(day.date.key)
        }
    }
}

/// ViewThatFits probes the ideal width first. Only the seven day targets
/// and their gaps determine it. Measure the complete stack at the offered
/// width, including any wrapping correction immediately below its week.
private struct MovieNightPollWeekLayout: Layout {
    let minimumWidth: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let weeks = subviews.first else { return .zero }
        let offered = proposal.width ?? minimumWidth
        let width = offered.isFinite ? max(minimumWidth, offered) : minimumWidth
        let size = weeks.sizeThatFits(.init(width: width, height: nil))
        return CGSize(width: width, height: size.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: bounds.origin, anchor: .topLeading,
            proposal: .init(width: bounds.width, height: nil))
    }
}
