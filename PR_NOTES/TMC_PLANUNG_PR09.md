# TMC-PLANUNG-PR 09/12 – Film übernehmen und Gleichstände auslosen

Implementierung im beigefügten aktuellen Projekt nach PR 01–08. Meilenstein C
ergänzt die Filmabstimmung um ausdrückliche Gewinnerbestätigung und begrenztes
Roulette; derselbe vorhandene Zielabend wird verwendet.

## Umsetzung

- Eindeutige Führung bestätigen; bei Gleichstand ausdrücklich aus den führenden
  verfügbaren Kandidaten wählen oder Unter Gleichstand losen verwenden.
- Ohne gültige Stimmen keinen Sieger behaupten; ausdrücklich aus allen
  verfügbaren Kandidaten losen. Ohne verfügbaren Kandidaten bleibt Festlegen gesperrt.
- Vorhandene Rouletteengine und Stage-/Resultbausteine; Spin schreibt nichts.
  Erst Diesen Film festlegen übernimmt den bestätigten Film und die Methode.
- Gemeinsame PR-06-Intent-/Claim-/Eventcommit-/Result-Recovery und gezielter
  PR-01-Eventpatch mit unveränderten Teilnahmeantworten und gültiger Festlegung.
- Ein Cloudclaim bleibt bis zum tatsächlichen gerouteten Zielread mit angewandtem
  Operationsnachweis als ausstehend sichtbar. Er verändert den lokalen Abend
  noch nicht. Read-back und bestehendes haltbares Aktivitätsjournal begrenzen
  die veröffentlichte Eventübernahme und den finalen ACK.
- Haltbare Filmrevision/Operationshistorie schützt später manuell geänderte
  Filme vor altem Replay. Beanspruchtes, noch nicht zugeordnetes Ergebnis bleibt
  sichtbar; frische ausdrückliche Zulassung gilt nur demselben Film/Ziel.
- Historisches Ergebnis, Methode und Link zum vorhandenen Zielabend bleiben
  lesbar; ein später anderer Abendfilm wird getrennt dargestellt.

## Einbau

1. ZIP vollständig entpacken, Xcode schließen und Install.command doppelklicken.
   Den Ordner wählen, der filmfreaks.xcodeproj, filmfreaks und filmfreaksTests
   direkt enthält. Die gelieferten Hashes verlangen genau die beigefügte Basis;
   fremde Änderungen und Teilinstallationen führen zum verständlichen Abbruch.
2. Install.command benötigt Python 3, wie es über die Xcode Command Line Tools
   bereitsteht. Das Paket erzeugt eine vollständige Quellsicherung mit eigenem
   Rollback.command unter TMC_PR09_Backups. Keine Appdaten löschen/importieren.
3. Zum Zurücksetzen ausschließlich Rollback.command aus dem passenden
   Sicherungsordner starten. Später veränderte Dateien werden nicht überschrieben;
   neue Dateien werden nur bei exakt installiertem Hash entfernt. Quellrollback
   migriert bereits gespeicherte Appdaten nicht in ältere Formate zurück.

## Kurzer manueller Abnahmeweg

1. Zwei bis drei Backlogfilme für einen vorhandenen eigenen Abend abstimmen.
   Eindeutige Führung prüfen; Bestätigung nennt Film, Datum/Ziel, bisherigen
   Filmbezug, Stimmen und Methode. Erst bewusst festlegen. Antworten und
   ausdrückliche Festlegung sowie unbekannte Sichtungsdaten bleiben erhalten.
2. Gleichstand herstellen. Direkte Wahl und Unter Gleichstand losen prüfen.
   Neu losen vor Bestätigung; Spinende allein verändert keinen Abend. Ohne
   Stimmen muss der Hinweis dies erklären; ohne verfügbaren Film keine Übernahme.
3. Während eines Spins Stimme ändern, Kandidaten entfernen/sehen/umzuordnen,
   Gruppe/Profil wechseln und zurückkehren. Eine alte Entscheidung darf nicht
   unbemerkt übernommen werden. Klassisches Backlog-/Presetroulette weiter prüfen.
4. Doppeltap sowie Offline/Neustart an Intent, nach Claim, nach Eventcommit und
   vor finalem ACK prüfen. Derselbe Film und dieselbe Methode bleiben erhalten.
   Zwei Geräte wählen verschiedene Ergebnisse; nur der bedingte Claim gewinnt.
5. Parallel Datum, Film und Notiz bearbeiten; Cancel/Completion und Filmverlust
   prüfen. Notiz bleibt bei zulässigem Patch erhalten; Konflikt lässt den Claim
   als Noch nicht dem Filmabend zugeordnet stehen. Nach Prüfung nur denselben
   Film für denselben Abend erneut ausdrücklich zulassen. Zielverlust rekonstruiert
   keinen Abend und Quellenverlust erzeugt keine Filmkopie.
6. Nach fertiger Übernahme den Abendfilm manuell ändern, weitere Planung ändern
   und altes Replay/ACK/Neustart auslösen. Aktueller Film bleibt bestehen, während
   das historische Abstimmungsergebnis lesbar bleibt. Film-/Rating-/Draft-/Preset-
   dateien und Teilnahmeantworten vor/nach dem Ablauf vergleichen.
7. Ergebnislink mit offenem Ratingeditor, zwei Fenstern und lokalem Sheet prüfen:
   Checkpoint und tatsächliches onDismiss bleiben Voraussetzung. Schmales iPhone,
   iPad/Split View, Accessibilityschrift, VoiceOver, Hell/Dunkel und Reduce Motion
   prüfen; Zustand und Methode müssen auch ohne Farberkennung verständlich sein.

## CloudKit

Keine neue Schema- oder Rechteänderung für PR 09. In der tatsächlich verwendeten
Development-/Production-Umgebung die vorhandene Struktur kontrollieren:

| Recordtyp | Bereits erforderliche Felder | Index |
|---|---|---|
| MovieNightPoll | groupId, pollId, creatorId, revision, payload: String; createdAt, updatedAt: Date | groupId Queryable |
| MovieNightPollBallot | groupId, pollId, memberId, revision, payload: String; updatedAt: Date | groupId Queryable |
| MovieNightEvent | bestehende Identitäts-/Film-/Datum-/Statusfelder und planningPayload, schedulingPayload, completionPayload | bestehende Indizes |
| Movie | bestehender gerouteter Filmrecord samt payload, groupId, isBacklog | bestehende Indizes |

Der vollständige Filmplan und filmApplications liegen im vorhandenen Pollpayload;
Filmrevision/Commitnachweise im vorhandenen Event-planningPayload. Private/Shared
nutzen bestehende Route und Group-Root-Parent. Bekannte UUID-Gruppe ohne Route
bleibt gesperrt und weicht niemals auf Public aus. Aktuelle Film-/Eventreads und
bedingte Recordwrites ersetzen keine globale Cross-Record-Transaktion.

Development mit zwei aktualisierten Geräten in isolierter privater/geteilter
Testgruppe prüfen. Nur falls vorhandene PR-01–07-Struktur noch fehlt, genau diese
nach Prüfung manuell ergänzen und anschließend dieselbe getestete Struktur nach
Production bereitstellen. Keine Rechte, Shares, Gruppenroots oder Daten ändern.
Alle aktiv planenden Geräte aktualisieren; ältere Clients verstehen die neuen
Plan-/Planninginhalte nicht zuverlässig. Hier wurde nichts bereitgestellt.

## Validierung

Tests verwenden isolierte DataSafetyResources und injizierte lokale Dienste;
kein produktiver Datei-/Defaults-/CloudKit-/TMDb-Zugriff. Die konkret ausgeführten
statischen und Installerprüfungen stehen im Lieferpaket VALIDATION.md. Swift,
Xcode und Simulator fehlen hier. Debug/Release, Build for Testing, neue
FilmFinalization-Tests, vorhandene FilmPoll-/Poll-/PollFinalization-/Planning-/
Completion-/Ratingregressionen und die gesamte native Suite bleiben auf dem Mac
auszuführen. Syntaxprüfung ist keine Typprüfung und kein ausgeführter Appbuild.
