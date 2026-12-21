import Foundation

/// View state never exposes the file or a validity credential.
nonisolated enum CollectionExportState: Equatable, Sendable {
    case initial
    case working
    case empty
    case unavailable
    case ready(CollectionExportPreview)
    case cancelled
    case failed(CollectionExportProblem)

    var message: String? {
        switch self {
        case .initial, .ready: return nil
        case .working: return "Die Datei wird vorbereitet."
        case .empty: return "Für diese Auswahl gibt es keine Filme."
        case .unavailable:
            return "Die Sammlung ist nicht verfügbar oder hat sich geändert. Prüfe die Gruppe und wähle den Inhalt erneut aus."
        case .cancelled: return "Die Vorbereitung wurde abgebrochen."
        case .failed(let reason): return reason.message
        }
    }
}

nonisolated enum CollectionExportProblem: Equatable, Sendable {
    case backlogDecisionRequired
    case profileRequired
    case unrepresentableDate
    case byteLimitExceeded
    case unsupportedCSVText
    case encodingFailed

    var message: String {
        switch self {
        case .backlogDecisionRequired:
            return "Entscheide, ob die Datei auch die im Backlog verborgenen Bewertungen enthalten soll."
        case .profileRequired:
            return "Wähle für deine eigenen Bewertungen ein eindeutiges Profil in dieser Gruppe."
        case .unrepresentableDate:
            return "Ein Datum lässt sich nicht exportieren. Prüfe die Datumsangaben der gewählten Filme."
        case .byteLimitExceeded:
            return "Die Datei ist zu groß. Wähle eine Liste oder weniger Zusatzfelder und versuche es erneut."
        case .unsupportedCSVText:
            return CollectionExportFileError.unsupportedCSVText.errorDescription
                ?? "Wähle JSON, um den vollständigen Text zu erhalten."
        case .encodingFailed:
            return "Die Datei konnte nicht erstellt werden. Bitte versuche es erneut."
        }
    }
}

/// Never display an underlying error or any of its associated values.
nonisolated extension CollectionExportState {
    static func failure(_ error: any Error) -> Self {
        if error is CollectionExportFailure { return .unavailable }
        if error is CancellationError { return .cancelled }
        if let projection = error as? CollectionExportProjectionError {
            switch projection {
            case .backlogDecisionRequired: return .failed(.backlogDecisionRequired)
            case .profileRequired: return .failed(.profileRequired)
            case .unrepresentableDate: return .failed(.unrepresentableDate)
            }
        }
        switch error as? CollectionExportFileError {
        case .cancelled: return .cancelled
        case .byteLimitExceeded: return .failed(.byteLimitExceeded)
        case .unsupportedCSVText: return .failed(.unsupportedCSVText)
        case .encodingFailed, nil: return .failed(.encodingFailed)
        }
    }
}
