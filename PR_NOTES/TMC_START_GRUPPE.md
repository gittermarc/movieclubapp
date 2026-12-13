# Start in der zuletzt aktiven Gruppe

Stand 13.12.2026 nach TMC-ABSCHLUSS 1/5 und Testfix 01.

## Befund

Das Startprotokoll enthält 40 fehlgeschlagene Schreibversuche in der
App-Domain. Betroffen sind unter anderem `CurrentGroupId`, `CurrentGroupName`,
`KnownGroups`, Profil-, Anzeige- und Synchronisationseinstellungen.
Schon der erste Zugriff für den Startzeitpunkt meldet „Path not accessible“.
Die 39 Meldungen zu `com.apple.CloudKit` betreffen das Lesen von
Systemeinstellungen. Aus ihnen folgt kein nachgewiesener Verlust von
CloudKit-Datensätzen. Der konkrete Auslöser der iOS-Zugriffsstörung ist offen.

Die alte Startlogik las Gruppen-ID und Quickstart-Status ausschließlich aus
den Einstellungen. Ohne bestätigten Quickstart öffnete die Shell „Willkommen“.
Die Protokollkopie enthält keinen eigenen Schreibfehler für diesen Schlüssel.
PR 1 und Testfix 01 änderten weder diese Logik noch Scheme oder Entitlements.

## Verhalten

- `launch-selection-v1.json` liegt im bestehenden FilmFreaks-Verzeichnis
  unter Application Support. Der serielle Schreiber ersetzt die kleine Datei
  atomar. Eine bestätigte Auswahl hat Vorrang vor leeren oder alten Defaults.
  Sie speichert genau ein Startziel mit optionaler Profil-UUID. Die übrigen
  gruppenspezifischen Profilwahlen bleiben in ihrem bisherigen Speicher.
- Beim ersten Start ohne Datei wird eine lesbare bisherige Gruppen-ID
  übernommen. Ein altes globales Profil wird nur bei passender lokaler UUID
  in dieser Gruppe übernommen. Ohne Gruppen-ID können abgeschlossener
  Quickstart und gespeichertes lokales Profil die lokale Wahl belegen.
  Sonst entscheidet der Nutzer. Keine Wahl anhand der Reihenfolge von Gruppen.
- Der Profilabgleich wartet bei fehlendem Mitglied auf dieselbe UUID oder
  eine manuelle Auswahl. Gleiche Namen reichen nicht aus. Eine gespeicherte
  Gruppe ersetzt keine aktuelle Zugriffsprüfung.
- Das Schließen des Quickstarts ohne Gruppe und „Lokal nutzen“ bleiben
  dauerhaft lokal. Eine unlesbare Startdatei wird beim Start und durch
  Schließen der Einführung nicht überschrieben. Eine ausdrückliche
  Gruppenwahl kann sie ersetzen. Bei Fehlern erscheinen ein Hinweis und
  ein Logeintrag unter `LaunchSelection`. Bei Aktivierung wird eine
  ausstehende Änderung erneut versucht. Ist beim Beenden auch die Datei
  nicht schreibbar, kann nur der letzte erfolgreiche Stand erhalten sein.
- Einlesen der Gruppe und der Darstellungseinstellungen schreibt die
  geladenen Werte nicht sofort wieder zurück. Die App greift nie direkt
  auf die Systemdateien von UserDefaults zu. Andere Einstellungen bleiben
  bei einer anhaltenden Störung dieser Systemablage betroffen.

## Geräteprüfung

1. Über die bestehende Installation aktualisieren. Falls nötig einmal Gruppe
   und Profil wählen. App beenden und auf entsperrtem iPhone vom Homescreen
   starten. Club, Filmstand und Profil auch im Flugmodus kontrollieren.
2. Zu einer zweiten Gruppe wechseln und erneut starten. Danach „Lokal nutzen“
   wählen, erneut starten und Quickstart über das Menü manuell öffnen.
3. Denselben Build aus Xcode starten. Bei fortbestehenden Meldungen die
   Kategorien `LaunchSelection` und `Persistence` sowie die betroffene Domain
   prüfen. Probeweise eine Anzeigeoption ändern und nach Neustart kontrollieren.
   Ein Erfolg der Gruppenauswahl allein bestätigt keine Reparatur von iOS.
4. Entsperrung nach Kaltstart, frühe Pushzustellung und die Übergabe aus
   einem offenen Entwurf prüfen. Gruppenaustritt nur in einer Testgruppe
   prüfen. Für eine Diagnose weder die App löschen noch App-Daten zurücksetzen.
