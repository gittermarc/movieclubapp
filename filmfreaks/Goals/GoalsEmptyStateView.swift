//
//  GoalsEmptyStateView.swift
//  filmfreaks
//
//  Extracted empty state used in custom goals section.
//

internal import SwiftUI

struct GoalsEmptyStateView: View {

    @MovieDetailTheme private var theme
    let selectedYear: Int
    let otherYearsCount: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(verbatim: "In \(selectedYear) sind noch keine Custom Goals angelegt.")
                .font(.subheadline)
                .foregroundStyle(theme.metadata)

            if otherYearsCount > 0 {
                Text("Du hast \(otherYearsCount) Ziel(e) in anderen Jahren – die siehst du, wenn du oben das Jahr wechselst.")
                    .font(.caption)
                    .foregroundStyle(theme.metadata)
            }

            Text("Beispiele: „10 Filme aus den 50ern“, „15 Filme von Nolan“, „8 Filme mit time travel“.")
                .font(.caption)
                .foregroundStyle(theme.metadata)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}
