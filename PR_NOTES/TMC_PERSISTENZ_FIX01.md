# TMC-PERSISTENZ-FIX01 · filmfreaks

## Befund am 13.12.2026

Der manuelle Neustart hat den Verlust der Einstellung „Erscheinungsjahr anzeigen“
bestätigt. Das frühere Startlog enthält 40 fehlgeschlagene Schreibversuche in
der App-Domain, das neuere 48. Der jüngste Auszug enthält den Start, aber
keinen eigenen Schreibversuch für den nachträglich betätigten Schalter.
Die erste Meldung im ungepatchten Start betrifft bereits den Startzeitpunkt.
Die bisherige Startauswahl konnte aus ihrer eigenen Datei gelesen werden.

Der Screenshot zeigt zusätzlich die getrennte Suite der `OptionalTailFixture`
mit der Testgruppe `tail-a`. Die Tests liegen im App-Host. Weder der Name
dieser Suite noch ein fehlender App-Prüfwert beweist eine Löschung durch Tests.
Das Projekt zeigt keinen Zugriff auf die internen Preferences-Dateien.
Ein Defekt des iPhone-Speichers oder verlorene CloudKit-Datensätze sind durch
die Meldungen ebenfalls nicht belegt.

Unter **⌘8** den aktiven Haltepunkt in `StatsViewModel.swift` auf Zeile 13
deaktivieren und bei laufendem Test fortsetzen. Im mitgelieferten Xcode-Zustand
ist genau dieser Haltepunkt auf `__deallocating_deinit` in Zeile 14 aufgelöst.
Bei einem späteren echten Fehler die erste rote Testmeldung oder den konkreten
Abbruchgrund sichern. Die persönlichen Xcode-Einstellungen bleiben unverändert.

## Bestehende iPhone-Installation prüfen

1. App und Gerätedaten behalten. Den Patch im Projekt installieren. Im Scheme
   `filmfreaks` den Debug-Build einmal mit ⌘R über die bestehende App spielen.
   Gruppe und Profil prüfen. Unter **Einstellungen → Darstellung** den Abschnitt
   **Lokaler Speicher** ansehen und **Erscheinungsjahr anzeigen** ausschalten.
2. Zurückgehen, die App kurz in den Hintergrund legen und dann ganz beenden.
   Denselben Build ohne weitere Installation auf dem entsperrten Gerät vom
   Homescreen starten. Den Schalter und den Abschnitt getrennt prüfen.
3. Bei Abweichung das iPhone einmal neu starten, entsperren und denselben
   Ablauf zweimal vom Homescreen wiederholen. Keine App löschen, keine
   Preferences-Dateien bearbeiten und keine lokalen Daten zurücksetzen.

| Anzeige oder Logcode unter `DefaultsLaunchProbe` | Bedeutung und nächster Schritt |
|---|---|
| `firstLaunch` | Es lag kein voriger Dateibeleg vor. Nach vollständigem Beenden erneut öffnen. Wiederholtes Auftreten auf demselben Build melden. |
| `confirmed` | Der Prüfwert der vorigen Sitzung ist in dieser Domain vorhanden. Bei wiederholten Schreibfehlern trotzdem keine Gerätemessung freigeben. |
| `mismatch` | Ein Dateibeleg liegt vor, der frühere Wert fehlt oder weicht ab. Die gesicherte Darstellung kann trotzdem korrekt sein. |
| `fileError` | Die separate Prüfdatei ist unzugänglich oder ungültig. Keine Aussage über die Defaults möglich. |
| `sameProcess` | Innerhalb desselben Prozesses ist kein Neustart nachgewiesen. |
| Warnung zur Darstellungsdatei | Noch im selben Prozess „Erneut versuchen“. Ausstehende Eingaben können beim Beenden verloren gehen. |

Der Marker prüft einen einzelnen Wert über Prozessgrenzen. Ein Prozessabbruch
während des Speicherns kann ebenfalls eine Abweichung verursachen. Die
Darstellungsdatei gilt für alle 17 Optionen ab einer ausdrücklichen Änderung.
Zuvor verlorene Einstellungen müssen einmal neu gewählt werden. Andere
Defaults einschließlich der Sync-Metadaten bleiben von der iOS-Störung
potenziell betroffen. Die Sicherung des Installers betrifft nur den Mac.

## Testreihenfolge und Messungen

- Zunächst auf einem eigenen Simulator `DisplaySettingsArchiveTests`,
  `DefaultsLaunchProbeTests` und `PerformanceDefaultsCheckTests` ausführen.
  Diese Tests injizieren Verzeichnisse und Suites. Gewechselte Prozesskennungen
  im Modell testen den Vergleich und ersetzen keinen Prozessneustart.
- In `filmfreaksUITests` die Klasse `DisplaySettingsRelaunchUITests` starten.
  Der erste Fall prüft die echte Jahreswahl nach Neustart mit altem Wert.
  Der andere erwartet unabhängig davon den Prüfwert im zweiten Prozess.
  Bei einer gestörten Suite soll dieser Test fehlschlagen. Das ist auch dann
  relevant, wenn der Schalter korrekt ausgeblendet bleibt.
- Weitere Regressionen stehen in `SERIES_ACCEPTANCE.md`. Nach Deaktivierung
  des Haltepunkts auch `StatsIncrementalPublicationTests` und die
  `OptionalTail`-Tests ausführen.
- Auf einer unauffälligen Destination mit `Tools/TMCPerformance/MEASURE.command`
  zunächst `quick` wählen. Der Messstart prüft Dateibesitz, Suite, Sitzungskennung,
  Migrationsflag, Startflags, Gruppenkontext und Mitglied vor der internen
  Messung. Fehlerhafte Stichproben verwerfen. Ein eigener Dateibeleg erlaubt
  weiterhin die Bereinigung der Messsitzung. Die Vorprüfung ist Teil der
  externen Startdauer. Ergebnisse mit früheren Builds getrennt halten.
- Auf dem betroffenen iPhone mit dem vollständigen Lauf warten, bis der
  Prüfwert wiederholt bestätigt ist, keine entsprechenden Schreibfehler mehr
  auftreten und die isolierten Neustarttests bestehen. Bei weiterem Fehler
  genügen zunächst der genaue Status, die Schalterstellung, der erste
  anonymisierte Fehler mit Domain-Typ und die iOS-/Xcode-Versionen.
  Bei reproduzierbarem Geräteproblem einen Bericht für Apple Feedback
  Assistant mit Zeitangaben vorbereiten. Vor weitergehenden Eingriffen
  die Sicherung der lokalen Daten und ausstehende Synchronisation prüfen.

Die Debug-Prüfung repariert den iOS-Dienst nicht. Sie protokolliert weder
Marker noch Gruppen, Benutzer oder Verzeichnisse. In Release bleibt die
zusätzliche Speicherung der Darstellung aktiv. Native Builds, Tests und
Geräteergebnisse sind offen. Die lokal durchgeführten Prüfungen stehen im
Prüfprotokoll des Pakets.
