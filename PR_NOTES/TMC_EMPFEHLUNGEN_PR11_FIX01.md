# Empfehlungen 11/11 · FIX01 · Scrollposition im Layouttest

18.12.2026 · `filmfreaks` · Debug · `TMC-Deutsch` · iPhone 17 Pro im iOS-Simulator 26.5

## Erster Lauf auf PR11

Die Unit-Zusammenfassung zählt 2.640 bestandene und 2 fehlgeschlagene
Methoden bei 0 übersprungenen. Xcode zählt die Parameter in der
Ergebnisdatenbank einzeln. Dort haben 3.212 von 3.215 Ausführungen
bestanden. Die drei Fehler betreffen ausschließlich `RecommendationLayoutTests`.
Der durchgehende Test `AcceptanceRecommendationJourneyTests.aReweightedHitKeepsItsStoreIdentityThroughTwoPollsTransferAndRating`
ist bestanden, einschließlich der Identität des Films bis zur Bewertung.

| Methode | Breite in Punkten | Beanstandete Rahmen |
| --- | ---: | ---: |
| `discoveryAndDetails(width:)` | 280 | 12 im Bibliotheksdetail und 4 im Suchdetail |
| `discoveryAndDetails(width:)` | 320 | 10 im Bibliotheksdetail |
| `feedbackAndSettings(width:)` | 280 | 2 in der Liste beim erneuten Einblenden |

Die 13 übrigen Breitenfälle bestanden, darunter alle vier in `library` und
alle vier in `nightPickers`. Sämtliche 28 Meldungen aus Testbaum, Buildlog
und Ergebnisdatenbank stammen aus derselben Begrenzungsprüfung. Alle
Rahmen ragten nur über den unteren Rand hinaus. Keine Meldung betraf die
Mindestfläche oder eine Überlappung. In der größten Schrift reichte die
letzte Aktion im Bibliotheksdetail bei 280 Punkten bis rund 7.409,49
Punkte, der Ausschnitt bis 5.200. Beim Einblenden fehlten sechs Punkte.
Das Suchdetail meldete vier Rahmen vor Erreichen des Sprungziels. Der
genaue Zeitpunkt des Sprungs ist aus dem Protokoll nicht ablesbar.

Die vier gezielten Tests in `MovieRecommendationJourneyUITests` und
`MovieFeedbackUITests` bestanden. Die UI-Diagnose zählt keine Neustarts,
Abstürze, Eventloop-Warnungen oder Diagnosefehler 72. Unit, UI und Messung
hatten jeweils Deutsch vor und nach dem Test, unveränderte Sprachreihenfolge
und null CFPreferences-Fehlerzeilen.

## Korrektur und Zuordnung

Ein stabiler Rahmen kann weit unter dem sichtbaren Bereich liegen.
`RecommendationLayout.measure` prüft jetzt zusätzlich die Messposition.
Die beiden stabilen Vergleiche, die Testhöhen von 2.000, 3.600 und 5.200
Punkten und die Frist von zehn Sekunden bleiben erhalten. Die
abschließende Funktion `RecommendationLayoutFrames.check` ist unverändert.
Sie prüft weiterhin Breite und Rand, mindestens 44 × 44 Punkte für alle
Aktionen sowie paarweise Überlappungen mit 0,5 Punkten Toleranz.

- `RecommendationLayout+Details` wartet beim Suchdetail allein auf den
  produktiven Sprung. Bleibt das Ziel außerhalb, schlägt der Test fehl.
  Beim Bibliotheksdetail darf der Test zum letzten Abschnitt scrollen.
- `RecommendationLayout+Feedback` nutzt denselben Weg für die
  Wiederherstellung in der Liste. Alle anderen Messungen behalten ihre
  Ausgangsposition.
- `RecommendationLayoutScroll` sucht nur im eigenen Testfenster nach
  einem vertikal scrollbaren Container. Der synchron gesetzte Versatz
  berücksichtigt den unteren Einzug und behält die horizontale Position.
  Erst eine nachfolgende Geometriemeldung kann die Sichtbarkeit bestätigen.
- `RecommendationLayoutScrollTests` ergänzt drei isolierte Regressionen
  für unveränderte alte Rahmen und den Posterversatz, das eigenständige
  Sprungziel sowie die um sechs Punkte angeschnittene oder fehlende Zeile.

Keine Änderung an Ansichten, Empfehlungslogik, Speicher, Messfällen,
Werkzeugen im Projekt, Signing, Testplan oder Simulatoreinstellungen.

## Messnachtrag zum ursprünglichen PR11

`PR11-Messwerte.zip` enthält eine gültige kurze Messung mit genau einer
Probe pro Zustand. Xcode 27.1 (27A9275), iOS 26.5, 402 × 874 Punkte,
Version 1 für Schema, Daten und Antworten. Der Testbestand umfasst
80 gesehene und 20 vorgemerkte Filme, sechs Mitglieder und zwölf sichtbare
Empfehlungen. Die Swift-Prüfsumme des Messstands stimmt mit PR11 vor FIX01
überein.

| Zustand | Veröffentlichung in der App | Bis zur bedienbaren Karte im UI-Test | Lokale Quellenabrufe | Rangberechnungen |
| --- | ---: | ---: | ---: | ---: |
| Leerer Cache | 24,26 ms | 2.594,30 ms | 3 | 1 |
| Dateicache nach Neustart | 16,51 ms | 2.409,49 ms | 0 | 1 |
| Unverändert im Arbeitsspeicher | 0,24 ms | 2.419,46 ms | 0 | 0 |

`openMS` reicht bis zur gültigen Veröffentlichung im App-Prozess.
`hittableMS` umfasst den Weg vom Tippen bis zur vom UI-Test festgestellten
Bedienbarkeit einschließlich Darstellung und Testaufwand. Die Differenz
lässt sich keiner einzelnen Ursache zuordnen. Der Dateicache und der
Arbeitsspeicher verzeichneten jeweils den erwarteten Treffer. Nach der
RAM-Probe wurden die Bewertungsänderung in 17,47 ms und das Ausblenden in
9,80 ms verarbeitet. Zwei lokale Rangberechnungen, keine weiteren
Quellenabrufe und ein nachgerückter Film entsprechen dem Szenario.

Die Messung verwendet ausschließlich lokale Quellen. Streuung, echte
Netzwerklatenz, größere Sammlungen und Nutzen für die Mitglieder lassen
sich aus diesen Einzelwerten nicht bestimmen. Die ursprüngliche
Abschluss-PR5-Messung bleibt separat erhalten.

## Nachlauf

1. FIX01 installieren. `Tools/TMCSimulator/TEST.command` im Projekt starten.
   Nur `unit` auf einem dedizierten iOS-Simulator mit DataSafety und lokalen
   Abhängigkeiten ausführen. Für den Vergleich möglichst dasselbe Modell
   und dieselbe iOS-Version verwenden.
2. Null Fehler und Auslassungen prüfen, insbesondere die 16 Breitenfälle
   und die drei neuen Tests. Bei einer Abweichung die erzeugten Dateien
   `summary.json`, `tests.json`, `observation.json` und `xcodebuild.log`
   zurückgeben. `Tests.xcresult` für Detailfragen lokal aufheben.
3. Der erfolgreiche UI-Lauf und die kurze Messreihe brauchen für diese
   Testkorrektur keine Wiederholung. Für eine spätere gezielte Wiederholung
   der UI-Auswahl liegt `PRUEFEN.command` mit den FIX01-Prüfsummen bei.
   Die gesamte Funktionssuite und die Messreihe `full` mit je fünf
   Durchläufen bei 100, 1.000 und 5.000 Filmen bleiben getrennt offen.
   Für die große Messung das gesonderte `PR11-Messwerte.zip` aufheben.
   Die manuelle Clubbewertung aus der [PR11-Notiz](TMC_EMPFEHLUNGEN_PR11.md)
   bleibt eigenständig.
