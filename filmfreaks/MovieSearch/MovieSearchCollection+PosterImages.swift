import Foundation

extension MovieSearchCollection {
    /// Details pass their captured action, rather than adopting a later profile.
    func posterImageScope(for context: MovieSearchActionContext) -> PosterImageScope {
        let identity = [context.writeContext.groupId ?? "local",
                        context.writeContext.activationID.uuidString,
                        context.profileActivationID.uuidString].joined(separator: "|")
        return PosterImageScope(identity: identity) { [weak self] in
            self?.isCurrent(context) == true
        }
    }
}
