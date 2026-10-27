import Foundation

nonisolated extension MovieNightActivityEvent {
    var schedulingDetails: MovieNightSchedulingActivity? {
        guard kind == .statusChanged, let editPayload else { return nil }
        do {
            let value = try editPayload.decode(MovieNightSchedulingActivity.self,
                keys: MovieNightSchedulingActivity.keys, expectedVersion: 2)
            try value.validate(activity: self)
            return value
        } catch { return nil }
    }

    var editDetails: MovieNightEditActivity? {
        guard kind == .statusChanged, let editPayload else { return nil }
        do {
            let value = try editPayload.decode(MovieNightEditActivity.self, keys: MovieNightEditActivity.keys)
            try value.validate(activity: self)
            return value
        } catch { return nil }
    }

    var editVerb: String? {
        guard editPayload != nil else { return nil }
        if let schedulingDetails { return schedulingDetails.verb }
        return editDetails?.verb ?? "hat den Filmabend aktualisiert"
    }

    func editSummary(locale: Locale = .current, calendar: Calendar = .current,
                     timeZone: TimeZone = .current) -> String? {
        guard editPayload != nil else { return nil }
        if let schedulingDetails { return schedulingDetails.summary(status: newStatus) }
        guard let details = editDetails else { return "Die Änderungsdetails sind nicht lesbar. Der ursprüngliche Inhalt bleibt erhalten." }
        var parts: [String] = []
        if let old = details.previousStartMilliseconds {
            let formatter = DateFormatter()
            formatter.locale = locale
            formatter.calendar = calendar
            formatter.timeZone = timeZone
            formatter.setLocalizedDateFormatFromTemplate("EEEE d. MMMM y HH:mm")
            let previous = Date(timeIntervalSince1970: Double(old) / 1_000)
            parts.append("Bisher: \(formatter.string(from: previous)). Neu: \(formatter.string(from: eventStart)). Alle müssen für den neuen Termin erneut antworten.")
        }
        if details.changedMovie { parts.append("Filmauswahl geändert.") }
        if details.changedNote { parts.append("Notiz geändert.") }
        if details.previousStartMilliseconds == nil { parts.append("Die bisherigen Teilnahmeantworten bleiben bestehen.") }
        return parts.joined(separator: " ")
    }
}
