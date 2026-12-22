import Foundation
internal import SwiftUI

extension MovieNightDetailSheet {
    private var completionFormDisabled: Bool {
        detailContextBlocked || completionCoordinator == nil
            || planningIdentity?.canOpenCompletionForm(eventID: eventId, pending: pendingCompletion) != true
    }

    private var completedMovieRatingDisabled: Bool {
        detailContextBlocked || pendingCompletion != nil || planningIdentity?.canStartNewRatingRoute != true
    }

    @ViewBuilder
    func completionCard(event: MovieNightEvent) -> some View {
        if event.completion != nil || pendingCompletion != nil || canOfferCompletion(event) || completionFeedback != nil {
            VStack(alignment: .leading, spacing: 12) {
                if let completion = event.completion {
                    Text("Abgeschlossen").font(.headline).accessibilityAddTraits(.isHeader)
                    Text("Bestätigt am \(nightDateLabel(completion.completedAt, template: "d. MMM y HH:mm"))")
                    Text("Sichtung: \(nightDateLabel(completion.watchedDate, template: "EEEE d. MMMM y"))")
                        .accessibilityIdentifier("movieNight.completion.watched-date")
                    if let movie = completion.actualMovie {
                        MovieNightCompletionMovieRow(movie: actualMovieReference(movie))
                            .accessibilityIdentifier("movieNight.completion.actual-movie")
                        if currentWatchedMovie(movie.movieId) == nil {
                            Text("Der tatsächliche Film ist inzwischen nicht mehr in Gesehen dieser Gruppe verfügbar.")
                                .font(.callout).foregroundStyle(theme.metadata)
                        }
                    } else {
                        Text("Ohne Film abgeschlossen").accessibilityIdentifier("movieNight.completion.no-movie")
                    }
                    if let location = completion.location { Text("Ort: \(location)") }
                    if let movieID = completion.actualMovie?.movieId, currentWatchedMovie(movieID) != nil,
                       pendingCompletion == nil {
                        Button { openCompletedMovieRating(event: event) } label: {
                            Label("Film bewerten", systemImage: "star.bubble")
                                .fixedSize(horizontal: false, vertical: true)
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .appearancePrimaryAction(displaySettings)
                        .disabled(completedMovieRatingDisabled)
                        .accessibilityIdentifier("movieNight.completion.rate")
                    }
                }
                if pendingCompletion != nil || canOfferCompletion(event) {
                    Button { openCompletionForm(event: event) } label: {
                        Label(pendingCompletion == nil ? "Abend abschließen" : "Abschluss fortsetzen",
                            systemImage: "checkmark.circle")
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .appearancePrimaryAction(displaySettings)
                    .disabled(completionFormDisabled)
                    .accessibilityIdentifier("movieNight.completion.open")
                }
                if let completionFeedback {
                    Text(completionFeedback).font(.callout).fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("movieNight.completion.status")
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(displaySettings.metrics.cardPadding)
            .movieNightCardSurface()
        }
    }

    func canOfferCompletion(_ event: MovieNightEvent) -> Bool {
        event.completionPayload == nil && event.status != .cancelled
            && event.proposedStart <= max(presentationDate ?? .distantPast, completionCoordinator?.now() ?? Date())
    }

    func readCompletionPresentation() {
        guard isOpeningContextCurrent, let coordinator = completionCoordinator else { return }
        do {
            let intent = try coordinator.presentationIntent(eventID: eventId, context: movieStore.ratingWriteContext)
            pendingCompletion = intent?.stage == .finished ? nil : intent
            if let completion = event?.completion,
               let result = coordinator.outcomes[completion.storageKey], result.operationID == completion.completionID,
               result.isLocallyComplete { completionFeedback = result.message }
        } catch { completionFeedback = error.localizedDescription }
    }

    func openCompletionForm(event: MovieNightEvent) {
        guard !completionFormDisabled, completionForm == nil, editForm == nil, schedulingForm == nil,
              let coordinator = completionCoordinator else { return }
        do {
            let form = try MovieNightCompletionFormModel(event: event, coordinator: coordinator)
            // A second window can accept or finish a different operation
            // between presenting this card and opening its form.
            guard !form.invalidated, form.accepted == (pendingCompletion != nil),
                  pendingCompletion.map({ $0.id == form.operationID }) ?? true else {
                readCompletionPresentation()
                throw MovieNightCompletionWorkflowError.eventChanged
            }
            completionForm = form
        } catch { completionFeedback = error.localizedDescription }
    }

    func openCompletedMovieRating(event: MovieNightEvent) {
        guard !completedMovieRatingDisabled, completionForm == nil, editForm == nil, schedulingForm == nil,
              let current = self.event, current.id == event.id,
              let route = MovieNightRatingRoute(event: current, movies: movieStore, users: userStore, nights: movieNightStore),
              route.isCurrent else { return }
        if let onRatingRequest { onRatingRequest(route) }
        else { movieNightRatingAction(route) }
    }

    private func currentWatchedMovie(_ id: UUID) -> Movie? {
        guard isOpeningContextCurrent,
              let source = try? movieStore.completionMovieSource(id: id, context: movieStore.ratingWriteContext),
              !source.isBacklog else { return nil }
        return source.movie
    }

    private func actualMovieReference(_ ref: MovieNightMovieRef) -> MovieNightMovieRef {
        currentWatchedMovie(ref.movieId).map { MovieNightMovieRef(movie: $0) } ?? ref
    }
}
