internal import SwiftUI

/// Month navigation belongs to the calendar, leaving its toolbar for proposing.
struct MovieNightCalendarMonthControls: View {
    let title: String
    let onPrevious: () -> Void
    let onNext: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Button(action: onPrevious) {
                Image(systemName: "chevron.left")
                    .frame(minWidth: 44, minHeight: 44)
            }
            .accessibilityLabel("Vorheriger Monat")
            .accessibilityIdentifier("movieNight.calendar.previous")

            Text(title)
                .font(.title3.weight(.semibold))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("movieNight.calendar.month")

            Button(action: onNext) {
                Image(systemName: "chevron.right")
                    .frame(minWidth: 44, minHeight: 44)
            }
            .accessibilityLabel("Nächster Monat")
            .accessibilityIdentifier("movieNight.calendar.next")
        }
        .buttonStyle(.borderless)
    }
}
