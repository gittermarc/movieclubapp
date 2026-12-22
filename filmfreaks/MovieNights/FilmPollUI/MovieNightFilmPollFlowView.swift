import Foundation
internal import SwiftUI

/// Shared inline host used by the hub, event details and preset management.
/// Only IDs cross those entries; the current values are resolved here.
struct MovieNightFilmPollFlowView: View {
    @ObservedObject var nights: MovieNightStore
    @ObservedObject var movies: MovieStore
    @ObservedObject var users: UserStore
    @Environment(\.movieNightCompletion) private var completionCoordinator
    @Environment(\.calendar) private var calendar
    @Environment(\.timeZone) private var timeZone
    @StateObject private var identity: MovieNightPresentationIdentity
    @State private var pollID: UUID?
    @State private var openedPoll: MovieNightPoll?
    @State private var proposing = false
    let authority: MovieNightPlanningAuthority?
    let eventID: UUID?
    let presetID: UUID?
    let makeAuthority: @MainActor () -> MovieNightPlanningAuthority?
    let onClose: () -> Void
    let onProtectionChange: ((Bool) -> Void)?

    init(nights: MovieNightStore, movies: MovieStore, users: UserStore,
         authority: MovieNightPlanningAuthority?, eventID: UUID? = nil,
         presetID: UUID? = nil, pollID: UUID? = nil,
         makeAuthority: @escaping @MainActor () -> MovieNightPlanningAuthority?,
         onClose: @escaping () -> Void, onProtectionChange: ((Bool) -> Void)? = nil) {
        self.nights = nights; self.movies = movies; self.users = users
        self.authority = authority; self.eventID = eventID; self.presetID = presetID
        self.makeAuthority = makeAuthority; self.onClose = onClose
        self.onProtectionChange = onProtectionChange
        _pollID = State(initialValue: pollID)
        _identity = StateObject(wrappedValue: MovieNightPresentationIdentity(movies: movies, users: users, nights: nights))
    }

    var body: some View {
        Group {
            if let authority, identity.context != authority.context {
                unavailable("Die ursprüngliche Gruppe wurde geändert. Öffne die Filmabstimmung erneut.")
            } else if let pollID {
                if let poll = detailSeed(for: pollID) {
                    MovieNightFilmPollDetailView(poll: poll, groupID: poll.groupId,
                        authority: authority, makeAuthority: makeAuthority, nights: nights, users: users,
                        movies: movies,
                        onClose: onClose, onProtectionChange: onProtectionChange, now: pollNow)
                        .id(pollID)
                        .onAppear { openedPoll = poll }
                } else { unavailable("Die Abstimmung ist nicht mehr verfügbar.") }
            } else if let authority {
                MovieNightFilmPollCreateView(authority: authority, nights: nights,
                    movies: movies, users: users, eventID: eventID, presetID: presetID,
                    makeAuthority: makeAuthority, onClose: onClose,
                    onCreated: { id in
                        guard identity.isCurrent, authority.isCurrent else { return }
                        pollID = id
                    }, onPropose: {
                        guard identity.isCurrent, authority.isCurrent else { return }
                        proposing = true
                    }, onProtectionChange: onProtectionChange, identity: identity, timeZone: timeZone, now: pollNow)
            } else { unavailable("Zum Erstellen ist ein ausgewähltes Mitglied mit bestätigtem Schreibzugang erforderlich.") }
        }
        .sheet(isPresented: $proposing) {
            if identity.isCurrent, let authority, authority.isCurrent, let groupID = identity.context.groupId {
                ProposeMovieNightSheet(groupId: groupID, initialDate: proposedStart,
                    context: identity.context)
            }
        }
    }

    /// Keep a mounted editor when the projection disappears. The detail and
    /// information models still require a unique live poll for every change.
    private func detailSeed(for id: UUID) -> MovieNightPoll? {
        guard let group = identity.context.groupId else { return nil }
        if let openedPoll, openedPoll.id == id, openedPoll.groupId == group { return openedPoll }
        let matches = (nights.pollsByGroup[group] ?? []).filter { $0.id == id }
        guard matches.count == 1, matches.first?.groupId == group else { return nil }
        return matches.first
    }

    private var proposedStart: Date {
        let instant = pollNow()
        return calendar.date(bySettingHour: 20, minute: 0, second: 0, of: instant) ?? instant
    }

    private func pollNow() -> Date { completionCoordinator?.now() ?? Date() }

    private func unavailable(_ message: String) -> some View {
        ContentUnavailableView {
            Label("Filmabstimmung", systemImage: "film")
        } description: { Text(message) } actions: {
            Button("Zurück", action: onClose).frame(minHeight: 44)
        }
        .movieNightPage()
    }
}
