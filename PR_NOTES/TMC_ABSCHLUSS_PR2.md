# TMC-ABSCHLUSS 2/5 · Persönliche Reminder und Bewertungsentwürfe

Stand 13.12.2026 · Scheme und App-Target `filmfreaks`

Der bisherige Shell-Test gab die Quelle selbst als vollständig an und steuerte
den Reconciler direkt. Jetzt prüft der Prozessbesitzer den Quellenstand der
gemeinsamen Stores. Nur ein tatsächlich vom lokalen Client angenommener
Auftrag gelangt über `PushDeepLinkRouter.routeResponse` in die Test-Inbox.
Die Tests verwenden isolierte Sitzungen und injizierte Leser, Uhren und
Systemadapter. Der normale Start bleibt unverändert.

## Automatisierte Abnahme in Xcode · offen

| Suite | Erwartung |
|---|---|
| `ReminderJourneyOpeningTests` | Das Formular aktiviert die Wahl ausdrücklich. Vor Rückkehr des Add fehlt der Beleg. Auch ein gelisteter Auftrag mit verlorenem Add-Antwortsignal gewährt keinen Zugriff. Der Push prüft Mitglieder und Filmabend erneut. |
| `ReminderJourneyInvalidationTests` | Bei gleicher Systemkennung wird der alte Tap abgewiesen, der neu bestätigte Termin öffnet sich genau einmal. Nach Abschluss oder einem Gruppenwechsel A→B→A bleibt der alte Versuch gesperrt. |
| `ReminderRatingHandoffTests` | Ein zweiter Tap während des Schreibens öffnet kein zweites Ziel. Beide Modellfenster müssen ihre Sheetenden bestätigen. Der neue Dateileser sieht den letzten Text und dieselbe Revision. Nach Schreibfehler ist ein ausdrückliches Retry nötig. |
| `ReminderRatingIdentityTests` | Der Profilrundlauf während des Schreibens erhält die Originaleingabe nur unter der richtigen UUID. Der nächste reguläre Filmauftrag funktioniert. |
| `ReminderCalendarHandoffTests` | Ein lokaler Editor meldet Speichern oder Abbrechen. Nur Speichern erzeugt einen Historieneintrag. Der Tap wartet auch auf das äußere Detailende. |
| `AcceptanceReminderUITests` | Drei UI-Läufe für Doppeltap mit gesperrtem Write und erneutem Laden, Fehler mit Retry sowie frühen Tap mit Ladesperre, Splash und Quickstart. |

Zuerst diese Suites in `filmfreaksTests` und `filmfreaksUITests` ausführen.
Danach die vollständigen Testtargets einschließlich der PR-1-Abnahme und
`MovieNightPersonalReminderUITests` für beide Detailhosts und die Übersicht
ausführen. Debug und Release bauen und Warnungen vergleichen. Das Scheme
verweist auf `TMC-Deutsch.xctestplan`. Der Plan fehlt im gelieferten Archiv.
Für diesen Plan den bestehenden lokalen Stand verwenden.

Die UI nutzt je Fall eine eigene `TMC_APP_SHELL_UI_SESSION_ID`. Nur die
Neustarts desselben Falls verwenden sie erneut. Der Kaltstart erzwingt
gezielt einen noch offenen Quickstart in dieser Testsitzung. Der reguläre
Start mit gespeicherter Gruppenwahl ist separat über `AppLaunchSelectionUITests`
abgedeckt. Das Prüfprotokoll des Pakets trennt Hostprüfungen und native Läufe.

## Native Geräteabnahme · offen

Mit einem normalen Build ohne Fixtureargumente und einem eigenen Testclub
prüfen. Für jede Zustellung einen frischen zukünftigen Termin mit genügend
Vorlauf verwenden. Build, Gerät, Systemversion, Gruppe, Profil, Soll- und
Istzeit sowie das beobachtete Ziel je Lauf festhalten.

1. **Kalender** · Je einen festgelegten Abend aus Club und Kalender öffnen.
   Den EventKit-Dialog zuerst abbrechen und dann ausdrücklich speichern.
   Nur nach Speichern erwarten wir eine Kopie im gewählten Kalender und
   eine lokale Übernahmehistorie. Die Reminderwahl bleibt unverändert.
2. **Mitteilungen** · Auf einem Gerät mit noch offener Entscheidung den
   persönlichen Wunsch speichern. Erst die ausdrückliche Berechtigungsaktion
   darf den Systemdialog zeigen. Ablehnen, den erhaltenen Wunsch kontrollieren,
   über die angebotene Aktion in Einstellungen wechseln, Mitteilungen erlauben
   und zur App zurückkehren. Systemstatus und Übersicht erneut prüfen.
3. **Warmtap** · Bei laufender App im Bewertungseditor die letzte Zeile
   ergänzen. Den echten Hinweis antippen. Erst nach Ende aller betroffenen
   Sheets darf der richtige Abend einmal erscheinen. Den Editor erneut
   öffnen und den vollständigen Entwurf ohne abgegebene Bewertung prüfen.
4. **Coldtap** · Nach bestätigter Planung den Prozess vor der Zustellung
   beenden. Den Hinweis bei geschlossener App abwarten und direkt antippen.
   Lokalen Bestand, Splash, gegebenenfalls Quickstart und anschließend
   genau ein passendes Ziel prüfen. Separat ohne Tap vom Homescreen starten.
   Die letzte aktive Gruppe und das zugehörige Profil müssen erhalten sein.
5. **Veralteter Hinweis** · Auf dem zweiten Gerät den Termin verschieben
   oder abschließen. Nach bestätigter Aktualisierung darf ein noch sichtbarer
   alter Hinweis kein Detail öffnen. Bei einem anderen Profil darf die App
   das Profil nicht eigenmächtig wechseln.
6. **iPad** · Zwei echte Fenster mit unterschiedlichen offenen Entwürfen
   verwenden. Den Hinweis einmal antippen, beide Sheetenden und beide
   Entwürfe kontrollieren. Nur ein Fenster darf das Ziel übernehmen.
   Den Lauf mit einer geteilten Gruppe wiederholen.

Die lokale Annahme eines Mitteilungsauftrags garantiert keine Zustellung
durch iOS. Der Modelltest mit zwei Registrierungen belegt keinen iPad-Lauf.
