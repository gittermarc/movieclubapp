# TMC-KALENDER – PR 5/5: persönliche Reminderbedienung

Stand: 28.10.2026. App/Target und unverändertes Scheme: filmfreaks.

Roadmappunkt 9 ist im vereinbarten Umfang im produktiven Quellstand integriert.
Die Kalenderkopie, dauerhafte ausdrückliche Gerätewahl, Systemregistrierung,
Quellen-/Lifecycleanschlüsse und sichere Tapnavigation verwenden PR 1–4.
Native Builds, Typprüfung, Warnungsprüfung und Unit-/UI-/Gerätetests sind hier
ohne Swift/Xcode nicht ausgeführt. Die folgenden Schritte sind die offene
native Abnahme, keine behaupteten Testergebnisse.

## Änderung

Der persönliche Bereich beider Detailhosts zeigt das tatsächliche ausgewählte
Profil einschließlich UUID und Gruppe. Ein gewöhnliches aktuelles Mitglied
kann Aus, 30 Minuten, 2 Stunden oder 24 Stunden ausdrücklich speichern.
Kalenderübernahme, Teilnahme, Festlegung und Abstimmung aktivieren nichts.
Wunschannahme, Addannahme und zuletzt bestätigter offener Systemauftrag besitzen
eigene Status; Fehler erhalten Wunsch und Eingaben. Die Übersicht in der
bisherigen Planung hält Gruppe/Profil-UUID eindeutig getrennt und bietet
Prüfen/Ausschalten über dieselbe Formulargrenze.

Der Start fragt Mitteilungen nicht mehr automatisch an. Delegate und APNs
bleiben erhalten; derselbe NotificationsPermissionManager liest tatsächliche
Einstellungen und fragt ausschließlich nach ausdrücklicher Aktion bei
notDetermined. Denied bietet Systemeinstellungen, provisional/ephemeral
verspricht keinen lauten Hinweis. Rückkehr liest erneut.

Vor neuen Präsentationen werden bestehende Mehrfenster-/Ratinghandoffs
verwendet. Ungespeicherte Auswahl verlangt eine Entscheidung. Montage und
echte innere/äußere Sheetenden bleiben getrennt. Späte Rückmeldungen bleiben an
den ursprünglichen Schlüssel gebunden. Die Aktivitätsdetailhosts sichern
zusätzlich ihr wirkliches äußeres Sheetende.

## Kurzer durchgehender manueller Weg

Die folgenden Schritte mit einem Testclub und gewöhnlichem Mitglied durchführen.
Keine produktiven Kalender oder echten Berechtigungsdialoge in automatisierten
Tests verwenden. Berechtigungs-, Kapazitäts- und gehaltene IO-Varianten über
injizierte Clients aus den neuen isolierten Tests abnehmen; reale Gerätedialoge
nur im bewussten manuellen Test.

1. **Kalender und beide Hosts:** Einen automatisch geplanten und einen ausdrücklich
   festgelegten Zukunftsabend im Club und Kalender öffnen. Namen, Gruppe, Titel,
   Start und veränderbaren Endvorschlag prüfen. Editor abbrechen: kein Beleg.
   Speichern: eigener Kalenderstatus. Erneut öffnen: weitere Kopie wird ausdrücklich
   erkennbar. Kalenderübernahme hat keinen Reminder erzeugt.
2. **Wunsch gegenüber System:** Reminderformular öffnen, Profil-UUID prüfen,
   30 Minuten/2 Stunden/24 Stunden wählen. Vor Speichern existiert kein Opt-in.
   Ungespeichert schließen: Weiter bearbeiten erhält die Wahl; Verwerfen erhält
   den bisherigen Wunsch. Speichern bei gehaltenem Add: dauerhaft gespeicherter
   Wunsch, noch kein Systembeleg. Add freigeben: tatsächlichen passenden offenen
   Auftrag prüfen. Add-/Read-back-Fehler und ausdrücklichen Retry prüfen.
   Authorized, provisional, denied, notDetermined und temporären Settingsfehler
   injizieren. Kein automatischer Prompt beim Öffnen oder Start, bei denied
   Einstellungen statt Promptloop, bei provisional möglicher leiser Hinweis.
3. **Verschieben und Generation:** Freitag→Samstag verschieben, Vorschlagpause
   und Entfernung des alten Requests prüfen. Neu festlegen und neuen Zeitpunkt
   prüfen. Danach Samstag→Freitag: alte Generation darf nicht wieder gelten.
   Offene eigene Teilnahme bleibt offen; keine stellvertretende Zusage.
4. **Pause und Ende:** Aktuelle eigene Absage pausiert. Eventabsage, Completion,
   Entfernen/Wiedereinsetzen sowie bestätigten Mitglieds-/Zugriffsverlust prüfen.
   Terminale Wünsche bleiben beendet, auch nach Wiederöffnen. Ein erneutes
   Aktivieren braucht eine neue ausdrückliche Wahl mit aktuellen Leserechten.
5. **Fenster und Neustart:** In zwei Fenstern alten Add und Remove halten,
   währenddessen Aus, Termin-/Profil-/Gruppenwechsel und A→B→A durchführen.
   Alte Antworten zuletzt freigeben: kein fremder Erfolg, keine Wiederbelebung.
   Neustart erhält Wünsche und prüft tatsächliche Systembelege neu. Fremde,
   unbekannte und ff.act.-Mitteilungen bleiben unverändert.
6. **Reminder antippen:** Kaltstart mit gehaltenem Splash/Quickstart und Tap bei
   offenem Rating testen. Checkpointfehler hält den Editor und verlangt Retry.
   Tatsächliches inneres und äußeres Sheetende müssen vor passender Navigation
   liegen. Falsches Profil und veraltete Hinweise erklären; manuelle Auswahl und
   ausdrückliches Erneut öffnen verwenden. Kalender/Reminder erzeugen keine
   Sichtung, Teilnahme, Completion oder Bewertung.
7. **Kapazität und Übersicht:** Mehr Wünsche als verfügbares 32er-Appbudget
   speichern, auch fremde Pendingrequests injizieren. Früheste planbare Hinweise
   werden berücksichtigt. Zurückgestellte bleiben sichtbar und gespeichert.
   In der Planungsübersicht geplante/pausierte/zurückgestellte Wünsche prüfen,
   ausdrücklich ausschalten und bestätigte Entfernung verfolgen. Zwei gleich
   benannte Profile mit verschiedenen UUIDs bleiben getrennt.
8. **Bestehende Wege und Gestaltung:** Abschließen, Entwurf, Speichern & weiter,
   Edit- und FilmPollformulare in beiden Hosts erneut prüfen. Während eigener
   Kalender-/Reminderpräsentation keine konkurrierende Form. Kleines iPhone,
   iPad Split View, größte Schrift, lange Namen, VoiceOver, Hell/Dunkel,
   erhöhter Kontrast und Reduce Motion prüfen. Kalenderkopien bleiben eigenständig:
   Reminder-Aus löscht sie nicht; Änderungen werden nicht automatisch übertragen.

Bereits hinterlegte Hinweise können ohne geöffnete App erscheinen. Änderungen
anderer Geräte wirken erst nach Empfang aktueller Daten in dieser App. Kein
Always-on-Versprechen, keine Zustellgarantie und keine Backgrounderweiterung.

## Native Tests

Neue Tests liegen unter PersonalPlanning/ReminderUI sowie in
MovieNightReminderOverviewTests, MovieNightReminderOverviewLayoutTests,
MovieNightCalendarWindowHandoffTests, NotificationsPermissionBootstrapTests und
MovieNightPersonalReminderUITests. Die UI-Fixture verwendet ausschließlich
lokale injizierte Dienste, UTC-Uhr/Kalender und Locale de_DE, ohne globale
Einstellungsänderung. Bestehende PR-1–4- und Planungs-/Completion-/Discovery-/
Refresh-/Startup-/Quickstart-/Rating-/Runtimeprüfungen vollständig erhalten
und anschließend mit unverändertem Scheme ausführen. Debug und Release samt
Warnungen prüfen. Statische Grammatik ist keine Swift-Typprüfung.

## Installation und Commit

Die Lieferung enthält vollständige neue/geänderte Dateien, SHA-256-Manifest,
INSTALL.command und ROLLBACK.command. Installation prüft Ausgangsdateien und
geschützte Konfiguration vor der ersten Änderung, sichert ersetzte Dateien und
prüft den installierten Stand. Rollback verweigert das Überschreiben späterer
Bearbeitungen. Ein Quellrollback verändert weder Appdaten noch Kalendereinträge.

Committext:

```text
feat(planning): complete personal reminder controls and calendar series

Add explicit per-device reminder choices and UUID-scoped planning overview.
Reuse confirmed preferences, system reconciliation and cross-window handoffs.
Require user action for notification permission; preserve calendar copy flow.
Add isolated UI/model coverage and document native acceptance still pending.
```
