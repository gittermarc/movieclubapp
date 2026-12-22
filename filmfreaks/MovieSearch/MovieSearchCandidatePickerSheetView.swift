//
//  MovieSearchCandidatePickerSheetView.swift
//  filmfreaks
//

internal import SwiftUI

/// Sheet, das nach einem Scan die erkannten Kandidaten zeigt und die Auswahl erleichtert.
///
/// Ziel: MovieSearchView bleibt schlank – dieses Sheet ist reine UI.
struct MovieSearchCandidatePickerSheetView: View {
    @MovieSearchTheme private var theme
    @Environment(\.movieClubAppearance) private var appearance

    let tappedText: String?
    let candidates: [String]

    let onSelectCandidate: (String) -> Void
    let onManualEdit: (String) -> Void
    let onCancel: () -> Void

    private var rowFill: Color? {
        guard let palette = theme.palette else { return nil }
        return appearance?.settings.cardStyle == .plain ? palette.canvas : palette.card
    }

    private var trimmedTappedText: String? {
        let trimmed = tappedText?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? nil : trimmed
    }

    var body: some View {
        NavigationStack {
            List {
                if let tapped = trimmedTappedText {
                    Section {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Du hast angetippt:")
                                .font(.caption)
                                .foregroundStyle(theme.metadata)
                            Text(tapped)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(theme.text)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.vertical, 4)
                    }
                    .listRowBackground(rowFill)
                }

                Section {
                    if candidates.isEmpty {
                        Text("Keine brauchbaren Vorschläge erkannt. Tippe auf „Manuell bearbeiten“.")
                            .font(.subheadline)
                            .foregroundStyle(theme.metadata)
                            .fixedSize(horizontal: false, vertical: true)
                    } else {
                        ForEach(candidates, id: \.self) { candidate in
                            Button {
                                onSelectCandidate(candidate)
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(candidate)
                                        .font(.body)
                                        .foregroundStyle(theme.text)
                                        .fixedSize(horizontal: false, vertical: true)
                                    Text("Suche starten")
                                        .font(.caption)
                                        .foregroundStyle(theme.palette?.accent ?? .secondary)
                                }
                                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                                .contentShape(Rectangle())
                                .padding(.vertical, 4)
                            }
                        }
                    }
                } header: {
                    Text("Erkannten Titel auswählen").foregroundStyle(theme.metadata)
                }
                .listRowBackground(rowFill)
                .listRowSeparatorTint(theme.palette?.separator)

                Section {
                    Button {
                        // Best effort: nimm Top-Kandidat (oder tapped) rein, aber starte NICHT automatisch
                        let fallback = candidates.first
                            ?? trimmedTappedText
                            ?? ""
                        onManualEdit(fallback)
                    } label: {
                        Label("Manuell bearbeiten", systemImage: "pencil")
                            .foregroundStyle(theme.action)
                            .frame(minHeight: 44)
                    }
                }
                .listRowBackground(rowFill)
            }
            .scrollContentBackground(theme.palette == nil ? .automatic : .hidden)
            .background {
                if let palette = theme.palette {
                    palette.canvas.ignoresSafeArea()
                        .toolbarBackground(palette.header, for: .navigationBar)
                        .toolbarBackground(.visible, for: .navigationBar)
                        .accessibilityHidden(true)
                        .allowsHitTesting(false)
                }
            }
            .navigationTitle("Scan-Vorschläge")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Abbrechen") {
                        onCancel()
                    }
                }
            }
        }
    }
}

#Preview {
    MovieSearchCandidatePickerSheetView(
        tappedText: "The Matrix",
        candidates: ["The Matrix", "Matrix", "The Matrix (1999)"],
        onSelectCandidate: { _ in },
        onManualEdit: { _ in },
        onCancel: {}
    )
}
