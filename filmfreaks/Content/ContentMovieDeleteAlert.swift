import Foundation
internal import SwiftUI

/// Keep the request on the collection, outside recycled list rows and grid cells.
struct ContentMovieDeleteRequest {
    let confirmation: MovieDeleteConfirmation
    let context: MovieRatingWriteContext

    func movieIDs(in current: MovieRatingWriteContext) -> Set<UUID> {
        guard current == context else { return [] }
        return Set(confirmation.movieIds)
    }
}

struct ContentMovieDeleteAlert: ViewModifier {
    @EnvironmentObject private var movieStore: MovieStore
    @Binding var pending: ContentMovieDeleteRequest?

    func body(content: Content) -> some View {
        content
            .alert(
                pending?.confirmation.alertTitle ?? "Film löschen?",
                isPresented: Binding(
                    get: { pending != nil },
                    set: { if !$0 { pending = nil } }
                ),
                presenting: pending
            ) { request in
                Button("Löschen", role: .destructive) {
                    confirm(request)
                }
                Button("Abbrechen", role: .cancel) {
                    pending = nil
                }
            } message: { request in
                Text(request.confirmation.alertMessage)
            }
            .onChange(of: movieStore.ratingWriteContext) { _, _ in
                pending = nil
            }
    }

    private func confirm(_ request: ContentMovieDeleteRequest) {
        let ids = request.movieIDs(in: movieStore.ratingWriteContext)
        pending = nil
        guard !ids.isEmpty else { return }
        if request.confirmation.isBacklog {
            movieStore.backlogMovies.removeAll { ids.contains($0.id) }
        } else {
            movieStore.movies.removeAll { ids.contains($0.id) }
        }
    }
}
