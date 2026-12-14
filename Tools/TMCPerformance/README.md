# Messlauf für filmfreaks · Debug

Nach der Patchinstallation im **Projektordner** `Tools/TMCPerformance/MEASURE.command`
doppelklicken. Auf dem Mac müssen Xcode mit dem passenden iOS-SDK und Python
ab 3.9 verfügbar sein. Der Runner verwendet das über `xcode-select` oder
`DEVELOPER_DIR` gewählte Xcode. Im Terminal lässt sich das mit
`xcodebuild -version` prüfen.

1. Mit Eingabe den kurzen Lauf `quick` wählen. Für die vollständige Matrix
   ausdrücklich `full` eingeben.
2. Die Nummer eines angebotenen iOS-Simulators oder Testgeräts eingeben.
   Die Auswahl stammt aus `xcodebuild -showdestinations` des Schemes.
   Für den ersten Lauf empfiehlt sich ein eigener Simulator. Auf physischer
   Hardware installiert Xcode die Debug-App mit derselben Bundle-ID und kann
   eine vorhandene App ersetzen. Das Testgerät entsperrt lassen.
3. Während der UI-Tests weder tippen noch scrollen. Für Vergleichsläufe
   dasselbe Ziel, dieselbe Ausrichtung und dieselben Systemeinstellungen
   verwenden. Den Ergebnisordner zeigt der Runner vor dem Build an.

Alternativ im Projektordner im Terminal ausführen. Für `ZIEL_ID` die ID der
gewünschten Zeile einsetzen.

```bash
Tools/TMCPerformance/MEASURE.command --list
Tools/TMCPerformance/MEASURE.command --mode quick --destination ZIEL_ID
Tools/TMCPerformance/MEASURE.command --mode full --destination ZIEL_ID
```

`--project` wählt bei Bedarf den Ordner mit `filmfreaks.xcodeproj`.
`--output` wählt den übergeordneten Ergebnisordner. Jeder Start erzeugt ein
neues Unterverzeichnis mit UTC-Zeit, Modus und Zufallsanteil.

## Welche Daten entstehen

| Modus | Gesamtzahl Filme | Appcache beim Start | Optionaler Statistikteil | Wiederholungen pro Kombination |
|---|---|---|---|---|
| quick | 100 | leer und Disk | angehalten, dann erfolgreich | 3, zusammen 6 Stichproben |
| full | 100, 1.000 und 5.000 | leer und Disk | angehalten, dann erfolgreich oder fehlgeschlagen | 5, zusammen 60 Stichproben |

Der erste Prozess jeder Sitzung erzeugt die Sammlung und lokale Bildquellen.
Der zweite Prozess liest die vorbereiteten Dateien. `empty` bezeichnet einen
leeren Appcache für Bild- und Metadatenproben, `disk` die vorgefüllten
Appcachedateien nach einem Neustart. Im selben Prozess prüft der zweite
Bilddurchlauf 16 vorbereitete Bitmaps im RAM. Metadaten lesen erneut die
Dateien. Der Dateicache des Betriebssystems bleibt unberührt.

Für jeden fünften Backlogfilm fragt der MovieStore die Besetzung über
den lokalen Testtransport ab. `castWaitMS` misst den Zeitraum von der ersten
Anfrage bis zur kontrollierten Freigabe. `castActiveMS` misst ab Freigabe
bis zum Abschluss der Arbeit. `castCalls` zählt die lokalen Anfragen,
`castUpdated` die übernommenen Besetzungen. Im Fehlerfall bleiben alle
betroffenen Einträge unverändert. `flushMS` misst separat das Abschließen
der noch ausstehenden lokalen Schreibvorgänge.

Die Strecke durch „Gesehen“ umfasst je drei Gesten vor und zurück.
`scrollMS` enthält die UI-Automatisierung und die Positionsprüfungen.
Der zusätzliche XCTest-Lauf ermittelt Zeit und Speicher auf dieser Strecke
im selben laufenden Prozess mit vorbereitetem Diskcache für 100 oder 5.000
Filme. Die Zahl der Gesten erlaubt keine Aussage zur Bildrate.

## Ergebnisse für PR 5

In `~/TMC-Messungen/<Lauf>/` zuerst `SUMMARY.md` öffnen. Für PR 5
**die Datei `PR5-Messwerte.zip` des vollständigen Laufs** senden. Bei
mehreren Geräten die Archive nach Gerät benennen. Sie enthalten folgende
Dateien.

| Datei | Inhalt |
|---|---|
| `environment.json` | Modell, Simulatorstatus, OS, Xcode, Buildkonfiguration, UTC, Datenversion, SHA-256 über Swift-Quellen und relative Pfade |
| `samples.jsonl` | Je bestätigter Stichprobe ein JSON-Objekt mit Szenario, Iteration und Rohwerten |
| `summary.csv` | n, Median, MAD, Minimum und Maximum je Metrik und Kombination. MAD ist der Median der absoluten Abweichungen vom Median. |
| `SUMMARY.md` | Lesbare Auswahl der Messreihen und Prüfstatus |
| `scroll.json` | Automatisch lesbare native Zahlenreihen der Scrollmessung mit Einheit |
| `status.json` | Vollständigkeit, Exitcode, Exportprobleme und Anzahl lesbarer nativer Messreihen |

Nur `valid: true` bestätigt beide erfolgreichen Xcode-Tests und die
vollständige, passende Stichprobenmatrix. Die Metriken `*MS` verwenden
Millisekunden, `*Bytes` Bytes und `*Points` Punkte. `*Calls` zählt logische lokale Aufrufe.
Die Zeitabschnitte überlappen sich teils und dürfen nicht addiert werden.
Eine fehlende native Reihe in `scroll.json` ist kein Nullwert. In diesem
Fall die Leistungsergebnisse von `testCollectionScrollMetrics` in Xcode
öffnen und bei Bedarf einen bereinigten Screenshot ergänzen.

Wenn der allgemeine Export weniger als zwei lesbare Zahlenreihen enthält,
versucht der Runner zusätzlich, die Scrollmethode gezielt abzufragen.
`nativeSource` benennt den Export mit den meisten lesbaren Reihen. Bei
gleicher Anzahl gilt der erste Export. Mehrfachexporte werden nie addiert.
Unbekannte oder gemischte Einheiten bleiben von der Auswertung ausgeschlossen.

`Measurement.xcresult`, `Attachments/`, `XCTest.json`, `XCMetrics.json`,
`XCScroll.json`, `XCScrollTarget.json`,
`xcodebuild.log` und `xcresulttool.log` bleiben im Ergebnisordner, soweit
Xcode sie erzeugt hat. Auch nach einem Fehler aufheben. Die Dateien können
lokale Pfade, Gerätekennungen, Bildschirmaufnahmen oder Buildangaben
enthalten. Sie sind vom Rückgabearchiv ausgenommen. Bei einem Fehler nur
die Diagnose aus dem Rückgabearchiv und die erste relevante, um persönliche
Angaben bereinigte Fehlermeldung mitsenden.

## Schutz der Arbeitskopie

Der Runner kopiert die drei Quellordner, die Projektdatei und das gemeinsame
Scheme `filmfreaks` in einen eigenen markierten temporären Ordner. Dort
ergänzt er ausschließlich für diesen Lauf den im Scheme referenzierten
Testplan `TMC-Deutsch.xctestplan`. Er wählt die zwei Messmethoden der
`ShellPerformanceUITests` ohne parallele Testausführung. Die vollständige
Matrix enthält in einer Methode 180 Prozessstarts. Nur im temporären Plan
für `full` ist deshalb der optionale Timeout für die gesamte Testmethode
ausgeschaltet. Alle Wartefristen der einzelnen Testschritte bleiben aktiv.
Die lokale Projektdatei, der lokale Testplan, Signing und Deployment bleiben unverändert.
Der temporäre Ordner enthält auch die zum Build gehörenden lokalen
Konfigurationsdateien. Er wird gemeinsam mit seinen DerivedData nur bei
unveränderter Besitzmarkierung entfernt. Ergebnisordner und andere
Testressourcen werden nicht aufgeräumt. Bei erzwungenem Prozessabbruch
kann der temporäre Ordner erhalten bleiben.

Die isolierte Shell ist an Debug gebunden. Der separate Prüfweg für
Instruments und Release steht in der [PR-Notiz](../../PR_NOTES/TMC_ABSCHLUSS_PR4.md).
Für die lokalen Python-Protokolltests im Projektordner ausführen.

```bash
python3 -B -m unittest discover -s Tools/TMCPerformance/tests -p 'test_*.py'
```

Diese Tests verwenden synthetische Protokolle und simulierte Kommandoausgaben.
Native Messwerte entstehen erst mit Xcode.
