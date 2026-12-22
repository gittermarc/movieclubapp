import Foundation

/// Only a draft remembers whether the title is automatic. A manually cleared
/// title stays empty until the user enters one or restores the suggestion.
nonisolated struct MovieNightPollInvitationInput: Equatable, Sendable {
    var title: String? = nil
    var note: String = ""

    var hasChanges: Bool { title != nil || !note.isEmpty }

    func effective(suggestion: String?, originalNote: String? = nil) -> MovieNightPollInvitation {
        // Preserve the distinction between an old empty string and a missing note.
        let resolvedNote = note == (originalNote ?? "") ? originalNote : (note.isEmpty ? nil : note)
        return MovieNightPollInvitation(title: title ?? suggestion ?? "", note: resolvedNote)
    }
}

nonisolated struct MovieNightPollInvitation: Equatable, Sendable {
    let title: String
    let note: String?

    func validate() throws {
        try MovieNightPoll.validateText(title: title, note: note)
    }

    var issue: String? {
        do { try validate(); return nil }
        catch { return error.localizedDescription }
    }

    static func showsCount(_ count: Int, limit: Int) -> Bool {
        count * 100 >= limit * 85
    }

    private static let months: [String] = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "de_DE")
        return calendar.monthSymbols
    }()

    static func dateSuggestion(for options: [MovieNightPollOptionDraft]) -> String {
        guard let day = options.first?.day, months.indices.contains(day.month - 1),
              options.allSatisfy({ $0.day.year == day.year && $0.day.month == day.month })
        else { return "Nächster Filmabend" }
        return "Filmabend im \(months[day.month - 1])"
    }

    static func filmSuggestion(start: Date?, zone: TimeZone) -> String {
        guard let start else { return "Filmwahl" }
        let day = MovieNightPollDay(date: start, zone: zone)
        guard months.indices.contains(day.month - 1) else { return "Filmwahl" }
        return "Filmwahl am \(day.day). \(months[day.month - 1])"
    }
}
