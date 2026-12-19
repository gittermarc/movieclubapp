# TMC-RUECKBLICK-PR 05/09 · Jahre fair vergleichen und den Einstieg im Club ergänzen

Stand 19.12.2026 · `filmfreaks` · Roadmappunkt 8 · Vergleich Version 1

## Integrierter Ausgangsstand

Die 134 Bindungen der vorherigen Lieferung stimmen mit dem Eingang überein.
PR01 liefert die lokalen Film- und Beitragsmengen sowie beide Kalenderfenster.
PR02 liefert die Clubwerte und Genrezuordnung. Die Statistikroute mit den
Korrekturen aus PR03 einschließlich FIX02 sowie die Profilbindung aus PR04
bleiben bestehen. Die Ergebnisse der letzten Simulatorläufe sind in
[SERIES_ACCEPTANCE.md](../SERIES_ACCEPTANCE.md) den jeweiligen Versionen zugeordnet.

## Produktionsweg

1. `YearInReviewCalendar.lastDay(in:)` gibt die sichtbare Monats- und
   Tagesgrenze aus demselben lokalen gregorianischen Kalender zurück.
   `YearInReviewComparisonSample` hält Jahr, Intervall, Filmanzahl,
   Notensumme, Anzahl der Noten und der Filme mit Note sowie Genreabdeckung.
2. `YearInReviewJob` in `YearInReviewWork.swift` und `YearInReviewPersonalJob`
   übergeben die geprüften Berichte zusammen mit dem Index an
   `YearInReviewComparisonCalculator`. Beide Seiten teilen Aktivierung
   und Revision. Der Vergleich bleibt mit dem zugehörigen Ergebnis im
   jeweiligen Fenster. Nur ein erfolgreicher Auftrag darf ihn veröffentlichen.
3. Der laufende Clubdurchgang in `YearInReviewClubCalculator` ergänzt
   `YearInReviewClubReport.numericFilmCount`. Die Referenzseite durchläuft
   nur die vorindexierten früheren Monatsmengen, im Profil geschnitten
   mit den Filmen der Mitglieds-UUID. Beiträge und Genres stammen aus
   `YearInReviewFilmEvidence` und `YearInReviewGenreCounter`. Keine
   Wiederholung des Profil-, Personen- oder Paarvergleichs für das Vorjahr.
4. `YearInReviewComparisonRules` und `YearInReviewComparison` unterscheiden
   fehlende Basis, zu kleine Stichprobe und echten Gleichstand.
   `YearInReviewGenreShift` ermittelt die größten absoluten Veränderungen
   mit Richtung, beiden Zählern und stabiler ID-Reihenfolge. Die
   [Vertragsfassung](../Contracts/YEAR_IN_REVIEW_CONTRACT.md) legt die
   Nenner, Grenzen, Rundung und Gleichstände fest.
5. `YearInReviewComparisonView` und `YearInReviewComparisonText` zeigen
   beide Stichproben, auch wenn ein Jahr leer ist. Die Jahreswahl benennt
   den aktiven Zeitraum und die Perspektive. Das Raster wechselt bei
   großer Schrift zu einer Spalte. Texte können umbrechen. Der Clubring
   wächst begrenzt, damit das Ziel auf schmalen Flächen lesbar bleibt.
6. Im Club bleibt die Zählung des Kalenderjahrs unverändert.
   `ClubHomeModel` prüft bei der Projektion `MovieTasteSource.capture`.
   `ClubHomeSourceState.canOpenYearInReview` trennt fehlende Lesbarkeit
   von fehlender Profilwahl. `ClubHomeProgressView` verwendet denselben
   sichtbaren Kontext wie das Jahresziel. Die Aktion führt über
   `ClubHomeActionResolver`, `AppShellView.consume` und
   `YearInReviewClubHandoff` in die vorhandene Statistikdestination.
   Die Navigationsrevision und die erneute Auflösung schützen auch
   verzögerte Entwurfs- und Sheetübergaben. Kein neuer Store oder Tab.

## Handrechnung

Stichtag 30.09.2026 um 12 Uhr UTC. Beide Seiten reichen bis zum Ende
ihres 30. September. „Licht“ zählt im Club ohne Beitrag. „Nebel“ zählt
für A mit Text. Auf „Brücke“ gehen 8 und 10 in die Clubstatistik des
Vergleichs ein, obwohl nur ein Fazit in die Filmwertung eingeht.

| Kennzahl | 2026 bis Stichtag | 2025 bis Stichtag | Änderung |
| --- | --- | --- | --- |
| Clubfilme | 5 | 3 | +2 |
| Clubnoten | (8 + 10 + 6 + 8 + 10 + 9 + 9 + 9) / 8 = 8,625 | (6 + 8 + 7 + 7 + 8 + 6) / 6 = 7 | +1,625 Punkte |
| Filme mit Beitrag von A | 4 | 3 | +1 |
| Noten von A | (8 + 6 + 9) / 3 = 23/3 | (6 + 7 + 8) / 3 = 7 | +2/3 Punkte, angezeigt als 0,667 |
| Verschiedene Filme mit Noten, Club und A | jeweils 3 | jeweils 3 | beide Notenvergleiche zulässig |

Erst im vollständigen Jahr 2025 kommt der Dezemberfilm mit A = 5 dazu.
Der Club hat 4 Filme und 47/7, A hat 4 Filme und 26/4 = 6,5. Für 2024
bleibt die Basis in der unveränderten Historie leer. Es wird kein älteres
Jahr herangezogen. Im gesonderten Genrebeispiel steigt Thriller von 1/4
auf 3/4. Das ergibt 100 × (3/4 − 1/4) = +50 Prozentpunkte. Ein zweiter
Datensatz prüft gegenläufige Gleichstände mit verschiedenen Nennern.

## Nachweise im Quellstand

| Tests | Schwerpunkt |
| --- | --- |
| `YearInReviewComparisonTests` (6) | Club, Profil, Text, mehrere Noten auf zu wenigen Filmen, Gleichheit, Rückgang, Grenzen und Abbruch |
| `YearInReviewComparisonPeriodTests` (5) | Stichtag, vollständiges Jahr, fehlende Basis und Lücke, leerer aktueller Bestand, Schaltjahr, lokale Mitternacht |
| `YearInReviewGenreShiftTests` (4) | Abdeckung, Filmanteile beider Perspektiven, Mehrfachgenres, Gleichstand und Schwellen |
| `YearInReviewComparisonTextTests` (4) | sichtbare Grenzen und Stichproben, Einzelfälle, Schaltjahr, Richtungen und Brüche |
| `YearInReviewComparisonLayoutTests` (2), `ClubHomeYearInReviewLayoutTests` (1) | 280, 320, 768, 1.024 Punkte, Hell/Dunkel, normale und maximale Schrift, Kontrast, reduzierte Transparenz und Bewegung, lange Namen, Titel und Gleichstände |
| `ClubHomeYearInReviewActionTests` (3), `ClubHomeYearInReviewStoreTests` (2) | frische Route, Sperre, Wiederherstellung, fehlendes Profil, reale isolierte Stores, veraltete Kontexte |
| `YearInReviewClubHandoffTests` (5) | fehlgeschlagene Sicherung und erneuter Versuch, tatsächliches Schließen, Profil- und Gruppenwechsel mit Rückkehr, Vorrang einer neueren Navigation |
| `YearInReviewEntryWindowTests` (2) | zwei Fenster mit gemeinsamen Stores, Statistik-Scrollbefehl, neue Cluböffnung aus „Mein Jahr“ 2024, Tages- und Zonenwechsel |
| `YearInReviewComparisonUITests` (4 je Gerät) | Werte und Nenner, kontrollierter Genrewechsel, Rotation und Tabwechsel mit Öffnungs-ID, Clubneustart der Ansicht, Sperre und Erholung sowie Jahreswahl ohne Profil |

Gezielte Unit-Auswahl der Beilage umfasst alle 152 bisherigen Kennungen,
29 weitere Bestandsmethoden und 34 neue Methoden. Darunter sind
`ClubHomeActionResolverTests`, `ClubHomeGoalAndTimeTests`,
`StatsPresentationNavigationTests`, `AppRatingHandoffCoordinatorTests`,
`ClubHomeFocusStoreIntegrationTests`, `StatsPresentationLayoutTests`
und `RecommendationLayoutTests`. Die UI-Auswahl kombiniert je nach
Gerätefamilie die Rückblicktests mit `ClubHomeVisualProgressUITests`,
`ClubHomeAdaptiveDestinationUITests`, `AcceptanceStatsMonthUITests`
und `AppShellRetainedStateUITests`. Bisherige Auswahlen, Assertions und
Zeitgrenzen bleiben erhalten.

## Prüfung und Abgrenzung

Statische und Werkzeugprüfungen stehen im Lieferprotokoll. Offen sind
der native Debug-Build mit Warnungsvergleich, Unit einschließlich Hosting,
iPhone-UI und iPad-UI mit Rotation sowie manuelle VoiceOver- und
Lesbarkeitsprüfung. Die Beilage beschreibt die isolierten Simulatorläufe.
Keine produktiven Dienste, physischen Geräte oder realen Freigaben einsetzen.
Vorschau, Karteninhalt und Freigabe bleiben späteren Schritten vorbehalten.
