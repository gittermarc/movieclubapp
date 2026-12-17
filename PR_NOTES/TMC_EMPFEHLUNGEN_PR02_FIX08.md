# TMC-Empfehlungen · PR 02 · FIX08 · 15.12.2026

## Ausgangslage auf FIX07

Marc meldet den erfolgreichen Unit-Lauf und den Editorfall. Für `entwurf`,
`dialog` und `rest` stimmen die 34 fehlgeschlagenen Testmethoden in
`summary.json` und `tests.json` mit der Auswahl von FIX07 überein.
Bei neun davon endet die Methode mit `signal kill`. Die übrigen 25
liefern eine konkrete fehlgeschlagene Prüfung oder Bedienaktion.
Im separaten Scrollprotokoll ist ein weiterer Fehler belegt.

Der zweite Scrolltest begann um 17:41:53 Uhr MEZ. Das letzte Ereignis
bei 99,63 Sekunden entspricht ungefähr 17:43:33 Uhr. Der Aufruf für
`rest` begann laut Ergebnisordner um 17:42:51 Uhr auf demselben
Simulator. Sein erster Test begann erst um 17:44:32 Uhr. Die Aufrufe
überschneiden sich. Zwei gleichzeitig laufende Testmethoden oder der
Auslöser der Prozessabbrüche sind damit nicht nachgewiesen.

## Zuordnung der Änderungen

| Block | Prüfungen und fachliche Grenze |
|---|---|
| Entwurf, 8 | `AcceptanceReminderUITests`, `AppShellPrecisePushHandoffUITests`, `AppShellRatingHandoffUITests`, `AppShellSettingsRatingHandoffUITests`, `ClubRatingDraftHandoffUITests`. Der gemeinsame Hinweis in `MovieRatingNavigationHandoffStatusView` hat seine Kennung direkt am Text. Die Tests verlangen je eine Retry- und Abbruchtaste. Zwei Pushfälle schalten den Schreibfehler vor der Eingabe ein. Die acht Sekunden für die Retry-Taste bleiben bestehen. Die frühere Vererbung der Kennung ist eine begründete Hypothese. |
| Dialog, 4 | `MovieNightCompletionRatingUITests`, `MovieNightCompletionRecoveryUITests`, `MovieNightEditUITests`, `MovieNightPersonalReminderUITests`. Drei Formulare verwenden einen nativen Alert mit denselben Rollen, Bindungen und Aktionen. Im ausführlichen Fehler des Recovery-Tests war die destruktive Aktion vorhanden. Die Abbrechen-Taste fehlte. Das Herunterziehen im Kalender ist separat zu bestätigen. |
| Scrollen, 2 begonnen | `AppShellLayoutInteractionUITests` wählt das Jahr der tatsächlichen Sichtung des Testfilms, 2023. Das Erscheinungsjahr 2026 bleibt im verifizierten Titel. `ClubHomeAdaptiveAppearanceUITests` prüft beide Darstellungen mit unveränderter großer Schrift in der App. Die Messung beachtet den verfügbaren Bereich und wechselt die Richtung bei überschrittenem Ziel. |
| Scrollen, 8 ohne neues Ergebnis | Der frühere Gesamtlauf liefert die Vergleichsstellen für Clubnavigation, Poster, Aufgaben, zwei Entwurfsansichten, Abschluss, Bearbeitung und Bewertungsfortsetzung. `ClubScrollViewport` und `AppShellUITestCase+ClubScrolling` trennen Startseite, Liste und Formular. Die schmale Testleiste betrifft ausschließlich DEBUG. Die Vorschau verwendet nach einer neuen Eingabe den Fortsetzen-Eintrag. Der Test mit neuem Entwurf verwendet ältere Startdaten. Feststehende Aktionen werden an ihrer Position geprüft. |
| Rest, 6 Bibliothek | `CompactMovieListsUITests`, `CompactMovieListsAccessibilityUITests`, `AppShellRetainedStateUITests`, `ClubHomeLibraryUITests`, zweimal `MovieLibraryRefreshNavigationUITests`. Die kompakte Zurückaktion hat eine eigene Toolbar-Kennung. `ContentMovieDeleteAlert` sitzt über Liste und Raster. Die aktivierte Sortierung steht am Menü. Bei leerem Aktionswert prüft der Test den exakten Menüwert, den passenden Titel und den Ausschluss einer markierten Gegenoption. Ein anderslautender nichtleerer Wert bleibt ein Fehler. |
| Rest, 4 Filmabend | `MovieNightPresentationIdentity` und `MovieNightDetailSheet` trennen Planung, Fortsetzen und neuen Bewertungsweg. Ein bereits angenommener Vorgang kann für dasselbe Mitglied erneut geöffnet werden. Die alte Sitzung erhält nach Profilabwahl keine Rechte zurück. `MovieNightCompletionDatePicker` grenzt die Datumsanzeige ab. `ClubHomePosterHeroUITests` prüft fünf Szenarien. Bei offener oder abgelehnter Antwort lautet der automatische Status gemäß Planungsvertrag „Vorschlag“. Die frühere pauschale Erwartung „Geplant“ widersprach den beiden Eingaben. „Geplant“ bleibt im Voll- und Ohne-Profil-Fall gefordert. |
| Rest, 4 Bewertung | `RatingCompactEditorUITests` prüft Action auf Stufe 3 vor der Abgabe. `RatingContinuationUITests` verwendet dieselbe isolierte Umgebung wie der vorhandene Speichernachweis. Die fixierte Leiste wird direkt geprüft, einschließlich Tastatur, Fortsetzung, letztem Speichern und Abschlussmeldung. Die Ursache des ausgebliebenen Titelwechsels ist noch offen. |
| Rest, 2 Statistik | `StatsPresentationUITests` beschränkt die Filmabfragen auf das aktuelle Blatt für Genre, Ort und Vorschlagende. Kino enthält 1 und 3, nicht 2. `AppShellUITestCase+StatisticsMenu` nutzt nur erreichbare Zeilen des geöffneten Menüs als Gestenbereich. |
| Rest, 6 Übergänge | `AcceptanceDraftRecoveryUITests` öffnet den Abschluss mit langsamer Randgeste. Für die spätere Bewertung bleiben die bisherigen inneren Bahnen erhalten. `AppShellNavigationUITests` macht die Bewertungsaktion im Filmdetail erreichbar. `AppShellPrecisePushUITests` bestätigt den genauen Hinweis bei entferntem Ziel. Push und Einstellungen während einer Abgabe prüfen die tatsächliche Sperre der Entfernung in `RatingDraftUITestDraftFileAccess`. `AppShellRefreshRecoveryUITests` erfasst den Pull-Zähler vor der Geste und während der Sperre. Nur die lokale Testumgebung meldet Rückgabe, Abbruch und aktive Lesezahl. Der Koordinator und die Erwartungen 0 und 1 bleiben unverändert. |

Die neun Abbrüche betreffen die sechs Übergänge sowie `AppShellRetainedStateUITests`,
`ClubHomeLibraryUITests` und `CompactMovieListsAccessibilityUITests`.
Für diese Stellen dienen frühere konkrete Fehler zur Eingrenzung.
Ein erneuter Lauf muss zeigen, welche der alten Fehler noch reproduzierbar sind.

## Regression und offene Abnahme

- `MovieNightDetailActionTests` prüft den Vorgang nach Gruppenwechsel sowie Abwahl mit vier nachfolgenden Identitätsänderungen. Die Tests verwenden die isolierte `CompletionWorkflowFixture`.
- `ContentMovieSourceLookupTests` prüft, dass der Löschauftrag in einer anderen Gruppe und nach Rückkehr in eine neue Aktivierung keine IDs freigibt.
- `ShellViewportGestureTests` prüft zusätzlich die Grenzen der Clubfläche. `NightActionScrollTests` bleibt unverändert.
- `Nachlauf/Auswahl.json` enthält alle Methodennamen. `probe` und `folge` enthalten gemeinsam genau die 44 Methoden der vier angefragten Blöcke. Der Nachlauf sperrt pro Simulator für die Dauer des Aufrufs einschließlich Export. Andere Starter und Xcode müssen separat beendet sein.
- Zuerst `unit`, dann `probe` und `folge`. Zusätzlich bleiben die Absicherung des früheren Editorwegs, der vier Dialogwege, der bisherigen Such- und Gruppenfälle, der breite iPad-Lauf und der Gesamtlauf relevant. `full` enthält die übrigen UI-Regressionen. Jeweils nur einen isolierten Simulatorlauf starten.
- Hier wurden keine nativen Builds oder App-Tests ausgeführt. Messmatrix, Abnahme bis Abschluss-FIX10, Schema, Signing, Testplan, Sprachen und Zugriffssperren bleiben erhalten.
