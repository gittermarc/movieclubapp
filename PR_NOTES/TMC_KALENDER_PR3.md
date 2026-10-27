# TMC-KALENDER-PR 3/5

Persönliche Wünsche werden jetzt mit tatsächlichen Systemmitteilungen abgeglichen.
Ein Liveadapter liest Settings und Systembestand; ein gemeinsamer Prozessbesitzer
ordnet OS-Mutationen und aktuelle Quellen. Tapweg und sichtbare Bedienung folgen
in PR 4 beziehungsweise PR 5.

## Änderungen

- Injizierbarer UserNotifications-Adapter, UTC-Einmaltrigger und strikte Payloads.
- Stabile persönliche IDs, gezielte Ersetzung/Entfernung mit Readbarriere,
  erhaltene unbekannte/fremde/ff.act.-Requests und tatsächliches PR-2-Budget.
- Serieller Reconciler mit höchstens einem wartenden Plan und zwei Durchgängen
  pro äußerem Auslöser. Gehaltene Adds/Removes werden kompensiert; Addannahme
  und gelesener Pendingbestand bleiben getrennte Belege.
- Bestätigte lokale Quellen-/Wunschübergänge vor Systemarbeit, kleiner separater
  Quellenledger, sichere Accountpause und aktuelle Read-/Mutationshooks.
- Prozessanschlüsse an zentrale Erfolge, lokale Änderungen, Appaktivierung,
  relevante Zeitänderung und Berechtigungszustand ohne zusätzlichen Refresh.
- Bestehender Berechtigungsmanager mit injizierbarer ausdrücklicher UI-Aktion;
  bisherige Bootstrap-/Delegate-/APNs-Verantwortung bleibt erhalten.

## Installation und Rücknahme

1. ZIP vollständig entpacken, Xcode schließen, `INSTALL.command` ausführen und
   den Projektordner mit `filmfreaks.xcodeproj` angeben. Reine Ausgangsprüfung:
   `./INSTALL.command /Pfad/zum/Projekt --check`.
2. Installer prüft alle Ausgangs- und Payloadhashes vor Änderungen und sichert
   betroffene Originaldateien. Abweichungen und Mischstände werden abgewiesen.
3. Projekt im bestehenden Scheme öffnen. Synchronisierte Ordner nehmen neue
   Dateien ohne Änderung der Projektdatei auf.
4. `ROLLBACK.command /Pfad/zum/Projekt` verwendet das protokollierte Backup und
   prüft vor Rücknahme sämtliche installierten Hashes. Spätere eigene Änderungen
   werden geschützt. Appdaten, Wünsche und Kalenderkopien bleiben.

## Native Abnahme

1. Debug/Release im unveränderten Scheme bauen; Warnungen prüfen.
2. Neue Suiten: `MovieNightReminderReconcilerRaceTests`,
   `MovieNightReminderReconcilerEvidenceTests`, `MovieNightReminderProcessOwnerTests`,
   `MovieNightReminderProcessOwnerLifecycleTests`, `MovieNightReminderDomainEvidenceTests`,
   `MovieNightReminderProcessOwnerStartupTests`,
   `MovieNightReminderSourceLedgerTests`, `MovieNightNotificationCodecTests`,
   `NotificationsPermissionManagerTests`.
3. Alle bisherigen `MovieNightReminder`- und `MovieNightCalendar`-Tests ausführen,
   dann Refresh-, Discovery-, Runtime-, Planning-/Poll-/Completion-, Notification-,
   Rating-/Navigations- und Qualitätsregressionen sowie den vollständigen Testplan.
4. Tests verwenden eigene Ressourcen und kontrollierbare Clients. Keine echten
   Dialoge, Systemzeit-/Sprachänderung oder produktiven Accounts für Tests öffnen.
5. Bestehende Kalenderübernahme in beiden Detailhosts prüfen: Save/Cancel,
   Profilwechsel und tatsächliche innere/äußere Sheetenden. Bootstrap/APNs mit
   demselben installierten Build über Xcode und vom Homescreen prüfen.
6. Für PR 3 belegen die isolierten Tests die APIs, Quellenanbindung und gehaltenen
   IO-Rennen. Sichtbare Bedienung und Tapnavigation werden später angeschlossen.

## Prüfgrenze

Swift, Xcode und Simulator sind hier nicht verfügbar. Native Typprüfung,
Builds, Unit-/UI-Ausführung und Geräteabnahme sind offen. Tatsächlich ausgeführte
Grammatik-, Hash-, Paket- und Installerprüfungen stehen in `VALIDATION.md`.
Ein beim OS hinterlegter Request garantiert keine Zustellung. Ohne neue
Ausführung/frische Daten sind fremde Offlineänderungen nicht garantiert bekannt.
Keine CloudKit-, Projekt-/Scheme-/Signing-/Deployment-/Entitlement-/Sprach-/
Concurrencyänderung oder neue Background-Capability ist enthalten.

## Committext

```text
feat(movie-nights): reconcile personal reminders with system notifications
```
