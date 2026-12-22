import Foundation

nonisolated extension YearInReviewCreditRole {
    var title: String { self == .cast ? "Besetzung" : "Regie" }
}

/// No names or image addresses in navigation state. The same ID can occur
/// in both roles. A new role always starts with its own first example.
nonisolated struct YearInReviewCreditPosition: Equatable, Sendable {
    var role: YearInReviewCreditRole?
    var personID: Int?
    var page = 0
}

/// One small group of films and the currently selectable faces. Full lists
/// never enter the view, even when a person appears in the entire year.
nonisolated struct YearInReviewCreditPage: Equatable, Sendable {
    let roles: [YearInReviewCreditRole]
    let role: YearInReviewCreditRole
    let total: Int
    let people: [YearInReviewPerson]
    let person: YearInReviewPerson
    let films: [YearInReviewPosterFilm]
    let page: Int
    let pages: Int
    let portraitFilms: [Int: [UUID]]

    init?(_ source: YearInReviewCredits, position: YearInReviewCreditPosition) {
        let choices = [YearInReviewCreditRole.cast, .directors].filter { source.total(in: $0) > 0 }
        guard let current = position.role ?? choices.first, choices.contains(current) else { return nil }
        let rows = source.people(in: current)
        guard let id = position.personID ?? rows.first?.person.id,
              let selected = rows.first(where: { $0.person.id == id }) else { return nil }
        let size = 3
        let count = selected.films.count
        let groups = count / size + (count.isMultiple(of: size) ? 0 : 1)
        guard position.page >= 0, position.page < groups else { return nil }
        roles = choices
        role = current
        total = source.total(in: current)
        people = rows.map(\.person)
        person = selected.person
        page = position.page
        pages = groups
        films = Array(selected.films.dropFirst(position.page * size).prefix(size))
        // A bounded set of recent witnesses per face. Keep the same keys
        // when changing the highlighted person or the visible poster page.
        var witnesses: [Int: [UUID]] = [:]
        for row in rows {
            witnesses[row.person.id] = row.films.suffix(3).reversed().map(\.id)
        }
        portraitFilms = witnesses
    }

    func selecting(_ action: YearInReviewStoryAction, token: UUID) -> YearInReviewCreditPosition? {
        switch action {
        case .selectCreditRole(let next, let key):
            guard key == token, next != role, roles.contains(next) else { return nil }
            return YearInReviewCreditPosition(role: next)
        case .selectCreditPerson(let id, let key):
            guard key == token, id != person.id, people.contains(where: { $0.id == id }) else { return nil }
            return YearInReviewCreditPosition(role: role, personID: id)
        case .selectCreditPage(let next, let key):
            guard key == token, next >= 0, next < pages, abs(next - page) == 1 else { return nil }
            return YearInReviewCreditPosition(role: role, personID: person.id, page: next)
        default:
            return nil
        }
    }
}
