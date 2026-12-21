import Foundation

/// Bounded, local review values. No Data, source records, profile or group identity.
nonisolated struct CollectionExportPreview: Equatable, Sendable {
    let format: CollectionExportFormat
    let suggestedFilename: String
    let byteCount: Int
    let schemaVersion: Int
    let exportedAt: String
    let timeZone: String
    let selection: CollectionExportSelection
    let watchedCount: Int
    let markedTextCells: Int
    private let review: CollectionExportReview

    init(projection: CollectionExportProjection, format: CollectionExportFormat, file: CollectionExportFile) throws {
        let document = projection.document
        var watched = 0
        for film in document.films {
            try Task.checkCancellation()
            if film.list == .watched { watched += 1 }
        }
        self.format = format
        suggestedFilename = file.suggestedFilename
        byteCount = file.byteCount
        schemaVersion = document.schemaVersion
        exportedAt = document.exportedAt
        timeZone = document.timeZone
        selection = document.selection
        watchedCount = watched
        markedTextCells = file.markedTextCells
        review = projection.review
    }

    var filmCount: Int { review.filmCount }
    var backlogCount: Int { filmCount - watchedCount }
    var filmsWithRatings: Int { review.filmsWithRatings }
    var filmsWithoutRatings: Int { filmCount - filmsWithRatings }
    var ratingCount: Int { review.ratingCount }
    var separator: CollectionExportCSVSeparator? { format.separator }
    var csvDataRows: Int? { separator == nil ? nil : ratingCount + filmsWithoutRatings }
    var excludedBacklogRatings: Bool { review.excludedBacklogRatings }
    var reducedToFilmsOnly: Bool { review.reducedToFilmsOnly }
    var hasAmbiguousOwnRatings: Bool { review.hasAmbiguousOwnRatings }

    var movieScopeTitle: String {
        switch selection.movies {
        case .both: return "Gesehen und Backlog"
        case .watched: return "Gesehen"
        case .backlog: return "Backlog"
        }
    }

    var ratingScopeTitle: String {
        switch selection.ratings {
        case .none: return "Nur Filme"
        case .mine: return "Nur meine Bewertungen"
        case .all: return "Alle gespeicherten Clubbewertungen"
        }
    }

    var includedFields: [String] {
        var fields: [String] = []
        if selection.reviewerNames { fields.append("Namen der Bewertenden") }
        if selection.comments { fields.append("Vollständige Kommentare") }
        if selection.locations { fields.append("Sichtungsorte") }
        return fields
    }

    var localNotice: String {
        "Die Datei enthält den lokal gespeicherten Stand zum angegebenen Zeitpunkt. Änderungen auf anderen Geräten können noch fehlen. Entwürfe sind ausgeschlossen."
    }

    var notices: [String] {
        var messages: [String] = []
        if reducedToFilmsOnly {
            messages.append("Du hast die Bewertungen im Backlog ausgeschlossen. Die Datei enthält nur Filme.")
        } else if excludedBacklogRatings {
            messages.append("Nur gesehene Filme können Bewertungen enthalten. Die Backlog-Filme bleiben in der Datei.")
        } else if selection.backlogRatings {
            messages.append("Deine Auswahl umfasst auch die im Backlog verborgenen Bewertungen.")
        }
        if hasAmbiguousOwnRatings {
            messages.append("Einige Beiträge ließen sich dir nicht eindeutig zuordnen und wurden ausgelassen.")
        }
        if selection.ratings == .mine && ratingCount == 0 {
            messages.append("Für deine Auswahl gab es keine eindeutig zugeordneten eigenen Beiträge. Alle ausgewählten Filme sind enthalten.")
        }
        if selection.ratings != .none && !selection.reviewerNames && ratingCount > 0 {
            messages.append("Über Profilkürzel und Inhalte können Personen auch ohne Namen erkennbar sein.")
        }
        if markedTextCells > 0 {
            messages.append("Markierte Textzellen beginnen zusätzlich mit \(CollectionExportCSVText.marker). Entferne beim Auslesen genau dieses erste Präfix.")
        }
        return messages
    }
}
