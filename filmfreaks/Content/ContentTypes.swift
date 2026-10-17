//
//  ContentTypes.swift
//  filmfreaks
//
//  Created by Marc Fechner on 05.02.26.
//

internal import SwiftUI


nonisolated enum MovieListMode: String, CaseIterable, Identifiable, Sendable {
    case watched = "Gesehen"
    case backlog = "Backlog"

    var id: Self { self }
}


nonisolated enum MovieSortOption: String, CaseIterable, Identifiable, Sendable {
    case dateNewest = "Zuletzt gesehen"
    case dateOldest = "Früheste zuerst"
    case addedNewest = "Neu hinzugefügt"
    case addedOldest = "Zuerst hinzugefügt"
    case yearNewest = "Erscheinungsjahr (neueste)"
    case yearOldest = "Erscheinungsjahr (älteste)"
    case ratingHigh = "Bewertung (hoch)"
    case ratingLow = "Bewertung (niedrig)"
    case titleAZ = "Titel A–Z"
    case titleZA = "Titel Z–A"

    var id: Self { self }

    static func options(for mode: MovieListMode) -> [Self] {
        switch mode {
        case .watched:
            [.dateNewest, .dateOldest, .ratingHigh, .ratingLow, .titleAZ, .titleZA]
        case .backlog:
            [.addedNewest, .addedOldest, .yearNewest, .yearOldest,
             .ratingHigh, .ratingLow, .titleAZ, .titleZA]
        }
    }

    func normalized(for mode: MovieListMode) -> Self {
        guard !Self.options(for: mode).contains(self) else { return self }
        switch mode {
        case .watched:
            return self == .addedOldest || self == .yearOldest ? .dateOldest : .dateNewest
        case .backlog:
            return self == .dateOldest ? .addedOldest : .addedNewest
        }
    }
}


nonisolated enum MovieViewStyle: String, CaseIterable, Identifiable, Sendable {
    case posterGrid = "Cover-Grid"
    case cards = "Details"
    case compactList = "Liste (kompakt)"

    var id: Self { self }

    var icon: String {
        switch self {
        case .posterGrid: return "rectangle.grid.2x2"
        case .cards: return "rectangle.grid.1x2"
        case .compactList: return "list.bullet"
        }
    }
}
