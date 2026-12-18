# Empfehlungen · Abschluss der automatisierten Prüfung

18.12.2026 · Roadmappunkt 7 · `filmfreaks` · PR11 einschließlich FIX02

**Für alle 2.914 Methoden aus dem Gesamtlauf liegt ein Erfolgsbeleg vor.**
Die zwei fehlgeschlagenen Fälle bestanden nach der Anpassung ihrer
UI-Testwege. Alle 13 am iPhone ausgelassenen Methoden bestanden am iPad.
Dafür ist kein erneuter Gesamtlauf nötig. Ein einzelner vollständig
grüner `full`-Lauf auf FIX02 ist damit nicht belegt.

## Drei getrennte Funktionsläufe

Alle drei Läufe verwendeten den Plan `TMC-Deutsch` im iOS-Simulator
26.5. Pro Testkennung wird nur ein Erfolg gezählt, auch wenn derselbe
Test auf zwei Ständen ausgeführt wurde.

| Stand und Gerät | Ergebnis je Lauf | Neu belegte Methoden |
| --- | --- | ---: |
| FIX01 · iPhone 17 Pro · `full` | 2.645 Unit-Tests und 254 UI-Tests bestanden. Zwei Fehler und 13 Auslassungen im UI-Target | 2.899 |
| FIX02 · iPhone 17 Pro · `iphone` | 3 von 3 bestanden. Die eingebettete Terminbestätigung war bereits grün | 2 |
| FIX02 · iPad Pro 13 Zoll (M5) · `ipad` | 13 von 13 bestanden. Die Kennungen entsprechen genau den ausgelassenen Fällen | 13 |
| **Verschiedene Methoden** | **2.645 Unit und 269 UI** | **2.914** |

Die 805 Parameterausführungen von 232 Methoden gehören zu diesen Tests.
Die 16 Breitenfälle der Layoutmatrix sind vollständig bestanden. Im
ursprünglichen Plan war die Terminbestätigung zweimal vertreten, einmal
über den Kalender und einmal über den eingebetteten Abend. Beide Wege
verwenden dieselbe geänderte Testhilfe. Die übrigen UI-Methoden, die
Unit-Tests und die App blieben beim Wechsel zu FIX02 unverändert.

### iPhone

| Methode | Bestätigtes Verhalten |
| --- | --- |
| `AppShellSettingsRefinementUITests/testLongContextAndMaximumTextKeepCompleteDiagnosticsReachable` | Link nach acht Gesten erreicht. Navigation, Pfadtiefe, langer Gruppenname und vollständige Fehlermeldung bei größter Schrift bestätigt |
| `MovieNightSchedulingUITests/testCalendarHostReleasesTheFactAndRetainsAutomaticUnanimity` | Termin aus dem Kalender festgelegt und wieder freigegeben. Bei Einstimmigkeit blieb der Abend automatisch geplant |
| `MovieNightSchedulingUITests/testExplicitEmbeddedSchedulingSurvivesAnOwnDeclineAndHomeShowsTheSameCounts` | Gegenprobe im eingebetteten Abend. Eigene Absage, Zähler und anschließende Freigabe bestätigt |

Die vier einzelnen Betätigungen der festen Aktion sind im Log belegt.
Die langen Pausen beim ersten Lauf traten im Nachlauf nicht erneut auf.
Ihre ursprüngliche Ursache bleibt ungeklärt.

### iPad

| Testklasse | Bestanden | Schwerpunkt |
| --- | ---: | --- |
| `AppShellAdaptiveNavigationUITests` | 6 | Breitenwechsel, Drehung, Auswahl und Entwurf |
| `AppShellContextVisibilityUITests` | 1 | Kontext und Detail bei geteilter Ansicht |
| `AppShellSettingsAdaptiveUITests` | 2 | Erreichbarkeit bei maximaler Schrift und Fensterwechsel |
| `ClubHomeAdaptiveCompositionUITests` | 3 | Anordnung, Rotation, Rating-Entwurf und Tabwechsel |
| `ClubHomeAdaptiveDestinationUITests` | 1 | Ziele und gemeinsamer Bewertungseditor |

In beiden Nachläufen blieben Deutsch und die Sprachreihenfolge erhalten.
Keine CFPreferences-Zugriffsfehler, Neustartmeldungen, Ereignisschleifenwarnungen,
expliziten App-Abstürze oder Diagnosefehler 72 in den ausgewerteten
Markern. Die ursprüngliche Meldung 72 gehört weiter zum alten Gesamtlauf.

## Abnahmematrix der elf integrierten Schritte

Die Zahlen beziehen sich jeweils auf die benannten Testklassen. Alle
147 Methoden dieser Auswahl bestanden bereits im Gesamtlauf auf FIX01.
Sie sind in den 2.914 Methoden enthalten. Die drei Scrolltests aus
FIX01 sind zusätzlich in der Unit-Gesamtzahl enthalten.

| PR | Funktion | Testklassen der ursprünglichen Matrix | Bestanden |
| --- | --- | --- | ---: |
| 01 | Geschmack aus Bewertungen | `MovieTasteCalculatorTests`, `MovieTasteOwnershipTests`, `StatsSnapshotParityTests` | 12/12 |
| 02 | Herkunft und Wiederherstellung | `MovieDiscoveryServiceTests`, `MovieDiscoveryProvenanceCacheTests`, `MovieSearchRecommendationRecoveryTests` | 27/27 |
| 03 | Rang und Vielfalt | `MovieRecommendationScoringTests`, `MovieRecommendationDiversityTests`, `MovieRecommendationAcceptanceComparisonTests` | 12/12 |
| 04 | Clubreihe und Aktualität | `MovieSearchClubProjectionRaceTests`, `MovieSearchClubProjectionLifetimeTests`, `MovieSearchClubLifetimeTests` | 9/9 |
| 05 | Gründe und ähnliche Filme | `MovieSearchClubExplanationTests`, `MovieSearchRecommendationsUITests`, `MovieRecommendationsPresentationTests` | 18/18 |
| 06 | Persönliche Perspektive | `MoviePersonalRecommendationsTests`, `MovieSearchRecommendationIsolationTests`, `MovieSearchViewModelProgressRaceTests` | 21/21 |
| 07 | Persönliche Ablage | `MovieFeedbackFileBoundaryTests`, `MovieFeedbackRaceTests`, `MovieFeedbackRetryTests` | 11/11 |
| 08 | Ausblenden und Rücknahme | `MovieFeedbackActionsTests`, `MovieFeedbackUITests` | 7/7 |
| 09 | Vorschläge im Backlog | `ContentMovieItemsModelTests`, `MovieBacklogRecommendationsUITests` | 13/13 |
| 10 | Aktuelle Runde | `FilmPollRecommendationFilterTests`, `MovieNightEditRecommendationBoundaryTests`, `MovieNightRecommendationsUITests` | 9/9 |
| 11 | Durchgehende Funktion und Messaufbau | `AcceptanceRecommendationJourneyTests`, `MovieRecommendationJourneyUITests`, `RecommendationLayoutTests`, `RecommendationPerformanceUITests` | 8/8 |

Der Nutzerlauf verfolgt dieselbe lokale Film-UUID von der Empfehlung
über die Aufnahme, Terminänderung, erneute Zusage, Wahl und Übernahme
bis zum abgeschlossenen Abend und zur gespeicherten Textbewertung.
Die technischen Erwartungen zur Sortierung sind in der
[Beispielrechnung](TMC_EMPFEHLUNGEN_PR11.md) dokumentiert.

## Getrennte Messreihe für Entdecken

45 von 45 Proben aus 15 Sitzungen auf FIX01. Debug, iPhone 17 Pro im
Simulator, iOS 26.5, Xcode 27.1, 402 × 874 Punkte. Pro Größe fünf
Sitzungen mit jeweils drei Cachezuständen. Lokale Seiten mit konstantem
Kandidatenbestand. Zeiten als Median in Millisekunden im App-Prozess.

| Filme | Leerer Cache | Nach Neustart | Rückkehr im RAM | Bewertung ändern | Ausblenden |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 100 | 17,40 | 14,81 | 0,27 | 15,81 | 9,40 |
| 1.000 | 38,45 | 36,09 | 0,25 | 52,13 | 20,83 |
| 5.000 | 138,15 | 137,08 | 0,25 | 223,55 | 79,50 |

Alle 15 Rückkehrproben kamen ohne neuen Quellenabruf oder Ranglauf aus.
Nach den beiden lokalen Änderungen je Sitzung gab es zwei neue
Rangläufe, keine weiteren Quellenabrufe und genau einen nachgerückten
Film. Bei 5.000 Filmen umfasst die Bewertungsänderung auch das Speichern
und Veröffentlichen. Diesen Weg in Instruments beobachten. Die
XCUITest-Mediane bis zur bedienbaren Karte von 2,44 bis 2,62 Sekunden
enthalten Darstellungs- und Testaufwand.

Die [Auswertung der Messreihe](TMC_EMPFEHLUNGEN_PR11_FIX02.md) bleibt
getrennt vom Vergleich der Abschlussserie für die Roadmappunkte 1 bis 6
und 9. Deren 14 UI-Methoden auf FIX10, je 60 Proben auf FIX10 und
Abschluss-PR5 sowie der Scrolllauf behalten ihren historischen Bezug.

## Offene Punkte

1. [Praxischeck](TMC_EMPFEHLUNGEN_PR11_PRAXISCHECK.md) für tatsächliche
   Bedienbarkeit, zwei Fenster, gehörtes VoiceOver, echte Daten in
   Testgruppen, Release, Instruments und Urteil des Clubs.
2. Beide Nachlaufprotokolle enthalten dieselben 98 Swift-Warnstellen
   in 57 Dateien, gezählt je Datei, Zeile und Spalte. 35 betreffen die
   App und 63 das Unit-Target. Bei 22 nennt der Compiler ausdrücklich
   den Swift-6-Sprachmodus. Davon betreffen zwei die App, in
   `PushDeepLinkRouter.swift` und `SettingsCacheSizeCalculator.swift`.
   Diese Hinweise separat vor einer Sprachmodusumstellung prüfen.
   Keine der beiden geänderten UI-Testdateien ist betroffen.

Dieser Nachtrag ändert ausschließlich Dokumentation im Projekt.
