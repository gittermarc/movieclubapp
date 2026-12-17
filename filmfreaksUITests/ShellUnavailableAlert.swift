import XCTest

/// The same system alert presents different navigation rejections. An unrelated
/// alert or a rating-run summary must not satisfy a rejected-action test.
@MainActor
struct ShellUnavailableAlert {
    enum Reason: String {
        case removedPushMovie = "Der Film ist in dieser Gruppe nicht mehr verfügbar. Hier findest du die Aktivitäten der Gruppe."
        case removedPushEvent = "Der Filmabend ist nicht mehr verfügbar. Hier findest du die Aktivitäten der Gruppe."
        case movieNight = "Dieser Filmabend ist im Club nicht mehr aktuell verfügbar. Öffne den Kalender für weitere Termine."
        case movie = "Dieser Film ist nicht mehr in eurer Gesehen-Sammlung verfügbar."
        case context = "Gruppe oder Profil wurde geändert. Bitte öffne die Aktion erneut im Club."
        case draft = "Dieser Entwurf wurde inzwischen geändert oder entfernt. Die Liste wurde aktualisiert. Bitte wähle den aktuellen Eintrag."
        case draftMovie = "Dieser Film ist nicht mehr in deiner aktuellen Gesehen-Sammlung verfügbar. Die Entwurfsliste wurde aktualisiert."
        case unknownGroup = "Die Gruppe dieser Mitteilung ist nicht mehr verfügbar. Öffne deine Gruppen und prüfe deinen Zugang."
        case deniedGroup = "Du hast derzeit keinen Zugriff auf die Gruppe dieser Mitteilung. Bitte prüfe deinen iCloud-Zugang und die Gruppeneinladung."
    }

    let dialog: XCUIElement

    init(in app: XCUIApplication) {
        dialog = app.alerts["Aktion nicht mehr verfügbar"]
    }

    func shows(_ reason: Reason) -> Bool {
        // A native alert can keep the SwiftUI message but drop its identifier.
        // Always verify the exact visible reason inside this specific alert.
        let tagged = dialog.staticTexts["shell.navigation.unavailable"]
        if tagged.exists { return tagged.label == reason.rawValue }
        return dialog.staticTexts.matching(NSPredicate(format: "label == %@", reason.rawValue)).count == 1
    }

    func mismatch(_ reason: Reason) -> String {
        let labels = dialog.staticTexts.allElementsBoundByIndex.map { $0.label }
        return "Erwartet „\(reason.rawValue)“. Im Hinweis gefunden \(labels)."
    }

    func acknowledge(file: StaticString = #filePath, line: UInt = #line) {
        let button = dialog.buttons["OK"]
        XCTAssertTrue(button.exists && button.isHittable, file: file, line: line)
        button.tap()
        XCTAssertTrue(dialog.waitForNonExistence(timeout: 5), file: file, line: line)
    }
}
