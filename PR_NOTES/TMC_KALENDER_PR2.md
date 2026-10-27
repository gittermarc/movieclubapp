# TMC-KALENDER-PR 2/5

Persönliche Erinnerungswünsche werden je Gruppe/Mitglieds-UUID/Event-ID
dauerhaft angenommen, bevor ein späterer Systemadapter daraus handeln darf.
Ein reiner Planer liefert reproduzierbare Requests, Auslösezeiten, Nachrichten,
Generation und konkrete Pausen-/Endgründe. Kalenderübergabe und Gruppenplanung
bleiben erhalten. Dieser Schritt enthält bewusst noch keinen Reminder-Schalter
und keine Systemmitteilung.

## Implementierung

- Kleine Module unter `MovieNights/PersonalPlanning/Reminders` trennen
  Datenmodelle, lesende Zulassung, Persistenz, strikte Hülle, Annahmebeleg,
  Zeitplaner und Payload-/Systembelegprüfung.
- Separate atomare JSON-Ablage mit frischen Reads und bestätigtem Read-back;
  serialisierte abwartbare Transaktionen, Operationsretry, sichere Endmarker,
  neue Generationen und Erhalt unbekannter Daten.
- Exakte ursprüngliche UUID, aktuelle Leserechte und Quellenfakten; keine
  Gruppenschreibrechte oder Übernahme aus einer globalen Namensidentität.
- Kanonische Terminidentität, verstrichene Vorläufe, kein Nachholen und
  vorsichtiges 32er-Appbudget einschließlich fremder Pendingrequests.
- Ein schwacher Registrierungsanschluss und zwei Entwertungsaufrufe ergänzen
  den bestehenden Nightstore. Alle PR-1-Kalenderdateien bleiben bytegleich.

## Integration und native Abnahme

1. ZIP entpacken, Xcode schließen und `INSTALL.command` ausführen. Den
   Projektordner wählen, der `filmfreaks.xcodeproj` enthält. Die Ausgangsprüfung
   verlangt den beigefügten PR-1-Stand. Bei Abweichung wird nichts überschrieben.
2. Projekt öffnen. Die synchronisierten Xcode-Ordner nehmen neue Swiftdateien
   automatisch auf; Projektdatei oder Targetzuordnung nicht ändern.
3. Im bestehenden Scheme zuerst alle `MovieNightReminder`-Tests unter
   `filmfreaksTests/MovieNights/PersonalPlanning` ausführen, danach alle
   `MovieNightCalendar`-Tests aus PR 1. Die Tests arbeiten mit kontrollierter Uhr,
   Speicher-/Dateifixtures und vorhandener isolierter Domainfixture.
4. Bestehende Planungs-/Poll-/Completion-, Runtime-/Discovery-/Apprefresh-,
   Rating-/Navigations- und Qualitätstests sowie den vollständigen vorhandenen
   Testplan ausführen. Debug und Release bauen und Warnungen prüfen.
5. In beiden echten Filmabenddetailhosts die persönliche Kalenderkopie testen:
   automatisch geplant/manuell festgelegt, offener eigener Status, Save/Cancel,
   erneute Kopie und lokale Historie. Profil-/Gruppenwechsel während Übergabe
   und anschließende Completion-/Ratingnavigation mit tatsächlichen inneren
   und äußeren Sheetenden prüfen.
6. Für PR 2 keine neue Reminderoberfläche oder Betriebssystemmeldung erwarten.
   Die isolierten Tests sind der Abnahmeweg der jetzt gelieferten Backend-APIs.
   PR 3–5 binden aktuelle autoritative Fakten, sichtbare Wahl und tatsächliches
   Systemergebnis an diese vorhandene bestätigte Grenze an.

## Quellenanschluss für PR 3–5

`set` verlangt einen aktuellen persönlichen Lesekontext; der Aufrufer bewahrt
die Operations-ID für identische Retries. `reconcile` benötigt ausdrücklich
bestätigte Fakten oder ungeklärte Quellenzustände für die vorhandenen Wünsche.
Normale Profil-/Gruppenwechsel sind kein Verlust. Explizite bestätigte
Entfernungs-/Cancel-/Completion-/Zugriffsverlustfakten müssen vor späterem
Wiedereinfügen/Wiederöffnen dauerhaft abgearbeitet werden. Cachedaten allein
beweisen keine vollständige Event-/Antwort-/Mitgliederbasis.

Der zurückgegebene Sollplan ist lokal bestätigt, aber noch keine aktuelle
OS-Registrierungszulassung. Der spätere Adapter prüft seine Quellen-/Lebenslauf-
rechte zusätzlich an seiner eigenen asynchronen Grenze. Für die eigentliche
Nachricht `request.body` verwenden: Es enthält ursprüngliche Gruppenkennung
und Empfänger-UUID neben den Anzeigenamen. `message.body` ist nur die kurze
inhaltliche Zusammenfassung. Rückmeldungen müssen gespeicherten Wunsch,
fachlichen Zustand, Kapazitätszurückstellung und tatsächlichen Systembeleg
getrennt darstellen.

## Ausführung und Rollback

Hier sind Swift und Xcode nicht verfügbar. Build, Typprüfung, native Unit-/UI-
Tests und Geräteabnahme wurden nicht ausgeführt. Tatsächliche Quell-/Hash-/
Installerprüfungen stehen in `VALIDATION.md` im Lieferpaket.

`ROLLBACK.command` verwendet das gemeldete Backup und schützt spätere
Quelländerungen durch Vorabhashprüfung. Es stellt nur die gelieferten Dateien
wieder her. Persönliche Appdaten, Wünsche und Kalenderkopien werden nicht
gelöscht. Es gibt keine Schema-, Signing-, Entitlement-, Sprach-, Concurrency-
oder Deploymentänderung.

## Committext

```text
feat(movie-nights): persist personal reminder choices and add pure scheduling planner
```
