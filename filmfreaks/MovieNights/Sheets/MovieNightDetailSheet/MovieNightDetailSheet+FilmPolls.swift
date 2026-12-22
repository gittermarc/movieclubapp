import Foundation
internal import SwiftUI

extension MovieNightDetailSheet {
    @ViewBuilder
    func filmPollEntry(event: MovieNightEvent) -> some View {
        let polls = (movieNightStore.pollsByGroup[groupId] ?? []).filter {
            (try? $0.filmContent().eventID) == eventId
        }.sorted { $0.createdAt < $1.createdAt }
        if !polls.isEmpty || (event.permitsProposalActions && event.status != .cancelled &&
            userStore.selectedUser?.id == event.proposerUserId) {
            VStack(alignment: .leading, spacing: 10) {
                Label("Film gemeinsam auswählen", systemImage: "film").font(.headline)
                ForEach(polls) { poll in
                    Button { openFilmPoll(pollID: poll.id) } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(poll.title).font(.body.bold())
                            Text((try? poll.status()) == .open ? "Favoriten und Stimmen ansehen" : "Abstimmungshistorie ansehen")
                                .font(.caption)
                        }
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    }
                    .appearanceSecondaryAction(displaySettings).disabled(!isOpeningContextCurrent || planningIdentity?.isCurrent != true || hasPersonalPresentation)
                }
                if polls.allSatisfy({ (try? $0.status()) != .open }),
                   event.permitsProposalActions, event.status != .cancelled,
                   userStore.selectedUser?.id == event.proposerUserId {
                    Button { openFilmPoll(pollID: nil) } label: {
                        Label("Film abstimmen", systemImage: "checklist").frame(minHeight: 44)
                    }
                    .appearancePrimaryAction(displaySettings).disabled(actionsDisabled)
                    .accessibilityIdentifier("movieNight.filmPoll.open")
                }
            }
            .padding(displaySettings.metrics.cardPadding).movieNightCardSurface()
        }
    }

    func makeFilmPollAuthority() -> MovieNightPlanningAuthority? {
        planningAccess?.authority(movies: movieStore, users: userStore, nights: movieNightStore) ??
            MovieNightPlanningAuthority(movies: movieStore, users: userStore, nights: movieNightStore, groups: groupStore)
    }

    func openFilmPoll(pollID: UUID?) {
        guard isOpeningContextCurrent, planningIdentity?.isCurrent == true,
              !hasPersonalPresentation, editForm == nil, schedulingForm == nil, completionForm == nil,
              filmPollPresentation == nil, let authority = makeFilmPollAuthority() else { return }
        if pollID == nil && (actionsDisabled || !authority.isCurrent) { return }
        let presentation = MovieNightFilmPollPresentation(movies: movieStore, users: userStore,
            nights: movieNightStore, authority: authority, eventID: eventId, pollID: pollID)
        let open: @MainActor @Sendable () -> Void = {
            guard presentation.isCurrent, filmPollPresentation == nil,
                  !hasPersonalPresentation, editForm == nil, schedulingForm == nil, completionForm == nil,
                  movieNightStore.events(for: groupId).contains(where: { $0.id == eventId }) else { return }
            filmPollPresentation = presentation
        }
        if let ratingHandoff { ratingHandoff.request(open, admission: { presentation.isCurrent }) }
        else { open() }
    }
}
