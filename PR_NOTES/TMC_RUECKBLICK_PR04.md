# TMC-RUECKBLICK-PR 04/09 · Mein Jahr

19.12.2026 · App, Target und Scheme `filmfreaks` · [Regeln Version 1](../Contracts/YEAR_IN_REVIEW_CONTRACT.md)

## Eingangsstand und Umfang

PR01 liefert den aktivierungsgebundenen Jahresindex, PR02 Clubwerte und
Genrezählung, PR03 das fensterlokale Ziel im Statistikpfad. Die Abnahme von
PR03 einschließlich FIX01 und FIX02 steht in [SERIES_ACCEPTANCE](../SERIES_ACCEPTANCE.md).
Zahlendarstellung, Korrektur der Ortsauswahl „Kino“, Dashboard, bestehende
Tab- und Split-Identitäten sowie die Empfehlungsauswertung bleiben erhalten.
Die synchronisierten Ordner nehmen die neuen Swift-Dateien auf.

„Mein Jahr“ ist eine zweite Perspektive im selben Ziel. Bei jedem Öffnen
gilt zunächst die Clubansicht. Der Rückblick hat keine eigene Profilwahl.
Kein Netzwerk, keine persistenten Jahresdaten und keine Rückschreibungen
in Filme, Mitgliederauswahl, Filter, Bewertungen, Journal oder Entwürfe.
Der Blick auf andere Noten im selben Jahr gehört zu PR04. Der Vergleich
zweier Jahre, Karten, Bildaufbereitung und Freigabe bleiben späteren PRs
vorbehalten.

## Produktive Anschlüsse

| Aufgabe | Umsetzung |
| --- | --- |
| Auswahl | `UserStore+Selection` publiziert das gewählte Profil. Wie im Suchkontext prüft `MovieSearchProfileGuard` die ausgewählte ID und ihre Eindeutigkeit. `ContentPersonalRatingContext` und `MovieSearchDiscoveryReader` bleiben unverändert. Kein Name und keine Benachrichtigungsidentität als Ersatz |
| Kontext | `YearInReviewObservation` beobachtet mit dem Guard Profil, Kader und Aktivierungen. `YearInReviewModel` trennt die Generation der Clubberechnung von persönlichen Aufträgen und Bedienaktionen. Ein echter Profilwechsel kann keinen älteren Auftrag wieder zulassen |
| Neubau | `YearInReviewSource` verwendet die PR01-Lesebedingungen und den vollständigen `MovieTasteReviewerIndex`. Eine Änderung auch eines anderen Mitglieds kann die eindeutige Zuweisung eines Altbeitrags aufheben. In diesem Fall werden Index und Belege erneuert |
| Persönlicher Auftrag | `YearInReviewWork` und `YearInReviewPersonalJob` verarbeiten unveränderliche Kopien mit Abbruchprüfungen außerhalb des MainActors. Eine reine Profil- oder Perspektivänderung braucht weder einen neuen Index noch neue Clubzahlen. `YearInReviewDirectory` bezieht die Anzeigenamen aus dem aktuellen Kader. `YearInReviewPersonalSnapshot` enthält nur benötigte Titel und eindeutige Vergleichsnamen |
| Zahlen | `YearInReviewPersonalCalculator` nutzt die Mitglieds- und Monatsmengen des Index. `YearInReviewPersonalScores` sammelt auf den eigenen Filmen Noten, Differenzen und Abstände zu einzelnen Mitgliedern. `YearInReviewPersonalPeak` begrenzt Belege. `YearInReviewPersonalRules` und `YearInReviewPersonalReport` benennen Version, Nenner, Zeitbereich und Herkunft |
| Häufigkeit | `YearInReviewGenreCounter` bleibt der PR02-Zähler. `YearInReviewFilm` bereinigt lokal verknüpfte Credits. `YearInReviewPeopleCounter` zählt Regie und Besetzung jeweils vollständig. Die für Empfehlungen begrenzte Besetzung aus `MovieTasteFeature.extract` wäre hier unvollständig |
| Bedienung | `YearInReviewDestination` bindet die Perspektive an den Navigationstitel. `YearInReviewContentView`, `YearInReviewPageView` und `YearInReviewSummaryView` teilen sich Datum und Jahr. `YearInReviewPerspectiveView` bietet mindestens 44 Punkte hohe Schaltflächen, sichtbare Auswahl und VoiceOver-Status. `YearInReviewPersonalView`, `YearInReviewPersonalComparisonView` und `YearInReviewPersonalCreditsView` verwenden `YearInReviewPersonalText` und das bestehende deutsche Zahlenformat |

## Handrechnung aus der gemeinsamen Historie

Stichtag 30.09.2026 um 12 Uhr UTC. Die Clubbasis bleibt bei fünf Filmen,
zehn Beiträgen und acht Zahlen. Für A gilt der folgende Rechenweg.

| Film | Eigener Beitrag | Andere Zahlen | A minus Mittel der anderen |
| --- | --- | --- | --- |
| Brücke | 8 | B hat 10 aus zwei Kriterien. C hat nur Text | −2 |
| Hafen | 6 | B hat 8 und C hat 10. Das Mittel ist 9 | −3 |
| Flut | 9 | 9 und 9 | 0 |
| Nebel | Der neuere Text verdrängt die 9 | keine | entfällt |
| Licht | keiner | keine | außerhalb der persönlichen Menge |

Vier Filme mit Beitrag, drei Zahlen, Mittel `23 / 3`, Anzeige 7,667.
März führt mit drei Filmen. Flut erreicht 9. Die größte Abweichung hat
Hafen mit drei Punkten nach unten. A und B haben einen mittleren Abstand
von `(2 + 2 + 0) / 3`, angezeigt als 1,333. A und C teilen zwei Zahlenfilme.
Thriller führt bei drei Filmen, vier von vier haben bekannte Genres.

Für B ergibt sich `27 / 3 = 9` mit Brücke als höchster Wertung. C hat drei
Beiträge einschließlich Text zu Brücke und `19 / 2 = 9,5`. Im abgeschlossenen
Jahr 2025 hat A einschließlich Dezember `26 / 4 = 6,5` und C keinen Beitrag.
Im Schwellwerttest ergeben `7/3 + 1/3 + 1/3 + 2 + 2` exakt sieben Punkte
auf fünf Filmen. Die PR02-Toleranz bewahrt den Grenzwert 1,4.

## Testzuordnung

| Suite in `filmfreaksTests` | Beleg |
| --- | --- |
| `YearInReviewPersonalCalculatorTests` | A, B, C, Vorjahresfenster, Abbruch |
| `YearInReviewPersonalOwnershipTests` | Fehlende und mehrdeutige IDs, Altname, Text und Einzelwert, ausgeschlossene Filme |
| `YearInReviewPersonalComparisonTests` | Individuelle Zahlen, eigene Note aus dem Bezug entfernt, Nullabstand, inklusive Schwelle, späterer Text, besseres Fremdpaar und Namensgleichheit |
| `YearInReviewPersonalRankingTests` | Echte Gleichstände und Reihenfolge, mehr als drei Belege, Abstände und Toleranz |
| `YearInReviewPersonalCreditTests` | Identität und Namensvarianten, beide Rollen, Besetzung nach Platz fünf, Duplikate, Platzhalter und Abdeckung |
| `YearInReviewProfileSelectionTests` | Kein Namensersatz, Kaderänderungen, Profilwechsel ohne neue Indizierung oder Clubberechnung |
| `YearInReviewProfileRaceTests` | Kontrolliert verspätete Ergebnisse bei Erstauswertung, Profil- und Gruppenwechsel, Entfernung und vorübergehend doppelter ID |
| `YearInReviewProfileWindowTests` | Zwei offene Jahre mit gemeinsamem Profil, entzogene Leserechte, Schließen bei laufender Arbeit |
| `YearInReviewProfileLayoutTests` | Schmale und breite Darstellung bis Accessibility 5, lange Namen, Leerzustände und deutsche Zahlen |

Die 36 neuen Methoden ergänzen 116 gezielte bestehende Methoden.
`UNIT_AUSWAHL.txt` enthält alle PR03-Kennungen sowie die Regressionen aus
`MovieTasteOwnershipTests`, `MoviePersonalRecommendationsTests`,
`MovieSearchRecommendationIsolationTests`, `StatsNumericInsightRegressionTests`
und `StatsLiveInputGateTests` ohne Doppelnennung.

Die isolierte `AppShellUITestYearInReviewControls`-Fixture veröffentlicht
Auswahl und Umbenennung am lokalen UserStore. Die drei Methoden von
`YearInReviewPersonalUITests` bedienen echte Schaltflächen und prüfen
Titel, Zahlen, unveränderte Jahreswahl und das Verschwinden alter Angaben.
Die vier bisherigen `YearInReviewUITests` teilen ihre Hilfsmethoden über
`YearInReviewUIFlow`. Assertions und Zeitgrenzen sind erhalten.
`AppShellRetainedStateUITests` läuft zusätzlich auf dem iPhone.

## Getrennte Nachweise

Die Linux-Prüfungen betreffen Quellstruktur, Werkzeuge, Installationsschutz
und Paket. Das Prüfprotokoll der Lieferung nennt ihre Ergebnisse. Native
Prüfungen sind offen. Auf dem Mac sind der Debug-Build mit Warnungsprüfung,
der isolierte Unit-Lauf mit 2.753 Methoden und 152 gezielten Kennungen,
die iPhone-Auswahl mit zehn und die iPad-Auswahl mit sieben Methoden
sowie die Sicht- und VoiceOver-Prüfung jeweils separat abzunehmen.
DataSafety, lokale Abhängigkeiten und `TMC-Deutsch` beibehalten.
Sprache und CFPreferences getrennt vom Testergebnis auswerten.
Die Beilage `MAC_ANLEITUNG.md` enthält Befehle und Ergebnisdateien.
