import Foundation

extension MovieSearchCollection {
    convenience init(store: MovieStore, userStore: UserStore, setsWatchedDateIfMissing: Bool = false) {
        self.init(store: store, selectedUser: { userStore.selectedUser },
                  setsWatchedDateIfMissing: setsWatchedDateIfMissing)
        profileGuard.observe(movies: store, users: userStore) { [weak self] in
            guard let revision = self?.revision else { return }
            Task { @MainActor [weak self] in
                guard let self, self.revision == revision, self.discoveryReader.posted == nil else { return }
                self.refresh()
            }
        }
        discoveryReader.observe(movies: store, users: userStore) { [weak self] in self?.refresh() }
    }

    var actionContext: MovieSearchActionContext {
        MovieSearchActionContext(writeContext: currentContext, profileActivationID: profileGuard.activationID)
    }

    func isCurrent(_ context: MovieSearchActionContext) -> Bool {
        actionContext == context
    }

    @discardableResult
    func add(_ movie: Movie, to destination: MovieStoreAddDestination,
             actionContext context: MovieSearchActionContext) -> MovieStoreAddResult? {
        guard isCurrent(context) else { return nil }
        return add(movie, to: destination, context: context.writeContext)
    }
}
