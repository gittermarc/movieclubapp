import Foundation
internal import SwiftUI

struct MovieNightPollOptionFieldsView: View {
    @MovieNightTheme private var theme
    @Environment(\.timeZone) private var deviceTimeZone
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
            if !option.dateText.isEmpty || !option.timeText.isEmpty {
                feedback
            }
            Button(role: .destructive, action: onRemove) {
                Text("Termin entfernen").frame(minHeight: 44)
            }
            .disabled(!canRemove)
            .accessibilityLabel("Termin \(number) entfernen")
            .accessibilityIdentifier("movieNight.poll.option.\(number).remove")
        }
        .padding(displaySettings.metrics.cardPadding)
        .movieNightCardSurface()
    }

    @ViewBuilder private var feedback: some View {
        let dates = try? option.candidates(in: planningTimeZoneID)
        if let dates, dates.count == 2, let zone = TimeZone(identifier: planningTimeZoneID) {
            let minutes = Int(dates[1].timeIntervalSince(dates[0]) / 60)
            VStack(alignment: .leading, spacing: 8) {
                Text("Die Uhr wird um \(minutes) Minuten zurückgestellt. Diese Uhrzeit kommt zweimal vor. Wähle den gemeinten Zeitpunkt.")
                    .font(.callout).fixedSize(horizontal: false, vertical: true)
                occurrenceButton(.first, date: dates[0], zone: zone)
                occurrenceButton(.last, date: dates[1], zone: zone)
            }
            .padding(12).movieNightInsetSurface()
        }
        if let preview = try? option.previewLabel(in: planningTimeZoneID, deviceTimeZone: deviceTimeZone) {
            MovieNightPollTimeText(time: preview)
                .font(.callout).foregroundStyle(theme.palette?.accent ?? .primary)
                .accessibilityIdentifier("movieNight.poll.option.\(number).preview")
        } else if dates?.count != 2 {
            Text(optionIssue).font(.callout).fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("movieNight.poll.option.\(number).issue")
        }
    }

    private func occurrenceButton(_ occurrence: MovieNightPollTimeOccurrence, date: Date, zone: TimeZone) -> some View {
        let selected = option.occurrence == occurrence
        let offset = MovieNightPollTimeLabel.offset(for: date, in: zone)
        let moment = occurrence == .first ? "vor der Umstellung" : "nach der Umstellung"
        let title = "\(occurrence.title) · \(moment) (\(offset))"
        return Button {
            guard let current = try? option.candidates(in: planningTimeZoneID), current.count == 2,
                  current[occurrence == .first ? 0 : 1] == date else { return }
            option.occurrence = occurrence
        } label: {
            Label(title, systemImage: selected ? "checkmark.circle.fill" : "circle")
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
        }
        .movieNightChoiceButton(selected, standardTint: displaySettings.tintColor)
        .accessibilityLabel("Termin \(number), \(option.timeText) Uhr, \(title)")
        .accessibilityIdentifier("movieNight.poll.option.\(number).occurrence.\(occurrence.rawValue)")
    }

    private var optionIssue: String {
        do { _ = try option.resolved(in: planningTimeZoneID); return "" }
        catch { return error.localizedDescription }
    }
}
