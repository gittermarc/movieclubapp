import Foundation
internal import SwiftUI

/// Always renders the claim's frozen counts, never today's mutable ballots.
struct MovieNightPollFrozenResultView: View {
    @Environment(\.timeZone) private var deviceTimeZone
    let plan: MovieNightPollFinalizationPlan
    let isResolved: Bool
    let canOpen: Bool
    let onOpen: () -> Void
    var onResume: (() -> Void)? = nil

    var body: some View {
        let times = MovieNightPollTimes(plan: plan, deviceTimeZone: deviceTimeZone)
        VStack(alignment: .leading, spacing: 12) {
            Label(isResolved ? "Abstimmung ausgewertet" : "Ergebnis verbindlich gewählt",
                systemImage: isResolved ? "calendar.badge.checkmark" : "arrow.triangle.2.circlepath")
                .font(.title3.bold()).accessibilityAddTraits(.isHeader)
            if let selected = plan.selectedDateOption {
                MovieNightPollTimeText(time: times.label(for: selected)).font(.headline)
                    .accessibilityIdentifier("movieNight.poll.result.time")
            }
            Text("Die Mitglieder antworten für diesen Abend erneut. Terminpräferenzen wurden nicht als Zusagen übernommen.")
                .font(.callout)
            MovieNightPollFinalizationSnapshotView(plan: plan, times: times)
            if canOpen {
                Button("Entstandenen Filmabend öffnen", systemImage: "calendar") { onOpen() }
                    .appearancePrimaryAction().frame(minHeight: 44)
                    .accessibilityIdentifier("movieNight.poll.result.open")
            } else {
                Text(isResolved
                    ? "Der entstandene Filmabend ist in diesem Stand nicht verfügbar. Er wird hier nicht neu angelegt."
                    : "Die Wahl ist gebunden. Die Zustellung des Filmabends ist noch nicht bestätigt.")
                    .font(.callout)
            }
            if let onResume, !isResolved {
                Button("Übernahme prüfen und fortsetzen", systemImage: "arrow.clockwise", action: onResume)
                    .appearanceSecondaryAction().frame(minHeight: 44)
                    .accessibilityIdentifier("movieNight.poll.result.resume")
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14).movieNightCardSurface()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("movieNight.poll.result.frozen")
    }
}
