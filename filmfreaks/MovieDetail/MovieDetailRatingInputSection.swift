internal import SwiftUI

/// Content bindings only. Expansion is a local presentation preference and the
/// submission action lives in the sheet's keyboard-aware safe-area inset.
struct MovieDetailRatingInputSection: View {
    @EnvironmentObject private var displaySettings: DisplaySettings
    @MovieDetailTheme private var theme
    let hasSelectedUser: Bool
    @Binding var localScores: [RatingCriterion: Int]
    @Binding var localComment: String
    @Binding var localFazitScore: Int?
    var uiDefaults: UserDefaults = DataSafetyRuntime.defaults

    var body: some View {
        if hasSelectedUser {
            VStack(alignment: .leading, spacing: theme.palette == nil ? 20 : displaySettings.metrics.cardVerticalSpacing + 12) {
                fazitSlider
                commentEditor
                MovieRatingCriteriaSectionView(scores: $localScores, defaults: uiDefaults)
            }
        } else {
            Text("Wähle hier ein Mitglied aus, um deine Bewertung zu schreiben.")
                .font(.subheadline)
                .foregroundStyle(theme.metadata)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var commentEditor: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Kommentar (optional)")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(theme.text)
                .fixedSize(horizontal: false, vertical: true)
            TextEditor(text: $localComment)
                .accessibilityLabel("Kommentar (optional)")
                .accessibilityIdentifier("rating.editor.comment")
                .font(.body)
                .foregroundStyle(theme.text)
                .tint(theme.palette?.accent ?? displaySettings.tintColor)
                .frame(minHeight: 112)
                .padding(8)
                .scrollContentBackground(.hidden)
                .modifier(MovieRatingFieldSurface(field: .comment,
                    standardStroke: displaySettings.tintStroke.opacity(0.65)))
        }
    }

    private var fazitSlider: some View {
        RatingGlassSlider(
            title: "Fazit (optional)",
            value: Binding(
                get: { localFazitScore ?? 0 },
                set: { localFazitScore = $0 == 0 ? nil : $0 }
            ),
            range: 0...10,
            unselectedValue: 0,
            unselectedText: "Nicht vergeben",
            valueText: { MovieRatingFazitScale.scoreText($0) },
            accentColor: { MovieRatingFazitScale.color(for: $0 == 0 ? nil : $0) },
            spectrumColors: MovieRatingFazitScale.gradientColors,
            accessibilityIdentifier: "rating.editor.verdict"
        ) {}
    }
}
