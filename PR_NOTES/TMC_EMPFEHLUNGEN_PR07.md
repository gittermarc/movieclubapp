# Empfehlungen 07/11 · Persönliche Ausblendungen sicher speichern

## Grundlage

Stand 18.12.2026 mit integriertem PR06. Die 665 vorherigen Prüfpfade
stimmen. Marc hat Unit und die Suchauswahl auf PR06 als erfolgreich
gemeldet. Vorherige Abnahmen einschließlich FIX10 und Messnachtrag bleiben
erhalten. Für PR07 steht die Prüfung mit der Apple-Toolchain aus.

## Produktionsanschlüsse

| Bereich | Verantwortung |
|---|---|
| `MovieFeedbackScope`, `MovieFeedbackEntry`, `MovieFeedbackDocument` | Kanonische Gruppe, exakte Mitglieds-UUID, positive TMDb-ID, aktive Änderungs-ID und optionale lokale Anzeigehilfe. Version und inhaltliche Bindung prüfen. |
| `MovieFeedbackArchive`, `MovieFeedbackFiles`, `MovieFeedbackProtection` | Eigene Wurzel, reguläre Dateien, vollständiger Dateischutz, Ausschluss von Sicherungen, atomarer Ersatz, Rücklesen und gezielte Entfernung. Keine Migration der historischen Gruppenordner. |
| `MovieFeedbackStore`, `MovieFeedbackState`, `MovieFeedbackContext` | Ein beobachtbarer Stand für die Fenster. `MovieSearchProfileGuard` liefert synchrone Entwertung. Aufträge bleiben an ihre Originalaktivierung gebunden. |
| `MovieFeedbackDisk`, `MovieFeedbackLease` | Serialisierte Dateiarbeit, erneutes Lesen, widerrufbare Schreibfreigabe. Ein früherer Besitzer kann die Gruppensperre nicht umgehen. |
| `MovieFeedbackLifecycle`, `MovieFeedbackControl` | Dauerhafte Reservierung, bestätigtes Ende, Freigabe und geprüfter Abschluss. Nach Neustart nur autorisierte Arbeit automatisch wiederholen. |
| `CloudKitGroupStore.performGroupRemoval` | Geteilter Ablauf für Löschen und Verlassen nach frischer Zugangsprüfung. Bestehende Empfänger für Startauswahl und Erinnerungen bleiben erhalten. |
| `GroupSettingsView`, `MovieFeedbackCleanupStatus` | Vorhandener geschützter Übergang unmittelbar vor der lokalen Bereinigung. Fehler und ausstehende Aktionen bleiben in der Gruppenverwaltung zugänglich. |
| `FilmfreaksLiveAppEnvironment`, `FilmfreaksLiveAppRoot` | Ein Besitzer für die bestehende Storefamilie und alle Fenster. Keine zusätzliche Startbedingung. |
| `DataSafetyResources.makeMovieFeedback`, `AppShellUITestFixture`, `AppShellUITestStage` | Dieselben isolierten Ressourcen und dieselbe Shell wie für die vorhandenen Sitzungen. Keine Liveumgebung im Testprozess. |

Die Auswahl „Für mich ausblenden“, die direkte Rücknahme in den Filmansichten,
die Offline-Liste und die Filter vor dem Kartenlimit gehören zu PR08.
Der hier verfügbare Speicher und die Fehlerzustände werden im
[Empfehlungsvertrag](../Contracts/MOVIE_RECOMMENDATIONS_CONTRACT.md) beschrieben.

## Neue Tests im Unit-Target

40 Methoden ergeben mit den beiden Parameterreihen 42 Fälle. Die Dateien
für die zusätzlichen Lifecycle-Tests erweitern dieselbe Suite.

| Suite | Geprüfte Eigenschaft |
|---|---|
| `MovieFeedbackArchiveTests` | Erstzustand, bestätigte Leere, Schlüssel einschließlich NFC, UUID und Sonderzeichen, minimale Felder, Dubletten, falsche Identität und Zukunftsversion. |
| `MovieFeedbackFileBoundaryTests` | Getrennte Löschgrenzen von lokal und „default“ auch nach `PersistenceManager.deleteGroupData`, Links, verweigerte und überholte Schreibversuche sowie unsichere Dateiergebnisse. |
| `MovieFeedbackStoreTests` | Neuer Besitzer, letzte Rücknahme, doppelte Entscheidung, ungültige IDs, zwei Fenster und überholte Änderung. |
| `MovieFeedbackRetryTests` | Verweigerter Zugriff, fehlende Rücklesebestätigung, vor oder nach dem Schreiben ausgelöste Fehler, unveränderte fremde Änderung. |
| `MovieFeedbackActivationTests` | Gleichnamige Mitglieder, Verlust und Wiederkehr der UUID, doppelte Identität, falsche Gruppe, neue Aktivierung und veralteter Retry. |
| `MovieFeedbackRaceTests` | Gehaltene Dateioperation, weiterer wartender Auftrag, unmittelbarer Gruppen- oder Profilrundlauf sowie Wechsel nach der atomaren Änderung und vor der Antwort. |
| `MovieFeedbackCacheTests` | Reales Leeren der isolierten Bild- und Metadatenverzeichnisse, gleicher Inhalt beim erneuten Laden. |
| `MovieFeedbackLifecycleTests` | Signalreihenfolge, Offlinebetrieb, Fehler vor und nach bestätigtem Ende, alter Kontolauf, Handoff-Abbruch, autorisierte Wiederaufnahme, verspätete Schreiber und zwei Mitglieder. Einschließlich `MovieFeedbackReservationTests`, `MovieFeedbackRecoveryTests`, `MovieFeedbackRemovalRaceTests` und `MovieFeedbackControlTests`. |
| `MovieFeedbackResourcesTests` | Isolierte Sitzungsgrenzen, geteilter Besitzer und gesperrte bzw. wieder verfügbare geschützte Dateien. |

`MovieFeedbackTestRig` und `MovieFeedbackTestFiles` verwenden die vorhandenen
synthetischen Profile, temporäre Dateien, lokale Dienste und explizite
Haltepunkte. Sie greifen auf keine Messdaten zu.

Referenzen im bestehenden Unit-Lauf sind `RatingDraftPersistenceTests`,
`RatingDraftWriteOrderingTests`, `DisplaySettingsArchiveTests`,
`PersistenceDurableCheckpointTests`, `GroupDiscoveryLocalDataIntegrationTests`,
`SettingsCacheClearFilesystemTests` und `DataSafetyLiveServiceGuardTests`.

## Abnahme auf dem Mac

1. Im aktualisierten Projekt `Tools/TMCSimulator/TEST.command` starten.
   `unit` und einen dedizierten iOS-Simulator wählen. In Xcode bei Bedarf
   im Testbericht nach `MovieFeedback` filtern. Die 42 Fälle und die
   Referenzen sollen ohne Fehler und ohne Auslassungen laufen.
2. Zusätzlich prüft `quick` den bestehenden isolierten Shell-Neustart und
   die Anzeigeeinstellungen. Den Suchstarter aus PR06 nicht wiederverwenden.
3. Beide Läufe mit `TMC-Deutsch` und DataSafety ausführen. Kein physisches
   iPhone, keine Live-Dienste, produktiven Defaults, Dateien oder globalen
   Sprachwechsel. `observation.json` getrennt auf unveränderte
   Sprachreihenfolge und null CFPreferences-Zugriffsfehler prüfen.
4. Bei Problemen bitte `summary.json`, `tests.json`, `observation.json`
   und `xcodebuild.log` soweit vorhanden zurückgeben. Die ausführliche
   Paket- und Installationsprüfung steht im Lieferprotokoll.

Offen sind der native Debug- und Release-Build sowie die Simulatorläufe.
Kein Löschen oder Verlassen einer echten Gruppe zur Abnahme erforderlich.
