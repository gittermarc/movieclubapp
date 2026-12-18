# Empfehlungen 09/11 · FIX01 · Startgruppe der Backlog-Tests

## Lauf vom 18.12.2026

Im Modus `backlog` auf dem iPhone-17-Pro-Simulator mit iOS 26.5 bestanden
die vier Fälle aus `CompactMovieListsUITests` und beide Fälle aus
`MovieLibraryRefreshNavigationUITests`. Die beiden neuen Fälle in
`MovieBacklogRecommendationsUITests` scheiterten in `launchBacklog()`
bei der Prüfung des ersten Films in der kompakten Liste. Damit ist das
Verhalten nach dem Einschalten der Clubsortierung noch offen.

`launchRefresh()` benutzt das lokale Szenario `app-refresh-online`.
`AppShellUITestGroupDiscoveryReader.initialGroupID` ist dort die eigene
private Discovery-Gruppe. Die vorbereitete Shell enthält außerdem die
geteilte Gruppe und die Gruppen A und B. Die bisherige UUID-Erzeugung
vergab den Bereich 00 nur an A und denselben Bereich 01 an alle anderen
Gruppen. Deshalb endete die UUID für „Am Kanal“ auf 0121 statt 0021.
Beide Fehlversuche zeigen viermal denselben Istwert.

## Änderung

`AppShellUITestBacklogTaste.key` trennt die Test-UUIDs der Filme und
Beiträge nach Gruppe. Die private Gruppe erhält 00, die geteilte 01,
A erhält 02 und B erhält 03. Weitere Gruppenschlüssel werden deterministisch
aus Gruppe und Nummer abgeleitet. Die erzeugten Daten stehen ausschließlich
der isolierten DEBUG-Shell zur Verfügung.

`MovieBacklogRecommendationsUITests.launchBacklog` prüft zusätzlich die
vollständige aktive Gruppen-ID nach der ersten Aktualisierung.
`assertFirst` meldet bei Abweichungen auch die gefundene Kennung.
Beide vollständigen Film-UUIDs, die Sortier- und Detailprüfungen, die
Bedienung von „Warum?“ und sämtliche Zeitgrenzen bleiben erhalten.
Kein Eingriff in die produktive App, die Profilberechnung, die Sortierung,
die Gruppenwahl, die Refresh-Logik oder das Testwerkzeug des Projekts.

## Nachprüfung

Im FIX01-Lieferordner nach der Installation `FIX01.command` doppelklicken.
Der Standardlauf `clubgeschmack` prüft gezielt die zwei offenen Fälle.

1. `testClubOrderOpensTheLocalMovieInAllPresentations` muss „Am Kanal“
   zunächst vorne finden. Nach dem Umschalten muss „Helle Nacht“ vorne
   stehen. Regie, Erklärungen und Detail-UUID müssen in allen drei
   Ansichten stimmen.
2. `testClubOrderRestoresStandardOrderAndAcceptsReselectingTheSameSort`
   muss beide Rückwege zu „Titel A–Z“ mit „Am Kanal“ an erster Stelle
   und zwei sichtbaren Filmen bestätigen.

Nur einen isolierten iOS-Simulator mit `TMC-Deutsch`, DataSafety und
lokalen Abhängigkeiten verwenden. Ein erfolgreicher Zweierlauf ist
zusammen mit den sechs vorigen Erfolgen ein gestufter Nachweis.
Ein gemeinsamer Achterlauf ist bei Bedarf mit `--backlog` möglich.
Testbaum und Umgebungsprüfung getrennt auswerten. Ein neuer nativer
Lauf für FIX01 steht noch aus.
