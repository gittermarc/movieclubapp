import Foundation

/// A read-only projection of durable desire and exact current system evidence.
nonisolated struct MovieNightReminderStatus: Equatable, Sendable {
    enum Kind: Equatable, Sendable {
        case off, ended, paused, elapsed, deferred, permissionMissing, permissionUnreadable
        case saved, checking, accepted, scheduled, failed
    }
    let kind: Kind
    let title: String
    let detail: String
    let systemImage: String

    static func project(choice: MovieNightReminderChoice, system: MovieNightReminderSystemState,
                        permission: NotificationsPermissionState) -> Self {
        if choice.leadTime == .off {
            return Self(kind: .off, title: "Wunsch aus", detail: "Dein Wunsch ist ausgeschaltet. " + removalDetail(choice: choice, system: system), systemImage: "bell.slash")
        }
        if let reason = choice.endReason {
            let detail: String
            switch reason {
            case .cancelled: detail = "Der Filmabend wurde abgesagt."
            case .completed: detail = "Der Filmabend wurde abgeschlossen."
            case .removed: detail = "Der Filmabend wurde entfernt."
            case .membershipLost: detail = "Die Mitgliedschaft dieses Profils wurde als beendet bestätigt."
            case .groupAccessLost: detail = "Der Gruppenzugriff wurde als beendet bestätigt."
            default: detail = "Die persönliche Wahl wurde beendet."
            }
            return Self(kind: .ended, title: "Wahl beendet", detail: detail + " Wiederöffnen aktiviert sie nicht erneut. " + removalDetail(choice: choice, system: system), systemImage: "bell.slash")
        }
        let outcome = system.plan?.outcomes.first {
            $0.key == choice.key && $0.choiceID == choice.choiceID && $0.generation == choice.generation
        }
        let state = outcome?.state ?? choice.evidence?.state
        if state == .leadElapsed || state == .startPassed {
            return Self(kind: .elapsed, title: "Vorlauf verstrichen", detail: "Der Wunsch bleibt gespeichert. Ein vergangener Hinweis wird nicht nachgeholt.", systemImage: "clock.badge.exclamationmark")
        }
        if let state, state != .ready {
            let detail: String
            switch state {
            case .declined: detail = "Deine aktuelle Absage pausiert die Erinnerung."
            case .proposal: detail = "Der Abend ist wieder ein Vorschlag. Der Wunsch folgt dem neuen Termin, sobald er erneut geplant oder festgelegt ist."
            default: detail = "Die aktuelle Quelle oder der Zugriff ist noch nicht ausreichend bestätigt. Dein Wunsch bleibt erhalten."
            }
            return Self(kind: .paused, title: state.isUnresolved ? "Quelle ungeklärt" : "Pausiert", detail: detail, systemImage: "pause.circle")
        }
        if outcome?.deferredByCapacity == true {
            return Self(kind: .deferred, title: "Kapazität zurückgestellt", detail: "Frühere planbare Hinweise haben Vorrang. Dein Wunsch bleibt gespeichert und wird beim nächsten Abgleich erneut berücksichtigt.", systemImage: "tray.full")
        }
        switch permission {
        case .known(.denied):
            return Self(kind: .permissionMissing, title: "Mitteilungen nicht erlaubt", detail: "Der Wunsch ist gespeichert. Erlaube Mitteilungen in den Systemeinstellungen, damit die App einen Hinweis hinterlegen kann.", systemImage: "bell.slash")
        case .known(.notDetermined):
            return Self(kind: .permissionMissing, title: "Berechtigung fehlt", detail: "Der Wunsch ist gespeichert. Mitteilungen werden erst nach deiner ausdrücklichen Freigabe angefragt.", systemImage: "bell.badge")
        case .failed:
            return Self(kind: .permissionUnreadable, title: "Berechtigung gerade nicht lesbar", detail: "Der Wunsch bleibt gespeichert. Der aktuelle Systemstatus kann gerade nicht bestätigt werden.", systemImage: "exclamationmark.circle")
        default: break
        }
        let expected = system.plan?.requests.first { $0.payload.matches(choice) }
        if let expected, system.confirmedPending.contains(expected), system.pendingObservedAt != nil {
            let quiet = system.authorization == .provisional || system.authorization == .ephemeral
            return Self(kind: .scheduled, title: "Beim System hinterlegt",
                detail: quiet ? "Mitteilungen sind vorläufig erlaubt und können leise erscheinen. Die Zustellung ist nicht garantiert."
                    : "Der passende offene Systemauftrag wurde zuletzt bestätigt. Die Zustellung ist nicht garantiert.",
                systemImage: "bell.badge")
        }
        if let expected, system.successfulAdds.contains(where: { $0.payload == expected.payload && $0.matches(choice) }) {
            return Self(kind: .accepted, title: "Vom System angenommen", detail: "Die Annahme wurde bestätigt. Ein aktueller offener Auftrag und seine spätere Zustellung sind damit noch nicht bestätigt.", systemImage: "bell")
        }
        if system.phase == .failed || !system.issues.isEmpty && system.phase != .reconciling {
            return Self(kind: .failed, title: "Systemabgleich mit Fehler", detail: "Dein Wunsch bleibt gespeichert. Prüfe den Status und versuche den Systemabgleich erneut.", systemImage: "exclamationmark.circle")
        }
        if system.phase == .reconciling {
            return Self(kind: .checking, title: "Systemstatus wird geprüft", detail: "Der gespeicherte Wunsch ist noch keine bestätigte Systemerinnerung.", systemImage: "arrow.triangle.2.circlepath")
        }
        return Self(kind: .saved, title: "Wunsch dauerhaft gespeichert", detail: "Ein passender Systemauftrag ist noch nicht bestätigt.", systemImage: "internaldrive")
    }

    private static func removalDetail(choice: MovieNightReminderChoice,
                                      system: MovieNightReminderSystemState) -> String {
        let matches = system.plan?.outcomes.contains {
            $0.key == choice.key && $0.choiceID == choice.choiceID && $0.generation == choice.generation
        } == true
        if matches, system.pendingObservedAt != nil, system.phase == .synchronized {
            return "Der anschließende Systemabgleich hat keinen passenden offenen Hinweis bestätigt."
        }
        if system.phase == .failed {
            return "Die Entfernung beim System ist noch nicht bestätigt. Ein alter Hinweis kann noch erscheinen. Prüfe den Fehler und versuche den Abgleich erneut."
        }
        return "Die Entfernung beim System ist noch nicht bestätigt. Ein alter Hinweis kann bis zum abgeschlossenen Abgleich noch erscheinen."
    }
}
