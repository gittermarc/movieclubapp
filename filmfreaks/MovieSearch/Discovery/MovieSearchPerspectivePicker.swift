internal import SwiftUI

/// The two choices change the audience of this row only. Selection belongs
/// to the search window, including when a personal plan has no seeds.
struct MovieSearchPerspectivePicker: View {
    let cards: MovieSearchClubCards
    let onSelect: (MovieSearchClubCards, MovieRecommendationPerspective) -> Void

    @EnvironmentObject private var display: DisplaySettings
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @MovieDetailAccessibility private var accessibility

    var body: some View {
        let choices = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 6))
            : AnyLayout(HStackLayout(spacing: 6))
        VStack(alignment: .leading, spacing: 6) {
            if let message {
                Text(message)
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("discover.club.perspective.unavailable")
            }
            choices {
                option(.club, title: "Für euch", id: "club")
                option(.personal, title: "Für dich", id: "personal")
            }
            if message == nil {
                Text("Für die Vorschläge erhält TMDb die Film-IDs. Dein Profil und deine Bewertungen werden dabei nicht übermittelt.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("discover.club.perspective.privacy")
                    .recommendationFootprint(.privacy)
            }
        }
        .fontDesign(display.preferredFontDesign)
        .padding(.horizontal)
    }

    private var message: String? {
        guard cards.perspective == .personal, let issue = cards.personalIssue else { return nil }
        switch issue {
        case .missingProfile:
            return "Für persönliche Vorschläge brauchst du ein gültiges Profil. Mit „Für euch“ kommst du zurück zu den Clubvorschlägen."
        case .missingSeeds:
            return "Bewerte einen Film aus „Gesehen“ mit mindestens 7 von 10 Punkten. Der Film muss mit TMDb verknüpft sein. Unter „Für euch“ findest du die Clubvorschläge."
        }
    }

    private func option(_ choice: MovieRecommendationPerspective, title: String, id: String) -> some View {
        let selected = cards.perspective == choice
        let accent = accessibility.increasedContrast ? Color.primary : display.tintColor
        let shape = RoundedRectangle(cornerRadius: display.pillCornerRadius)
        return Button {
            if !selected { onSelect(cards, choice) }
        } label: {
            Label(title, systemImage: selected ? "checkmark.circle.fill" : "circle")
                .font(.subheadline.weight(.semibold))
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, display.metrics.chipHorizontalPadding)
                .padding(.vertical, 4)
                .frame(minWidth: 44, maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
                .background(selected ? accent.opacity(0.13) : Color(.secondarySystemBackground), in: shape)
                .overlay {
                    shape.strokeBorder(selected || accessibility.increasedContrast ? accent : display.tintStroke)
                        .allowsHitTesting(false)
                }
        }
        .buttonStyle(.plain)
        .foregroundStyle(selected ? accent : Color.primary)
        .accessibilityLabel("\(title) empfohlen")
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("discover.club.perspective.\(id)")
        .recommendationFootprint(choice == .club ? .club : .personal)
    }
}
