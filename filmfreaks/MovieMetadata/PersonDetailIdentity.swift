internal import SwiftUI

struct PersonDetailIdentity: View {
    let details: TMDbPersonDetails
    let fallbackName: String
    let role: String?
    @MovieDetailTheme private var theme
    @Environment(\.movieClubAppearance) private var appearance
    @Environment(\.layoutDirection) private var direction

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(nonempty(details.name) ?? fallbackName)
                .font(.title2.bold())
                .foregroundStyle(theme.text)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("detail.person.name")
            if let role = nonempty(role) {
                Text(role)
                    .font(.subheadline)
                    .foregroundStyle(theme.metadata)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("detail.person.role")
            }
            if let department = nonempty(details.known_for_department) {
                Text(department)
                    .font(.subheadline)
                    .foregroundStyle(theme.metadata)
                    .fixedSize(horizontal: false, vertical: true)
            }
            StatsWrappingLayout(spacing: appearance?.settings.metrics.chipContentSpacing ?? 8,
                                direction: direction) {
                if let birthday = nonempty(details.birthday) {
                    fact(birthday, symbol: "gift.fill")
                }
                if let place = nonempty(details.place_of_birth) {
                    fact(place, symbol: "mappin.and.ellipse")
                }
                if let popularity = details.popularity {
                    fact(String(format: "Popularity %.1f", popularity), symbol: "sparkles", accent: true)
                }
            }
            if let aliases = details.also_known_as, !aliases.isEmpty {
                Text("Auch bekannt als")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(theme.text)
                    .padding(.top, 6)
                Text(aliases.joined(separator: ", "))
                    .font(.footnote)
                    .foregroundStyle(theme.metadata)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func nonempty(_ value: String?) -> String? {
        guard let value = value?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty else { return nil }
        return value
    }

    private func fact(_ text: String, symbol: String, accent: Bool = false) -> some View {
        let fill = accent ? theme.palette?.softAccent : theme.palette?.inset
        let standard = accent ? Color.yellow.opacity(0.15) : Color.gray.opacity(0.12)
        return Label(text, systemImage: symbol)
            .font(.caption)
            .foregroundStyle(accent ? (theme.palette?.accent ?? .primary) : theme.text)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(fill ?? standard, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}
