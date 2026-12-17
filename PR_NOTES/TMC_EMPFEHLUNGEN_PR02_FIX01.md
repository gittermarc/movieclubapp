# TMC-Empfehlungen · PR 02 · FIX01 · 14.12.2026

## Befund am gelieferten Stand PR02

Der Suchlauf auf dem iPhone-17-Pro-Simulator mit iOS 26.5 meldet sieben
Erfolge und einen Fehler. In `MovieSearchRefinementUITests` scheiterte
`testLargeTextWrapsHeaderAndKeepsCompleteLongTitleAndActionsReachable`.
Der Test erreichte den langen Titel. Für `search.result.910010.backlog`
lieferte XCTest anfangs zweimal eine Elementabfrage mit anschließendem
Rahmenzugriff. Nach zwei Aufwärtsgesten blieben zehn weitere Gesten in
derselben Richtung erfolglos. `AppShellUITestCase+Scrolling.swift` meldete
in Zeile 54 das fehlende Ziel. Der Test kam weder zur Höhenprüfung noch zum Tap.

Der generische Helfer hatte seine Bewegungsfläche aus dem Fenster ermittelt.
Der feste Suchkopf und die wirkliche Trefferliste gingen bei diesem Aufruf
nicht in die Rechnung ein. Ein Überscrollen der ersten LazyVStack-Karte
passt zum Protokoll. Die genauen Rahmen der Karte fehlen im alten Export.
Der separate Test des direkten Hinzufügens und des Wechsels zu „Gesehen“
bestand ebenso wie der Test des Hinzufügens aus einer Discovery-Reihe.

## Geänderte Typen und Nachweise

| Änderung | Test oder Kontrolle |
|---|---|
| `AppShellUITestContent`, privates `AppShellUITestSearchPanel` | Die isolierte Such-Fixture verwendet die kompakte Statuszeile nur mit zusätzlichem Startargument. Bestehende Bereitschafts- und Tabprüfung bleiben aktiv. |
| `MovieSearchRefinementUITests` mit `revealFirstSearchResult` | Fester Suchkopf, Stapelung von Zahl und Sortierung, langer Titel, aktiver Button, mindestens 44 Punkte Höhe, Tap und „Im Backlog“. Unverändert höchstens zwölf Gesten je Ziel und fünf Sekunden für die Rückmeldung. |
| `SearchResultViewport` | Vor jeder Geste neu messen. Die Mitte und ein ausreichender Ausschnitt müssen erreichbar sein. Bei verschwundenem Ziel Richtung korrigieren. Bei Fehlschlag liegen Screenshot und Elementbaum lokal im Ergebnisbundle. |
| `ShellViewportGestureTests` | `testLazyRowsUseOverlappingPagesAndReverseAtSuccessor` prüft zusätzlich Verlust nach zwei Gesten, fehlende und leere Rahmen sowie Orientierung an Folgetreffer und Sortierung. `testOffsetWindowClipsListAndReversalShortensDrag` prüft zusätzlich festen Suchkopf, Tastatur, 44-Punkte-Grenze, überhohen Titel und verkürzte Gegenbewegung. Die Rahmen sind synthetisch. |
| `MovieDiscoveryProgressTestSource`, `MovieDiscoveryProgressTestSupport` | Die zwei Warnstellen aus dem Buildlog betreffen die schwache Referenz im Abbruchpfad und das feste Datum. `MovieSearchViewModelProgressTests`, `MovieSearchViewModelProgressRaceTests`, `MovieSearchViewModelPartialTests` und `MovieDiscoveryServiceProgressTests` erneut prüfen. |

## Abnahme auf dem Mac

1. Mit `PR02-UI.command` aus dem separaten UI-Nachlauf `suche` auf einem dedizierten iOS-Simulator starten. DataSafety und lokale Testdaten beibehalten. Erwartet werden zwei erfolgreiche `MovieSearchProgressUITests` und sechs erfolgreiche `MovieSearchRefinementUITests`, keine Auslassung, unveränderte Sprachreihenfolge und null CFPreferences-Zugriffsfehler.
2. Danach mit demselben Starter `alle-ui` ausführen. Die 254 Methoden umfassen auch die Geometrieprüfungen. Gerätespezifische Auslassungen bleiben einzeln offen.
3. Die `observation.json` des früheren separaten Unit-Laufs mit dem Befund aus `full` abgleichen. Nach Klärung der Schreibfehler die betroffenen Unit-Suiten mit `Tools/TMCSimulator/TEST.command` im Modus `unit` und anschließend den kombinierten Lauf `full` auf dem isolierten Simulator wiederholen. Die beiden Swift-Warnstellen im frischen Buildlog kontrollieren.

Bei Fehlern Terminaltext und das neue `TMC-UI-Ergebnis.zip` prüfen und weitergeben.
Die Zeilen mit `TMC-PR02-FIX01` zeigen die gemessene Fläche und den Zielrahmen.
Bei Abbruch vor dem Teststart genügen zunächst Terminaltext, Simulator und
Xcode-Version. Keine produktiven Einstellungen oder Benutzerdaten beilegen.

Ohne Apple-Toolchain bleiben Kompilierung, Warnungsfreiheit an diesen beiden
Stellen und die echten Simulatorläufe offen. Am produktiven Discovery-,
Such-, Backlog- und Navigationsverhalten ändert dieses Paket nichts.
