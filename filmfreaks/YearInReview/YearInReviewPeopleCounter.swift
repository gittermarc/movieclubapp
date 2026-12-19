import Foundation

/// One counter per role. PR01 supplies at most one usable name per positive
/// person ID on a film. Different IDs can have identical display names.
nonisolated struct YearInReviewPeopleCounter {
    private nonisolated struct Credit {
        var count: Int
        let name: String
        let watched: Date
        let filmID: UUID
    }

    private var films = 0
    private var covered = 0
    private var credits: [Int: Credit] = [:]

    mutating func record(
        _ names: [Int: String], watched: Date, filmID: UUID, checkpoint: () throws -> Void
    ) rethrows {
        films += 1
        if !names.isEmpty { covered += 1 }
        for (personID, name) in names {
            try checkpoint()
            let current = credits[personID]
            let count = (current?.count ?? 0) + 1
            // Same instant: prefer the name from the smaller local film key.
            if let current, current.watched > watched ||
                (current.watched == watched && current.filmID.uuidString < filmID.uuidString) {
                credits[personID]?.count = count
            } else {
                credits[personID] = Credit(count: count, name: name, watched: watched, filmID: filmID)
            }
        }
    }

    func summary(checkpoint: () throws -> Void) rethrows -> YearInReviewPeople {
        var maximum = YearInReviewPersonalRules.minimumPersonFilms
        var count = 0
        var examples: [YearInReviewPerson] = []
        for (id, credit) in credits {
            try checkpoint()
            guard credit.count >= maximum else { continue }
            if credit.count > maximum {
                maximum = credit.count
                count = 0
                examples.removeAll(keepingCapacity: true)
            }
            count += 1
            examples.append(YearInReviewPerson(id: id, name: credit.name, filmCount: credit.count))
            examples.sort { $0.id < $1.id }
            if examples.count > YearInReviewClubRules.exampleLimit { examples.removeLast() }
        }
        return YearInReviewPeople(filmCount: films, coveredFilmCount: covered,
            mostFrequent: YearInReviewPersonalLeaders(count: count, examples: examples))
    }
}
