internal import SwiftUI

struct MovieRouletteQuietStageView: View {
    @MovieNightTheme private var theme
    let presentation: MovieRouletteStagePresentation
    let sourceTitle: String
    @EnvironmentObject private var displaySettings: DisplaySettings

    private var symbol: String {
        if presentation.phase == .drawing { return "hourglass" }
        return presentation.phase == .winner && theme.palette != nil ? "trophy.fill" : "film.stack"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.rowHStackSpacing) {
            Label(presentation.title, systemImage: symbol)
                .font(.headline)
                .foregroundStyle(presentation.phase == .winner ? (theme.palette?.accent ?? .primary) : theme.text)
            if let candidate = presentation.candidate {
                GoalPosterTileView(posterURL: candidate.posterURL, size: CGSize(width: 82, height: 122),
                    cornerRadius: displaySettings.cardCornerRadius)
                Text(candidate.title)
                    .font(.title3.weight(.semibold))
                    .accessibilityIdentifier("movieNight.roulette.stage.title")
                Text("\(candidate.year) · \(sourceTitle)")
                    .font(.subheadline).foregroundStyle(theme.metadata)
            } else {
                Text(presentation.phase == .drawing
                    ? "Der Gewinner wird nach Ende der Auslosung angezeigt."
                    : "Wähle eine Quelle mit Filmen, um die Auslosung zu starten.")
                    .font(.subheadline).foregroundStyle(theme.metadata)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(displaySettings.metrics.cardPadding + 2)
        .movieNightCardSurface()
        .overlay {
            if presentation.phase == .winner { MovieRouletteWinnerOutline() }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("movieNight.roulette.quietStage")
        .accessibilityValue(presentation.phase.rawValue)
    }
}
