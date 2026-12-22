//
//  ProposeMovieNightSheet.swift
//  filmfreaks
//
//  Created by Marc Fechner on 13.02.26.
//

import Foundation
internal import SwiftUI

/// Create a new proposal through the existing group-scoped store.
struct ProposeMovieNightSheet: View {
    @MovieNightTheme private var theme
    let groupId: String
    let initialDate: Date
    private let sourceAdmission: (@MainActor () -> Bool)?
    private let sourceCommitAdmission: (@MainActor () -> Bool)?

    @EnvironmentObject private var movieNightStore: MovieNightStore
    @EnvironmentObject private var movieStore: MovieStore
    @EnvironmentObject private var userStore: UserStore
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.layoutDirection) private var direction

    @State private var proposedStart: Date
    @State private var note: String
    @State private var suggestedMovie: MovieNightMovieRef?
    @State private var showNoUserAlert: Bool = false
    @State private var openingContext: MovieRatingWriteContext?

    private var isOpeningContextCurrent: Bool {
        guard let openingContext else { return false }
        let selectedGroupId = groupId.trimmingCharacters(in: .whitespacesAndNewlines)
        return movieStore.ratingWriteContext == openingContext
            && (openingContext.groupId ?? "").trimmingCharacters(in: .whitespacesAndNewlines) == selectedGroupId
            && (userStore.currentGroupId ?? "").trimmingCharacters(in: .whitespacesAndNewlines) == selectedGroupId
            && (sourceAdmission?() ?? true)
    }

    private var isGroupContextReady: Bool {
        let gid = groupId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !gid.isEmpty else { return false }
        // UUID groupId => sehr wahrscheinlich Sharing/Zone Gruppe.
        if UUID(uuidString: gid) == nil { return true }
        return GroupContextStore.context(forGroupId: gid) != nil
    }

    init(
        groupId: String,
        initialDate: Date,
        initialSuggestedMovie: MovieNightMovieRef? = nil,
        context: MovieRatingWriteContext? = nil,
        sourceAdmission: (@MainActor () -> Bool)? = nil,
        sourceCommitAdmission: (@MainActor () -> Bool)? = nil
    ) {
        self.groupId = groupId
        self.initialDate = initialDate
        self.sourceAdmission = sourceAdmission
        self.sourceCommitAdmission = sourceCommitAdmission
        _proposedStart = State(initialValue: initialDate)
        _note = State(initialValue: "")
        _suggestedMovie = State(initialValue: initialSuggestedMovie)
        _openingContext = State(initialValue: context)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    if let suggestedMovie {
                        MovieNightSelectedMovieRowView(movie: suggestedMovie) {
                            self.suggestedMovie = nil
                        }
                    } else {
                        MovieNightAdaptiveRow(primaryMinimum: 150, spacing: displaySettings.metrics.rowHStackSpacing,
                            forceVertical: textSize.isAccessibilitySize, direction: direction) {
                            Label("Kein Film ausgewählt", systemImage: "film")
                                .fixedSize(horizontal: false, vertical: true)
                            Text("Optional")
                                .font(.caption.weight(.semibold))
                        }
                        .foregroundStyle(theme.metadata)
                    }

                    if backlogMovies.isEmpty {
                        Text("Backlog ist leer – füg erst einen Film hinzu, dann kannst du ihn hier auswählen.")
                            .font(.footnote)
                            .foregroundStyle(theme.metadata)
                    } else {
                        MovieNightBacklogCarouselView(movies: previewBacklogMovies, selection: $suggestedMovie)
                            .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
                    }

                    NavigationLink {
                        MovieNightBacklogMoviePickerView(
                            title: "Backlog",
                            movies: backlogMovies,
                            selection: $suggestedMovie
                        )
                    } label: {
                        Label("Filme filtern / alle Backlog-Filme", systemImage: "line.3.horizontal.decrease.circle")
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .disabled(backlogMovies.isEmpty)
                } header: {
                    Text("Film")
                } footer: {
                    Text("Tipp: Du kannst auch ohne Film vorschlagen – der Filmabend ist dann einfach nur ein Termin.")
                        .foregroundStyle(theme.metadata)
                }
                .movieNightRow()

                Section {
                    MovieNightStartFieldsView(start: $proposedStart)
                } header: {
                    Text("Wann?")
                }
                .movieNightRow()

                Section {
                    TextField("Optional: Notiz", text: $note, axis: .vertical)
                        .lineLimit(3...6)
                } header: {
                    Text("Notiz")
                } footer: {
                    Text("Du kannst z.B. Uhrzeit, Ort oder Themenwünsche rein schreiben.")
                        .foregroundStyle(theme.metadata)
                }
                .movieNightRow()

                Section {
                    MovieNightAdaptiveRow(primaryMinimum: 135, spacing: displaySettings.metrics.rowHStackSpacing,
                        forceVertical: textSize.isAccessibilitySize, direction: direction) {
                        Label("Vorschlag von", systemImage: "person.fill")
                            .foregroundStyle(theme.metadata)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(userStore.selectedUser?.name ?? "—")
                            .font(.subheadline.weight(.semibold))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .movieNightRow()
            }
            .movieNightList(displaySettings)
            .navigationTitle("Filmabend vorschlagen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Abbrechen") { dismiss() }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Vorschlagen") { propose() }
                        .font(.body.weight(.semibold))
                        .disabled(userStore.selectedUser == nil || !isGroupContextReady || !isOpeningContextCurrent)
                }
            }
            .alert(
                "Kein Nutzer ausgewählt",
                isPresented: $showNoUserAlert,
                actions: {
                    Button("OK", role: .cancel) {}
                },
                message: {
                    Text("Bitte wähle erst oben in der App einen Nutzer aus.")
                }
            )
        }
        .tint(theme.palette?.accent ?? displaySettings.tintColor)
        .onAppear {
            if openingContext == nil { openingContext = movieStore.ratingWriteContext }
        }
        .onChange(of: movieStore.ratingWriteContext) { _, _ in
            dismiss()
        }
    }

    private var backlogMovies: [Movie] {
        let gid = groupId.trimmingCharacters(in: .whitespacesAndNewlines)
        let current = movieStore.currentGroupId?.trimmingCharacters(in: .whitespacesAndNewlines)

        return movieStore.backlogMovies.filter { movie in
            if let mid = movie.groupId, !mid.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return mid == gid
            }

            // Legacy movies without groupId: only surface them when the user is currently on the same group.
            return current == gid
        }
    }

    private var previewBacklogMovies: [Movie] {
        let sorted = backlogMovies.sorted { lhs, rhs in
            let la = lhs.addedAt ?? .distantPast
            let ra = rhs.addedAt ?? .distantPast
            if la != ra { return la > ra }
            return lhs.title.localizedCaseInsensitiveCompare(rhs.title) == .orderedAscending
        }
        return Array(sorted.prefix(20))
    }

    private func propose() {
        guard isOpeningContextCurrent else { return }
        guard sourceCommitAdmission?() ?? true else { return }
        guard let user = userStore.selectedUser else {
            showNoUserAlert = true
            return
        }

        guard isGroupContextReady else {
            return
        }

        let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalNote: String? = trimmed.isEmpty ? nil : trimmed

        _ = movieNightStore.proposeEvent(
            groupId: groupId,
            proposedStart: proposedStart,
            suggestedMovie: suggestedMovie,
            note: finalNote,
            proposerUserId: user.id,
            proposerName: user.name
        )

        dismiss()
    }
}

#Preview {
    ProposeMovieNightSheet(groupId: "", initialDate: .now)
        .environmentObject(MovieStore.preview())
        .environmentObject(MovieNightStore.preview())
        .environmentObject(UserStore.preview())
        .environmentObject(DisplaySettings())
}
