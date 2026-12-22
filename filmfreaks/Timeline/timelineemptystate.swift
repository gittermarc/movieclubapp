//
//  timelineemptystate.swift
//  filmfreaks
//

internal import SwiftUI

struct TimelineEmptyStateView: View {
    @MovieDetailTheme private var theme

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "film")
                .font(.system(size: 40))
                .foregroundStyle(theme.palette?.accent ?? .secondary)

            Text("Keine Filme in der Timeline")
                .font(.headline)
                .foregroundStyle(theme.text)
                .multilineTextAlignment(.center)

            Text("Für diese Auswahl gibt’s keine Filme mit Datum.\nGib in einem Film ein „Gemeinsam geschaut am“-Datum an – dann taucht er hier auf.")
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(theme.metadata)
        }
        .frame(maxWidth: .infinity)
        .padding(16)
        .modifier(MovieDetailSurface())
    }
}
