import Foundation
internal import SwiftUI

/// Inline feature content inside the existing planning hub and navigation stack.
struct MovieNightPollListView: View {
    @EnvironmentObject private var movies: MovieStore
    @EnvironmentObject private var nights: MovieNightStore
    @EnvironmentObject private var users: UserStore
    @EnvironmentObject private var groups: CloudKitGroupStore
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.movieNightPlanningAccess) private var injectedAccess
    @Environment(\.appRatingHandoff) private var handoff
    @State private var presentation: Presentation?

    private var groupID: String { movies.ratingWriteContext.groupId ?? "" }
    private var memberIDs: Set<UUID> {
        users.currentGroupId == groupID ? Set(users.users.map(\.id)) : []
    }
    private var ownID: UUID? {
        guard let id = users.selectedUser?.id, memberIDs.contains(id) else { return nil }
        return id
    }
    private var projection: MovieNightPollListProjection {
        .project(polls: nights.pollsByGroup[groupID] ?? [], ballots: nights.pollBallotsByGroup[groupID] ?? [],
            memberIDs: memberIDs, ownMemberID: ownID, now: Date())
    }
    private var canCreate: Bool {
        guard !groupID.isEmpty, ownID != nil, nights.isLoaded,
              nights.activeContext == movies.ratingWriteContext, nights.localPersistenceError == nil else { return false }
        if let injectedAccess { return injectedAccess.authorization(movies.ratingWriteContext) != nil }
        return MovieNightCompletionLiveAccess.ticket(context: movies.ratingWriteContext, groups: groups) != nil
    }

    var body: some View {
        Group {
            if let presentation {
                editor(presentation)
            } else {
                listContent
            }
        }
        .fontDesign(displaySettings.preferredFontDesign)
        .tint(displaySettings.tintColor)
        .accessibilityIdentifier("movieNight.polls")
    }

    private var listContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: displaySettings.metrics.rowHStackSpacing) {
                VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
                    Label("Termine gemeinsam finden", systemImage: "checklist").font(.headline)
                    Text("Vergleicht eure Terminpräferenzen. Eine Antwort ist noch keine Zusage für einen festgelegten Filmabend.")
                        .fixedSize(horizontal: false, vertical: true)
                    Button(action: openCreate) {
                        Label("Terminabstimmung erstellen", systemImage: "plus.circle")
                            .frame(minHeight: 44)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(!canCreate)
                    .accessibilityIdentifier("movieNight.polls.create")
                }
                .padding(displaySettings.metrics.cardPadding)
                .movieNightCardSurface()

                statusContent
                if !groupID.isEmpty, nights.isLoaded, nights.localPersistenceError == nil,
                   nights.activeContext == movies.ratingWriteContext {
                    pollSection("Offene Abstimmungen", items: projection.open,
                        empty: "Keine offenen Abstimmungen.")
                    pollSection("Vergangene und abgebrochene Abstimmungen", items: projection.history,
                        empty: "Keine vergangenen Abstimmungen.")
                }
            }
            .appSectionReadableWidth()
            .padding(16)
        }
        .background(Color(.systemGroupedBackground))
        .accessibilityIdentifier("movieNight.polls.list")
    }

    @ViewBuilder private var statusContent: some View {
        if groupID.isEmpty {
            notice("Keine Gruppe ausgewählt", detail: "Wähle eine vorhandene Gruppe, um ihre Abstimmungen zu sehen.")
        } else if let issue = nights.localPersistenceError {
            notice("Abstimmungen konnten nicht gelesen werden", detail: issue)
        } else if !nights.isLoaded || nights.activeContext != movies.ratingWriteContext {
            ProgressView("Abstimmungen werden geladen")
        } else {
            accessNotice
            if ownID == nil {
                notice("Profil auswählen", detail: "Du kannst die Abstimmungen lesen. Zum Antworten wähle dein aktuelles Mitgliedsprofil.")
            }
            if let issue = nights.pollIssuesByGroup[groupID] {
                notice("Abstimmungsdaten prüfen", detail: issue)
            }
            if let read = nights.pollCloudReadByGroup[groupID], case .failed(let message, _) = read {
                notice("Cloudabruf fehlgeschlagen", detail: "Gespeicherte Abstimmungen bleiben sichtbar. \(message)")
            } else if nights.useCloud && nights.pollCloudReadByGroup[groupID] != .succeeded {
                notice("Cloudstand noch nicht bestätigt", detail: "Die sichtbaren Daten sind der gespeicherte Stand. Ein ungeprüfter Abruf bestätigt keine leere Liste.")
            }
            if let error = nights.lastCloudSyncErrorByGroup[groupID] {
                notice("Synchronisierung fehlgeschlagen", detail: "Lokal angenommene Änderungen bleiben gespeichert. \(error)")
            }
            Button("Erneut laden", systemImage: "arrow.clockwise") {
                let context = movies.ratingWriteContext
                Task { @MainActor in
                    guard movies.ratingWriteContext == context, let group = context.groupId else { return }
                    await nights.refreshFromCloud(groupId: group, force: true)
                }
            }
            .frame(minHeight: 44)
            .buttonStyle(.bordered)
            .accessibilityIdentifier("movieNight.polls.refresh")
        }
    }

    @ViewBuilder private var accessNotice: some View {
        if injectedAccess == nil {
            let result = groups.discovery
            if result.availability(for: groupID) == .unavailable {
                let problem = result.problem(for: groupID)
                notice(problem?.kind == .permissionDenied ? "Gruppenzugriff entzogen" : "Gruppe nicht mehr verfügbar",
                    detail: problem?.message ?? "Der aktuelle Gruppenabruf bestätigt keinen Zugriff. Gespeicherte Abstimmungen bleiben lesbar.")
            } else if !canCreate && ownID != nil {
                notice("Schreibzugang noch nicht bestätigt",
                    detail: result.problem(for: groupID)?.message ?? result.accountProblem?.message ??
                        "Prüfe den Gruppen- und iCloud-Status. Vorübergehende Cloudfehler löschen keine Abstimmungen.")
            }
        }
    }

    private func pollSection(_ title: String, items: [MovieNightPollListItem], empty: String) -> some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
            Text(title).font(.headline).accessibilityAddTraits(.isHeader)
            if items.isEmpty { Text(empty).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }
            ForEach(items) { item in
                Button { openDetail(item.poll) } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(item.poll.title).font(.headline).foregroundStyle(.primary)
                        Text(item.statusText).foregroundStyle(.secondary)
                        if item.openAnswerCount > 0 {
                            Text("Deine Antwort ist bei \(item.openAnswerCount) Optionen offen.")
                        }
                        if let message = nights.pollSyncMessage(groupID: groupID, pollID: item.id) {
                            Text(message).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .padding(displaySettings.metrics.cardPadding)
                    .movieNightCardSurface()
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("movieNight.polls.row.\(item.id.uuidString)")
            }
        }
    }

    private func notice(_ title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.headline)
            Text(detail).foregroundStyle(.secondary)
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(displaySettings.metrics.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .movieNightInsetSurface()
    }

    @ViewBuilder private func editor(_ item: Presentation) -> some View {
        if let poll = item.poll {
            MovieNightPollDetailView(poll: poll, groupID: item.context.groupId ?? "",
                authority: item.authority, makeAuthority: { makeAuthority() }, nights: nights, users: users,
                onClose: { presentation = nil })
                .id(item.id)
        } else {
            MovieNightPollCreateView(authority: item.authority, nights: nights,
                makeAuthority: { makeAuthority() }, onClose: { presentation = nil })
                .id(item.id)
        }
    }

    private func makeAuthority() -> MovieNightPlanningAuthority {
        injectedAccess?.authority(movies: movies, users: users, nights: nights) ??
            MovieNightPlanningAuthority(movies: movies, users: users, nights: nights, groups: groups)
    }

    private func openCreate() {
        guard canCreate else { return }
        let authority = makeAuthority()
        let open = {
            guard authority.isCurrent, canCreate, presentation == nil else { return }
            presentation = Presentation(poll: nil, context: authority.context, authority: authority)
        }
        if let handoff { handoff.request(open, admission: { authority.isCurrent }) }
        else { open() }
    }

    private func openDetail(_ poll: MovieNightPoll) {
        let authority = makeAuthority()
        let context = movies.ratingWriteContext
        let identity = MovieNightPresentationIdentity(movies: movies, users: users, nights: nights)
        let open = {
            guard identity.isCurrent, movies.ratingWriteContext == context, poll.groupId == context.groupId,
                  presentation == nil,
                  nights.pollsByGroup[poll.groupId]?.contains(where: { $0.id == poll.id }) == true else { return }
            presentation = Presentation(poll: poll, context: context, authority: authority)
        }
        if let handoff {
            handoff.request(open, admission: {
                identity.isCurrent && movies.ratingWriteContext == context
            })
        } else { open() }
    }

    private struct Presentation: Identifiable {
        let id = UUID()
        let poll: MovieNightPoll?
        let context: MovieRatingWriteContext
        let authority: MovieNightPlanningAuthority
    }
}
