# TMC-RUECKBLICK-PR 02/09 · Die Höhepunkte des Filmjahres berechnen

18.12.2026 · Roadmap 8 · `filmfreaks` · [Vertrag](../Contracts/YEAR_IN_REVIEW_CONTRACT.md)

## Stand und Anschluss

Die Quelle, die Tests und die Notiz aus [PR01](TMC_RUECKBLICK_PR01.md)
liegen im gelieferten Projekt vor. Die neue Berechnung verwendet genau
diesen Index. Der erfolgreiche PR01-Wiederholungslauf steht in der
[Abnahme](../SERIES_ACCEPTANCE.md). Für PR02 gibt es noch keinen nativen
Lauf. Ein Aufruf aus der Oberfläche, die sichtbare Jahreswahl, „Mein Jahr“,
die Vergleichsansicht und das Teilen folgen später.

| Typen in `filmfreaks/YearInReview` | Verantwortung |
| --- | --- |
| `YearInReviewCalendar` | Ergänzt den lokalen Monat aus dem bereits eingefrorenen Kalender |
| `YearInReviewClubCalculator` und `YearInReviewPeriod` | Wählen genau ein gültiges PR01-Fenster und lesen seine nach Monaten disjunkten Film-IDs |
| `YearInReviewClubRules`, `YearInReviewClubReport`, `YearInReviewTotals` und `YearInReviewMonth` | Regelversion 1, Herkunft, Zeitraum, Summen, Nenner, Monatsphasen und Belege |
| `YearInReviewFilmEvidence` und `YearInReviewFilmRating` | Individuelle Werte und Populationsstreuung getrennt vom gruppenweiten Filmwert mit Stimmzahl und Quelle |
| `YearInReviewFrequency`, `YearInReviewFilmPeak`, `YearInReviewLeaders` und `YearInReviewAbsence` | Zählwerte, ungerundete Maxima, Gesamtzahl der Spitzenplätze, höchstens drei Beispiele und Gründe bei fehlenden Belegen |
| `YearInReviewGenreCounter` und `YearInReviewGenres` | Katalogtreffer pro Film und Abdeckung für jede eindeutige Teilmenge |
| `YearInReviewSource.leadingMemberName(for:)` | Separater interner Anzeigename bei eindeutigem Einzelplatz. Vor Verwendung die ursprüngliche Quelle mit `isCurrent` prüfen |

Der Rechner ist synchron, zustandslos und unabhängig vom MainActor.
`calculate(index:year:)` berechnet das gewählte Jahr, `period: .previous`
das dazugehörige Vorjahresfenster. Das tatsächliche Berichtsjahr steht in
`year`. Bei einem nicht angebotenen Auswahljahr kommt `nil` zurück.
PR01 behält die einzige Filmtabelle. Jeder Film im Fenster wird einmal
ausgewertet. Reihenfolge der Schlüssel und Summen ist fest. Pro Film
wird jeder zugeordnete Beitrag einmal für alle benötigten Kennzahlen gelesen.
Die Rangliste der Beitragenden verwendet die vorhandenen Mengen in `byMember`.
Es gibt keine zweite Filmliste, keine erneute Identitätsauflösung und keine
Rückschlüsse auf Besuche, Wiederholungen oder persönliche Favoriten.

## Handrechnung für den 30.09.2026 um 12 Uhr UTC

| Film | Beiträge | Individuelle Zahlen | Filmwert und verwendete Stimmen | Streuung |
| --- | ---: | --- | --- | --- |
| Brücke | 3 | 8 und 10, Mittel 9 | 8 aus einem Fazit | 1 |
| Hafen | 3 | 6, 8 und 10 | 8 aus drei Fazits | √(8/3) |
| Flut | 3 | 9, 9 und 9 | 9 aus drei Fazits | 0 |
| Nebel | 1 | Neuer Text ersetzt die 9 | fehlt | fehlt |
| Licht | 0 | keine | fehlt | fehlt |

Die fünf Filme enthalten vier mit Beitrag. A steuert vier Beiträge bei,
B und C jeweils drei. Bei Brücke entsprechen zwei Kriterien mit je drei
Sternen dem individuellen Wert 10. C schreibt dort nur Text. Insgesamt
stehen zehn Beiträge und acht Zahlen von drei aktiven Profilen fest.

- Januar ergibt 18 / 2 = 9. März führt mit drei Filmen, sieben Beiträgen
  und 51 / 6 = 8,5. Der Augustfilm trägt zum Filmzähler bei.
- Das Jahresmittel ist (18 + 24 + 27) / 8 = 8,625. Der laufende September
  hat keinen Film. Oktober bis Dezember haben noch keinen Messwert.
- Zwei Filme sind für die beste Bewertung zugelassen. Flut führt mit 9.
  Drei Filme haben mindestens zwei individuelle Zahlen. Hafen hat mit
  (4 + 0 + 4) / 3 die größte Populationsvarianz.
- Thriller kommt dreimal vor, Drama einmal. Vier von fünf Filmen haben
  einen bekannten Genreeintrag. Der undatierte Film mit B = 4 bleibt
  ausschließlich im separaten Gruppenbestand.
- Das Vorjahresfenster bis einschließlich 30.09.2025 enthält Deich, Sand
  und Strand. Alle drei haben den Filmwert 7. A und B kommen jeweils auf
  drei Beiträge. Das Mittel ist 42 / 6 = 7. Im vollen Jahr 2025 kommt
  Eis mit 5 hinzu. Das ergibt 47 / 7 trotz der Bewertung im Januar 2026.

Gleichstände werden am größten ungerundeten Wert mit absoluter Toleranz
`1e-9` gemessen. 145/21 und 125/18 erscheinen beide mit einer Nachkommastelle
als 6,9. Der zweite Film liegt dennoch vorn. Ein Mitglied mit einem Fazit
10 und drei andere mit Kriterienwerten 10, 5 und 5 ergeben ein individuelles
Mittel von 7,5 und eine Streuung von 2,5. Der Filmwert 10 hat eine einzige
verwendete Stimme und kann keinen Clubtitel gewinnen.

## Unterschiede zum Statistik-Dashboard

`StatsViewModel` beauftragt `StatsSnapshotBuilder` für die jeweils gewählten
Zeit-, Orts- und Darstellungsfilter. `StatsContributionSummary` arbeitet
auch mit ursprünglichen Zeilen. `StatsReviewerIndex` und
`StatsSnapshotBuilder+TasteDynamics` haben eigene Zuordnungs- und
Auswahlregeln. Die Highlight- und Ranglistenkarten verwenden diesen
Darstellungsstand, darunter Filmwerte mit einer Stimme und Genrenamen.
Eine Übernahme würde etwa die ältere 9 bei Nebel oder historische Profile
in die falsche Bezugsmenge bringen.

Der Jahresrechner erhält ausschließlich die von PR01 entschiedenen Beiträge
und den dort bereits über `RatingCalculation.value` ermittelten Einzelwert.
Die Gruppenregel von `Movie.groupAverage(for:)` wird auf dieser Menge
nachgebildet. Der Filmwert braucht zwei tatsächlich verwendete Stimmen für
den Sieg. Bei einer Streuung von null gibt es keine Kontroverse. `MovieMetadataLoadedMoviePatch`
behandelt Genre-IDs und Namen getrennt. Der Rückblick zählt darum nur
auflösbare Katalog-IDs. Keine Statistik-, Empfehlungs- oder Metadatenregel
wurde verändert.

## Testzuordnung und offene Prüfungen

| Neue Suite in `filmfreaksTests/YearInReview` | Methoden | Nachweis |
| --- | ---: | --- |
| `YearInReviewClubCalculatorTests` | 5 | Reine Hintergrundberechnung, Monat und Jahr, Vorjahresgrenze, Lücke, leerer Zeitraum, unbewertete Filme, Zukunft, UTC und Berlin |
| `YearInReviewClubScoreTests` | 7 | Handwerte, gemischte Stimmen, reine Kriterien, Einzelzahl, nur Text, leerer Kader und identische gebrochene Werte |
| `YearInReviewClubRankingTests` | 7 | Fünffachgleichstände in allen Listen, stabile Ausgabe beim Umordnen der Filme und des Kaders, Namensgleichheit, Umbenennung, Quellenbindung, Rundung und Toleranzkette |
| `YearInReviewClubGenreTests` | 3 | Abdeckung, Teilmenge, Dubletten, exakte Ersatznamen, fremde IDs und fehlende Zuordnung |

Die Tests verwenden `YearInReviewHistory` und die injizierten lokalen
Zeiten ohne Live-Abhängigkeiten. Auf einem isolierten iOS-Simulator
`Tools/TMCSimulator/TEST.command --mode unit` verwenden. Offen bleiben
der native Debug-Build, die Swift-Typprüfung und Warnungskontrolle, beide
DataSafety-Suites, die vier neuen Suites, die fünf PR01-Suites und die fünf
Regressionen `StatsMissingNumericRatingTests`, `StatsNumericInsightRegressionTests`,
`StatsSnapshotBuilderTests`, `StatsSnapshotParityTests` und `MovieTasteFeatureTests`.
Die gesamte Unit-Ausführung und die Simulatorbeobachtung separat bestätigen.
Bisherige Tests, Timeouts und der Testplan bleiben unverändert.
