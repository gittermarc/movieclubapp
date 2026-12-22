internal import SwiftUI

extension MovieNightFilmPollFinalizationView {
    var selection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(model.comparison?.leaderSummary ?? "Kein auswertbarer Stimmenstand").font(.headline)
            Text(model.poolExplanation).font(.callout)
            ForEach(model.eligiblePool, id: \.option.id) { count in
                Button { model.select(count.option.id) } label: {
                    Label {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(MovieNightFilmPollComparison.movieLabel(count.option.movieRef)).font(.headline)
                            Text("\(count.votes) Stimmen").font(.callout)
                        }.frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    } icon: {
                        Image(systemName: model.selectedOptionID == count.option.id ? "checkmark.circle.fill" : "circle")
                    }
                }
                .movieNightChoiceButton(model.selectedOptionID == count.option.id, standardTint: displaySettings.tintColor)
                .disabled(!model.canSelect || !model.hasVotes)
                .accessibilityValue(model.selectedOptionID == count.option.id ? "Ausgewählt" : "Nicht ausgewählt")
                .accessibilityIdentifier("movieNight.filmPoll.finalize.option.\(count.option.id.uuidString)")
            }
            if !model.hasVotes || model.eligiblePool.count > 1 {
                Text(model.poolTitle).font(.headline)
                MovieRouletteSpinStripView(displayCandidates: model.displayCandidates,
                    activeDisplayIndex: model.activeDisplayIndex, isSpinning: model.isSpinning,
                    winningCandidateId: model.winningCandidate?.id, sourceTitle: model.poolTitle)
                Button(model.isSpinning ? "Auslosung läuft" : model.winningCandidate == nil ? model.poolTitle : "Neu losen", systemImage: "dice") {
                    model.spin(reduceMotion: reduceMotion)
                }.appearancePrimaryAction(displaySettings).frame(minHeight: 44).disabled(!model.canSpin)
                    .accessibilityIdentifier("movieNight.filmPoll.finalize.spin")
                if let winner = model.winningCandidate {
                    Label("Losentscheid: \(MovieNightFilmPollComparison.movieLabel(winner.movieRef))", systemImage: "sparkles")
                        .font(.headline).accessibilityIdentifier("movieNight.filmPoll.finalize.spinResult")
                    Text("Das Los hat noch nichts am Filmabend geändert. Prüfe den Film und bestätige anschließend ausdrücklich.")
                        .font(.callout)
                }
            }
            if let method = model.method, let movie = model.selectedMovie {
                Text("Vorgesehene Auswahl: \(MovieNightFilmPollComparison.movieLabel(movie)) · \(method.title)")
                    .font(.subheadline.bold())
            }
        }
    }
}
