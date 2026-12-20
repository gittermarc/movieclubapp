# TMC-RUECKBLICK-PR 09/09 · Den gesamten Rückblick prüfen und messen

20.12.2026 · filmfreaks · [Fachvertrag](../Contracts/YEAR_IN_REVIEW_CONTRACT.md) · [Abnahme](TMC_RUECKBLICK_PR09_ABNAHME.md) · [Praxis](TMC_RUECKBLICK_PR09_PRAXISCHECK.md)

## Eingebauter Stand

Der Abgleich mit PR08 umfasst 317 unveränderte Eingänge. Die Korrekturen an der Darstellung von Mittelwerten und der Erreichbarkeit des Statistikfilters aus PR03 sowie die Import-, PNG-, Lesefassungs- und Scrollkorrekturen aus PR07 sind enthalten. Die Release-Funktion bleibt unverändert. Im Abgleich ergab sich kein belegter fachlicher Fehler, der einen neuen Rechenweg oder eine Änderung des Datenmodells rechtfertigt.

## Ein Film im Jahreswechsel

`YearInReviewJourneyTests` verwendet eine eigene Instanz von `AcceptanceJourneyFixture`. Vorbilder sind der Empfehlungstest für den Bewertungsweg und `AcceptanceRatingPersistenceTests`. Die Termin- und Filmumfragen führen tatsächlich zum gewählten Backlogfilm. Die Abschlussoperation übernimmt dessen lokale UUID mit Endung 0093. Zwei frühere Filme aus 2023 und ein undatierter Kontrollfilm bleiben getrennt. Es gibt zwei gleichnamige Mitglieder. Der Beitrag gehört genau einem davon.

Die Tabelle ist von Hand für die eine ID gerechnet. UTC gilt für Sichtung, Stichtag und Datumswechsel. Die Clubspalte enthält Filme / Filme mit Beitrag / Beiträge / Zahlen / aktive Profile. Die persönliche Spalte enthält Filme mit eigenem Beitrag / Zahlen. Ein Strich beim Mittel bedeutet fehlende Zahlenbasis.

| Schritt | Angezeigtes Jahr | Club | Persönlich | Beide Mittel |
| --- | ---: | --- | --- | ---: |
| 1 · Film gewählt, noch im Backlog | 2026 | 0 / 0 / 0 / 0 / 0 | 0 / 0 | – |
| 2 · 31.12.2026 um 21 Uhr gesehen, um 23 Uhr abgeschlossen | 2026 | 1 / 0 / 0 / 0 / 0 | 0 / 0 | – |
| 3 · Entwurf vor Navigation gesichert, Clubkarte kontrolliert | 2026 | 1 / 0 / 0 / 0 / 0 | 0 / 0 | – |
| 4 · Erster Neustart am 02.01.2027, Entwurf wieder vorhanden | 2026 | 1 / 0 / 0 / 0 / 0 | 0 / 0 | – |
| 5 · 12 Uhr, „Speichern & weiter“ mit Text, Anschlusseditor erreicht | 2026 | 1 / 1 / 1 / 0 / 1 | 1 / 0 | – |
| 6 · 12:01 Uhr, Fazit 8 lokal gespeichert, persönliche Karte kontrolliert | 2026 | 1 / 1 / 1 / 1 / 1 | 1 / 1 | 8 |
| 7 · Zweiter Neustart, dieselbe ausstehende Bewertung | 2026 | 1 / 1 / 1 / 1 / 1 | 1 / 1 | 8 |
| 8 · 12:02 Uhr, Löschung lokal angenommen | 2026 | 1 / 0 / 0 / 0 / 0 | 0 / 0 | – |
| 9 · Dritter Neustart, Journal verdeckt die gespeicherte 8 | 2026 | 1 / 0 / 0 / 0 / 0 | 0 / 0 | – |
| 10 · Sichtung auf 01.01.2027 um 00.15 Uhr korrigiert | 2027 | 1 / 0 / 0 / 0 / 0 | 0 / 0 | – |
| 11 · Vierter Neustart, Löschung bleibt offen, Clubkarte kontrolliert | 2027 | 1 / 0 / 0 / 0 / 0 | 0 / 0 | – |

Ab Schritt 4 bleibt das gerade begonnene Jahr bis zur Korrektur leer. Der Vergleich bis 2. Januar des Vorjahrs enthält den Dezemberfilm nie. Mit der Korrektur entfällt 2026 in der Jahreswahl. Der Film erhält einen neuen Änderungstoken. Die Abendbestätigung und die ausstehende Löschung bleiben erhalten. Ein einzelnes Fazit trägt keinen Club-Filmsieg und erlaubt keine Weitergabe von Titel oder Mittel.

`MovieNightRatingRoute`, `MovieRatingFlowSession`, `RatingDraftStore`, `MovieRatingContinuationModel` und `AppRatingHandoffCoordinator` bilden den Weg bis zur nächsten Bewertung. Die vier Neustarts rekonstruieren die Stores aus demselben lokalen Testbestand mit neuer Aktivierung. `MovieDetailPersonalInfoEditor` führt die Korrektur aus. Eine eingefrorene Rückblickuhr bestimmt die Zeitfenster. Der Test hängt nicht vom Wandzeitstempel des Editors ab.

`YearInReviewJourneyState` erfasst vor jedem Öffnen Zustandswerte, lokale Dateien, die isolierte Defaults-Domäne und ausstehende Vorgänge. Verglichen wird nach der Club- und persönlichen Auswertung, bei den drei Karten zusätzlich nach Auswahl, Rasterung und lokaler Lieferung sowie jeweils nach dem Schließen. Die Fehlerdiagnose benennt das Feld. Das Prüfen der lokalen Dateien gehört allein zum Test. Die Rückblickquelle liest weiter ausschließlich den veröffentlichten Stand.

## Navigation und Darstellung

Der neue Shelltest benutzt die PR01-Historie. Über Club erscheinen fünf Filme, für 2025 einschließlich Dezember vier. Nach Rückkehr zu 2026 hat Profil A vier Filme und die drei Zahlen 8, 6 und 9. 23/3 ergibt angezeigt 7,667. Bis Ende September 2025 sind es drei Filme mit 21/3. Die Differenz beträgt gerundet +0,667. Die persönliche Karte ergänzt ausdrücklich das eigene Mittel. Der neue Einstieg über Statistik beginnt im Club mit 69/8 und einer frischen Auswahl. Beide Textfassungen werden vollständig verglichen. Das Signal „PNG lokal geprüft“ setzt den Vergleich der gelieferten Bytes mit der aktuellen Vorschau voraus.

Die Unterbrechungstests halten Rendering, Datenlesen und Bewertungsübergabe gezielt an. Sie prüfen veraltete Aufträge nach gleichnamigem Profilwechsel, A → B → A und einen zurückgehaltenen Clubeinstieg neben einer fremden Vorschau. Die vorhandenen Fenster- und Handofftests bleiben Teil der Auswahl.

`YearInReviewHostingWindow`, `YearInReviewHostingFrames` und `YearInReviewHostingScroll` prüfen 18 Zustände bei 280, 320, 768 und 1.024 Punkten Breite und 760 Punkten Höhe. Je Breite werden Standardschrift und accessibility5, Hell und Dunkel, normaler und erhöhter Kontrast sowie beide Bewegungseinstellungen vollständig gekreuzt. Das ergibt 1.152 geplante Hostings in zwölf parametrierten Ausführungen. Der Test wartet auf stabile Geometrie, kontrolliert Ränder, Überschneidungen, 44-Punkte-Aktionen und das Bildformat. Nach dem Scrollen müssen neue Rahmen die Erreichbarkeit belegen. Bei mehrseitigen Texten werden beide Enden geprüft. Der Messhintergrund arbeitet nur im Debug-Simulator mit injiziertem Empfänger.

## Getrennte Messung und Status

`YearReviewMeasurementCommand` und `YearReviewMeasurementRequest` prüfen die Aufrufgrenzen. `YearReviewMeasurementRoot` und `YearReviewMeasurementSession` führen von Vorbereitung über Messung zur eigenen Bereinigung. `YearReviewMeasurementRun` benutzt die produktive Öffnung und den echten Datumseditor. `YearReviewMeasurementMeter` umschließt die lokale Arbeit. `YearReviewMeasurementSources` zählt zusätzlich angeforderte Quellen. Die temporäre Methode `YearReviewPerformanceUITests/testYearReviewMeasurement` prüft die Ansicht und liefert getrennte Bedienzeiten. [Aufruf, Sollzahlen und Messgrenzen](../Tools/TMCYearInReview/README.md).

Statisch geprüft sind Quellstand und Integration der Werkzeugwege. Nativ offen bleiben Debug-Build und Compilerbefund, Unit einschließlich Hosting, beide UI-Gruppen, Messprobe, Messreihe und der einmalige Gesamtlauf. Manuelle Nachweise stehen im Praxischeck. Es liegen keine neuen App-Zeiten vor.
