internal import SwiftUI

/// Expanding never writes through the rating bindings or creates a draft.
struct MovieRatingCriteriaSectionView: View {
    @EnvironmentObject private var displaySettings: DisplaySettings
    @MovieDetailAccessibility private var accessibility
    @MovieDetailTheme private var theme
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
                    .foregroundStyle(theme.metadata)
                    .fixedSize(horizontal: false, vertical: true)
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
                    .foregroundStyle(theme.text)
                Text("\(ratedCount) von \(RatingCriterion.allCases.count) bewertet")
                    .font(.subheadline)
                    .foregroundStyle(theme.metadata)
                    .accessibilityIdentifier("rating.criteria.summary")
            }
        }
        .tint(theme.palette?.accent ?? displaySettings.tintColor)
        .disclosureGroupStyle(CriteriaDisclosureStyle(
            reduceMotion: accessibility.reduceMotion,
            inset: theme.palette == nil ? 0 : displaySettings.metrics.rowHStackSpacing
        ))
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
            accentColor: { _ in theme.palette?.accent ?? displaySettings.tintColor },
            accessibilityIdentifier: "rating.criteria.\(criterion.id)"
        ) {}
    }
}

/// Keep the toggle identifier on the button alone. The seven sliders are siblings
/// of the button and must keep their own identifiers when the section expands.
private struct CriteriaDisclosureStyle: DisclosureGroupStyle {
    let reduceMotion: Bool
    let inset: CGFloat

    func makeBody(configuration: DisclosureGroupStyleConfiguration) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
                    configuration.isExpanded.toggle()
                }
            } label: {
                HStack {
                    configuration.label
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 8)
                    Image(systemName: configuration.isExpanded ? "chevron.down" : "chevron.forward")
                        .foregroundStyle(.tint)
                        .accessibilityHidden(true)
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .padding(.horizontal, inset)
                .padding(.vertical, inset == 0 ? 0 : 6)
                .modifier(MovieRatingFieldSurface(field: .criteria))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("rating.criteria.toggle")
            .accessibilityValue(configuration.isExpanded ? "Ausgeklappt" : "Eingeklappt")

            if configuration.isExpanded { configuration.content }
        }
    }
}
