internal import SwiftUI

struct MovieDetailWatchedSectionView: View {
    let isBacklog: Bool
    @Binding var localWatchedDate: Date
    @Binding var localWatchedLocation: String
    @Binding var localSuggestedBy: String
    let locationOptions: [String]
    let suggestedByOptions: [String]
    let onMarkAsWatched: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if isBacklog {
                Text("Dieser Film ist noch im Backlog.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Button(action: onMarkAsWatched) {
                    Label("Als gesehen markieren", systemImage: "checkmark.circle.fill")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("movie.detail.watched.markWatched")
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Gesehen am").font(.subheadline.weight(.semibold))
                    DatePicker("Gesehen am", selection: $localWatchedDate, displayedComponents: .date)
                        .datePickerStyle(.compact)
                        .labelsHidden()
                        .frame(minHeight: 44, alignment: .leading)
                        .accessibilityLabel("Gesehen am")
                        .accessibilityIdentifier("movie.detail.watched.date")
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
