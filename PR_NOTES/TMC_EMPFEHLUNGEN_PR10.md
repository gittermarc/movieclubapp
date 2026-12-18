# TMC-EMPFEHLUNGEN-PR 10/11 · Passende Filme für die aktuelle Runde finden

Stand 18.12.2026 auf PR09 einschließlich FIX01. Projekt, App, Target und
Scheme heißen `filmfreaks`. Der Schalter **Für diesen Filmabend** ist
lokal und anfangs aus. Er ordnet nur die aktuell zulässigen Filme eines
konkreten Abends. Maßgeblich sind die [Empfehlungsregeln](../Contracts/MOVIE_RECOMMENDATIONS_CONTRACT.md).

## Verantwortlichkeiten

| Bereich | Typen und Änderung |
| --- | --- |
| Runde | `MovieNightRecommendationInput` ermittelt die gültigen Zusagen im Gruppenbestand. `MovieTasteSource` gleicht den Bestand ab. `MovieTasteCalculator` löst über alle aktuellen Mitglieder auf. `MovieBacklogRanking` verwendet für Club und Teilmenge denselben lokalen Rechner. `MovieBacklogReasons` unterscheidet die Aussagen. `MovieNightRecommendationResult` enthält keine Mitglieds-IDs. |
| Aktualität | `MovieNightPickerChanges`, `MovieNightRecommendationRequest` und `MovieNightRecommendationSession` erfassen die Eingaben, verwerfen überholte Ergebnisse und prüfen die ursprüngliche Berechtigung erneut. Die Bindung gehört zum Picker. `MovieNightRecommendationControls` und `MovieNightRecommendationNote` zeigen Schalter, Abdeckung, unbekannte Filterdaten und Gründe. |
| Abstimmung | `MovieNightFilmPollFlowView`, `MovieNightFilmPollCreateView` und `MovieNightFilmPollCreateModel` reichen die ursprüngliche Präsentation weiter und prüfen das konkrete Ziel. `MovieNightPollPickerSnapshot` und `MovieNightFilmPollCandidatePickerView` halten historische Zeilen fest. `MovieNightFilmPollCreatePreviewView` zeigt die unveränderten `selectedRows` mit adressierbarer UUID. |
| Bearbeiten | `MovieNightEditFormModel`, `MovieNightEditMoviePicker` und `MovieNightEditPickerSnapshot` prüfen Basis, Termin, Filter und Auswahl. `MovieNightEditFieldsView` weist in der isolierten DEBUG-Szene die tatsächlich gewählte UUID aus. Der Editor erwirbt seine bisherige Lease. |
| Filter | `MovieSelectionFilterSession.represents` prüft die bereits gebundene Quelle. Eine abgelaufene Anbieterbestätigung kann eine alte Hinzufügeaktion trotz `includeUnknown` entwerten. Entfernen braucht keine neue Bestätigung. |
| Testumgebung | `AppShellUITestConfiguration`, `AppShellUITestFixture` mit Club- und Filmabenddaten, `AppShellUITestStage` und `MovieNightViewport` erschließen `night-recommendations`. Simulierte Gruppe A, feste Uhr, gegenläufiger Geschmack und genau eine Zusage. Keine produktiven Daten. |

## Neue Tests

26 Swift-Testing-Methoden, davon vier mit Parametern, und zwei XCUITests.
Die erste Gruppe verwendet `MovieNightRecommendationExample`. Weitere
Fälle verwenden lokale Store-Fixtures aus der Planung. Die Messdaten
der Abschlussserie bleiben getrennt.

| Testgruppe | Was geprüft wird |
| --- | --- |
| `MovieNightRecommendationTests` | A im Club mit 1/72, B in der Runde mit 1/18, Abdeckung, leere Runde, Widerspruch, doppelte und ausgeschiedene Mitglieder, Namen und Identitätskollisionen |
| `MovieNightRecommendationResponseTests` | Alte und aktuelle Antworten in beiden Reihenfolgen, Legacy, Gleichstand, gleiche Uhrzeit bei anderer Revision, fremde oder beschädigte Bindungen |
| `MovieNightRecommendationMutationTests` | Echte lokale `answer`- und `apply`-Operationen, Vergleich mit `effectiveResponse`, Clubwert 1/144, gedrosselte Veröffentlichung bei Antwort-, Termin- und Bewertungsänderung, Dateien und Defaults vor und nach der Berechnung |
| `FilmPollRecommendationBoundaryTests` | Ziel erst wählen, Eindeutigkeit, Vorschlagsrecht, A→B→A, Präsentationsende, Sperren, Abschluss und Transfer |
| `FilmPollRecommendationSourceTests` | Feststehende Warnzeile im Preset, geänderte oder fehlende Quelle, angehängte Altzeile, erneuter Tap, Bestätigungen und Vorschau |
| `FilmPollRecommendationFilterTests` | Suche, Genre, verborgene Auswahl, Filteraktivierung, frisches und abgelaufenes Angebot bei gleicher Treffermenge, Entfernung ohne neuen Beleg, gleiches Abrufbudget |
| `MovieNightEditRecommendationTests` | Wahl und Rücknahme, „ohne Film“, Filter, geplanter Start, manuelle Wahl, keine Speicherwirkung |
| `MovieNightEditRecommendationBoundaryTests` | Konflikt und erneute Prüfung, Abschluss, Rechte, Rückwechsel, Genrewechsel unter derselben UUID und Transfer mit erneuter Aufnahme |
| `MovieNightRecommendationsUITests.testPollOrderPreservesTheSelectedPreview` | Ziel bestätigen, umordnen, B und A wählen, ausschalten. Liste wieder A vor B, Vorschau weiter B vor A. Veröffentlichung bleibt ohne Bestätigung gesperrt. |
| `MovieNightRecommendationsUITests.testEditOrderReturnsTheChosenMovieIDToTheDraft` | B wählen und im Entwurf die UUID `09000000-0000-4000-8000-000000000222` sowie die Freigabe zum Speichern prüfen. Kein Speichern im Test. |

Im vollständigen Unit-Lauf bleiben besonders `MovieNightPlanningResponseHistoryBoundaryTests`,
`MovieNightSchedulingRevisionTests`, `FilmPollCreationSurfaceTests`,
`FilmPollCreationBoundaryTests`, `MovieNightEditMovieSourceTests`,
`MovieSelectionFilterSessionTests`, `MovieSelectionStreamingTruthTests`,
`MovieSelectionDomainIsolationTests` und `MovieRouletteFilterPoolTests` relevant.
Die bestehenden Tests der PR01-, PR03- und PR09-Rechner bleiben erhalten.

## Prüfung auf dem Mac

1. Im entpackten Paket `INSTALL.command` starten. Ordner mit
   `filmfreaks.xcodeproj` auswählen. Angezeigten Backup-Pfad aufbewahren.
2. Im aktualisierten Projekt `Tools/TMCSimulator/TEST.command` öffnen.
   `unit` wählen und auf einem dedizierten iOS-Simulator mit `TMC-Deutsch`
   ausführen. Keine Fehler oder übersprungenen Tests. Erst nach gültiger
   Umgebungsprüfung fortsetzen.
3. Im Lieferordner `FILMABEND.command` starten. Dasselbe Projekt und
   einen dedizierten iPhone-Simulator wählen. Erwartet wird
   „Auswahl filmabend bestätigt · 2 UI-Tests bestanden.“
4. Für beide Läufe `observation.json` kontrollieren. `languageOrderChanged`
   muss `false` und `preferencesErrorLines` muss `0` sein. Ein offener
   Umgebungsbefund bleibt separat zu klären. Keine Sprachänderung, kein
   physisches Gerät und keine produktiven Dateien, Defaults, CloudKit-,
   TMDb- oder Bildserverzugriffe. DataSafety und lokale Testressourcen
   müssen aktiv bleiben.

Für die Sichtprüfung zusätzlich beim Einstieg über Hub und Presets ein
Ziel auswählen. Eine Filterung so setzen, dass ein bereits ausgewählter
Film verschwindet. Er muss weiter erreichbar und abwählbar sein. Im
Editor vor dem Speichern den Beginn verschieben und die manuelle Wahl
prüfen. Bei großer Schrift und VoiceOver müssen die Statusmeldung und
die Begründung ohne individuelle Noten erkennbar bleiben.

Der native Build, die Simulatorläufe und diese Sichtprüfungen sind offen.
Bei UI-Fehlern `TMC-UI-Ergebnis.zip`, andernfalls `xcodebuild.log`,
`summary.json`, `tests.json` und `observation.json` zurückgeben, soweit
vorhanden. Bei einem Installationsfehler genügt zuerst die Terminalausgabe
einschließlich der Meldung zur Sicherung oder Rücknahme.
