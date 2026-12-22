//
//  StatsView+Actors.swift
//  filmfreaks
//
//  Actor interaction + popularity sorting + actor detail sheet for StatsView.
//

internal import SwiftUI

extension StatsView {

    var selectedActor: ActorEntry? {
        personDetails.context == movieStore.ratingWriteContext ? personDetails.actor : nil
    }

    var selectedActorDetails: TMDbPersonDetails? {
        personDetails.context == movieStore.ratingWriteContext ? personDetails.details : nil
    }

    var isLoadingActor: Bool {
        personDetails.context == movieStore.ratingWriteContext && personDetails.isLoading
    }

    var actorError: String? {
        personDetails.context == movieStore.ratingWriteContext ? personDetails.error : nil
    }

    // MARK: - Actor Filme

    var moviesForSelectedActor: [Movie] {
        guard let actor = selectedActor else { return [] }
        return filteredMovies.filter { movie in
            guard let cast = movie.cast else { return false }
            return cast.contains(where: { $0.personId == actor.personId })
        }
    }

    // MARK: - Actor Interaction

    func actorChipTapped(_ actor: ActorEntry, context: MovieRatingWriteContext) {
        guard movieStore.ratingWriteContext == context,
              actorsByCountRaw.contains(where: { $0.personId == actor.personId }) else { return }
        viewModel.actorsModel.setInteraction(expanded: actorsDisclosureExpanded,
            showingDetails: true, for: statsRefreshInputs)
        personDetails.select(actor, context: context, contextIsCurrent: {
            movieStore.ratingWriteContext == context
        })
        showingActorSheet = true
    }

    @ViewBuilder
    func actorDetailSheet() -> some View {
        NavigationStack {
            PersonDetailScroll {
                PersonDetailContent(
                    isLoading: isLoadingActor, error: actorError, details: selectedActorDetails,
                    fallbackName: selectedActor?.name ?? "", role: nil, expansion: nil
                )

                if let actor = selectedActor, !moviesForSelectedActor.isEmpty {
                    ActorGroupCredits(name: actor.name) { badgeFill in
                        ForEach(moviesForSelectedActor) { movie in
                            movieRow(movie, trailingBackground: badgeFill)
                        }
                    }
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Fertig") { showingActorSheet = false }
                        .accessibilityIdentifier("detail.person.done")
                }
            }
        }
        .modifier(MovieDetailAppearance())
    }
}

/// The statistics host owns the filtered films and keeps its existing row actions.
private struct ActorGroupCredits<Rows: View>: View {
    let name: String
    @ViewBuilder let rows: (Color?) -> Rows
    @MovieDetailTheme private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Divider()
                .overlay(theme.palette?.separator ?? Color.clear)
                .padding(.vertical, 8)
            Text("In eurer Gruppe gesehen")
                .font(.headline)
                .foregroundStyle(theme.text)
                .accessibilityAddTraits(.isHeader)
            Text("Filme im aktuell gewählten Zeitraum und Ort, in denen \(name) mitspielt.")
                .font(.caption)
                .foregroundStyle(theme.metadata)
                .fixedSize(horizontal: false, vertical: true)
            rows(theme.palette?.softAccent)
                .foregroundStyle(theme.text, theme.metadata)
        }
    }
}
