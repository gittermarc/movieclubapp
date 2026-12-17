# Empfehlungen PR05 · FIX01 · Suchdetail und isolierte Tests

## Auswertung der gelieferten Ergebnisse vom 17.12.2026

`unit` hat 2.495 Tests ohne Fehler oder Auslassung abgeschlossen.
Die Zeilen 11217 bis 11219 melden `Path not accessible` beim Schreiben
von `ff.currentUser.id.v1` in einer isolierten `completion-workflow`-Suite.
Zu diesem Zeitpunkt läuft
`MovieNightReminderDomainIsolationTests.confirmedPreferenceWritesAndPlanningDoNotMutateAnySharedDomainOrQueue`.
Auch dieser Test besteht. Das Log belegt weder eine Änderung der
produktiven Benutzerauswahl noch die Ursache auf Betriebssystemebene.
Beide Läufe behalten Deutsch als erste Sprache und dieselbe Sprachreihenfolge.

`suche` enthält zwölf bestandene und vier fehlgeschlagene Fälle. Das
UI-Protokoll verzeichnet null CFPreferences-Zugriffsfehler. Xcode konnte
beim Sammeln der Diagnose `simctl` nicht finden. Die vier Neustartmeldungen
liefern keinen zuordenbaren Absturzbericht. Die eigentlichen Testfehler
stehen unabhängig davon im Testbaum und im Buildlog.

| UI-Test | Befund im Buildlog |
|---|---|
| `MovieSearchRecommendationsUITests.testClosingAnUnfinishedTargetRejectsItsLateResultAndAnotherTargetCanBeEmpty` | Zeile 11599. Nach dem Tipp auf die Menüaktion fehlt bereits beim ersten Öffnen `search.detail.scroll`. Der Fall gelangt noch nicht zum Schließen. |
| `MovieSearchRecommendationsUITests.testTargetedDetailRevealsRecommendationsAndOrdinaryDetailStartsAtTheTop` | Zeile 13766. Dasselbe Ziel fehlt nach dem Tipp. Der automatische Sprung konnte deshalb noch nicht geprüft werden. |
| `MovieSearchRefinementUITests.testDirectBacklogUpdatesTheStillVisibleResultAndMenuCanMoveItToWatched` | Zeile 14296. Die Prüfungen für Backlog und Gesehen sind bereits durchlaufen. „Details & Trailer“ erreicht anschließend denselben fehlenden Scrollbereich. |
| `MovieSearchRecommendationsUITests.testNarrowMaximumTypeWrapsTheReasonAndKeepsActionsReachable` | Zeile 13100. Bei 320 Punkten Breite und maximaler Schrift bleiben zwischen y 634 und 791 nur 157 Punkte Höhe. Das gemessene Ziel ist etwa 268 × 113 Punkte groß. Mehrere Bewegungen um rund 399 Punkte überspringen es. Ab Geste elf fehlt sein Rahmen. |

Die drei direkt montierten Detailtests bestehen. Der genaue Bildschirminhalt
beim fehlenden Scrollbereich ist im Ergebnis-ZIP nicht enthalten. Eine
veraltete Zielabfrage beim Aufbau des Sheets ist deshalb eine Arbeitshypothese.

## Änderungen und Testzuordnung

- `MovieSearchDetailPresentation` ersetzt die im Sheet-Aufbau eingefangene
  State-Bindung als Quelle der Zielprüfung. `MovieSearchView`, Aktionen,
  Präsentation und Reset greifen auf denselben Besitzer zu. Die schwache
  Rückfrage prüft die jeweilige Öffnung. `MovieSearchDetailPresentationTests`
  überprüft unmittelbare Gültigkeit, Doppelöffnung, erneutes Öffnen desselben
  Films, Freigabe und lokale Metadaten in drei Fällen.
- `SearchResultRecommendationFocusTests` verwendet im vorhandenen Test mit
  angehaltener Antwort den echten Besitzer und öffnet denselben Film erneut.
  Ergebnisse des alten Auftrags und dessen Schreibaktionen bleiben gesperrt.
- `AppShellUITestSearch` liefert im gewöhnlichen Menü die lokalen
  Suchergebnisse als Detaildaten. Feste Uhr, leere lokale Zusatzantworten,
  kein Livezugriff. `AppShellUITestCase+SearchDetail` erfasst bei einem
  Fehler nur Statuskennzeichen für das exportierte Log. Screenshot und
  Elementbaum verbleiben im lokalen Ergebnisbündel.
- `MovieSearchRecommendationsUITests+Narrow` nutzt `SearchResultViewport`,
  misst nach jedem langsamen Zug neu und korrigiert die Richtung beim
  Verlust der Reihe. Es bleiben höchstens 18 Gesten je Ziel, die Mittelpunkt-
  und Bedienbarkeitsprüfung sowie alle Größen- und Überlappungsprüfungen.
  Der Detailtest scrollt weiterhin nicht selbst zum Vorschlagsabschnitt.
- `CompletionWorkflowFixture` ersetzt ausschließlich die zusätzliche
  Benachrichtigungsidentität durch einen Speicher je Fixture. Auch der
  zweite Store in `MovieNightPollStoreTests` teilt diese Instanz.
  `UserStore` behält den bisherigen Standardadapter. Der vierte neue
  Unit-Fall in `MovieNightReminderDomainIsolationTests` prüft Namen,
  UUID, Auswahlwechsel, Legacy-Rückgriff, Löschen und Rücklesen aus den
  gruppenbezogenen Defaults. Die Warnungserkennung bleibt aktiv.

## Nachlauf

Auf dem installierten PR05 die FIX01-Lieferung anwenden. Mit dem
vorhandenen `Tools/TMCSimulator/TEST.command` zuerst `unit` starten.
Bei unveränderter Testauswahl sind in Debug 2.499 bestandene Tests zu
erwarten. Bei einem weiteren CFPreferences-Fehler zuerst das Protokoll
prüfen. Danach `SUCHE.command` aus FIX01 mit demselben dedizierten
iOS-Simulator verwenden. Ziel sind alle 16 Tests einschließlich der vier
genannten Fälle. Für eine gesonderte Eingrenzung steht `--vier` bereit.
In beiden Beobachtungsdateien soll `languageOrderChanged` falsch und
`preferencesErrorLines` null sein. Auf realen Geräten keine Tests starten.

Alle nativen Ergebnisse dieses Dokuments beziehen sich auf die Lieferung
vor FIX01. Xcode-Build und Simulatorprüfung des Fixes sind offen.
