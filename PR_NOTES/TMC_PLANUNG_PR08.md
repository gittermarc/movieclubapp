# TMC-PLANUNG-PR 08/12 – Filme gemeinsam abstimmen

Implementiert am 26.10.2026 im beigefügten PR-07-Stand. Fünf Haupttabs,
MovieNightStore und bestehende persistente Besitzer bleiben erhalten.

## Umsetzung

- Gemeinsame Abstimmungsliste mit Artfilter und geteilten Fehler-/Synczuständen.
- Einstiege im Filmabend und in der klassischen Roulette-Auswahlverwaltung.
- Eigener Zielabend, aktuelle Backlog-/Presetprüfung, Suche, zwei bis zwanzig
  feste Kandidaten, Vorschau und ausdrückliche Bestätigung vor Veröffentlichung.
- Explizit gespeicherte Mehrfachfavoriten, Keine Favoriten, getrennte Rücknahme,
  Ergebnis-/Mitgliederansicht und lesbare historische Kandidaten.
- Titel-/Notizbearbeitung und bestätigter Abbruch durch den Ersteller.
- Originalkontext, Profil-/Quellenlebensdauer, stabile IO-Retry-Identität und
  bestehender Schließschutz. Lesende Links warten auf Ratingcheckpoint und bei
  lokalen Sheets auf tatsächliches onDismiss.

Keine Gewinnerübernahme, Losentscheidung, Film-/Sichtungs-/Rating-/Entwurfs-
oder Presetänderung durch die Abstimmung. PR 09 bleibt getrennt.

## Manueller Abnahmeweg

1. Als aktueller Vorschlagender einen eigenen offenen/geplanten Abend öffnen.
   Film abstimmen wählen, aktuellen Zielabend bestätigen, zwei Filme aus dem
   Backlog markieren, Vorschau bestätigen und veröffentlichen. Erneutes Öffnen
   zeigt die vorhandene Umfrage. Die Artfilter im Planungshub prüfen.
2. Roulette → Auswahlen → Für Filmabend abstimmen öffnen. Eine Auswahl mit
   gültigen, entfernten, gesehenen und fremden Referenzen prüfen. Gründe bleiben
   sichtbar; nur bewusst bestätigte zulässige Filme veröffentlichen. Ohne eigenen
   Zielabend den bestehenden Vorschlagsablauf öffnen und bewusst abschließen.
3. Einen, mehrere und zwanzig Favoritenkandidaten prüfen; Erstellung mit einem
   oder mehr als zwanzig Filmen bleibt gesperrt. Gleiche Titel verschiedener
   UUIDs bleiben getrennt. Presetname/Inhalt und Filmwerte unverändert prüfen.
4. Mit zwei aktuellen Mitgliedern Favoriten ausdrücklich speichern. Keine
   Favoriten speichern zählt geantwortet; Rücknahme zählt offen. Gleiche Anzahl
   Stimmen zeigt Gleichstand. Auf zwei Geräten desselben Profils unterschiedliche
   Baselines speichern: Konflikt erhält lokale Eingaben und verlangt Prüfung.
5. Offline speichern und App neu starten. Dauerhafte lokale Annahme und Sync
   ausstehend bleiben erkennbar. Nach Verbindung/zentralem Refresh prüft der ACK
   denselben Auftrag. Kein Doppeltap/Retry erzeugt einen weiteren Poll.
6. Während eines Entwurfs Datum ändern, Kandidaten entfernen oder Zielabend
   löschen/absagen/abschließen. Aktuelle Lage anzeigen; alte Aktion blockieren.
   Gruppen-/Profilrundlauf und zwei Fenster prüfen. Ziel-/Filmlink mit geänderten
   Favoriten und offenem Ratingeditor testen: Verwerfen/Weiter bearbeiten sowie
   tatsächliches Sheetende respektieren. Titel/Notiz/Abbruch getrennt prüfen.
7. Kleine iPhonebreite, iPad/Split View, große Accessibilityschrift, VoiceOver,
   Hell/Dunkel und Reduce Motion prüfen. Lange Titel/Jahre müssen vollständig
   lesbar sein, Bedienung auch mit Tastatur. Lange Listen öffnen: Poster nutzen
   vorhandene Pipeline; es startet kein neuer Metadatenabruf.

## CloudKit

PR 08 benötigt keine neue Bereitstellung und ändert keine Cloudrechte. Im
verwendeten Container in Development und Production kontrollieren:

| Recordtyp | Vorhandene Felder | Erforderlicher Index |
|---|---|---|
| MovieNightPoll | groupId, pollId, creatorId, revision, payload: String; createdAt, updatedAt: Date | groupId Queryable |
| MovieNightPollBallot | groupId, pollId, memberId, revision, payload: String; updatedAt: Date | groupId Queryable |

Vorhandene Eventfelder einschließlich planningPayload, schedulingPayload,
completionPayload und editPayload unverändert behalten. Private/Shared nutzen
die bestätigte Gruppenroute und Group-Root-Parent; keine UUID-Public-Ausweichroute.
Fehlenden Typ/Index zuerst manuell in Development ergänzen und mit zwei aktuellen
Geräten in isolierten privaten/geteilten Gruppen prüfen. Nur fehlende bestehende
Struktur nach Production bereitstellen, Feldtypen/Indizes kontrollieren und mit
passendem TestFlight-/Production-Build prüfen. Keine Testdaten oder Gruppenrechte
löschen/ändern. Alle aktiv planenden Geräte aktualisieren.

## Validierung

Neue Tests verwenden vorhandene lokale DataSafetyResources, injizierte Dienste,
Uhren und Gates; keine produktiven Dateien/Defaults/CloudKit-/TMDb-Zugriffe.
Quellen-Syntaxprüfung ersetzt keine Swift-Typprüfung. Swift, Xcode und Simulator
fehlen in dieser Umgebung: Debug-/Release-Build, die neue FilmPollUI-Suite,
vorhandene Poll-/Finalization-/Planning-/Completion-/Ratingregressionen und die
vollständige Testsuite müssen in Xcode ausgeführt werden.
