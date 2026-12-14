internal import SwiftUI

struct MovieRouletteQuietStageView: View {
    let presentation: MovieRouletteStagePresentation
    let sourceTitle: String
    @EnvironmentObject private var displaySettings: DisplaySettings

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.rowHStackSpacing) {
            Label(presentation.title, systemImage: presentation.phase == .drawing ? "hourglass" : "film.stack")
                .font(.headline)
            if let candidate = presentation.candidate {
                GoalPosterTileView(posterURL: candidate.posterURL, size: CGSize(width: 82, height: 122),
                    cornerRadius: displaySettings.cardCornerRadius)
                Text(candidate.title)
                    .font(.title3.weight(.semibold))
                    .accessibilityIdentifier("movieNight.roulette.stage.title")
                Text("\(candidate.year) · \(sourceTitle)")
                    .font(.subheadline).foregroundStyle(.secondary)
            } else {
                Text(presentation.phase == .drawing
                    ? "Der Gewinner wird nach Ende der Auslosung angezeigt."
                    : "Wähle eine Quelle mit Filmen, um die Auslosung zu starten.")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(displaySettings.metrics.cardPadding + 2)
        .movieNightCardSurface()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("movieNight.roulette.quietStage")
        .accessibilityValue(presentation.phase.rawValue)
    }
}
