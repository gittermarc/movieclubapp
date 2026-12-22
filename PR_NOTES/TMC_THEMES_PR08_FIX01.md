# TMC-THEMES · PR 08/12 · FIX01

22.12.2026 · [PR 08](TMC_THEMES_PR08.md) · [Gestaltung](../Contracts/APPEARANCE_CONTRACT.md) · [Testisolation](../Contracts/RUNTIME_ISOLATION_CONTRACT.md) · [Abnahme](../SERIES_ACCEPTANCE.md)

## Befund am gelieferten Stand

Der Swift-Prüfwert des iPhone-17-Pro-Laufs mit iOS 26.5 stimmt mit der Ausgangskopie überein. Im seriellen Plan TMC-Deutsch liefen 123 Methoden. 121 bestanden, zwei scheiterten, keine wurde übersprungen. Der Build gelang. Die 71 Swift-Warnstellen waren aus PR 07 und PR 06 bekannt. Xcode meldete zusätzlich einmal Fehler 72 beim Sammeln der Simulatordiagnose. Es gab keinen Absturz und keinen Neustart des Testrunners.

`filmAndSearchKeepTheSameArtworkAndMetadataRequests` und `failedPosterWithoutBackdropDoesNotRetryOnThemeChange` erreichten in einem ihrer Durchgänge jeweils die Zehn-Sekunden-Grenze im ersten `dataSafetyEventually`. Zu diesem Zeitpunkt hatte der betroffene Durchgang noch keinen Presetwechsel ausgeführt. Die ursprüngliche Bedingung fasste Palette, Bildabschlüsse, Metadaten und Anbieter zusammen. Das Protokoll trennt weder diese Teilbedingungen noch die beiden Filmziele. Es belegt keinen zusätzlichen Abruf beim Themewechsel.

## Filmkopf und Tests

`CachedAsyncImage` hängt Ladeauftrag und Abbruch an den Inhalt der aktuellen Phase. Beim Hintergrund gab es erst im Erfolgsfall eine Bildansicht. Damit konnte in der anfänglich leeren Phase die Ansicht für den Auftrag fehlen. Dieser Codepfad ist eine plausible Ursache beider Timeouts. FIX01 hält die Ansicht für Poster und Hintergrund über alle Phasen mit einer transparenten, gleich großen Fläche stabil. Bilddarstellung und Platzhalter liegen darüber. Die vorhandenen URL-Schlüssel, der Cache und die Abbruchlogik bleiben erhalten.

- Beide bisherigen Tests laufen mit eigenen Argumenten für Sammlung und Suche. Ein Fehler im ersten Ziel verhindert den zweiten Fall nicht mehr. Die isolierte Filmvorbereitung schreibt den Testfilm in einer Zuweisung und prüft das Ergebnis.
- Die Tests warten getrennt auf Oberfläche, Metadaten, Anbieter, Bildstart und Abschluss. Sie prüfen den vollständigen Auftrag einschließlich Zielgröße, Skalierung und Identität. Das Poster mit w500 und seine Hintergrundvariante mit w342 tragen denselben Dateinamen. Diese beiden Varianten sind nicht austauschbar. Bei einem vorhandenen Backdrop zählt nur w1280 für den fertigen Hintergrund.
- Drei zusätzliche Tests montieren nur den Hintergrund. Sie prüfen den erfolgreichen Abruf mit Vorrang des Backdrops, den fehlgeschlagenen Abruf des Ersatzbilds und den Fall ohne beide URLs. Ein Stilwechsel darf bei identischem Bildschlüssel keinen neuen Versuch auslösen.
- In den beiden vollständigen Zielen gelten die bisherigen Prüfungen für Metadaten, Anbieter, Bildstarts, akzeptierte Schlüssel, Filmrevision, Journal, unbekanntes Sichtungsdatum und Transport weiter. Hinzu kommen Ladeereignisse, die Identität des montierten Inhalts und die UIKit-Übergänge. Zwei aufeinanderfolgende Layoutprüfungen bestätigen den Stil. Die Wartefrist der einzelnen Prüfung bleibt unverändert. Kein Test ruft den Lader stellvertretend auf.

## Vier Meldungen von UIKit

Alle vier Meldungen zu unausgeglichenen Ansichtsübergängen betrafen HostingController. Sie stehen nach den beiden Timeouts im Protokoll. Die Zuordnung folgt dem jeweils vorangehenden Testmarker. Sie liefert keine eindeutige Controller-Identität.

| Logzeile | Vorheriger Testmarker | Betroffene Testhilfe |
|---|---|---|
| 8943 | `MovieSearchThemeHostingTests/shelfReasonsAndFeedbackTargetsRemainReachable` | `RecommendationLayout.measure` |
| 9035 und 9036 | `PosterConsumerSizingTests/gridKeepsNaturalHeightAndUsesNewSizeDuringResizeAndReturn` | `PosterConsumerTestHost` |
| 9054 | `RecommendationLayoutTests/discoveryAndDetails` | `RecommendationLayout.measure` |

Die beiden Testhilfen konnten ihr Fenster nach den ersten brauchbaren Bild- oder Geometriedaten schließen, bevor UIKit den Auftritt beendet hatte. `SettledHostingWindow` verwendet eine vorhandene Szene, übernimmt keinen Tastaturfokus und wartet auf `viewDidAppear` und die tatsächliche Fensterbindung. Die bisherigen Maße, Inhalte und Messregeln bleiben bestehen. Die Detailtests verwenden denselben Helfer. Die App-Navigation bleibt unverändert.

## Prüfstand

| Bereich | Ergebnis |
|---|---|
| Ausgangsstand | Swift-Prüfwert und Methodenliste mit dem Ergebnis-ZIP abgeglichen. Diagnoseauszug gelesen. |
| Quellprüfung | Sieben Swift-Dateien syntaktisch mit Tree-sitter geprüft. Importregeln aller drei Targets und Methodenauswahl abgeglichen. Eine produktive Swift-Datei und sechs Testdateien geändert oder ergänzt. |
| Lokale Werkzeuge | 98 Python-Tests und 29 simulierte Starterfälle bestanden. Echte Fehlerfundstellen sowie nachgestellte UIKit-Marker und Diagnosecodes zur Auswertung geprüft. |
| Installation | Vorprüfung, Sicherung, Installation, zweite Ausführung, Konflikte, Pfadschutz und Rücknahme bei simuliertem Schreibfehler auf Wegwerfkopien geprüft. |
| Warnungen | Zwei alte Quellstellen in `PosterConsumerTestHost.swift` und `RecommendationLayoutTests.swift` betreffen entfallene Fensterkonstruktoren. 69 von 71 bisherigen Stellen sind im neuen Quelltext wiederzufinden. Das ist keine neue Compilerzählung. |
| Fehlgeschlagen | Die zwei oben genannten Tests vor FIX01. Keine fehlgeschlagene lokale Abschlussprüfung des Fixes. |
| Offen | Xcode-Build, Swift-Typprüfung, native Unit- und Hosttests, neue Warnungen und tatsächlicher Wegfall der vier UIKit-Hinweise. UI und Sichtkontrolle bleiben vertagt. Hier fehlen Xcode und Apple-SDK. |

## Nachprüfung auf dem Mac

Mit `PRUEFEN.command` aus FIX01 zuerst Wahl 1 im selben iPhone-Simulator verwenden. Geplant sind 126 Methoden in 35 Suiten, mit Argumentvarianten 152 Ausführungen. Die beiden UI-Auswahlen bleiben bei je 18 Methoden. Der Starter prüft das vorhandene Schema und den seriellen Plan. Die Simulatorsprache bleibt unverändert.

Das Ergebnis-ZIP enthält bei erkannten Problemen zusätzlich `testIssues`, `detailReasons` und `UIKitContext`. Die Auswertung übernimmt ausgewählte Kennungen, bekannte Dateinamen, Zeilennummern und definierte Diagnosecodes. Vollständige Protokolle und Bildanhänge bleiben auf dem Mac. Für den Warnvergleich dienen die nativen Läufe von PR 08, PR 07 und PR 06.

## Commit

`fix(details): stabilize hero image loading and wait for hosted views to appear`
