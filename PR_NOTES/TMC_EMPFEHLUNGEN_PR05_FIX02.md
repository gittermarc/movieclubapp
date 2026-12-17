# Empfehlungen PR05 · FIX02 · Menü am Ende der Clubkarte

## Befund am 17.12.2026 auf FIX01

Marc meldet `unit` erfolgreich. Der erste Lauf von `suche` blieb bereits
beim Start des Runners hängen. Nach dem Neustart stimmen `summary.json`,
`tests.json` und `xcodebuild.log` im Paket `TMC-UI-Ergebnis(20261217-163111).zip`
überein. 15 von 16 UI-Tests bestanden. Es gab keine Überspringung.
Der Simulator behielt die Sprachreihenfolge mit Deutsch an erster Stelle.
Die Beobachtung meldet null CFPreferences-Zugriffsfehler.

Die drei zuvor offenen Detailwege bestanden auf FIX01.

- `MovieSearchRecommendationsUITests.testTargetedDetailRevealsRecommendationsAndOrdinaryDetailStartsAtTheTop`
- `MovieSearchRecommendationsUITests.testClosingAnUnfinishedTargetRejectsItsLateResultAndAnotherTargetCanBeEmpty`
- `MovieSearchRefinementUITests.testDirectBacklogUpdatesTheStillVisibleResultAndMenuCanMoveItToWatched`

Der einzige Fehler betrifft
`MovieSearchRecommendationsUITests.testNarrowMaximumTypeWrapsTheReasonAndKeepsActionsReachable`.
Abwechslung, Detail, Grund, Belege und Backlog wurden erreicht. Das Menü
war vorhanden und 44 Punkte hoch. Bei maximaler Schrift reichte die
nutzbare Fläche von y 634 bis 791. Die letzten beiden Anläufe zeigen
folgende Werte aus dem Buildlog, gerundet auf zwei Nachkommastellen.

| Logzeilen | Oberkante davor | Unterkante davor | Oberkante danach |
|---|---:|---:|---:|
| 12690–12717 | 775,67 | 819,67 | 2422,00 |
| 13149–13176 | 774,00 | 818,00 | 2463,00 |

Zwischen diesen beiden Sprüngen rückte das Menü bei jedem der 16 Züge
um 103 Punkte nach oben. Zeile 13196 meldet die gescheiterte
Erreichbarkeitsprüfung in `MovieSearchRecommendationsUITests+Narrow.swift`,
damals Zeile 52. Die Messwerte belegen den Rücksprung. Ob SwiftUI beim
Einblenden der Folgereihe die Höhe neu schätzte oder die Scrollposition
neu ausrichtete, lässt sich aus dem Protokoll nicht ableiten.
Die separate Diagnose nennt eine Runnerneustartmeldung, keinen expliziten
App-Absturz und keinen zugeordneten Bericht. Die fehlende Verfügbarkeit
von `simctl` beim Sammeln der Diagnose steht erst in Zeile 15671.

## Änderungen und Rückfallprüfung

`MovieSearchIdleContentView` misst bei Bedienungshilfenschrift die
Überschrift und eine führende Clubreihe im äußeren Stapel. Damit bleibt
deren Höhe beim Übergang zur nächsten Reihe bekannt. Nur diese eine
Reihe bleibt zusätzlich montiert. Der Rest bleibt im `LazyVStack`.
Ohne führende Clubreihe und bei normalen Schriftstufen bleibt die
gesamte Discovery-Liste im `LazyVStack`. Laden, Filter, Aktionen, Anker,
Posteranforderungen und horizontale Scrollcontainer folgen denselben
Regeln. Es gibt keinen Sonderpfad für das Testgerät.

`MovieSearchRecommendationsUITests+Narrow` begrenzt nur den Zug für
ein angeschnittenes, höchstens halb so hohes Ziel wie die sichtbare
Fläche. Zum verdeckten Stück kommen acht Punkte Rand und die zehn Punkte
Anlauf der bestehenden Gestenhilfe. Auf ganze Punkte aufrunden, mindestens
24 Punkte ziehen und die bisher geplante Distanz nie überschreiten.
Beide Ränder werden unterstützt. Bei 28,67 verdeckten Punkten ergibt das
47 Punkte Zugweg. Die tatsächlich erzielte Bewegung wird neu gemessen.
`PR05-FIX02-Schmal-` protokolliert Zielrahmen, Fläche, geplanten und
ausgeführten Zugweg ohne Kartentexte.

`SearchResultViewport.canHit`, `isHittable`, Breiten-, Höhen-, Abstands-
und Aktivierungsprüfungen in `verifyNarrowCard`, 18 Gesten je Ziel und
alle Timeouts bleiben bestehen. Die Detailnavigation erhält keine
Scrollhilfe. Keine Änderungen an Testplan, Sprache oder Testdaten.

## Nachlauf am Mac

Nach `INSTALL.command` nur `SCHMAL.command` aus FIX02 starten. Der
Einzeltest prüft alle sechs Ziele im bisherigen lokalen Szenario auf
dem dedizierten iOS-Simulator. DataSafety aktiv lassen. Bei einem
Fehler `TMC-UI-Ergebnis.zip` aufheben. Optional prüft `--alle` alle
16 Suchfälle mit demselben Starter. Für eine zusätzliche Sichtkontrolle
in der isolierten Testumgebung am Übergang von Club zu Beliebt vor-
und zurückscrollen und die horizontale Position prüfen.
Xcode-Build und Simulatorergebnis für FIX02 stehen aus.
