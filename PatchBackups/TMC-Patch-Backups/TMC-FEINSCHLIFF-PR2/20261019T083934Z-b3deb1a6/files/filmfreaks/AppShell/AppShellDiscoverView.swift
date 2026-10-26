internal import SwiftUI

/// The collection boundary is created once for this window, alongside the retained model.
@MainActor
struct AppShellDiscoverView: View {
    let viewModel: MovieSearchViewModel
    let focusRequestID: UUID?
    @StateObject private var collection: MovieSearchCollection

    init(viewModel: MovieSearchViewModel, movieStore: MovieStore, userStore: UserStore, focusRequestID: UUID?) {
        self.viewModel = viewModel
        self.focusRequestID = focusRequestID
        _collection = StateObject(wrappedValue: MovieSearchCollection(store: movieStore, selectedUser: { userStore.selectedUser }))
    }

    var body: some View {
        MovieSearchView(viewModel: viewModel, collection: collection, focusRequestID: focusRequestID, title: "Entdecken")
    }
}
