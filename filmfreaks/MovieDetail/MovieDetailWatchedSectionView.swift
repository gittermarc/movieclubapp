internal import SwiftUI

struct MovieDetailWatchedSectionView: View {
    @MovieDetailTheme private var theme
    let isBacklog: Bool
    let watchedDate: Date?
    @Binding var localWatchedLocation: String
    @Binding var localSuggestedBy: String
    let locationOptions: [String]
    let suggestedByOptions: [String]
    let onEditDate: () -> Void
    let onRemoveDate: () -> Void
    let onMarkAsWatched: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if isBacklog {
                Text("Dieser Film ist noch im Backlog.")
                    .font(.subheadline)
                    .foregroundStyle(theme.metadata)
                Button(action: onMarkAsWatched) {
                    Label("Als gesehen markieren", systemImage: "checkmark.circle.fill")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .appearanceSecondaryAction()
                .accessibilityIdentifier("movie.detail.watched.markWatched")
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Gesehen am").font(.subheadline.weight(.semibold))
                    if let watchedDate {
                        Text(watchedDate, format: .dateTime.day().month(.wide).year())
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityLabel("Gesehen am")
                            .accessibilityValue(watchedDate.formatted(date: .long, time: .omitted))
                            .accessibilityIdentifier("movie.detail.watched.date")
                    } else {
                        Text("Datum unbekannt")
                            .foregroundStyle(theme.metadata)
                            .accessibilityIdentifier("movie.detail.watched.unknownDate")
                    }
                    Button(action: onEditDate) {
                        Label(watchedDate == nil ? "Datum ergänzen" : "Datum ändern", systemImage: "calendar")
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .appearanceSecondaryAction()
                    .accessibilityIdentifier(watchedDate == nil ? "movie.detail.watched.addDate" : "movie.detail.watched.editDate")
                    if watchedDate != nil {
                        Button(role: .destructive, action: onRemoveDate) {
                            Label("Datum entfernen", systemImage: "calendar.badge.minus")
                                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .buttonStyle(.bordered)
                        .accessibilityIdentifier("movie.detail.watched.removeDate")
                    }
                }
            }
            selectionMenu(
                title: "Ort", value: $localWatchedLocation,
                options: locationOptions, identifier: "movie.detail.watched.location"
            )
            selectionMenu(
                title: "Vorgeschlagen von", value: $localSuggestedBy,
                options: suggestedByOptions, identifier: "movie.detail.watched.suggestedBy"
            )
        }
    }

    private func selectionMenu(title: String, value: Binding<String>, options: [String], identifier: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.subheadline.weight(.semibold))
            Menu {
                Button {
                    value.wrappedValue = ""
                } label: {
                    Label("Ohne Angabe", systemImage: value.wrappedValue.isEmpty ? "checkmark" : "")
                }
                Divider()
                ForEach(options, id: \.self) { option in
                    Button {
                        value.wrappedValue = option
                    } label: {
                        Label(option, systemImage: value.wrappedValue == option ? "checkmark" : "")
                    }
                }
            } label: {
                HStack(alignment: .firstTextBaseline) {
                    Text(value.wrappedValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Ohne Angabe" : value.wrappedValue)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.up.chevron.down")
                }
                .font(.subheadline)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            }
            .buttonStyle(.bordered)
            .accessibilityLabel("\(title): \(value.wrappedValue.isEmpty ? "Ohne Angabe" : value.wrappedValue)")
            .accessibilityIdentifier(identifier)
        }
    }
}
