# TMC-WARNUNGEN-83 – PR 2/2

Stand: 27.10.2026. Abschließende Callback- und Capturebereinigung.

## Integration und Commit

ZIP-Inhalt in den aktuellen Projektordner kopieren, in dem
`filmfreaks.xcodeproj`, `filmfreaks` und `filmfreaksTests` liegen. Vorhandene
Dateien ersetzen; Ordner zusammenführen, nicht ersetzen. Die neue Datei
`filmfreaksTests/AppShell/AppRefreshCompletionDeliveryTests.swift` mitkopieren.
Die bestehende synchronisierte Testgruppe nimmt sie ohne Projektdateiänderung
auf. Scheme `filmfreaks` und deutscher Testplan `TMC-Deutsch` bleiben bestehen.

Commit-Message:

`fix(concurrency): clarify refresh captures and MainActor handoffs`

Keine Datenmigration, CloudKit-Schemaaktion, Rechteänderung oder Appdatenlöschung.
Ein Quellrollback stellt die neun Produktionsdateien und zwei Kontextdateien
wieder her und entfernt die neue Testdatei sowie diese Notiz. PR 1 bleibt dabei
erhalten; keine Datenrückmigration ist erforderlich.

## Tatsächlicher Produktionsumfang

Alle folgenden Pfade beginnen unter `filmfreaks/`.

| Datei | Änderung |
| --- | --- |
| `AppRefresh/FilmfreaksLiveAppEnvironment+Refresh.swift` | Äußere Captureliste ausdrücklich schwach für completion, movies, members, nights und groups; innerer Task unverändert. |
| `MovieNights/Calendar/MovieNightCalendarContentView.swift` | Lokale Film-Poll-Öffnungsaktion ausdrücklich MainActor/Sendable. |
| `MovieNights/PollUI/MovieNightPollListView.swift` | Drei lokale Öffnungsaktionen ausdrücklich MainActor/Sendable. |
| `MovieNights/Roulette/MovieRoulettePresetManagementView.swift` | Lokaler geschützter Öffnungsschritt ausdrücklich MainActor/Sendable. |
| `MovieNights/Roulette/MovieRouletteView.swift` | Lokaler geschützter Öffnungsschritt ausdrücklich MainActor/Sendable. |
| `MovieNights/Sheets/MovieNightDetailSheet/MovieNightDetailSheet+FilmPolls.swift` | Lokale Film-Poll-Navigation ausdrücklich MainActor/Sendable. |
| `MovieNights/PollUI/MovieNightPollEditorProtection.swift` | Lokaler MainActor-Wrapper für onClose an der vorhandenen Dismiss-Grenze. |
| `MovieNights/SelectionFilters/MovieSelectionEnrichmentModel.swift` | Lokaler asynchroner MainActor-/Sendable-Fortschrittscallback mit eigenem schwachem self-Capture; verschachteltes MainActor.run entfällt. |
| `MovieStore/MovieStore+CloudSync.swift` | Nur `_ = try` am bewusst ungenutzten Recoveryjournalrückgabewert. |

Die sieben lokalen Öffnungsaktionen haben den Typ
`@MainActor @Sendable () -> Void`. Ihre Captures verwenden die vorhandenen
isolierten Besitzer sowie ursprüngliche Route-/Kontext-/Präsentationswerte.
Aktionskörper und live beim Ausführen gelesene Prüfungen bleiben erhalten;
keine Sendable-Konformität für Views und keine Zulassungssnapshots ergänzt.
onClose bleibt in der bestehenden Callbackkette unverändert typisiert.
Die lokale Wrapper-Closure wird an der vorhandenen MainActor-/Sendable-Grenze
gebildet; keine Ausweitung auf andere View-APIs.

Der Refresh-Erfolgsguard und die Pushfreigabe bleiben vor dem bestehenden Task.
Es wird kein vorgezogener Guard auf schwache Besitzer ergänzt. Innerhalb des
Tasks wird zuerst Completion-Recovery abgewartet, anschließend werden dieselben
Besitzer und der vollständige ursprüngliche Kontext geprüft, danach folgt
Poll-Finalization-Recovery. Die dauerhaften Besitzer bleiben erhalten.

Beim Fortschritt bleiben Generation und Cancellation vor jeder Veröffentlichung
geprüft. Reihenfolge: completed setzen, Teilergebnisse zusammenführen, receive
aufrufen. Die finale Ergebnisannahme, Consumeridentität, synchrones Entwerten,
ausdrückliches Stoppen, begrenzte Filmzahl und Retry-/Requestbudgetlogik bleiben
unverändert. Der Callback wird weiterhin abgewartet; keine neuen Tasks oder
verlängerten Rechte bei Quellen-/Profil-/Gruppen-/Regionsrundläufen.

## PR 1 und Bildsonderfall

Alle 13 nonisolated Extensions in den zwölf PR-1-Produktionsdateien und beide
DomainIsolation-Testdateien wurden im aktuellen Anhang geprüft und unverändert
erhalten. Ihre Codecs, gespeicherten Formate und Validatoren ändern sich nicht.

`CachedAsyncImage.isRequestCurrent`, dessen Initialisiererparameter,
`CachedImageLoadModel.phase/load` und `PosterImageScope.isCurrent` sind bereits
durchgehend als `@MainActor @Sendable () -> Bool` typisiert. Die tatsächlichen
Aufrufer reichen weiterhin ihre ursprünglichen aktuellen Gültigkeitsprüfungen
weiter. Der Bildpfad einschließlich .task, synchroner Phasensperre, Cancellation,
später Erfolgs-/Fehlerprüfungen, Cacheidentität, Requestsharing, Größenvarianten
und Bildverarbeitung bleibt unverändert.

Ohne Xcode konnte die ursprüngliche Bildwarnung weder reproduziert noch als
verschwunden bestätigt werden. Entsprechend dem Auftrag gibt es hier keine
spekulative Bildänderung. Die native Compilerbestätigung bleibt ausdrücklich offen.

## Tests

Die neue Suite `AppRefreshCompletionDeliveryTests` nutzt den tatsächlichen
`AppRefreshCoordinator.didComplete` und die vorhandene isolierte
`AppRefreshIntegrationProbe` mit kontrollierbaren Gates:

1. Kein Abschlusscallback, solange der letzte Pflichtread gehalten ist; danach
   genau ein Erfolg mit allen vier abgeschlossenen Domainreads.
2. Ein fehlgeschlagener Filmabend-Pflichtread liefert genau einen erfolglosen
   Abschluss und keine erfolgreiche Abschlussmeldung.
3. A → B → A verwirft die gehaltene alte Aktivierung ohne Callback oder
   lastResult-Veröffentlichung; danach genau eine Zustellung der neuen Aktivierung.

Diese Tests beobachten die reale Zustellung und kopieren nicht die
Environment-Recoveryclosure. Die unveränderte Erfolgsschranke verhindert dort
Recovery bei Misserfolg; die unveränderte abgewartete Aufrufreihenfolge sichert
Completion vor Poll-Recovery. Bestehende Domain-Recoverytests prüfen deren
Gültigkeitsgrenzen weiter. Es gibt keinen Teststart der Liveumgebung.

Keine bestehenden Tests, fachlichen Assertions, Sleeps, Timeouts,
Testaktivierungen oder Parallelisierungsregeln geändert. Für die reinen
lokalen Callbacktypen wurden keine Schreibweisen nachbildenden Tests ergänzt.

## Ausgeführte Prüfungen

- Neuen Anhang als eigene Projektbasis vollständig extrahiert: 2.697 Einträge,
  2.569 Dateien, kein weiteres eingebettetes Archiv. Keine ältere Projektkopie
  als Implementierungsbasis verwendet.
- SHA-256-Ausgangsinventar vor Änderungen erstellt; tatsächlichen Lieferumfang
  gegen den aktuellen Anhang abgeglichen.
- Produktionsdiff gegen den Anhang auf die neun oben genannten Dateien begrenzt.
  Refreshkörper, sieben Öffnungskörper und Journalaufrufargumente bleiben exakt
  erhalten. Fortschrittsannahme und Schlussannahme anhand des aktuellen
  Serviceaufrufs und der bestehenden Sessiontests geprüft.
- Swift-Syntaxprüfung aller neun geänderten Produktionsdateien und der neuen
  Testdatei mit Tree-sitter 0.26.0 / Swift-Grammatik 0.7.4: keine ERROR- oder
  fehlenden Syntaxknoten. Das ist keine Swift-Typprüfung.
- Neue Testfixtures, Gates und Callbackerwartungen unabhängig anhand des realen
  Koordinators geprüft. Bestehende PR-1-/Bild-/Recoverytests im Quellstand erhalten.
- Sämtliche Projekt-, Scheme-, Testplan-, Sprach-, Deployment-, Signing-,
  Entitlement-, Runtime-Isolations- und Concurrencydateien unverändert;
  ebenso alle Fachverträge und bestehenden Tests. Keine neuen ungeprüften
  Sendable-Ausnahmen, @preconcurrency, nonisolated(unsafe) oder assumeIsolated.
- ZIP-Struktur, Vollständigkeit, sichere relative Pfade, CRC und exakte Bytes
  der enthaltenen neuen/geänderten Dateien geprüft.

## Offene native Abnahme und konkrete Testliste

Die Umgebung hat weder Swift/swiftc noch Xcode/Simulator. Kein frischer nativer
Ausgangsbefund, keine Debug-/Release-/Testtargetbuilds und keine Testläufe wurden
hier ausgeführt. Die ursprüngliche Aufteilung 83 / 67 / 16 stammt aus dem
Auftrag. Dieser Patch korrigiert die begründeten Grenzen für die 15 übrigen
Meldungen außerhalb des bereits annotierten Bildpfads; tatsächliche Diagnose-
beseitigung, null neue Warnungen und die verbleibende Bildmeldung sind erst
durch den nativen Vergleich bestätigt. Null Compilerwarnungen oder eine grüne
Suite werden hier nicht behauptet.

1. Vor Integration den aktuellen Warnungsbefund nach PR 1 sichern. Danach App
   Debug und Release sowie sämtliche Testtargets mit unverändertem Scheme und
   Testplan bauen. Diagnosen nach Meldung und Ursprungsdatei vergleichen;
   insbesondere die ursprüngliche CachedAsyncImage-.task-Meldung frisch prüfen.
2. `AppRefreshCompletionDeliveryTests`, `AppRefreshCoordinatorTests`,
   `AppRefreshConcurrencyIntegrationTests`, `AppRefreshRetryIntegrationTests`,
   `MovieNightCompletionWorkflowRecoveryTests` und die Poll-Finalization-
   Cloud-/Winner-Recoverytests ausführen. Erfolg, Misserfolg und alte Aktivierung
   müssen die bestehenden Recoverygrenzen einhalten.
3. `MovieNightPollCloseProtectionTests`, `MovieNightPollNavigationTests`,
   `MovieNightPollResultHandoffTests`, `MovieSelectionEnrichmentSessionTests`
   und `MovieSelectionStreamingSessionTests` ausführen.
4. `CachedImageLoadModelTests`, `PosterImageAdmissionTests`,
   `PosterImageRequestCompatibilityTests`, `MovieCloudDirtyJournalTests`,
   `MovieContextSafetyTests` sowie die PR-1-Suite `MovieNightDomainIsolationTests`
   ausführen. Danach die vollständige bestehende Suite einschließlich UI-Tests.
5. Kurzer App-Smoke: Film-Poll aus Kalender, Poll-Liste, Roulette und Preset
   öffnen; bei offenem Rating erst den vorhandenen Checkpoint und tatsächlichen
   Dismiss abwarten. Poll-Editor mit Änderungen behalten/verwerfen und während
   Speichern nicht schließen. Metadatenbatch stoppen und einen Quellen-/Regions-
   wechsel prüfen: späte Antworten dürfen keine alte Auswahl wiederherstellen.

## Umfang und Grenzen

Geliefert werden neun vollständige Produktionsdateien, eine neue Testdatei,
zwei ergänzte Kontextdateien und diese Notiz: 13 Dateien. Keine fachliche
Bereinigung, Datenmigration oder Änderung an Domainbesitz, Navigation,
CloudKit-Schema/-rechten, Bewertungscheckpoint, Entwürfen oder Syncqueues.
Der bereits annotierte Bildpfad bleibt auftragsgemäß unverändert; seine native
Bestätigung und die gesamte native Serienabnahme bleiben offen.
