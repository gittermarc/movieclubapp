import Foundation

/// One immutable projection of the stored poll, membership and ballots.
/// Draft edits and the editor's undo state never enter this input.
nonisolated struct MovieNightPollBallotSnapshot: Sendable {
    nonisolated struct Input: Equatable, Sendable {
        let poll: MovieNightPoll
        let ballots: [MovieNightPollBallot]
        let members: [User]
        let ownID: UUID?
    }

    let input: Input
    let comparison: MovieNightPollComparison?
    let own: [MovieNightPollBallot]
    let issue: String?

    init(input: Input, baseline: MovieNightPoll) {
        self.input = input
        let poll = input.poll
        let own = input.ballots.filter { $0.memberID == input.ownID }
        self.own = own
        if let problem = poll.issue {
            comparison = nil
            issue = problem
            return
        }
        guard let saved = try? MovieNightPollComparison(poll: poll, ballots: input.ballots,
            members: input.members, ownID: input.ownID), saved.evaluation != nil else {
            comparison = nil
            issue = MovieNightPollError.unreadable.localizedDescription
            return
        }
        comparison = saved
        if (try? poll.status()) != .open {
            issue = "Diese Abstimmung ist beendet. Antworten können nicht mehr geändert werden."
        } else if (try? poll.acceptsBallotBaseline(baseline)) != true {
            issue = "Die ursprüngliche Terminfrage ist nicht mehr eindeutig verfügbar. Deine Eingaben bleiben hier sichtbar."
        } else if own.count > 1 || own.contains(where: { saved.ignored.contains($0.memberID) }) {
            issue = "Deine gespeicherte Antwort ist mehrdeutig oder nicht lesbar. Sie bleibt erhalten und kann hier nicht überschrieben werden."
        } else {
            issue = nil
        }
    }
}

extension MovieNightPollBallotModel {
    var currentPoll: MovieNightPoll? {
        let values = (nights.pollsByGroup[pollBaseline.groupId] ?? []).filter { $0.id == pollBaseline.id }
        // A close or a title change can still be displayed. Never put this
        // session's selections on replacement dates bearing the same poll ID.
        guard values.count == 1, let live = values.first, live.groupId == pollBaseline.groupId,
              live.creatorID == pollBaseline.creatorID, live.createdAt == pollBaseline.createdAt,
              live.resultEventID == pollBaseline.resultEventID, live.payload == pollBaseline.payload else { return nil }
        return live
    }

    var isCurrent: Bool {
        guard let authority, authority.isCurrent, authority.context.groupId == pollBaseline.groupId,
              nights.activeContext == authority.context, nights.activationRevision == authority.storeRevision,
              users.currentGroupId == pollBaseline.groupId, users.groupActivationID == authority.profileActivationID,
              users.selectedUser?.id == authority.actorID else { return false }
        return true
    }

    var currentIssue: String? {
        guard isCurrent else { return "Gruppe, Profil oder Schreibzugang hat sich geändert. Öffne die Abstimmung erneut. Deine Eingaben bleiben hier sichtbar." }
        if let outcome {
            switch outcome {
            case .permissionDenied, .invalidContext:
                return "\(outcome.message) Schließe die Ansicht und öffne die Aktion nach erneuter Zugangsprüfung."
            default: break
            }
        }
        guard let snapshot else { return "Diese Abstimmung ist nicht mehr verfügbar. Deine Eingaben bleiben hier sichtbar." }
        if hasBlockedSource { return MovieNightPollError.unreadable.localizedDescription }
        return snapshot.issue
    }

    /// Match the domain's quarantine and removal boundaries even before a tap.
    private var hasBlockedSource: Bool {
        guard let memberID = authority?.actorID else { return true }
        let group = pollBaseline.groupId
        let id = pollBaseline.id
        if nights.pollStoredIssues.contains(where: { $0.blocks(groupID: group, pollID: id) }) { return true }
        if nights.pollRecords.contains(where: {
            $0.groupID == group && $0.pollID == id && $0.sourceRemoved == true
                && ($0.poll != nil || $0.ballot?.memberID == memberID)
        }) { return true }
        let pollKey = MovieNightPollIdentity.pollRecordName(groupID: group, pollID: id)
        let ballotKey = MovieNightPollIdentity.ballotRecordName(groupID: group, pollID: id, memberID: memberID)
        return nights.pollRemovedKeys.contains(pollKey) || nights.pollBallotRemovedKeys.contains(ballotKey)
            || nights.pollCloudOpaqueRecords.contains {
                $0.groupID == group && ($0.recordName == pollKey || $0.recordName == ballotKey)
            }
    }

    /// The callback carries an operation ID. The local receipt must still
    /// identify this same activation, member and complete submitted ballot.
    func acceptedBallot(command: MovieNightPollCommand, operationID: UUID) -> MovieNightPollBallot? {
        guard let authority, operationID == command.id,
              let sent = try? command.canonicalized(),
              case .ballot(_, _, let replacement) = sent.mutation else { return nil }
        let records = nights.pollRecords.filter { $0.id == operationID && $0.groupID == sent.groupID }
        guard records.count == 1, let record = records.first, record.command == sent,
              record.activationID == authority.context.activationID,
              record.profileActivationID == authority.profileActivationID,
              record.actorID == authority.actorID, record.sourceRemoved != true,
              record.ballot == replacement else { return nil }
        return replacement
    }
}
