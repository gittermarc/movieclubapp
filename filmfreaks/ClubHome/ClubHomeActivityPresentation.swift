import Foundation

/// Presentation over an existing shared event, with the exact current member
/// snapshot. No store reads, movie lookup or new name matching rules.
struct ClubHomeActivityPresentation {
    let event: UnifiedGroupActivityEvent
    let context: ClubHomeContext

    var member: User? {
        guard context.hasCurrentMembers else { return nil }
        return MemberAvatarResolver.activityMember(memberId: event.actorUserId,
            name: event.actorDisplayName, in: context.personalRatingContext.members)
    }

    var actorName: String {
        let value = (event.actorDisplayName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? "Jemand" : value
    }

    var verb: String {
        switch event.payload {
        case .movie(let movie):
            return movie.kind == .movieAdded ? "hat einen Film hinzugefügt" : "hat einen Film bewertet"
        case .movieNight(let night):
            if let verb = night.editVerb { return verb }
            switch night.kind {
            case .proposed: return "hat einen Filmabend vorgeschlagen"
            case .responded:
                switch night.decision {
                case .accepted: return "hat zum Filmabend zugesagt"
                case .declined: return "hat zum Filmabend abgesagt"
                case .pending, .none: return "hat die Filmabend-Antwort geändert"
                }
            case .statusChanged: return "hat den Filmabend-Status geändert"
            case .deleted: return "hat einen Filmabend gelöscht"
            }
        }
    }

    var symbol: String {
        switch event.payload {
        case .movie(let movie): return movie.kind == .movieAdded ? "plus" : "star.fill"
        case .movieNight(let night): return night.systemImage
        }
    }
}
