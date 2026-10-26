internal import SwiftUI

/// The existing modal entry owns navigation and cancellation only. Its model is
/// retained by the app host so closing the sheet does not discard search state.
struct MovieSearchSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var collection: MovieSearchCollection
    let viewModel: MovieSearchViewModel

    init(viewModel: MovieSearchViewModel, store: MovieStore, userStore: UserStore) {
        self.viewModel = viewModel
        _collection = StateObject(wrappedValue: MovieSearchCollection(
            store: store, selectedUser: { userStore.selectedUser }
        ))
    }

    var body: some View {
        NavigationStack {
            MovieSearchView(viewModel: viewModel, collection: collection)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Abbrechen") {
                            viewModel.suspend()
                            dismiss()
                        }
                    }
                }
        }
    }
}
