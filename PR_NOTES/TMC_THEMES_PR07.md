# TMC-THEMES · PR 07/12 · Entdecken, Suche und Empfehlungen

Stand 22.12.2026 · filmfreaks · iOS 26

[Darstellung](../Contracts/APPEARANCE_CONTRACT.md) · [Empfehlungen](../Contracts/MOVIE_RECOMMENDATIONS_CONTRACT.md) · [Qualität](../Contracts/QUALITY_CONTRACT.md) · [Isolation](../Contracts/RUNTIME_ISOLATION_CONTRACT.md) · [Refresh](../Contracts/APP_REFRESH_CONTRACT.md) · [Design](TMC_THEMES_DESIGN/TMC-Themes.pdf)

## Ausgangspunkt

Alle 2.978 Dateien des gelieferten Projektstands stimmten vor der Bearbeitung mit dem integrierten Stand aus PR 06 überein. Die Referenz zeigt Club, Filme und Darstellung. Entdecken übernimmt daraus die Farbrollen und den Kartenstil. Die PDF bleibt unverändert außerhalb der Targets.

## Was sich in der Suche ändert

- `AppShellDiscoverView` und `MovieSearchSheetView` führen weiterhin in dieselbe `MovieSearchView`. `MovieSearchAppearance` verwendet das vorhandene DisplaySettings-Objekt und das wirksame Schema auch in einer separat gehosteten Suche. Navigation und Suchmodell bleiben beim bisherigen Besitzer.
- Red Carpet legt die Treffer auf Bordeauxkarten mit feiner Zierkante. Drive-In zeigt sie direkt auf Creme mit Trennlinie. Auch nach einer manuellen Wahl gelten Cards und Plain. Fixierte Kopfzeile, native Leiste, Listen, Toast über der Tastatur, Verlauf, Sortierung, Scanner-Kandidaten und Platzhalter verwenden die gemeinsamen Rollen. Bei hohem Kontrast oder reduzierter Transparenz entfällt der Verlauf. Die Kamera und die Farbinformation der Poster bleiben erhalten.
- Regale zeigen Ladefortschritt, leere Ergebnisse, Teilstände und Fehler. Ein Haken und das Auswahlmerkmal kennzeichnen „Für euch“ bzw. „Für dich“. Die verfügbaren Gründe, die Abwechslung, Ausblenden, Rücknahme und erneute Versuche bleiben an die vorhandenen Aktionen gebunden.
- Ein Fehler der ersten Suchseite ersetzt die Leermeldung. Die Wiederholung prüft Sichtbarkeit, Kontext, Suchkennung und übermittelten Suchtext. Bei einem Fehler der Folgeseite bleiben die vorhandenen Treffer stehen. Das erneute Erscheinen der letzten Zeile startet dann keinen Versuch. Ein expliziter Versuch fordert dieselbe Seite an. `URLError.notConnectedToInternet` erhält einen eigenen Text. Andere Ursachen behalten die vorhandene Fehlerzuordnung.

## Warum der Beobachter geändert wurde

Bisher erreichten auch reine Darstellungsänderungen über `UserDefaults.didChangeNotification` das allgemeine `requestDiscovery`. Bei frischen Regalen konnte der Lader echte Abrufe bereits vermeiden. Der Weg dorthin erzeugte dennoch einen Task und konnte in `loadRows` die Kennungen wartender Aufträge ersetzen sowie die Projektion erneut prüfen.

`MovieSearchPreferenceObservation` merkt sich pro montierter Suche das letzte Ergebnis von `collection.discoveryPreferences(defaults:)`. Änderungen der Region, die allgemeine Defaults-Meldung und das Anbietersignal vergleichen dieselbe wirksame Region und dieselbe Anbietermenge. Nur ein Unterschied erreicht über diesen Weg den Lader. Start, Fokus, Rückkehr, Mitglied, Datenänderungen und manuelle Aktualisierung bleiben eigenständig.

`MovieSearchReadKey`, Eingaben für Ranking und Cache, Fristen, Feedbackregeln, Bildidentitäten, Profil- und Gruppenkontext bleiben unverändert. Kein neuer Store, kein Netzwerkdienst, keine Änderung an CloudKit, Produktivdaten, Scheme, Testplan oder Messwerkzeugen. Die vollständigen Detailziele und die gemeinsamen Zugehörigkeitsbadges folgen in PR 08.

## Prüfstand

| Bereich | Ergebnis |
|---|---|
| Ausgeführt | 48 Swift-Dateien syntaktisch mit Tree-sitter geprüft, Imports aller drei Targets abgeglichen. In den geänderten produktiven Ansichten blieben die bisherigen 32 Bedienkennungen, acht Scrollcontainer, drei Positionsbindungen, drei Sheets und die Task-Identität erhalten. Zwei Kennungen für Suchfehler und Wiederholung kommen hinzu. |
| Ausgeführt | Rechnerische Gegenprobe der vier sRGB-Varianten und 39.304 Kombinationen synthetischer Akzente. Die primären Entwurfspaare ergeben 13,49 zu 1 und 8,27 zu 1. Die Messung im aufgelösten SwiftUI-Kontext steht noch aus. |
| Bestanden | 98 Python-Tests der vier bestehenden Werkzeuge. Testauswahl gegen die Swift-Deklarationen und Varianten geprüft. 28 simulierte Starterfälle einschließlich unvollständiger Läufe, Auswertungsfehler und Sprachbeobachtung bestanden. |
| Bestanden | Installer mit Projektkopien, Prüfsummen, Sicherung, Wiederholung, abweichenden alten und neuen Zielen, unsicheren Pfaden, symbolischen Links und simuliertem Schreibfehler samt Rücknahme geprüft. |
| Fehlgeschlagen | Keine der hier ausführbaren Abschlussprüfungen. |
| Offen | Apple-Build, native Unit- und Hosttests, beide UI-Läufe, native Warnungen und Sichtkontrolle. Diese Umgebung enthält weder Xcode noch Apple-SDK. |

### Warnungen

Der letzte native PR-06-Lauf bestand 121 von 121 Methoden. Alle 86 damaligen Swift-Warnstellen und 97 Vergleichsstellen aus PR 05 lassen sich anhand der Quellzeilen zuordnen. In geänderten Dateien betreffen drei bereits bekannte Stellen `MovieFeedbackStatusView.swift`, `MovieSearchCardActionsView.swift` und `RecommendationLayoutTests.swift`. Neue Swift-Warnungen sind bis zum Xcode-Lauf offen. Der Starter trennt Warnstellen im Paket, außerhalb des Pakets und Abweichungen von beiden Vergleichsläufen. Eine bekannte Warnstelle kann deshalb weiterhin eine Prüfung anfordern.

## Native Reihenfolge

1. `PRUEFEN.command` mit Wahl 1 starten. 33 Suiten enthalten 168 Methoden mit 198 geplanten Ausführungen einschließlich Varianten. `MovieSearchThemeTests` prüft Farbpaarungen, Fehlzustände und den erneuten Abruf der zweiten Seite. `MovieSearchThemeHostingTests` prüft zwei gleichzeitig geöffnete Hosts, 320 und 768 pt, große Schrift, fehlende Plakate, Rücknahme und Bedienelemente. Die vorhandenen Persistenz-, Layout- und Feedbacktests laufen mit.
2. `MovieSearchThemeDiscoveryTests` verwendet die isolierten Defaults und gebundene lokale Quellen. Bei frischen Regalen prüft der Test für Club und Profil denselben Leseschlüssel, dieselben Anker und unveränderte Zähler für Aufträge, Abonnements, Projektionen und echte Aufrufe des Testclients. Die Gegenprobe erwartet fünf Starts für Erstabruf, Anbieterauswahl, Regionswechsel, direkten Anbietereintrag und erzwungene Aktualisierung.
3. Später Wahl 2 auf einem iPhone und Wahl 3 auf einem iPad im Vollbild ausführen. Je 21 UI-Methoden aus `MovieSearchThemeUITests`, `MovieSearchRefinementUITests`, `MovieSearchRecommendationsUITests`, `MovieSearchProgressUITests` und `MovieFeedbackUITests`. Die lokale Teststeuerung `-shell-ui-search-theme` schaltet im montierten Tab um. Sie vergleicht Suchtext, Fokus, Reihenfolge, Treffer, Seiten, Regale, Anker und gestartete lokale Abrufe. Kein Test stellt den Fokus oder die Position beim Wechsel künstlich wieder her.

Die fünf neuen UI-Fälle behalten bei vollständigem Durchlauf 14 Aufnahmen pro Gerät in `Tests.xcresult`. Die Namen beginnen mit `TMC-Themes-PR07-redCarpet-` bzw. `TMC-Themes-PR07-driveIn-` und enden auf `Suchfokus`, `Zweite-Seite`, `Club`, `Persoenlich`, `Regal-Fehler`, `Leer` oder `Suchfehler`. Manuell in Tab und Sheet die native Leiste, den Tastaturwechsel, Toast, Verlauf, Material, Plakate, VoiceOver und die Scanner-Kandidaten kontrollieren. Die Bilder entstehen erst im UI-Lauf.

## Commit

`feat(discover): theme search and recommendation surfaces without reloading results`
