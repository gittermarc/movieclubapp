# TMC-KALENDER-PR 4/5

Persönliche Erinnerungen öffnen den aktuellen ursprünglichen Filmabend erst nach
Prüfung von tatsächlicher Requestkennung, aktivem Wunsch, dauerhaftem Addbeleg,
Choice, Schedulegeneration, Termin und Empfänger-UUID. Die bestehende Inbox mit
Fensterclaim, Startfreigabe, Ratingcheckpoint, echtem Sheetende und geprüftem
Gruppenrefresh bleibt der gesamte produktive Navigationsweg.

Eine falsch ausgewählte Person bekommt einen verständlichen Hinweis und den
Zugang zur bestehenden manuellen Gruppen-/Profilwahl. Erst Erneut öffnen startet
einen neuen Versuch. Namen sind reine Anzeige; ein fremdes Profil wird niemals
aus der Payload ausgewählt. Alte/doppelte/abgesagte/entfernte Ziele erhalten keine
neuen Rechte und keinen generischen Aktivitätsweg.

Die Reminderoberfläche bleibt PR 5. Ein hier neu gespeicherter Beleg bestätigt
einen tatsächlichen zurückgekehrten OS-Add, keine Zustellgarantie. Vor PR 4
ausstehende Erinnerungen ohne solchen Beleg werden nicht nachträglich autorisiert.

Native Abnahme im unveränderten Scheme filmfreaks:

- Bestehende PushDeepLinkTarget-, AppPushInbox-, AppPushNavigationCoordinator-,
  AppPushRefreshCompletion-/Recovery-, AppRefreshLivePushAdmission-,
  AppPushStoreRefreshIntegration-, GroupPushAdmissionLifetime-,
  AppWindowRatingHandoffs-, Startup- und Quickstarttests sowie sämtliche bisherigen
  Kalender-/Reminder-/Planungs-/Completionserien ausführen.
- Neue ReminderOpening-, MovieNightReminderIngress-, AppPushReminderAdmission-
  und AppPersonalReminderStartupTarget-Tests ausführen; danach vollständige
  Unit-/UI-Suite und Debug/Release.
- Gerät: echten warmen und kalten Erinnerungstap vor/nach Startup und Quickstart,
  falsches Profil gleichen Namens, manuelle Auswahl/Erneut öffnen, fremde aktuelle
  Gruppe, gehaltenes Ratingsheet sowie inzwischen abgesagten/verschobenen oder
  begonnenen Abend prüfen. Vordergrundtext muss Profil und Gruppe eindeutig nennen.
- Weder Öffnen noch Fehler dürfen Teilnahme, Sichtung, Abschluss oder neue
  Erinnerungswahl erzeugen. Vorhandene fünf Tabs und normale Activitypushs prüfen.

Ausgeführte nichtnative Prüfungen stehen in VALIDATION.md der Lieferung. Hier
wurde mangels Apple-Toolchain kein nativer Build oder Testlauf ausgeführt.

Committext:

    feat: verify personal movie night reminder taps through existing push flow
