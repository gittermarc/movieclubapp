import Foundation
internal import SwiftUI

/// Inline feature content inside the existing planning hub and navigation stack.
struct MovieNightPollListView: View {
    @MovieNightTheme private var theme
    @EnvironmentObject private var movies: MovieStore
    @EnvironmentObject private var nights: MovieNightStore
    @EnvironmentObject private var users: UserStore
    @EnvironmentObject private var groups: CloudKitGroupStore
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.movieNightPlanningAccess) private var injectedAccess
    @Environment(\.movieNightCompletion) private var completionCoordinator
    @Environment(\.appRatingHandoff) private var handoff
    @State private var presentation: Presentation?
    @State private var kindFilter: MovieNightPollKindFilter = .all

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
            memberIDs: memberIDs, ownMemberID: ownID, now: pollNow(),
            events: nights.events(for: groupID),
            candidates: MovieNightFilmPollCandidates(groupID: groupID,
                backlogMovies: movies.backlogMovies, watchedMovies: movies.movies), filter: kindFilter)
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
    }

    private var listContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: displaySettings.metrics.rowHStackSpacing) {
                VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
                    Label("Gemeinsam planen", systemImage: "checklist").font(.headline)
                        .accessibilityIdentifier("movieNight.polls")
                    Text("Vergleicht Termine oder wählt eure Filmfavoriten. Eine Antwort ist noch keine Zusage und legt keinen Film fest.")
                        .fixedSize(horizontal: false, vertical: true)
                    Button(action: openCreate) {
                        Label("Terminabstimmung erstellen", systemImage: "plus.circle")
                            .frame(minHeight: 44)
                    }
                    .appearancePrimaryAction(displaySettings)
                    .disabled(!canCreate)
                    .accessibilityIdentifier("movieNight.polls.create")
                    Button { openCreateFilm() } label: {
                        Label("Filmabstimmung erstellen", systemImage: "film")
                            .frame(minHeight: 44)
                    }
                    .appearanceSecondaryAction(displaySettings).disabled(!canCreate)
                    .accessibilityIdentifier("movieNight.polls.createFilm")
                    Picker("Abstimmungsart", selection: $kindFilter) {
                        ForEach(MovieNightPollKindFilter.allCases) { filter in
                            Text(filter.title).tag(filter)
                        }
                    }
                    .pickerStyle(.menu).frame(minHeight: 44)
                }
                .padding(displaySettings.metrics.cardPadding)
                .movieNightCardSurface()

                statusContent
                if !groupID.isEmpty, nights.isLoaded, nights.localPersistenceError == nil,
                   nights.activeContext == movies.ratingWriteContext {
                    pollSection("Offene Abstimmungen", items: projection.open,
                        empty: "Keine offenen Abstimmungen.")
                    pollSection("Beendete und vergangene Abstimmungen", items: projection.history,
                        empty: "Keine vergangenen Abstimmungen.")
                }
            }
            .appSectionReadableWidth()
            .padding(16)
        }
        .movieNightPage(displaySettings)
        .accessibilityIdentifier("movieNight.polls.list")
    }

    @ViewBuilder private var statusContent: some View {
        if groupID.isEmpty {
            notice("Keine Gruppe ausgewählt", detail: "Wähle eine vorhandene Gruppe, um ihre Abstimmungen zu sehen.")
        } else if nights.localPersistenceError != nil {
            notice("Abstimmungen konnten nicht gelesen werden",
                detail: "Der lokal gespeicherte Stand konnte nicht sicher gelesen werden. Vorhandene Daten bleiben erhalten. Versuche es erneut.")
        } else if !nights.isLoaded || nights.activeContext != movies.ratingWriteContext {
            ProgressView("Abstimmungen werden geladen")
        } else {
            accessNotice
            if ownID == nil {
                notice("Profil auswählen", detail: "Du kannst die Abstimmungen lesen. Zum Antworten wähle dein aktuelles Mitgliedsprofil.")
            }
            ForEach(statusNotices) { item in
                notice(item.title, detail: item.detail)
                    .accessibilityIdentifier("movieNight.polls.notice.\(item.id)")
            }
            Button("Erneut laden", systemImage: "arrow.clockwise") {
                let context = movies.ratingWriteContext
                Task { @MainActor in
                    guard movies.ratingWriteContext == context, let group = context.groupId else { return }
                    await nights.refreshFromCloud(groupId: group, force: true)
                }
            }
            .frame(minHeight: 44)
            .appearanceSecondaryAction(displaySettings)
            .accessibilityIdentifier("movieNight.polls.refresh")
        }
    }

    private var statusNotices: [MovieNightPollStatusNotice] {
        let unreadable = nights.pollStoredIssues.contains { $0.groupID == nil || $0.groupID == groupID }
            || nights.pollCloudOpaqueRecords.contains { $0.groupID == groupID }
            || (nights.pollsByGroup[groupID] ?? []).contains { $0.issue != nil }
        return MovieNightPollStatusProjection.project(issue: nights.pollIssuesByGroup[groupID],
            read: nights.pollCloudReadByGroup[groupID], syncError: nights.lastCloudSyncErrorByGroup[groupID],
            useCloud: nights.useCloud, hasUnreadableData: unreadable)
    }

    @ViewBuilder private var accessNotice: some View {
        if injectedAccess == nil {
            let result = groups.discovery
            if result.availability(for: groupID) == .unavailable {
                let problem = result.problem(for: groupID)
                notice(problem?.kind == .permissionDenied ? "Gruppenzugriff entzogen" : "Gruppe nicht mehr verfügbar",
                    detail: "Der aktuelle Gruppenabruf bestätigt keinen Zugriff. Gespeicherte Abstimmungen bleiben lesbar.")
            } else if !canCreate && ownID != nil {
                notice("Schreibzugang noch nicht bestätigt",
                    detail: "Prüfe den Gruppen- und iCloud-Status. Vorübergehende Cloudfehler löschen keine Abstimmungen.")
            }
        }
    }

    private func pollSection(_ title: String, items: [MovieNightPollListItem], empty: String) -> some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
            Text(title).font(.headline).accessibilityAddTraits(.isHeader)
            if items.isEmpty { Text(empty).foregroundStyle(theme.metadata).fixedSize(horizontal: false, vertical: true) }
            ForEach(items) { item in
                Button { openDetail(item.poll) } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(item.poll.title).font(.headline).foregroundStyle(theme.text)
                        Label(item.kind == .film ? "Filme" : item.kind == .date ? "Termine" : "Nur lesbar",
                            systemImage: item.kind == .film ? "film" : "calendar")
                            .font(.caption).foregroundStyle(theme.metadata)
                        Text(item.statusText).foregroundStyle(theme.metadata)
                        if let text = item.ownAnswerText { Text(text) }
                        if item.openAnswerCount > 0 {
                            Text("Deine Antwort ist bei \(item.openAnswerCount) Optionen offen.")
                        }
                        if let message = nights.pollSyncMessage(groupID: groupID, pollID: item.id) {
                            Text(message).font(.caption).foregroundStyle(theme.metadata)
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
            Text(detail).foregroundStyle(theme.metadata)
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(displaySettings.metrics.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .movieNightInsetSurface()
    }

    @ViewBuilder private func editor(_ item: Presentation) -> some View {
        if item.isFilm {
            MovieNightFilmPollFlowView(nights: nights, movies: movies, users: users,
                authority: item.authority, pollID: item.pollID,
                makeAuthority: { makeAuthority() }, onClose: { close(item) })
                .id(item.id)
        } else if let poll = item.seed {
            MovieNightPollDetailView(poll: poll, groupID: item.context.groupId ?? "",
                authority: item.authority, makeAuthority: { makeAuthority() }, nights: nights, users: users,
                onClose: { close(item) }, now: pollNow)
                .id(item.id)
        } else {
            MovieNightPollCreateView(authority: item.authority, nights: nights,
                makeAuthority: { makeAuthority() }, onClose: { close(item) },
                onPublished: { openPublished($0, from: item) }, now: pollNow)
                .id(item.id)
        }
    }

    private func close(_ item: Presentation) {
        guard presentation?.id == item.id else { return }
        presentation = nil
    }

    private func openPublished(_ poll: MovieNightPoll, from item: Presentation) {
        guard presentation?.id == item.id, item.pollID == nil, !item.isFilm, canCreate,
              item.authority.isCurrent, item.context == movies.ratingWriteContext,
              poll.groupId == item.context.groupId, poll.creatorID == item.authority.actorID,
              nights.pollsByGroup[poll.groupId]?.filter({ $0.id == poll.id }) == [poll] else { return }
        presentation = Presentation(seed: poll, isFilm: false,
            context: item.context, authority: item.authority)
    }

    private func makeAuthority() -> MovieNightPlanningAuthority {
        injectedAccess?.authority(movies: movies, users: users, nights: nights) ??
            MovieNightPlanningAuthority(movies: movies, users: users, nights: nights, groups: groups)
    }

    private func pollNow() -> Date { completionCoordinator?.now() ?? Date() }

    private func openCreate() {
        guard canCreate else { return }
        let authority = makeAuthority()
        let open: @MainActor @Sendable () -> Void = {
            guard authority.isCurrent, canCreate, presentation == nil else { return }
            presentation = Presentation(seed: nil, isFilm: false, context: authority.context, authority: authority)
        }
        if let handoff { handoff.request(open, admission: { authority.isCurrent }) }
        else { open() }
    }

    private func openDetail(_ poll: MovieNightPoll) {
        let authority = makeAuthority()
        let context = movies.ratingWriteContext
        let identity = MovieNightPresentationIdentity(movies: movies, users: users, nights: nights)
        let open: @MainActor @Sendable () -> Void = {
            guard identity.isCurrent, movies.ratingWriteContext == context, poll.groupId == context.groupId,
                  presentation == nil,
                  nights.pollsByGroup[poll.groupId]?.filter({ $0.id == poll.id }) == [poll] else { return }
            presentation = Presentation(seed: poll, isFilm: (try? poll.kind()) == .film,
                context: context, authority: authority)
        }
        if let handoff {
            handoff.request(open, admission: {
                identity.isCurrent && movies.ratingWriteContext == context
            })
        } else { open() }
    }

    private struct Presentation: Identifiable {
        let id = UUID()
        // A live projection can disappear while an invitation or ballot is
        // being edited. The seed holds the host, never authorizes a write.
        let seed: MovieNightPoll?
        var pollID: UUID? { seed?.id }
        let isFilm: Bool
        let context: MovieRatingWriteContext
        let authority: MovieNightPlanningAuthority
    }

    private func openCreateFilm() {
        guard canCreate else { return }
        let authority = makeAuthority()
        let open: @MainActor @Sendable () -> Void = {
            guard authority.isCurrent, canCreate, presentation == nil else { return }
            presentation = Presentation(seed: nil, isFilm: true,
                context: authority.context, authority: authority)
        }
        if let handoff { handoff.request(open, admission: { authority.isCurrent }) }
        else { open() }
    }
}
