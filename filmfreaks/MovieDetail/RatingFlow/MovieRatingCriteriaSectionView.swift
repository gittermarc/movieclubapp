internal import SwiftUI

/// Expanding never writes through the rating bindings or creates a draft.
struct MovieRatingCriteriaSectionView: View {
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Binding var scores: [RatingCriterion: Int]
    @AppStorage private var isExpanded: Bool

    init(scores: Binding<[RatingCriterion: Int]>, defaults: UserDefaults = DataSafetyRuntime.defaults) {
        _scores = scores
        _isExpanded = AppStorage(wrappedValue: false, "MovieRatingCriteriaExpanded", store: defaults)
    }

    var body: some View {
        DisclosureGroup(isExpanded: $isExpanded) {
            VStack(spacing: 12) {
                Text("Nicht vergebene Kriterien bleiben neutral. Jedes Kriterium ist optional.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                ForEach(RatingCriterion.allCases) { criterion in
                    criterionSlider(for: criterion)
                }
            }
            .padding(.top, 12)
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text("Kriterien")
                    .font(.headline)
                Text("\(ratedCount) von \(RatingCriterion.allCases.count) bewertet")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("rating.criteria.summary")
            }
            .frame(minHeight: 44, alignment: .leading)
        }
        .tint(displaySettings.tintColor)
        .accessibilityIdentifier("rating.criteria.toggle")
    }

    private var ratedCount: Int {
        RatingCriterion.allCases.filter { (scores[$0] ?? 0) > 0 }.count
    }

    private func criterionSlider(for criterion: RatingCriterion) -> some View {
        RatingGlassSlider(
            title: criterion.rawValue,
            value: Binding(
                get: { scores[criterion] ?? 0 },
                set: { scores[criterion] = $0 }
            ),
            range: 0...3,
            unselectedValue: 0,
            unselectedText: "Nicht bewertet",
            valueText: { "\($0) / 3" },
            accentColor: { _ in displaySettings.tintColor },
            accessibilityIdentifier: "rating.criteria.\(criterion.id)"
        ) {}
    }
}
