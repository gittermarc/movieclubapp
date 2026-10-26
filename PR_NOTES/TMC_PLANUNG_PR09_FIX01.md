# TMC-PLANUNG-PR 09 – Testnachtrag 01

Grundlage ist die zuletzt ausgelieferte und integrierte PR-09-Version. Der
Nachtrag korrigiert zwei produktive Randfälle und eine fehlerhafte Testvorbereitung.

- Exakt frühere Wiederzulassung: lesende Bestätigung der aktuellen vollständigen
  Cloudhistorie statt sourceConflict. Kein Write und keine alte Baselinefreigabe.
- Mitgliederwechsel während des Losens: sofortiger Abbruch und entwertete
  Inputgeneration; A → B → A belebt keine alte Entscheidung.
- Unbekannter Abschluss: Test injiziert das rohe vorhandene Cloudfeld erst nach
  normaler Eventanlage. Die produktive Versionsprüfung bleibt streng; der Test
  erreicht jetzt tatsächlich die zu prüfende Übernahmegrenze und verlangt den
  unveränderten ursprünglichen Payload.

## Einbau und lokale Abnahme

1. ZIP vollständig entpacken, Xcode schließen, Install.command doppelklicken
   und den Ordner mit filmfreaks.xcodeproj, filmfreaks und filmfreaksTests wählen.
   Der Installer prüft die Ausgangshashes der integrierten PR-09-Version.
2. Zuerst FilmPollApplicationCloudTests und FilmPollFinalizationSurfaceTests
   erneut ausführen. Danach sämtliche FilmFinalization-, PollFinalization-,
   FilmPollUI-/FilmPoll-, Planning-/Completiontests und die bestehende Suite.
3. Manuell bei Gleichstand einen Spin starten und währenddessen den
   Mitgliederbestand ändern. Die alte Auswahl darf nach Rückkehr nicht
   bestätigt werden. Neue Prüfung erfolgt in einer frisch geöffneten Ansicht.
4. Eine nach Zielverschiebung ausdrücklich neu zugelassene Auswahl weiterführen.
   Wiederholung eines älteren identischen Auftrags darf nur die aktuelle
   Historie lesen; spätere Zieländerungen bleiben geschützt.

Sicherung und passender Rollback liegen unter TMC_PR09_FIX01_Backups.
Keine Appdatenbereinigung, Migration oder CloudKit-Schritte nötig. Projektdatei,
Scheme, Signing, Deployment, Entitlements sowie Sprache/Concurrency unverändert.

Hier ausgeführt werden nur verfügbare Syntax-/Paket-/Installerchecks, dokumentiert
in VALIDATION.md des Lieferpakets. Swift/Xcode/Simulator fehlen; es wird kein
nativer Testlauf und kein Appbuild behauptet.
