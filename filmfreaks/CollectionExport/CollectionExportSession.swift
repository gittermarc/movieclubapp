import Foundation

/// One set of store identities and original activations for the entire opening.
/// Only the small authorization stamp survives a source capture.
@MainActor
final class CollectionExportSession {
    private let movies: MovieStore
    private let users: UserStore
    private let groups: CloudKitGroupStore?
    private let expected: MovieRatingWriteContext
    private let memberActivationID: UUID
    private var validity: CollectionExportValidity?
    private var observation: CollectionExportObservation?
    private var publishing = false
    private(set) var hasCurrentProfile = false

    init(movies: MovieStore, users: UserStore, groups: CloudKitGroupStore?, expected: MovieRatingWriteContext) {
        self.movies = movies
        self.users = users
        self.groups = groups
        self.expected = expected
        memberActivationID = users.groupActivationID
    }

    func observe(invalidate: @escaping @MainActor () -> Void, rename: @escaping @MainActor () -> Void) {
        observation = CollectionExportObservation(
            movies: movies, users: users, groups: groups, groupID: expected.groupId,
            invalidate: { [weak self] in self?.interrupt(invalidate) },
            discovery: { [weak self] incoming in
                guard let self, self.validity?.discoveryTicket != incoming else { return }
                self.interrupt(invalidate)
            },
            rename: rename
        )
    }

    private func interrupt(_ invalidate: @MainActor () -> Void) {
        // Even a subscriber called synchronously by the opening cannot adopt
        // the old values in willSet. One actor turn clears this barrier only.
        if !publishing {
            publishing = true
            Task { @MainActor [weak self] in self?.publishing = false }
        }
        withdraw()
        invalidate()
    }

    func connect() -> Bool {
        guard observation != nil, !publishing, !Task.isCancelled else { return false }
        validity = try? CollectionExportValidity.read(
            movies: movies, users: users, groups: groups,
            expected: expected, memberActivationID: memberActivationID
        ).get()
        // Same UUID uniqueness rule as CollectionExportReviewers.currentProfile.
        // Check once per connection, without projecting any films or comments.
        hasCurrentProfile = false
        if let selected = validity?.selectedUser {
            hasCurrentProfile = users.users.lazy.filter { $0.id == selected.id }.prefix(2).count == 1
        }
        return validity != nil
    }

    var isCurrent: Bool {
        validity?.isCurrent(movies: movies, users: users, groups: groups) == true
    }

    func capture() -> CollectionExportSource? {
        guard let validity, let source = try? CollectionExportSource.capture(
            movies: movies, users: users, groups: groups, expected: expected, memberActivationID: memberActivationID
        ).get(), source.matches(validity) else { return nil }
        return source
    }

    /// Never use GroupInfo.displayName, whose fallback includes part of the ID.
    var groupName: String {
        guard let id = expected.groupId else { return "Lokale Sammlung" }
        let name = movies.currentGroupName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !name.isEmpty, name.range(of: id, options: .caseInsensitive) == nil,
              name != "Gruppe \(id.prefix(6))" else { return "Aktuelle Gruppe" }
        return name
    }

    func withdraw() {
        validity = nil
        hasCurrentProfile = false
    }

    func close() {
        withdraw()
        observation = nil
    }
}
