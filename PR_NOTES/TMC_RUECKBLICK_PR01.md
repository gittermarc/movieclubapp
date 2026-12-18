# TMC-RUECKBLICK-PR 01/09 · Filme und Beiträge dem richtigen Jahr zuordnen

18.12.2026 · App, Scheme und Target `filmfreaks`

## Implementiert

| Datei in `filmfreaks/YearInReview` | Verantwortung |
| --- | --- |
| `YearInReviewSource.swift` | Synchrones Leserecht und Aktualitätsprüfung an den gemeinsamen Stores, flüchtige Wertkopien, getrennte Anzeigenamen, vollständige UUID-Prüfung und Zuordnung |
| `YearInReviewFilm.swift` | `YearInReviewFilm` und `YearInReviewContribution` begrenzen den Inhalt der Projektion |
| `YearInReviewIndex.swift` | `YearInReviewIndex`, `YearInReviewSlice` und `YearInReviewSelection` liefern direkte Zugriffe für Jahr, Monat, Mitglied und Film |
| `YearInReviewCalendar.swift` | `YearInReviewCalendar` klassifiziert das Sichtungsdatum und liefert beide lokalen Zeiträume |

`ContentBacklogTaste.capture` und die Empfehlungen nutzen bereits die
gemeinsame Lesebedingung. Der Rückblick übernimmt sie direkt über
`MovieTasteSource.capture`. Die Empfehlungseingabe würde unbewertete Filme
verwerfen. Die neue Projektion behält sie und nutzt für die Zuordnung den
unveränderten `MovieTasteReviewerIndex`. Die [fachlichen Regeln](../Contracts/YEAR_IN_REVIEW_CONTRACT.md)
gelten gleichermaßen für beide späteren Perspektiven.

Die bestehende Statistik arbeitet unter anderem mit Anzeigeeinstellung,
Ortsfilter und `StatsReviewerIndex`. Die Timeline gruppiert datierte Filme.
Die Clubansicht zählt undatierte Filme separat. Ihre bestehenden Zeitfilter
erfüllen die Stichtagsregel des Rückblicks nur teilweise. Alle drei
Auswertungen und ihre Aufrufer bleiben unverändert.

## Von Hand ermittelte Sollwerte

`YearInReviewHistory` verwendet feste Film-, Profil-, Bewertungs- und
Aktivierungs-UUIDs. Der Stichtag ist der 30.09.2026 um 12 Uhr UTC.
Die Historie ist unabhängig von der Leistungsmessung.

| Film | Monat | A | B | C | Beiträge | Zahlen |
| --- | --- | --- | --- | --- | ---: | ---: |
| Brücke | Januar | 8 | 10 aus zwei Dreisternkriterien | Text | 3 | 2 |
| Hafen | März | 6 | 8 | 10 | 3 | 3 |
| Flut | März | 9 | 9 | 9 | 3 | 3 |
| Nebel | März | Text ersetzt 9 | – | – | 1 | 0 |
| Licht | August | – | – | – | 0 | 0 |
| **5 Filme** | | **4 Beiträge** | **3 Beiträge** | **3 Beiträge** | **10** | **8** |

Ein weiterer Film mit einem Beitrag bleibt undatiert. Der Vorjahresvergleich
enthält Deich, Sand und Strand mit 6/7/8 für A und 8/7/6 für B.
Der 30.09.2025 um 23:59:59 UTC zählt noch mit. Für die eigene Auswahl 2025
kommt Eis vom 31.12. hinzu. Die Bewertung am 02.01.2026 ändert sein Jahr
nicht. Diese Angaben sind Testvorgaben. Der native Lauf ist offen.

## Testzuordnung

| Suite in `filmfreaksTests/YearInReview` | Methoden | Prüfschwerpunkt |
| --- | ---: | --- |
| `YearInReviewIndexTests` | 5 | Handwerte, Herkunft, Jahres- und Monatsmengen, persönliche IDs, Dezemberfilm, Lücke, leerer aktueller Zeitraum und Zonenwechsel |
| `YearInReviewCalendarTests` | 6 | UTC und Berlin, später heute, Tagesgrenzen, beide Zeitumstellungen, Schaltjahr in beiden Richtungen, volle Jahre |
| `YearInReviewSourceTests` | 5 | Leerer Kader, Gruppenbindung, Listenüberschneidung, fremde und dreifache IDs, gleiche TMDb-ID, reine Hintergrundprojektion, Metadaten |
| `YearInReviewOwnershipTests` | 4 | UUID vor Namen, Umbenennung, entfernte Mitglieder, Altbeiträge, Cloud-Schlüssel, doppelte Mitglieds-IDs, acht Zeitkombinationen |
| `YearInReviewStoreTests` | 5 | Lokale Annahme und ausstehender Sync, abgelehnte und angenommene Löschungen, früherer Stand, A → B → A, beschädigter Cache, Reparatur, Kader und Backlog |

`YearInReviewStoreSetup` nutzt im Simulator die vorhandene
`MovieRatingIntegrationFixture` mit eigener Persistenz, Defaults-Suite,
Testuhr, lokaler Journalgrenze, inaktivem Netzwerk und Testtransport.
Vor der Einrichtung muss DataSafety den isolierten Teststart bestätigen.
Die erste Storemethode deckt beide Speichermodi ab. Insgesamt sind es
25 Methoden mit 26 Ausführungen einschließlich Parametrisierung.

## Abnahme und nächste Anschlüsse

Offen sind der native Debug-Build mit Swift-Typprüfung und Warnungskontrolle,
die beiden DataSafety-Nachweise, die fünf neuen Suites und die neun
Regressionssuites aus [SERIES_ACCEPTANCE.md](../SERIES_ACCEPTANCE.md).
Dafür genügt `Tools/TMCSimulator/TEST.command --mode unit` auf einem
isolierten iOS-Simulator. Ein Full-Lauf gehört nicht zu diesem PR.
Das Lieferprotokoll weist die separat ausgeführten statischen und
werkzeugbezogenen Prüfungen aus.

Ein späterer Rechner kann die Clubwerte aus `selection(for:)` und `films`
ableiten. Die Jahreswahl, das persönliche Profil, Vergleiche in der
Oberfläche und die bewusste Freigabe sind noch nicht angeschlossen.
Keine Änderungen an synchronisierten Xcode-Gruppen, Targets, Testplan,
Signing, CloudKit, Datenformaten, Live-Diensten oder bestehenden Tests.
