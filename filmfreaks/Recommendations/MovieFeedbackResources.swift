import Foundation

extension DataSafetyResources {
    /// The isolated shell and local tests share the same assembly path.
    /// Only the resources that own the domain stores can supply the root.
    func makeMovieFeedback(movies: MovieStore, users: UserStore,
                           groups: CloudKitGroupStore) -> MovieFeedbackLifecycle {
        precondition(DataSafetyRuntime.requiresIsolation)
        precondition(movies.persistence === persistence && users.persistence === persistence)
        precondition(movies.defaults === defaults && users.defaults === defaults && groups.defaults === defaults)
        let disk = MovieFeedbackDisk(root: rootURL, allowsAccess: { DataSafetyRuntime.requiresIsolation })
        return MovieFeedbackLifecycle(movies: movies, users: users, groups: groups, disk: disk)
    }
}
