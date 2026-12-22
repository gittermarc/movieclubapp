import Foundation
internal import SwiftUI

/// Shared native date/time fields for proposing and editing. The accessible
/// calendar component controls preserve the time when only the date changes.
struct MovieNightStartFieldsView: View {
    @MovieNightTheme private var theme
    @Binding var start: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            MovieNightCompletionDatePicker(date: $start, title: "Datum", accessibilityPrefix: "movieNight.start.date")
            VStack(alignment: .leading, spacing: 6) {
                Text("Uhrzeit").font(.subheadline).foregroundStyle(theme.text)
                DatePicker("Uhrzeit", selection: $start, displayedComponents: .hourAndMinute)
                    .datePickerStyle(.compact).labelsHidden()
                    .frame(minHeight: 44)
                    .accessibilityLabel("Uhrzeit des Filmabends")
                    .accessibilityIdentifier("movieNight.start.time")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
