//
//  WatchProviderPreferencesLoadingView.swift
//  filmfreaks
//

internal import SwiftUI

struct WatchProviderPreferencesLoadingView: View {
    @MovieDetailTheme private var theme
    var body: some View {
        HStack(spacing: 10) {
            ProgressView()
            Text("Lade Anbieter …")
                .font(.subheadline)
                .foregroundStyle(theme.metadata)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 8)
    }
}
