# TMC-ABSCHLUSS-PR 1/5 – Planung, Abschluss und Bewertung

Stand: 13.11.2026. App und Target: `filmfreaks`.

Der PR verbindet die vorhandenen Roadmappunkte 1–4 über dieselben produktiven
Stores und Speichergrenzen. Nach einem Neustart darf ein zuvor übernommener
Backlogfilm nicht erneut durch Fixtureseeding erscheinen. Deshalb ersetzt eine
bestätigte sitzungsbezogene Vorbereitung die bisherigen Leerlistenprüfungen.
Leere gespeicherte Sammlungen bleiben leer; angefangene oder beschädigte
Vorbereitung wird als Fehler sichtbar erhalten.

Die neue Shell-Abnahme startet mit `-app-shell-ui-test`, einer eigenen UUID in
`TMC_APP_SHELL_UI_SESSION_ID` und `-abschluss-acceptance` plus einer Stufe:
`planning`, `film-selection` oder `started`. Die Vorbereitung jeder Stufe läuft
einmal. Termine, Stimmen, Antworten, Terminrevisionen und Festlegungen entstehen
über öffentliche Produktionsmutationen. Folgestarts laden die echten Dateien.
Die kontrollierte Uhr wird nur ausdrücklich fortgeschaltet. Liveumgebung,
CloudKit und TMDb werden in diesen Tests nicht gestartet.

Zusätzlich wird eine tatsächliche Integrationslücke geschlossen: Polloberflächen
und einige Standardperformer verwendeten die Systemzeit, obwohl ihre Modelle
bereits eine injizierte Uhr besaßen. Die Uhr des vorhandenen Abschlussbesitzers
wird nun bis zur wirklichen Storemutation weitergereicht. Das normale Verhalten
ohne Injektion bleibt aktuelle Systemzeit; ein weiterer Zeitbesitzer entsteht nicht.

## Testzuordnung

| Test | Zusammenhängender Nachweis |
|---|---|
| `AcceptancePlanningJourneyTests.pollsReschedulingCompletionAndRatingShareTheSameDurableIdentities` | Terminpoll mit zwei tatsächlichen Mitglieds-UUIDs, genau ein Ergebnisabend, Replay/Neustart, alte Antworten nach Verschiebung, neue Antworten und bewusste Festlegung, zulässiger Filmpollsieger, unveränderte Event-/Filmidentitäten, Beginn/Home-Fokus, Abschluss, Backlogtransfer und Ratingweitergabe. |
| `AcceptanceCompletionVariantsTests` | Ohne Film bleiben beide Filmdateien bytegleich. Beim Verknüpfen eines bereits gesehenen Films muss die vollständige gespeicherte Filmliste einschließlich unbekanntem Datum, Ort, Ratingidentität und Textbeitrag vor dem Abschluss, danach und nach dem Neustart übereinstimmen. |
| `AcceptanceRecoveryTests` | Unterbrechung nach bestätigtem `movieCommitted`, frischer Journalread, neue Aktivierung, dieselbe Operations-/Transfertokenidentität und unveränderte Pending-Outboxes. Erst die injizierten lokalen Writer bestätigen den Versand. |
| `AcceptanceRatingPersistenceTests` | Tatsächlicher Abschluss, roher mehrzeiliger Textentwurf, neuer Draftbesitzer nach Neustart, unveränderte Datei, Reviewerbindung, Textabgabe und vollständiger Beitragsstatus ohne numerischen Durchschnitt. `hostDidDisappear` allein öffnet kein Folgeziel; erst `didDismiss` erlaubt es. |
| `FixtureSessionSeedTests` | Neuer Persistencebesitzer liest bewusst leere Film-/Backlog-/Mitgliederdateien. Kein erneuter Seed; unterbrochene oder unlesbare Marker erlauben kein Überschreiben. |
| `AcceptancePollClockTests` | Der vorhandene Poll-Modellperformer reicht die injizierte Zeit an echte Storemutationen weiter. |
| `AcceptancePlanningUITests` | Echte ausdrückliche Datumübernahme, Neustart, dieselbe Event-ID und Öffnung des vorhandenen Ergebnisabends. |
| `AcceptanceCompletionRatingUITests` | Echte ausdrückliche Filmübernahme, Home-Fokus nach Beginn, Abschluss, vorhandener Editor und „Speichern & weiter“. Textbeitrag und Abschluss bleiben nach Prozessneustart gespeichert. |
| `AcceptanceDraftRecoveryUITests` | Kalenderdetail beendet sein tatsächliches Sheet vor dem vorhandenen Ratingeditor. Ein gesicherter unabgegebener Entwurf überlebt den Prozessneustart mit exaktem Text. |

Die neuen Fixturevorbereitungstests ergänzen den Nachweis für einen bestätigten
Marker, bewusst leere Film-/Backloglisten und unvollständige Vorbereitung.
Die vorhandenen PollFinalization-, Planning-, FilmFinalization-, CompletionWorkflow-,
RatingContinuation-, Runtime-, Persistence-, Checkpoint- und Handofftests bleiben
maßgeblich für ihre einzelnen Fehlerkombinationen. Die vor PR 1 vorhandenen
Tests samt Assertions und Timeouts bleiben erhalten.

## Testkorrektur vom 13.12.2026

Beim Verknüpfen eines bereits gesehenen Films bestätigt `commitCompletionMovie`
beide Filmcaches durch erneutes Schreiben und Lesen. Die Reihenfolge der
JSON-Objektschlüssel ist dabei nicht festgelegt. Der Test prüft deshalb den
gesamten über `loadMoviesStrict` geladenen Bestand und nach dem Neustart zusätzlich
den neu aufgebauten Store. Der Bytevergleich bleibt für „Ohne Film“ erhalten,
weil dieser Pfad den Filmcache nicht schreibt. Die produktive Persistenz bleibt
unverändert.

## Native Prüfungen auf dem Mac

Hier nicht ausgeführt: Swift-Typprüfung, Debug-/Release-Builds, Unit-/UI-Tests,
Warnungsprüfung und Geräteabnahme. Das Eingangsarchiv enthält den im bestehenden
Scheme referenzierten `TMC-Deutsch.xctestplan` nicht. Vor den Scheme-Testläufen
muss der vorhandene Plan aus dem lokalen Projekt verfügbar sein. Dieser PR
ändert keine Scheme- oder Spracheinstellung und erzeugt keinen Ersatzplan.

Im Projektordner kann zunächst ein vorhandener iOS-Simulator gewählt werden:

```bash
xcodebuild -project filmfreaks.xcodeproj -scheme filmfreaks -showdestinations
```

Danach die Ziel-ID einmal als `TMC_SIMULATOR_ID` setzen und die gezielten neuen
Tests ausführen. Der Filter `filmfreaksTests` im anschließenden vollständigen
Lauf erfasst auch die neuen Fixturevorbereitungstests.

```bash
xcodebuild -project filmfreaks.xcodeproj -scheme filmfreaks -configuration Debug -destination "platform=iOS Simulator,id=$TMC_SIMULATOR_ID" build
xcodebuild -project filmfreaks.xcodeproj -scheme filmfreaks -configuration Release -destination "platform=iOS Simulator,id=$TMC_SIMULATOR_ID" build
xcodebuild -project filmfreaks.xcodeproj -scheme filmfreaks -destination "platform=iOS Simulator,id=$TMC_SIMULATOR_ID" -only-testing:filmfreaksTests/FixtureSessionSeedTests -only-testing:filmfreaksTests/AcceptancePollClockTests -only-testing:filmfreaksTests/AcceptancePlanningJourneyTests -only-testing:filmfreaksTests/AcceptanceCompletionVariantsTests -only-testing:filmfreaksTests/AcceptanceRecoveryTests -only-testing:filmfreaksTests/AcceptanceRatingPersistenceTests -only-testing:filmfreaksUITests/AcceptancePlanningUITests -only-testing:filmfreaksUITests/AcceptanceCompletionRatingUITests -only-testing:filmfreaksUITests/AcceptanceDraftRecoveryUITests test
xcodebuild -project filmfreaks.xcodeproj -scheme filmfreaks -destination "platform=iOS Simulator,id=$TMC_SIMULATOR_ID" test
```

## Verbleibende Geräteprüfungen

- Den gesamten Nutzerlauf auf zwei aktuellen Geräten in isolierter privater und
  geteilter Testgruppe durchführen: Terminpoll, genau eine Übernahme, Verschieben,
  neue Antworten, bewusst festlegen, Filmwahl, Beginn, Abschluss und Textbewertung.
- Offline nach lokaler Annahme, Neustart an bestätigter Journalgrenze und
  anschließenden Versand prüfen. Fremde Antworten müssen über den wirklichen
  Transport eintreffen; CloudKitkonkurrenz wird durch lokale Tests nicht bewiesen.
- Kalenderdetail → Ratingeditor → „Speichern & weiter“ sowie Unterbrechung mit
  offenem Entwurf prüfen. Bei zwei iPadfenstern müssen alle tatsächlichen
  Sheetabschlüsse abgewartet werden.
- VoiceOver, große Schrift, schmale Breite und denselben installierten Build
  über Xcode sowie anschließend vom Homescreen prüfen.

Es gibt keine neue CloudKitspalte, Schemaaktion oder Datenmigration. Der
Quellcode-Rollback im Installer ist keine Rückmigration gespeicherter Appdaten.

Commit-Message: `test: secure planning-to-rating acceptance journey`
