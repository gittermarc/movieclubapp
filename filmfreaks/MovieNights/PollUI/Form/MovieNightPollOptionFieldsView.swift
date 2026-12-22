import Foundation
internal import SwiftUI

struct MovieNightPollOptionFieldsView: View {
    @MovieNightTheme private var theme
    @Binding var option: MovieNightPollOptionDraft
    let number: Int
    let planningTimeZoneID: String
    let canRemove: Bool
    let onRemove: () -> Void
    @EnvironmentObject private var displaySettings: DisplaySettings

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Termin \(number)").font(.headline).accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: 4) {
                Text("Datum (TT.MM.JJJJ)").font(.subheadline)
                TextField("z. B. 28.11.2026", text: $option.dateText)
                    .keyboardType(.numbersAndPunctuation).movieNightField()
                    .frame(minHeight: 44)
                    .accessibilityLabel("Datum für Termin \(number), Tag Punkt Monat Punkt Jahr")
                    .accessibilityIdentifier("movieNight.poll.option.\(number).date")
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("Uhrzeit (HH:mm)").font(.subheadline)
                TextField("z. B. 19:30", text: $option.timeText)
                    .keyboardType(.numbersAndPunctuation).movieNightField()
                    .frame(minHeight: 44)
                    .accessibilityLabel("Uhrzeit für Termin \(number), Stunde Doppelpunkt Minute")
                    .accessibilityIdentifier("movieNight.poll.option.\(number).time")
            }
            if (try? option.candidates(in: planningTimeZoneID).count) == 2 {
                Text("Diese Uhrzeit gibt es beim Wechsel auf Winterzeit zweimal. Wähle den gemeinten Zeitpunkt.")
                    .font(.callout)
                Picker("Zeitpunkt beim Winterzeitwechsel", selection: $option.occurrence) {
                    Text("Bitte wählen").tag(Optional<MovieNightPollTimeOccurrence>.none)
                    Text("Erstes Mal").tag(Optional(MovieNightPollTimeOccurrence.first))
                    Text("Zweites Mal").tag(Optional(MovieNightPollTimeOccurrence.last))
                }
                .pickerStyle(.menu).frame(minHeight: 44)
                .accessibilityIdentifier("movieNight.poll.option.\(number).occurrence")
            }
            if let preview = try? option.preview(in: planningTimeZoneID) {
                Label(preview, systemImage: "calendar").font(.callout)
                    .foregroundStyle(theme.palette?.accent ?? .primary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("movieNight.poll.option.\(number).preview")
            } else if !option.dateText.isEmpty || !option.timeText.isEmpty {
                Text(optionIssue).font(.callout).fixedSize(horizontal: false, vertical: true)
            }
            Button("Termin entfernen", role: .destructive, action: onRemove)
                .frame(minHeight: 44).disabled(!canRemove)
                .accessibilityIdentifier("movieNight.poll.option.\(number).remove")
        }
        .padding(displaySettings.metrics.cardPadding)
        .movieNightCardSurface()
    }

    private var optionIssue: String {
        do { _ = try option.resolved(in: planningTimeZoneID); return "" }
        catch { return error.localizedDescription }
    }
}
