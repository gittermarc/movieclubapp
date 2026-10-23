import Foundation
@testable import filmfreaks

@MainActor
final class RatingDraftCatalogStoresFixture {
    let drafts = RatingDraftCatalogFixture()
    let member: User
    let namesake = User(id: UUID(), name: "Marc")
    let watched: Movie
    let untouched: Movie
    let backlog = Movie(title: "Backlog", year: "2020")
    let movies: MovieStore
    let users: UserStore
    let model: RatingDraftCatalogModel

    init() throws {
        member = User(id: drafts.reviewerID, name: "Marc")
        var watched = Movie(title: "Bereits bewertet", year: "1995")
        watched.ratings = [Rating(reviewerId: member.id, reviewerName: member.name,
            scores: [:], comment: "Ein reiner Textbeitrag")]
        self.watched = watched
        untouched = Movie(title: "Ohne Eingaben", year: "2016")
        let persistence = drafts.resources.persistence
        let defaults = drafts.resources.defaults
        try persistence.saveMoviesImmediately([watched, untouched], groupId: nil)
        try persistence.saveBacklogMoviesImmediately([backlog], groupId: nil)
        persistence.saveUsers([member, namesake], groupId: nil)
        try persistence.saveMoviesImmediately([watched, untouched], groupId: "other")
        try persistence.saveBacklogMoviesImmediately([backlog], groupId: "other")
        persistence.saveUsers([member, namesake], groupId: "other")
        persistence.flushPendingWritesForTesting()
        let movies = MovieStore(useCloud: false, dependencies: MovieStoreDependencies(
            persistence: persistence, defaults: defaults, ratingTiming: drafts.clock,
            networkIsAvailable: { false }, automaticallyStartCloudSync: false,
            automaticallyLoadInitialCloudData: false))
        self.movies = movies
        users = UserStore(useCloud: false, persistence: persistence, defaults: defaults,
            automaticallyLoadInitialCloudData: false, contextProvider: { movies.ratingWriteContext })
        users.selectedUser = member
        persistence.flushPendingWritesForTesting()
        model = RatingDraftCatalogModel(store: drafts.store)
    }

    func bind() { model.bind(movieStore: movies, userStore: users) }

    func activate(_ group: String?) {
        movies.activateGroup(id: group, name: group, refresh: false)
        users.activate(context: movies.ratingWriteContext)
        users.selectedUser = member
    }

    func context(movieID: UUID) -> RatingDraftEditorContext? {
        RatingDraftContextResolver.context(groupId: movies.currentGroupId, userGroupId: users.currentGroupId,
            selectedUser: users.selectedUser, members: users.users, movieId: movieID,
            writeContext: movies.ratingWriteContext)
    }

    func dispose() {
        model.stop()
        drafts.dispose()
    }
}
