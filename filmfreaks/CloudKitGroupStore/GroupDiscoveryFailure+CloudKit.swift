import Foundation
import CloudKit

extension GroupDiscoveryFailure {
    static func describing(_ error: Error) -> GroupDiscoveryFailure {
        if let failure = error as? GroupDiscoveryFailure { return failure }
        if error is CancellationError {
            return GroupDiscoveryFailure(kind: .superseded, message: "Die Gruppenprüfung wurde abgelöst.")
        }
        if let urlError = error as? URLError {
            return GroupDiscoveryFailure(kind: .temporary, message: urlError.localizedDescription)
        }
        guard let cloudError = error as? CKError else {
            return GroupDiscoveryFailure(kind: .other, message: error.localizedDescription)
        }
        let kind: Kind
        switch cloudError.code {
        case .unknownItem, .zoneNotFound, .userDeletedZone: kind = .missing
        case .permissionFailure: kind = .permissionDenied
        case .notAuthenticated: kind = .account
        case .networkUnavailable, .networkFailure, .serviceUnavailable, .requestRateLimited,
             .zoneBusy, .serverResponseLost, .accountTemporarilyUnavailable, .operationCancelled: kind = .temporary
        default: kind = .other
        }
        let delay = (cloudError.userInfo[CKErrorRetryAfterKey] as? NSNumber)?.doubleValue
        let retryAfter = delay.flatMap { $0.isFinite && $0 > 0 ? $0 : nil }
        return GroupDiscoveryFailure(kind: kind, message: cloudError.localizedDescription, retryAfter: retryAfter)
    }

    static func account(_ account: GroupDiscoveryAccount) -> GroupDiscoveryFailure? {
        switch account {
        case .available: return nil
        case .noAccount:
            return GroupDiscoveryFailure(kind: .account, message: "Du bist nicht bei iCloud angemeldet. Bitte melde dich in den iOS-Einstellungen an.")
        case .restricted:
            return GroupDiscoveryFailure(kind: .permissionDenied, message: "iCloud ist auf diesem Gerät eingeschränkt. Cloud-Gruppen können nicht geprüft werden.")
        case .notChecked, .couldNotDetermine:
            return GroupDiscoveryFailure(kind: .temporary, message: "Der iCloud-Account konnte noch nicht geprüft werden. Bitte versuche es erneut.")
        case .temporarilyUnavailable:
            return GroupDiscoveryFailure(kind: .temporary, message: "iCloud ist vorübergehend nicht verfügbar. Bitte versuche es erneut.")
        }
    }
}
