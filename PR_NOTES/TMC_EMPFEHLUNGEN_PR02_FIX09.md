# Empfehlungen PR 02 · FIX09 · Shell-Testumgebung vollständig initialisieren

## Befund am 16.12.2026

Xcode hat im Debug-Build der App für alle drei Auswahlen dieselbe Zeile
beanstandet. In FIX08 registrierte `AppShellUITestFixture.init(performance:)`
den Rückruf für `holdCleanup` vor der Zuweisung an `searchViewModel`.
Schon das Erstellen der Closure mit `[weak self]` erfordert eine vollständig
initialisierte Instanz. Das betrifft auch `unit`, weil der App-Host vor
dem Teststart gebaut wird. Alle drei Zusammenfassungen enthalten null
Tests. Die Buildmeldungen zählen keine fehlgeschlagenen Testmethoden.

## Änderung und Abdeckung

Der bestehende Block steht unverändert hinter der Zuweisung an
`statsPersonDetailsModel`. Der Rückruf bleibt auf das Argument
`-shell-ui-hold-draft-cleanup` begrenzt. Die isolierte Dateiablage,
der Wechsel auf den MainActor, die Freigabe mit `releaseDraftOperations()`
und die getrennte Checkpoint-Sperre bleiben erhalten.

| Prüfung | Zweck |
|---|---|
| `unit` | Debug-Host kompilieren und vollständiges Target `filmfreaksTests` ausführen |
| `probe` | Sechs Fälle aus Entwurf, Dialog, Scrollen und Rest |
| `folge` | Alle übrigen 38 Fälle, darunter die zwei direkten Nutzer der Entfernungssperre |
| `AppShellPrecisePushHandoffUITests.testPushDuringSaveWaitsForCleanupAndCheckpointsInputTypedAfterSubmission` | Push während des Speicherns und später eingegebener Text |
| `AppShellSettingsRatingHandoffUITests.testSettingsDuringAnExplicitSavePreservesInputTypedWhileCleanupIsHeld` | Einstellungen während der angehaltenen Entfernung und Erhalt der Eingabe |

Die Beilage `Nachlauf` unterscheidet beim Auswerten den Buildabbruch
von einem unvollständigen Testbaum. Sie behält den Xcode-Fehlerstatus,
die UI-ZIP-Ausgabe und die Simulator-Sperre bei. Der Unit-Lauf verwendet
die unveränderte Funktion `Tools/TMCSimulator/run.py` → `execute` mit dem
vollständigen Unit-Target. Im Projekt ändert sich kein Testwerkzeug.

## Offen

Native Kompilierung und alle drei Simulatorläufe auf FIX09 sind offen.
Anschließend bleiben der breite iPad-Lauf und die Gesamtabnahme vorgesehen.
Keine Änderungen an Testmethoden, Assertions, Zeitlimits, produktiven
Diensten, Cloud-Daten, Testplan, Buildkonfiguration oder Sprache.
Die Werkzeugprüfungen und Rücknahmeschritte stehen im Lieferpaket.
