# TMC-EXPORT-PR06/08 · Sammlung auswählen und Datei prüfen

21.12.2026 · App, Target und Scheme `filmfreaks` · [Vertrag](../Contracts/COLLECTION_EXPORT_CONTRACT.md#einstellungen-und-kontrolle)

## Anschlüsse

Die Eingabe enthält die Quellen und Zugriffsprüfungen aus PR01, die Options- und Projektionsebene aus PR02, beide Schreiber aus PR03 und PR04 und den Fensterbesitzer aus PR05. Der korrigierte JSON-Testleser und die drei BOM-Tests aus PR04 FIX01 bleiben unverändert. Für eine neue native Abnahme fehlen Ergebnisdaten.

1. `SettingsView` zeigt nach Darstellung, Empfehlungen und Streaming eine eigene Exportsektion. Ein `NavigationLink` nutzt `SettingsDestination.collectionExport`. `SettingsSearchSection` prüft lokal Export, Sammlung, Bewertungen, Datei, Tabelle, JSON und CSV. Suchtext, Filmtitel und Kommentare verlassen die Ansicht nicht. Die Suche liest keine Filmdaten.
2. `AppShellView.settingsStack` teilt den Fensterhost mit Liste und Ziel. Die vorhandenen fünf Tabs und der Film-Split bleiben bestehen. `SettingsSheetView` aus `ContentRouting` hat keine Shell-Bindung. Dort entfallen Link und Treffer. Nur das Exportziel ersetzt das allgemeine Kontextband durch die lokale Gruppenbezeichnung aus PR05. Das bestehende Menü bietet weiterhin Gruppe und Profil an.
3. `CollectionExportDestination` bindet die gemeinsamen Stores und startet die Öffnung für das aktive Ziel. Die Uhr wird erst bei der Vorbereitung gelesen. Die reguläre Shell verwendet Gerätezeit, Kalender, Zeitzone und Locale nur bei zulässigem Live-Betrieb. Isolierte Szenarien brauchen eigene Abhängigkeiten. Die Shell wechselt kein Konto, startet keine Discovery und lädt für die Auswahl keine Metadaten.
4. `CollectionExportWindow` beendet bei Tabverlust, anderem Pfad, Präsentation, ausstehendem Intent, Kontextwechsel oder Fensterabbau die eigene Öffnung. Die erneuerte Zielkennung unterscheidet auch eine Rückkehr vor dem nächsten Rendern. Die PR05-Beobachtung entwertet bei Bestands-, Profil- oder Zugriffsänderungen weiterhin sofort die Daten. Eine neue Gruppenaktivierung räumt den Einstellungspfad auf.
5. Die Eingabe bindet jede Bearbeitung an die angezeigte Generation. Der bestehende Schreiber erzeugt im Speicher eine Datei. Die Kontrolle bekommt nur `CollectionExportPreview` und die Korrekturaktion. Keine eigene Zählung, Dateibestätigung oder Übergabe.

## Entscheidungen für die Bedienung

- Beide Listen, nur Filme, JSON und keine Zusatzfelder bilden den Start. Für persönliche Beiträge prüft die Sitzung die gewählte Mitglieds-ID auf genau einen aktuellen Eintrag. Clubbeiträge erfordern keine Profilwahl.
- Die Schnellwahl setzt Clubumfang, Namen und Kommentare. Die PR02-Regel verwirft beim Wechsel des Publikums eine alte Backlog-Freigabe. Die Schnellwahl aktiviert weder Orte noch verborgene Bewertungen. Bei gleichem Publikum bleibt eine bewusste Backlog-Entscheidung bestehen. Der Ausschluss beim reinen Backlog erklärt die Reduktion auf Filme.
- Die Hinweise erläutern den Umgang mit fremden Beiträgen, vollständigen Kommentaren, Erkennbarkeit und noch nicht synchronisierten Änderungen. Ein ausgeschalteter Kommentar entfernt keinen Beitrag. CSV erläutert Wiederholungen und die Markierung von Textzellen.
- Die vertikale Lesereihenfolge bleibt auch auf breiten Geräten gleich. Die Karten verwenden die Abstände, Rundungen, Schrift und Akzentfarbe der Darstellungseinstellungen. Undurchsichtige Systemflächen, Umrisse bei höherem Kontrast, auswählbare Zeilen ab 44 Punkten, Textumbruch und getrennte Zustandswerte für VoiceOver vermeiden reine Farbcodes. Bei reduzierter Bewegung bleibt der Fortschritt als Text sichtbar. Eine neue Kontrolle fokussiert den Dateinamen.
- Leere Liste, Arbeitsfortschritt, Abbruch, Fehler beim Schreiben und gesperrte Quelle haben eigene Rückmeldungen. Eine erneute Prüfung nach Zugriffsverlust übernimmt keine Freigaben. „Auswahl ändern“ verwirft nur die Datei.

## Testzuordnung für den Simulator

| Unit-Suite | Neue Methoden | Neue Ausführungen | Nachweisziel |
| --- | ---: | ---: | --- |
| SettingsSearchSectionTests | 2 | 11 | Zehn Suchvarianten, feste Ergebnisse, keine persönlichen Treffer |
| AppSettingsNavigationTests | 2 | 2 | Beide Hosts, genau ein Weg, kein Uhrzugriff, Wechsel der Aktivierung |
| CollectionExportDestinationTests | 1 | 4 | Kurzer Wechsel von Tab, Ziel, Präsentation oder Intent, alte Rückrufe |
| CollectionExportFormTests | 3 | 6 | Schnellwahl, Feldkorrekturen, vier Profilzustände, expliziter neuer Versuch und Widerruf |
| CollectionExportSelectionFileTests | 1 | 3 | JSON und beide CSV-Dialekte, dekodierte Datei, echte Größe, Ein- und Ausschluss, Textbeiträge |
| CollectionExportHostingTests | 1 | 5 | 280, 320, 540, 768 und 1.024 pt Breite |
| Summe | 10 | 31 | [Vollständiges Soll und Regressionen](../SERIES_ACCEPTANCE.md) |

Pro Hostingbreite bleibt ein nicht aktives Fenster mit demselben Controller verbunden. Die erste Darstellung wartet auf `viewDidAppear`. Zehn Zustände, zwei Schriftgrößen, zwei Farbschemata, zwei Kontrast- und Transparenzvarianten und zwei Bewegungsvarianten ergeben 160 Layouts pro Breite. Geprüft werden Anordnung, reale Scrollpositionen, Höhen, Wachstum und Fensterbindung. Die Messung verwendet feste Rollen ohne Nutzdaten.

### UI auf beiden Geräteklassen

Die isolierte DEBUG-Simulator-Shell erhält den Schalter `-shell-ui-export`, eigene lokale Gruppen, drei Mitglieder und einen früheren Bewertenden. Die feste UTC-Uhr zeigt den 30.09.2026 um 12 Uhr. Der lokale Gruppenleser prüft die Route einmal vor Freigabe der Tests. Beim Abbruchfall wartet der erste Schreibauftrag bis zum echten Task-Abbruch. Ein neuer Versuch verwendet den Standardschreiber. Es gibt keinen simulierten Vorschauerfolg.

| Methode in CollectionExportPhoneUITests und CollectionExportPadUITests | Erwartetes Ergebnis |
| --- | --- |
| testSearchAndSafeJSON | JSON-Suche, ein Ziel, offline, null zusätzliche koordinierte Aktualisierungen, zwölf Filme ohne Beiträge |
| testCompleteClubCSVAndBacklogConsent | Beide Listen, Semikolon. Mit Einwilligung 20 Beiträge in zehn Filmen, 22 Datenzeilen und eine Markierung. Ohne verborgene Bewertungen und Kommentare 19 Beiträge in neun Filmen, 22 Zeilen und eine kleinere Datei. Profilwechsel entwertet die Kontrolle. |
| testPersonalSelectionAndSecondDialect | Gesehen, eigene Beiträge, Komma. Neun Beiträge zu acht der zehn Filme, elf Datenzeilen. Tabwechsel löscht Freigaben, Gruppenwechsel leert den Pfad. |
| testCancellationAndFreshOpening | Kontrollierter Abbruch, erfolgreicher neuer Versuch mit 19 Beiträgen, Zurück und erneutes Öffnen |
| testNoProfileAndEmptySelection | Eigene Wahl gesperrt, leerer Backlog liefert keine Datei, Clubausgabe mit 19 Beiträgen bleibt möglich |
| testMaximumTextAndWindowChanges | Größte Schrift, unveränderte Dateigröße bei Breitenwechsel, Korrektur erreichbar. iPhone hoch und quer, iPad quer ab 900 pt mit 540-pt-Zwischenbreite. |

Zusätzlich laufen die vier vorgegebenen Tab- und Verfeinerungsfälle auf dem iPhone und beide adaptiven Settings-Fälle auf dem iPad. Die Beilage enthält die vollständigen Kennungen je Ziel. Der ungefilterte Testplan entdeckt beide Klassen. Nur die jeweils andere Gerätefamilie ist dort explizit ausgenommen. Im gezielten Lauf ist jede Auslassung ein Fehler.

## Offene Prüfung

Xcode-Build und Warnungsdifferenz, vollständiger Unit-Testbaum, beide UI-Läufe, DataSafety im Prozess, Übergangsmeldungen, tatsächliche VoiceOver-Ausgabe, Sprachreihenfolge und CFPreferences sind zu prüfen. Die statische Inventur und die lokalen Prüfungen der Werkzeuge belegen keine native Ausführung.

## Folgearbeit

PR07 bindet die ausdrückliche Bestätigung und die Systemübergabe an dieselbe gültige Datei und dasselbe Fenster. PR08 prüft die ganze Serie. Full-Lauf und Messungen sind zurückgestellt. Es gibt keine Änderungen an Formaten, CloudKit, Synchronisierung, Freigaben, Testplan oder Buildkonfiguration.
