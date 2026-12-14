# TMC-ABSCHLUSS 4/5 · Messbasis für filmfreaks

Der Lieferstand enthält ausführbare Messpfade. Native Builds, Tests, Gerätemessungen
und Instruments stehen aus. Es gibt noch keine begründete Optimierungsempfehlung
oder Zeitgrenze. Der ältere `testLaunchPerformance` bleibt ein separater Test des
leeren isolierten Hosts.

## Lauf auf dem Mac

Nach der Installation im Projektordner `Tools/TMCPerformance/MEASURE.command`
öffnen. Zuerst `quick` auf einem eigenen iPhone-Simulator wählen, danach `full`
auf demselben Ziel. Bei Bedarf separat auf einem dedizierten Gerät wiederholen.
Der Debug-Build kann mit derselben Bundle-ID eine installierte App ersetzen.
Ausrichtung, Fenstergröße, Stromsparmodus und Umgebung je Lauf konstant halten.
[CLI, Voraussetzungen und Fehlerdiagnose](../Tools/TMCPerformance/README.md)

| Modus | Gesamtzahl Filme | Bild- und Metadaten-Appcache beim Start | Optionaler Ausgang | Wiederholungen | Proben |
|---|---|---|---|---|---|
| quick | 100 | leer, Disk | zurückgehalten, erfolgreich | 3 | 6 |
| full | 100, 1.000, 5.000 | leer, Disk | zurückgehalten, erfolgreich oder fehlerhaft | 5 | 60 |

Beide Modi ergänzen einen eigenen Scrolltest mit vorbereitetem Diskcache und
100 bzw. 5.000 Filmen. Die gemeinsame Scheme-Datei referenziert einen im
Eingang fehlenden Testplan. Der Runner erzeugt ihn nur in einer markierten
Arbeitskopie für die beiden UI-Methoden. Die übrigen Regressionen separat
mit dem regulären lokalen Testplan ausführen.

## Datensatz v1 und Wiederanlauf

| Filme | Gesehen | davon ohne Datum | Backlog | Beiträge | davon nur Text | Cast-Aufträge |
|---:|---:|---:|---:|---:|---:|---:|
| 100 | 80 | 16 | 20 | 234 | 45 | 4 |
| 1.000 | 800 | 160 | 200 | 2.395 | 457 | 40 |
| 5.000 | 4.000 | 800 | 1.000 | 11.994 | 2.285 | 200 |

Stabile Film-, Mitglieds- und Beitrags-IDs, sechs Profile, sechs Genres, 120
Darsteller, lange Titel und 16 lokale Postermotive in vier JPEG-Größen.
Der Club verwendet den 18.10.2030 um 12 Uhr UTC. Statistik läuft auf „Alle“
mit dem bestehenden Produktionskalender. 64, 640 bzw. 3.200 datierte Filme
gelangen in die Statistik. Reine Kommentare bleiben Beiträge ohne Zahlenwert.

Jede Stichprobe startet drei Prozesse mit einer neuen gemeinsamen Sitzungs-UUID.
`prepare` schreibt und prüft die Sammlung mit dem vorhandenen Seed, die Auswahl,
das Manifest, lokale Quellen und ggf. Diskcaches. `run` darf die markierten Dateien
genau einmal verwenden. Es prüft Dateiattribute und liest die Sammlung erstmals
über die echten Stores. `cleanup` prüft erneut die Besitzmarkierung und entfernt
nur diese Sitzung einschließlich ihrer Suite. Nach hartem Abbruch können
Testreste verbleiben. Es gibt keine pauschale Löschung fremder Sitzungen.

## Messgrenzen

Zeitintervalle sind in Millisekunden angegeben. App-Uptime und UI-Testzeit
haben verschiedene Ursprünge. Überlappende Werte dürfen nicht addiert werden.

| Rohwert | Start und Ende |
|---|---|
| `persistenceMS` | Aufbau der Sitzungsressourcen mit PersistenceManager |
| `storeMS` | Persistenz plus synchroner Aufbau von der Startauswahl bis zum Gruppenstore. Manifestprüfung und Generierung sind ausgeklammert. |
| `movieStoreMS` | Teilintervall mit Abhängigkeiten, synchronem Laden beider Filmdateien und Anstoß der optionalen Arbeit |
| `releaseMS` | Ab Beginn der Messinstanz vor Persistenzaufbau bis zur freigegebenen Startpräsentation mit echter Animations-Completion |
| `clubSnapshotMS` | Ab demselben Beginn bis zum ersten übernommenen, geladenen Clubsnapshot mit passender Aktivierung, Profil und Filmzahlen |
| `launchToHittableMS` | Vor `XCUIApplication.launch()` bis beide Freigaben vorliegen und die echte Planungsaktion im Club sichtbar, aktiviert und treffbar ist. Enthält XCTest-Wartezeit. |
| `statsLocalMS` | Angenommenes Update einschließlich 200-ms-Debounce, lokaler Berechnung und Veröffentlichung im StatsViewModel |
| `optionalWaitMS`, `statsOptionalActiveMS`, `statsOptionalMS` | Gehaltene Personenanfrage, Arbeit nach Freigabe und Gesamtzeit bis zum Abschluss der aktuellen Statistikgeneration |
| `castWaitMS`, `castActiveMS`, `flushMS` | Erster gehaltener Credits-Abruf bis Freigabe, danach bis Abschluss des Cast-Owners, getrenntes Abschließen ausstehender Schreibvorgänge |
| `imageMS`, `metadataMS` | Je 16 sequenzielle Ladevorgänge mit eigenständigen Probeschlüsseln im Bildcache bzw. Detailabfragen im Metadatenrepository |
| `warmImageMS`, `repeatedDiskMetadataMS` | Zweiter Durchgang im selben Prozess mit 16 identischen dekodierten CGImages bzw. erneuten Dateizugriffen für Metadaten |
| `scrollMS` | Drei kontrollierte Drags nach oben und drei zurück auf der Gesehen-Liste, inklusive Automation und Positionsprüfungen |
| `rss*Bytes` | Verfügbare Momentaufnahmen des residenten App-Speichers zu Beginn, bei Clubfreigabe, vor dem Statistiknachlauf und nach der Strecke. Kein Peak. |

`empty` benötigt 16 lokale Quellenzugriffe je Probeart. `disk` setzt verifizierte
Dateien im neuen Prozess voraus und benötigt null. Die Poster der UI verwenden
eigene Schlüssel. Der Betriebssystem-Dateicache wird in keinem Modus geleert.
Die künstliche Wartezeit umfasst die Interaktion mit dem UI-Test. Ausschließlich
die aktiven Zeitanteile eignen sich zur Beurteilung der Arbeit nach Freigabe.
Die Statistik bleibt vor und nach den Fehlern verfügbar. Die Besetzung ändert
sich nur im erfolgreichen Backlogpfad. `*Calls` zählt logische lokale Aufträge.
`optionalPeople` zählt ausgewählte Personen. Es werden keine HTTP-Anfragen gemessen.

## Testzuordnung und native Prüfung

Die Zuordnung der sieben Swift-Testing-Suiten steht in der
[Serienabnahme](../SERIES_ACCEPTANCE.md). `ShellPerformanceUITests/testCollectionPerformance`
liefert pro Probe eine JSON-Anlage. `testCollectionScrollMetrics` verwendet
XCTClockMetric und XCTMemoryMetric für die App im bereits gestarteten Prozess.
Jede Messreihe enthält Rohwerte, n, Median, Median der absoluten Abweichungen
vom Median (MAD), Minimum und Maximum, soweit native Daten exportierbar sind.

1. Debug und die vollständige bestehende Testsuite mit dem lokalen Projekt prüfen.
   Release separat für ein geeignetes Gerät bauen. Der isolierte UI-Pfad ist DEBUG-gebunden.
2. Für die reale Profilierung ein dediziertes Gerät mit freigegebener Testgruppe
   verwenden. Im Scheme `filmfreaks` über Product → Profile die bestehende
   Release-Konfiguration ohne Fixture-Argumente starten. Gruppengröße, lokalen
   Datenstand, Netzstatus, Modell, OS, Xcode und Buildstand protokollieren.
   Dieser Lauf kann produktive Dienste verwenden. Separat von den isolierten Reihen halten.
3. In Instruments mit App Launch und Time Profiler nach Prozessende neu starten.
   Bis zum bedienbaren Club aufzeichnen, dann „Statistik“ öffnen. Bei Hängern
   das betroffene Intervall markieren und Main Thread, Wartezeiten, Dateizugriffe,
   `loadMovieCaches`, Clubprojektion, `StatsSnapshotBuilder` und UI-Layout untersuchen.
4. Mit Hangs und Animation Hitches, bei Bedarf SwiftUI oder Core Animation,
   „Filme“ → „Gesehen“ ab der obersten Karte aufnehmen. Bei 44 % der Spaltenbreite
   dreimal von 72 % auf 22 % der sichtbaren Höhe ziehen, dann dreimal zurück.
   Vor dem Loslassen kurz halten. Dieselbe Strecke erneut im warmen Prozess
   aufnehmen. Hitches, Dauer, zeitgleiche Stacks und Bilddekodierung festhalten.
   Speicher mit Allocations und VM Tracker separat vergleichen. Keine FPS aus Gesten ableiten.
5. Traces lokal sichern. Auffälligkeiten mit Instrument, Zeitpunkt, Dauer und
   relevanten Stackframes dokumentieren. Debug- und Release-Ergebnisse getrennt halten.

## Für PR 5 zurückgeben

Pro Ziel das Archiv `~/TMC-Messungen/<Lauf>/PR5-Messwerte.zip` des **full**-Laufs
mit `SUMMARY.md`, `summary.csv`, `samples.jsonl`, `environment.json`,
`scroll.json` und `status.json` senden. Für eine belastbare Matrix sind
`valid = true` und 60 Proben erforderlich. Fehlt eine native Zeit- oder
Speicherreihe, einen bereinigten Screenshot der Leistungsergebnisse von
`testCollectionScrollMetrics` ergänzen. Optional die separate Release-Notiz beilegen.

Bei einem Fehllauf das Diagnosearchiv, falls vorhanden, und die erste bereinigte
Fehlermeldung senden. `Measurement.xcresult`, Logs, Anlagen und Instruments-Traces
lokal aufheben. Sie können private Pfade, Gerätekennungen und Bildschirmaufnahmen enthalten.
