//
//  CustomGoalEditorSection.Person.swift
//  filmfreaks
//

internal import SwiftUI

struct CustomGoalPersonSection: View {
    @MovieDetailTheme private var theme

    let title: String
    let placeholder: String
    let suggestions: [PersonSuggestion]
    let preferDepartment: String?

    @Binding var personQuery: String
    @Binding var isSearchingPerson: Bool
    @Binding var personResults: [TMDbPersonSummary]
    @Binding var selectedPersonId: Int
    @Binding var selectedPersonName: String
    @Binding var selectedProfilePath: String?

    let onQueryChanged: (String) -> Void

    var body: some View {
        GoalEditorSection(title) {
            VStack(alignment: .leading, spacing: 10) {
                GoalEditorSearchField(title: placeholder, query: $personQuery)
                    .textInputAutocapitalization(.words)
                    .onChange(of: personQuery) { _, newValue in
                        onQueryChanged(newValue)
                    }

                if selectedPersonId > 0 {
                    HStack(spacing: 10) {
                        GoalEditorPortrait(path: selectedProfilePath, size: 40)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(selectedPersonName)
                                .foregroundStyle(theme.text)
                                .fixedSize(horizontal: false, vertical: true)
                                .font(.subheadline.weight(.semibold))
                            Text("Ausgewählt")
                                .font(.caption)
                                .foregroundStyle(theme.metadata)
                        }

                        Spacer()

                        Button(role: .destructive) {
                            selectedPersonId = 0
                            selectedPersonName = ""
                            selectedProfilePath = nil
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .frame(minWidth: 44, minHeight: 44)
                                .accessibilityLabel("Auswahl entfernen")
                        }
                        .buttonStyle(.plain)
                    }
                }

                if isSearchingPerson {
                    HStack(spacing: 10) {
                        ProgressView()
                        Text("Suche läuft").font(.caption).foregroundStyle(theme.metadata)
                    }
                }

                if personQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, selectedPersonId == 0 {
                    if !suggestions.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(verbatim: "Vorschläge aus \(Calendar.current.component(.year, from: Date())) / deiner Auswahl:")
                                .font(.caption)
                                .foregroundStyle(theme.metadata)

                            // Use `enumerated()` as the identity so taps stay correct even if
                            // we accidentally have duplicate personIds in suggestions.
                            ForEach(Array(suggestions.enumerated()), id: \.offset) { _, s in
                                Button {
                                    selectedPersonId = s.personId
                                    selectedPersonName = s.name
                                    selectedProfilePath = s.profilePath
                                } label: {
                                    HStack {
                                        Text(s.name)
                                            .foregroundStyle(theme.palette?.accent ?? .primary)
                                            .fixedSize(horizontal: false, vertical: true)
                                        Spacer()
                                        Text("\(s.count)x")
                                            .font(.caption)
                                            .foregroundStyle(theme.metadata)
                                    }
                                    .frame(minHeight: 44)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    } else {
                        Text("Tipp: Such oben nach einem Namen oder öffne ein paar Filmdetails, damit Cast/Regie lokal gespeichert wird.")
                            .font(.caption)
                            .foregroundStyle(theme.metadata)
                    }
                } else {
                    if !personResults.isEmpty {
                        ForEach(filteredPersonResults()) { p in
                            Button {
                                selectedPersonId = p.id
                                selectedPersonName = p.name
                                selectedProfilePath = p.profile_path
                                personQuery = ""
                                personResults = []
                            } label: {
                                HStack(spacing: 10) {
                                    GoalEditorPortrait(path: p.profile_path, size: 34)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(p.name)
                                            .foregroundStyle(theme.palette?.accent ?? .primary)
                                            .fixedSize(horizontal: false, vertical: true)
                                        if let dep = p.known_for_department, !dep.isEmpty {
                                            Text(dep)
                                                .font(.caption)
                                                .foregroundStyle(theme.metadata)
                                        }
                                    }

                                    Spacer()
                                }
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    } else if !personQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, !isSearchingPerson {
                        Text("Keine Treffer.")
                            .font(.caption)
                            .foregroundStyle(theme.metadata)
                    }
                }
            }
        }
    }

    private func filteredPersonResults() -> [TMDbPersonSummary] {
        guard let preferDepartment, !preferDepartment.isEmpty else { return personResults }
        let preferred = personResults.filter { ($0.known_for_department ?? "").lowercased() == preferDepartment.lowercased() }
        let rest = personResults.filter { ($0.known_for_department ?? "").lowercased() != preferDepartment.lowercased() }
        return preferred + rest
    }
}
