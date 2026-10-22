# Sichtungsdatum: unbekannt bleibt unbekannt

## Geltung und Semantik

Verbindlicher Anschlussvertrag ab TMC-CLUB-ALLTAG-PR 1/8. Er ersetzt ausschließlich die historische Aussage in den UX-PR-5-Notes, dass ein undatierter Gesehen-Film beim Öffnen heute erhält. Die bestehenden Runtime-, Discovery-, Refresh-, Bewertungs-, Entwurfs-, Queue-/ACK- und Navigationsverträge gelten weiter.

`Movie.watchedDate == nil` bedeutet **Datum unbekannt**, unabhängig von der Listenmitgliedschaft. Es ist weder heute noch ein noch nicht initialisierter DatePicker-Wert. Es gibt keine Migration, keine nachträgliche Korrektur vermeintlich falscher Daten und keine Heuristik über Alter oder Entstehungszeit vorhandener Datumswerte.

## Lesen und Lifecycle

- Öffnen, erneutes Erscheinen, Tab-/Layoutwechsel, Rating-Öffnen/-Schließen und reine Store-Veröffentlichungen verändern das Datum nicht. `handleOnAppear` initialisiert keine persönlichen Modellfelder. Es gibt keine `localWatchedDate`-`onChange`-Rückkopplung.
- Persönliche Angaben werden über die aktuelle Film-ID und die ursprüngliche Liste aus dem vorhandenen MovieStore gelesen. Auch historische Leerzeichen in Ort/Vorschlagenden bleiben beim Lesen erhalten. Ausschließlich ausdrückliche Menüaktionen verwenden die bisherige Textnormalisierung.
- Das bestehende Onboarding zählt Detailöffnungen weiter. Seine Defaults und die Anbieter-Landpräferenz können dieselben injizierten UI-Defaults nutzen. Das ist kein Film-Schreibauftrag.
- Bestehende TMDb-Anreicherung bleibt möglich. Nur tatsächlich veränderte Metadatenfelder dürfen weiterhin ihren bisherigen Movie-Schreibauftrag auslösen. Ihr Patch enthält kein Sichtungsdatum; ein bereits passender Patch erzeugt keinen Auftrag. Die persönliche Datumsauswahl darf keinen alten Movie-Snapshot zurückschreiben.

## Bewusste Bearbeitung

| Zustand / Aktion | Ergebnis |
|---|---|
| Kein Datum | „Datum unbekannt“ und „Datum ergänzen“. |
| Datum vorhanden | Vollständiges Datum, „Datum ändern“ und „Datum entfernen“. |
| Ergänzen / Ändern öffnen | Ein flüchtiger Auswahlauftrag erfasst UUID, Film-/Listen-/Aktivierungsziel und ursprüngliches optionales Datum. Nur der native DatePicker erhält einen nichtoptionalen Vorschlag. |
| Picker bedienen | Ändert ausschließlich lokalen Formularzustand. |
| Speichern | Prüft Auftrag, ursprüngliche Aktivierung, aktuelle Film-ID, ursprüngliche Listenmitgliedschaft und unverändertes Ausgangsdatum; setzt dann ausschließlich `watchedDate` am neuesten Film. |
| Unverändert speichern | Kein Modellwrite und kein neuer Filmqueueeintrag. |
| Abbrechen / interaktiv schließen | Verwirft ausschließlich den passenden Auswahlauftrag. Kein Modellwrite. Ein alter Dismiss darf keinen neueren Auftrag schließen. |
| Datum entfernen | Bewusste Aktion setzt `nil`, sofern aktuelles Datum und ursprüngliches Ziel noch passen. Es erfolgt keine Ersetzung durch heute. |

Eine externe Datumsänderung während der Auswahl macht deren alten Ausgangswert ungültig; das Formular erläutert, dass es neu geöffnet werden muss. Ein durch die vorhandene Store-Schreibgrenze abgelehnter Save schließt das Formular nicht als Erfolg.

## Identität und Schreibgrenzen

`MovieDetailPersonalInfoEditor` ist ausschließlich flüchtiger Präsentationszustand. Er erstellt keinen Movie-, User-, Night-, Goals- oder Gruppenstore. Er verwendet den existierenden MovieStore und dessen übergebene Filmbindung.

`MovieDetailEditTarget` enthält Film-UUID, ursprüngliche Liste, vollständigen `MovieRatingWriteContext` mit `activationID` und eine sitzungsinterne Zielrevision. Die erste Aktivierung bleibt für die Lebensdauer dieses Editors maßgeblich. Eine andere Gruppe oder A → B → A verleiht alten Bindings, Auswahlen, Rückrufen oder Metadatenaufträgen keine erneuten Rechte. Auch ein Filmwechsel hin und zurück erzeugt eine neue Zielrevision. `nil` und eine ausdrücklich `default` benannte Gruppe werden nicht gleichgesetzt. Anzeigenamen werden niemals als Identität verwendet.

Jeder Setter löst vor seinem synchronen Write den neuesten Film auf, prüft zusätzlich die ID der weiterhin übergebenen Bindung und die ursprüngliche Listenmitgliedschaft. Entfernte oder verschobene Filme werden nicht wiederhergestellt. Veraltete indexbasierte Bindings können keinen inzwischen anderen Film überschreiben. Die Library-Destination prüft zusätzlich die ursprünglich aufgelöste Liste vor ihrem Setter.

Metadatenaufträge erfassen das Ziel **vor** dem Taskstart. Vor Beginn, jeder Veröffentlichung im vorhandenen Koordinator und dem Patchwrite müssen Aktivierung, Zielrevision, Film-ID, Listenmitgliedschaft und TMDb-ID weiterhin passen. Die bisherigen Anfrage- und Anbieterrevisionen des Koordinators gelten unverändert. Es gibt keinen Patch-Fallback in eine verwaiste Filmbindung.

Ort und Vorschlagende behalten ihre Menüoptionen und bisherige Bearbeitungssemantik: Ort schreibt weiterhin nur für Gesehen, Vorschlagende auch im Backlog. Datumsbearbeitung ist gruppenbezogen und erzeugt keine Profilzuordnung oder Bewertung. Die profilgebundenen Ratingabläufe und ihre eigenen Handoffs bleiben unverändert.

## Ausdrückliche Gesehen-Aktionen und nächste PRs

„Als gesehen markieren“ darf bei fehlendem Datum weiterhin heute vorbelegen und erhält ein bereits bekanntes Datum. Der vorhandene Listenwechsel und die Movie-Queue bleiben zuständig. `MovieStore.addMovie(... setsWatchedDateIfMissing:)` bleibt bytegleich: Nur ein ausdrücklich angeforderter Gesehen-Add mit `true` ergänzt ein fehlendes Datum. Backlog-Adds setzen keines.

Spätere Filmabend-PRs müssen zwischen dem Lesen eines vergangenen/laufenden Filmabends und einer ausdrücklich bestätigten Abschlussaktion unterscheiden. Eine solche neue Abschlussaktion darf ihre Datumsregel ausdrücklich festlegen; das Öffnen ihres Details darf nie selbst eine Sichtung datieren. PR 1 führt keinen Filmabendabschluss, keine neue CloudKit-Spalte und keine neue Entwurfs-/Refresharchitektur ein.

## Statistik und Timeline

Die unveränderten `StatsSnapshotBuilder` und `TimelineSnapshotBuilder` schließen Filme ohne Datum bisher aus ihren datumsbezogenen Auswertungen aus, auch bei `.all`. Ihre Regeln, Filter, Kalender und Zeitzonen bleiben unverändert. Ein bloßes Öffnen darf weder ihre Movie-Inputs noch ihre Filterergebnisse ändern. Bewusstes Ergänzen oder Entfernen darf die Ergebnisse nach den vorhandenen Regeln verändern.

## Abnahme

Neue Tests verwenden eigene DataSafetyResources, eigene UI-Defaults und Entwurfswurzeln, lokale Metadatenquellen und einen offline geschalteten MovieCloudSyncCoordinator mit rein lokalem Transport. Sie prüfen reale Detail-Appearance-/Tab-/Layoutpfade, Modell- und Dateiparität, unveränderte ausstehende Mutationen samt Token, bewusste Datumsaktionen, veraltete Auswahl-/Dismiss-/Menübindungen, Gruppen-/Film-/Listenwechsel sowie Statistik-/Timeline-Parität. Die UI-Tests ergänzen die bestehende isolierte Detail-Fixture; bestehende Testdateien bleiben unverändert.

Swift-Grammatik-/Quellintegritäts- und Installerprüfungen ersetzen keine Swift-Typprüfung. Die tatsächlich ausgeführten Prüfungen stehen im Patchpaket; Debug/Release, betroffene und vollständige Swift-/UI-Suite sowie native Geräte-/VoiceOver-Abnahme bleiben ohne Apple-Toolchain lokal offen.
