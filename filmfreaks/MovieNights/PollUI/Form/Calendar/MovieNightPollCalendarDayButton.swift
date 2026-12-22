internal import SwiftUI

struct MovieNightPollCalendarDayButton: View {
    let day: MovieNightPollMonth.Day
    let inGrid: Bool
    let onDay: (MovieNightPollDay) -> Void
    @EnvironmentObject private var display: DisplaySettings
    @Environment(\.dynamicTypeSize) private var textSize
    @MovieNightTheme private var theme

    var body: some View {
        Group {
            if inGrid {
                Button { onDay(day.date) } label: { gridLabel }
                    .buttonStyle(.plain)
            } else {
                Button { onDay(day.date) } label: { listLabel }
                    .movieNightChoiceButton(day.selected, standardTint: display.tintColor)
            }
        }
        .disabled(day.isPast)
        .accessibilityLabel(day.label)
        .accessibilityValue(day.value)
        .accessibilityHint(day.hint)
        .accessibilityAddTraits(day.selected ? .isSelected : [])
        .accessibilityIdentifier("movieNight.poll.calendar.day.\(day.date.key)")
    }

    private var gridLabel: some View {
        let pair = theme.palette?.calendarDayColors(selected: day.selected, today: day.isToday)
        let shape = RoundedRectangle(cornerRadius: display.pillCornerRadius, style: .continuous)
        let text = pair?.text ?? theme.text
        let fill = pair?.fill ?? (day.selected ? display.tintSoftBackground : theme.inset)
        let border = pair?.border ?? (theme.highContrast ? theme.text : display.tintColor)
        return VStack(spacing: 1) {
            Text(String(day.date.day))
                .font(.subheadline.weight(day.selected || day.isToday ? .bold : .semibold))
                .underline(day.isToday)
                .strikethrough(day.isPast)
            if day.selected {
                HStack(spacing: 2) {
                    Image(systemName: "checkmark")
                    if day.count > 1 { Text(String(day.count)) }
                }
                .font(.caption2.bold())
            }
        }
        .frame(minWidth: 44, maxWidth: .infinity, minHeight: 44)
        .foregroundStyle(day.isPast && !day.selected ? theme.metadata : text)
        .background(fill, in: shape)
        .overlay {
            if day.selected || day.isToday || theme.highContrast {
                shape.strokeBorder(border, lineWidth: day.selected || theme.highContrast ? 2 : 1)
                    .allowsHitTesting(false)
            }
        }
        .contentShape(Rectangle())
    }

    private var listLabel: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                if day.isPast { Image(systemName: "lock.fill").font(.caption2) }
                Text(textSize.isAccessibilitySize ? day.shortLabel : day.label)
                    .font(.subheadline.weight(.semibold))
            }
            if day.isToday { Text("Heute").font(.caption.bold()) }
            if day.selected {
                Label(day.times, systemImage: "checkmark")
                    .font(.caption.bold())
            }
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .contentShape(Rectangle())
    }
}
