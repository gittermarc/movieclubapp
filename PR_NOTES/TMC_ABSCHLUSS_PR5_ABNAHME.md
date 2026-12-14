# Gemeinsame Abnahme für The Movie Club

Stand 14.12.2026 · Scheme und App-Target `filmfreaks`

**Der isolierte Leistungsvergleich ist abgeschlossen.** Beide Stände liefern
vollständige Messreihen. Die [PR-Notiz](TMC_ABSCHLUSS_PR5.md) beschreibt
die Änderungen. Der [Messbericht](TMC_ABSCHLUSS_PR5_MESSERGEBNIS.md)
dokumentiert die Ergebnisse und ihre Grenzen.

## Implementierter Stand und Testzuordnung

Die Testnamen bezeichnen die gezielte Regression nach dem Einspielen.
Welche Methoden vor der Änderung tatsächlich liefen, steht im nächsten Abschnitt.

| Roadmap | Verhalten, das erhalten bleiben muss | Ausgewählte Tests für PR 5 |
|---|---|---|
| 1 · Sichtungsdatum | Detailöffnung und Verknüpfung eines gesehenen Films lassen ein unbekanntes Datum auch nach Neustart offen. Datumsbezogene Statistik und Timeline schließen ihn aus. | `MovieWatchedDateLifecycleTests`, `AcceptanceCompletionVariantsTests`, `StatsMonthActionTests` |
| 2 · Filmabend | Der Club öffnet den begonnenen Abend innerhalb des Fokuszeitraums. Der Abschluss überträgt denselben Backlogfilm einmal. Ohne Film bleiben beide Listen erhalten. Ein Neustart setzt am bestätigten Journaleintrag fort. | `ClubHomeMovieNightLifecycleUITests`, `AcceptanceCompletionVariantsTests`, `AcceptanceRecoveryTests` |
| 3 · Bewertung | Letzten Text aus der Datei wiederherstellen. Reiner Text zählt als Beitrag ohne Zahlenwert. „Speichern & weiter“ öffnet erst nach bestätigter Abgabe und Ende des Sheets das nächste gültige Ziel. | `AcceptanceRatingPersistenceTests`, `AcceptanceDraftRecoveryUITests`, `AcceptanceCompletionRatingUITests`, `StatsMissingNumericRatingTests` |
| 4 · Planung | Genau einen Ergebnisabend übernehmen, nach Verschiebung neu antworten, ausdrücklich festlegen und den gewählten Film übernehmen. Abend, Film und Operationen behalten ihre Identität bei Wiederholung und Neustart. | `AcceptancePlanningJourneyTests`, `AcceptancePlanningUITests`, `AcceptancePollClockTests` |
| 5 · Barrierefreiheit | Gruppenname, Status und Mitglieder können umbrechen. Monatsaktionen sind mindestens 44 Punkte hoch und öffnen die passende gefilterte Liste im ursprünglichen Kontext. Bei 280, 320, 768 und 1024 Punkten mit normaler und größter Schrift prüfen. | `GroupSettingsHeaderLayoutTests`, `GroupSettingsCardLayoutTests`, `StatsMonthActionTests`, `AcceptanceGroupOverviewUITests`, `AcceptanceStatsMonthUITests` |
| 6 · Start | Gruppe und Profil vor dem Cachezugriff wiederherstellen. Nur ein erfolgreich gelesenes Journal darf als leer gelten. Ältere Speicheraufträge, Transfers, Löschungen und bereits bestätigte Bewertungen korrekt zusammenführen. | `AppLaunchSelectionUITests`, `MovieJournalBaselineTests`, `MovieRatingMovieJournalIntegrationTests`, `PerformanceStartTests` |
| 6 · Statistik | Beiträge und Profilwerte bei beiden Anzeigemodi erhalten. Ersten lokalen Stand vor den optionalen Personendaten veröffentlichen. Überholte Generationen zurückweisen. | `StatsSnapshotParityTests`, `StatsIncrementalPublicationTests`, `StatsIncrementalRaceTests`, `PerformanceStatisticsTests` |
| 6 · Besetzung und Caches | Nur passende aktuelle Filmquellen ändern. Fehler, leere Erfolge, Transfers und A→B→A getrennt prüfen. Leeren Appcache, vorbereitete Dateien und erneut verwendete Bitmaps unterscheiden. | `OptionalCastBatchTests`, `OptionalTailSafetyTests`, `OptionalTailRetryAndJournalTests`, `PerformanceCastTailTests`, `PerformanceCachesTests` |
| 9 · Kalender und Reminder | Persönliche Wahl, Systemannahme und Beleg getrennt prüfen. Ein gültiger Doppeltap öffnet genau einmal nach gesichertem Entwurf und allen Sheetenden. Fehler erlauben Retry. Falsche Empfänger und veraltete Termine erhalten keine Öffnungsrechte. | `ReminderCalendarHandoffTests`, `ReminderJourneyOpeningTests`, `ReminderJourneyInvalidationTests`, `ReminderRatingHandoffTests`, `ReminderRatingIdentityTests`, `AcceptanceReminderUITests` |

## Tatsächlich ausgeführte Referenzläufe vor PR 5

**UI-Auswahl mit FIX10** · Im Debug-Lauf `ui` auf dem iPhone 17 Pro
Simulator unter iOS 26.5 bestanden zusammen 14 von 14 Methoden, keine wurde
übersprungen. Die Auswahl steht in `Tools/TMCSimulator/run.py` unter
`UI_CHECKS`. Die Sprachreihenfolge blieb an den beiden Messpunkten gleich.

| Bestandene Methoden | Umfang der Auswahl |
|---:|---|
| 3 | Filmwahl bis Abschluss mit Textbeitrag und „Speichern & weiter“, Öffnen zum Beginn, Ablehnung nach Fokusende |
| 3 | Entwurf nach Neustart und Abgabe, direkte Erreichbarkeit von Fazit und Kommentar, gespeicherte Kriterienansicht |
| 1 | Doppelter persönlicher Tap bei laufender App mit angehaltenem Schreiben und erneutem Laden des letzten Textes |
| 3 | Gruppenwechsel bei größter Schrift, Oktoberlisten aus zwei Jahren, Kalenderwechsel zwischen Raster und Agenda |
| 3 | Kontext in allen fünf Tabs, Einstellungen und Diagnose, zweite Seite der Filmsuche |
| 1 | `testCollectionScrollMetrics` im kurzen Modus mit 100 Filmen |

**Eigener Messlauf mit FIX10** · Laut `PR5-Messwerte.zip` bestanden beide
Methoden der `ShellPerformanceUITests`. `testCollectionPerformance` lieferte
60 von 60 Proben mit Datenversion 1. `testCollectionScrollMetrics` lieferte
bei 5.000 Filmen vier Zeit- und Speicherreihen mit je fünf Werten. Die
vollständige Unit- und UI-Suite ist durch diese zwei Referenzläufe nicht belegt.

## Nativ belegt mit PR 5

Der Vergleichsexport bestätigt einen erfolgreichen Debug-Lauf mit beiden
`ShellPerformanceUITests` im Simulator. Die 60 Sitzungen durchliefen Laden,
Clubfreigabe, bedienbare Planungsaktion, lokale Statistik vor und nach dem
optionalen Nachlauf sowie die Scrollstrecke. Der separate Scrolltest lieferte
vier vollständige Messreihen. Die im Test absichtlich fehlgeschlagenen
lokalen Antworten gehören zu den erfolgreichen Prüffällen.

## Weitere Abnahme nach PR 5

1. **Simulator** · Vorhandene Ergebnisse für `unit`, die 14er-Auswahl
   `ui` und die vollständige Suite `full` dem jeweiligen Stand zuordnen.
   Für fehlende Läufe `Tools/TMCSimulator/TEST.command` auf einem eigenen
   iOS-Simulator verwenden. Fehler, übersprungene Tests, Warnungen und
   Sprachvergleich je Lauf dokumentieren. Der Leistungsvergleich ist ein
   separater Lauf und muss für diesen Stand nicht wiederholt werden.
2. **Zwei Testgeräte** · In privater und geteilter Testgruppe den Weg von
   der Terminabstimmung über Verschiebung, Filmwahl und Beginn bis zur
   Bewertung durchspielen. Offline abschließen, neu starten und online
   abgleichen. Für den gewählten Film genau einen Abschluss, eine Übernahme
   nach „Gesehen“ und einen eigenen Beitrag prüfen.
   Den Fall mit bereits gesehenem Film ohne Datum gesondert prüfen.
3. **Kalender und Systemmitteilungen** · In beiden Detailansichten den
   EventKit-Dialog abbrechen und speichern. Nur Speichern erzeugt eine
   Kopie. Berechtigung ausdrücklich anfordern, ablehnen, in Einstellungen
   erlauben und nach Rückkehr prüfen. Eine echte Mitteilung bei offenem
   Entwurf sowie bei geschlossener App antippen. Beim Kaltstart erst nach
   Laden, Splash und gegebenenfalls Quickstart genau ein Ziel öffnen. Nach
   bestätigter Terminänderung darf ein alter Hinweis den Abend nicht öffnen.
4. **Zwei echte iPad-Fenster** · Je einen Entwurf offen halten. Nach dem
   Tap beide Texte erneut laden und beide Sheetenden prüfen. Nur ein Fenster
   darf navigieren. Der Modelltest mit zwei Registrierungen deckt diese
   Geräteprüfung nicht ab. [Reminder-Prüfweg](TMC_ABSCHLUSS_PR2.md)
5. **VoiceOver und Darstellung** · Auf kleinem iPhone und in schmaler
   iPad-Ansicht mit größter Schrift die Mitglieder, Monat, Jahr und Filmzahl
   anhören, Fokusfolge und Doppeltap prüfen. Hell und Dunkel, erhöhten Kontrast,
   reduzierte Transparenz und Bewegung einbeziehen. [Gerätefälle](TMC_ABSCHLUSS_PR3.md)
6. **Start und Release** · Beim normalen Homescreen-Start Gruppe, Profil,
   Jahresanzeige und Sprachreihenfolge kontrollieren. Den Prüfwert im
   normalen Debug-Build gesondert prüfen. Der [Sprachwechsel auf dem iPhone](TMC_TESTISOLATION_FIX02.md)
   bleibt ungeklärt. Release separat bauen und auf Testhardware mit Instruments
   Start, Statistik und Scrollen aufzeichnen. App Launch, Time Profiler,
   Hangs, Animation Hitches und Allocations nach dem [Profilierungsweg](TMC_ABSCHLUSS_PR4.md)
   verwenden. Gerät, Build, Datenstand und Befunde je Lauf festhalten.
