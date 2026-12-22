//
//  CustomGoalEditorSection.Keyword.swift
//  filmfreaks
//

internal import SwiftUI

struct CustomGoalKeywordSection: View {
    @MovieDetailTheme private var theme

    @Binding var keywordQuery: String
    @Binding var isSearchingKeyword: Bool
    @Binding var keywordResults: [TMDbKeywordSummary]
    @Binding var selectedKeywordId: Int
    @Binding var selectedKeywordName: String

    let onQueryChanged: (String) -> Void

    var body: some View {
        GoalEditorSection("Keyword") {
            VStack(alignment: .leading, spacing: 10) {
                GoalEditorSearchField(title: "Keyword suchen", query: $keywordQuery)
                    .textInputAutocapitalization(.never)
                    .onChange(of: keywordQuery) { _, newValue in
                        onQueryChanged(newValue)
                    }

                if selectedKeywordId > 0 {
                    HStack {
                        Text(selectedKeywordName)
                            .foregroundStyle(theme.text)
                            .fixedSize(horizontal: false, vertical: true)
                            .font(.subheadline.weight(.semibold))
                        Spacer()
                        Button(role: .destructive) {
                            selectedKeywordId = 0
                            selectedKeywordName = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .frame(minWidth: 44, minHeight: 44)
                                .accessibilityLabel("Auswahl entfernen")
                        }
                        .buttonStyle(.plain)
                    }
                }

                if isSearchingKeyword {
                    HStack(spacing: 10) {
                        ProgressView()
                        Text("Suche läuft").font(.caption).foregroundStyle(theme.metadata)
                    }
                }

                if !keywordResults.isEmpty {
                    // Use `enumerated()` as identity to avoid any weirdness if TMDb ever returns duplicates.
                    ForEach(Array(keywordResults.enumerated()), id: \.offset) { _, k in
                        Button {
                            selectedKeywordId = k.id
                            selectedKeywordName = k.name
                            keywordQuery = ""
                            keywordResults = []
                        } label: {
                            HStack {
                                Text(k.name)
                                    .foregroundStyle(theme.palette?.accent ?? .primary)
                                    .fixedSize(horizontal: false, vertical: true)
                                Spacer()
                            }
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                } else if !keywordQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, !isSearchingKeyword {
                    Text("Keine Treffer.")
                        .font(.caption)
                        .foregroundStyle(theme.metadata)
                }
            }
        }
    }
}
