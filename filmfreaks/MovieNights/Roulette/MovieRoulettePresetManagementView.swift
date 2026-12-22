//
//  MovieRoulettePresetManagementView.swift
//  filmfreaks
//
//  Created by Marc Fechner on 15.04.26.
//

internal import SwiftUI

struct MovieRoulettePresetManagementView: View {
    @MovieNightTheme private var theme
    let presets: [MovieRoulettePreset]
    let backlogMovies: [Movie]
    let onCreatePreset: (_ name: String, _ movieRefs: [MovieNightMovieRef]) -> Void
    let onUpdatePreset: (_ presetId: UUID, _ name: String, _ movieRefs: [MovieNightMovieRef]) -> Void
    let onDeletePreset: (_ presetId: UUID) -> Void

    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appRatingHandoff) private var handoff
    @Environment(\.movieNightPlanningAccess) private var planningAccess
    @EnvironmentObject private var movies: MovieStore
    @EnvironmentObject private var nights: MovieNightStore
    @EnvironmentObject private var users: UserStore
    @EnvironmentObject private var groups: CloudKitGroupStore

    @State private var editingPreset: MovieRoulettePreset?
    @State private var isCreatingPreset: Bool = false
    @State private var filmPollPresentation: MovieNightFilmPollPresentation?
    @State private var filmPollMessage: String?

    var body: some View {
        NavigationStack {
          Group {
            if let presentation = filmPollPresentation {
                MovieNightFilmPollFlowView(nights: nights, movies: movies, users: users,
                    authority: presentation.authority, presetID: presentation.presetID,
                    makeAuthority: makeAuthority, onClose: { filmPollPresentation = nil })
                    .id(presentation.id)
            } else {
              List {
                if presets.isEmpty {
                    Section {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Noch keine Auswahlen")
                                .font(.headline)
                            Text("Lege eine erste vordefinierte Auswahl für diese Gruppe an. Sie kann später direkt im Roulette gewählt werden.")
                                .font(.subheadline)
                                .foregroundStyle(theme.metadata)
                        }
                        .padding(.vertical, 8)
                    }
                    .movieNightRow()
                } else {
                    Section("Auswahlen") {
                        ForEach(presets) { preset in
                          VStack(alignment: .leading, spacing: 8) {
                            Button {
                                editingPreset = preset
                            } label: {
                                HStack(spacing: 12) {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(preset.displayName)
                                            .font(.body.weight(.semibold))
                                            .foregroundStyle(theme.text)
                                            .fixedSize(horizontal: false, vertical: true)
                                        Text(preset.movieCount == 1 ? "1 Film" : "\(preset.movieCount) Filme")
                                            .font(.footnote)
                                            .foregroundStyle(theme.metadata)
                                    }

                                    Spacer(minLength: 10)

                                    Image(systemName: "chevron.right")
                                        .font(.footnote.weight(.semibold))
                                        .foregroundStyle(theme.palette?.metadata ?? Color(.tertiaryLabel))
                                }
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            Button { openFilmPoll(presetID: preset.id) } label: {
                                Label("Für Filmabend abstimmen", systemImage: "checklist")
                                    .fixedSize(horizontal: false, vertical: true)
                                    .frame(minHeight: 44)
                            }
                            .appearanceSecondaryAction(displaySettings)
                            .accessibilityIdentifier("movieNight.preset.poll.\(preset.id.uuidString)")
                          }
                        }
                        .onDelete { offsets in
                            let ids = offsets.map { presets[$0].id }
                            for id in ids {
                                onDeletePreset(id)
                            }
                        }
                        if let filmPollMessage {
                            Text(filmPollMessage).font(.callout).foregroundStyle(theme.metadata)
                        }
                    }
                    .movieNightRow()
                }
              }
              .movieNightList(displaySettings)
            }
          }
            .navigationTitle(filmPollPresentation == nil ? "Auswahlen" : "Filmabstimmung")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    if filmPollPresentation == nil { Button("Fertig") { dismiss() } }
                }
                ToolbarItem(placement: .primaryAction) {
                    if filmPollPresentation == nil {
                        Button {
                            isCreatingPreset = true
                        } label: {
                            Image(systemName: "plus")
                        }
                        .accessibilityLabel("Neue Auswahl")
                    }
                }
            }
            .tint(theme.palette?.accent ?? displaySettings.tintColor)
            .sheet(isPresented: $isCreatingPreset) {
                MovieRoulettePresetEditorView(
                    title: "Neue Auswahl",
                    backlogMovies: backlogMovies,
                    initialName: "",
                    initialMovieRefs: [],
                    onSave: onCreatePreset
                )
                .environmentObject(displaySettings)
            }
            .sheet(item: $editingPreset) { preset in
                MovieRoulettePresetEditorView(
                    title: "Auswahl bearbeiten",
                    backlogMovies: backlogMovies,
                    initialName: preset.displayName,
                    initialMovieRefs: preset.movieRefs,
                    onSave: { name, movieRefs in
                        onUpdatePreset(preset.id, name, movieRefs)
                    }
                )
                .environmentObject(displaySettings)
            }
        }
    }

    private func makeAuthority() -> MovieNightPlanningAuthority? {
        planningAccess?.authority(movies: movies, users: users, nights: nights) ??
            MovieNightPlanningAuthority(movies: movies, users: users, nights: nights, groups: groups)
    }

    private func openFilmPoll(presetID: UUID) {
        guard let authority = makeAuthority(), authority.isCurrent,
              let groupID = authority.context.groupId,
              nights.roulettePreset(for: groupID, presetId: presetID) != nil else {
            filmPollMessage = "Wähle dein aktuelles Mitgliedsprofil und prüfe den Gruppen-Schreibzugang. Die Auswahl muss weiterhin in dieser Gruppe bestehen."
            return
        }
        filmPollMessage = nil
        let presentation = MovieNightFilmPollPresentation(movies: movies, users: users, nights: nights,
            authority: authority, presetID: presetID)
        let open: @MainActor @Sendable () -> Void = {
            guard presentation.isCurrent, authority.isCurrent, filmPollPresentation == nil,
                  nights.roulettePreset(for: groupID, presetId: presetID) != nil else { return }
            filmPollPresentation = presentation
        }
        if let handoff { handoff.request(open, admission: { presentation.isCurrent && authority.isCurrent }) }
        else { open() }
    }
}
