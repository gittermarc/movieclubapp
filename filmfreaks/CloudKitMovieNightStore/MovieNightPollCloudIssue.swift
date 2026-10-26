import Foundation

/// Presentation only. Original read failures and pending writes keep their owners.
nonisolated enum MovieNightPollCloudIssue {
    static let schemaMessage = "Abstimmungen sind in iCloud noch nicht vollständig eingerichtet. Gespeicherte Abstimmungen und lokal angenommene Antworten bleiben erhalten. Nach der Einrichtung erneut laden."

    static func schemaIsMissing(in message: String) -> Bool {
        let value = message.lowercased()
        if value == schemaMessage.lowercased() { return true }
        let namesPollType = value.contains("movienightpoll")
        let missingType = value.contains("did not find record type")
            || value.contains("unknown record type")
            || value.contains("record type does not exist")
        let missingQueryIndex = value.contains("groupid")
            && (value.contains("not marked queryable") || value.contains("not queryable"))
        return (namesPollType && missingType) || missingQueryIndex
    }

    static func displayMessage(for message: String) -> String {
        if schemaIsMissing(in: message) { return schemaMessage }
        let value = message.lowercased()
        if value.contains("permission") || value.contains("berechtigung") {
            return "Die Berechtigung für den iCloud-Abgleich der Abstimmungen konnte nicht bestätigt werden. Gespeicherte Daten bleiben erhalten. Bitte den Gruppenzugriff prüfen."
        }
        if value.contains("network") || value.contains("offline") || value.contains("internet") {
            return "Der iCloud-Abgleich der Abstimmungen ist derzeit nicht erreichbar. Gespeicherte Daten bleiben erhalten. Bitte die Verbindung prüfen und erneut laden."
        }
        return "Die Abstimmungen konnten nicht vollständig mit iCloud abgeglichen werden. Gespeicherte Daten bleiben erhalten. Bitte erneut laden."
    }
}
