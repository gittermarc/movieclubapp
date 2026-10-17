import Foundation

extension MovieRatingFlowSession {
    /// The menu only displays members belonging to this presentation's group.
    func eligibleMembers(movieStore: MovieStore, userStore: UserStore) -> [User] {
        guard isCurrent(movieStore: movieStore, userStore: userStore) else { return [] }
        return userStore.users
    }

    /// Explicit in-editor selection is transactional at the UI boundary: finish
    /// the old draft checkpoint before changing the application's active member.
    @discardableResult
    func selectMember(id: UUID, movieStore: MovieStore, userStore: UserStore) async -> Bool {
        guard !isSelectingMember else { return false }
        guard isCurrent(movieStore: movieStore, userStore: userStore) else {
            invalidate()
            return false
        }
        guard eligibleMembers(movieStore: movieStore, userStore: userStore)
            .contains(where: { $0.id == id }) else { return false }
        if userStore.selectedUser?.id == id { return true }

        let originalSelection = userStore.selectedUser?.id
        let originalContext = context(movieStore: movieStore, userStore: userStore)
        guard editor.context == originalContext, !editor.isLoading else { return false }
        beginMemberSelection()
        var errorMessage: String?
        defer { endMemberSelection(error: errorMessage) }

        // Usually one iteration: input is briefly disabled during this explicit
        // switch. A queued last keystroke is nevertheless checkpointed as well.
        while true {
            let revision = editor.draftRevision
            let secured = await close()
            guard isCurrent(movieStore: movieStore, userStore: userStore) else {
                invalidate()
                return false
            }
            guard userStore.selectedUser?.id == originalSelection,
                  context(movieStore: movieStore, userStore: userStore) == originalContext,
                  editor.context == originalContext else { return false }
            guard secured else {
                errorMessage = "Profil nicht gewechselt. Der bisherige Entwurf konnte nicht gesichert werden. Bitte versuche es erneut."
                return false
            }
            if editor.draftRevision == revision { break }
        }
        // Re-resolve after suspension; never select a removed member or an old
        // name snapshot. The group's original activation was checked above.
        guard let member = eligibleMembers(movieStore: movieStore, userStore: userStore)
            .first(where: { $0.id == id }) else {
            errorMessage = "Dieses Mitglied ist nicht mehr in der aktuellen Gruppe verfügbar."
            return false
        }
        userStore.selectedUser = member
        await activate(movieStore: movieStore, userStore: userStore)
        return isCurrent(movieStore: movieStore, userStore: userStore)
            && editor.context?.key.reviewerId == id && userStore.selectedUser?.id == id
    }
}
