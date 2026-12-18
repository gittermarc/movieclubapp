# Entdecken im isolierten Simulator messen

Der eigene Einstieg misst die Clubreihe unter Debug. Die 60 Proben zu Club, Statistik und Filmen sowie der Scrolllauf in `Tools/TMCPerformance` bleiben eigene Messungen. Ihre Ergebnisse und der Vergleich FIX10/Abschluss-PR 5 bilden keine Zeitreferenz für Entdecken.

## Auf dem Mac starten

1. Xcode mit einem für `filmfreaks` geeigneten iOS-Simulator ab iOS 26 und Python 3.9 oder neuer unter `/usr/bin/python3` bereitstellen. Für vergleichbare Läufe dasselbe Simulatorgerät, Betriebssystem und Fenster verwenden. Andere Tests beenden und den Simulator während der Messung unberührt lassen.
2. `Tools/TMCRecommendations/MESSEN.command` doppelklicken. Mit Eingabe `quick` bestätigen und eine Simulatornummer wählen. Der Kurzlauf prüft den Weg mit einer Sitzung für 100 Filme und drei Cachezuständen.
3. Erst bei erfolgreichem Kurzlauf nochmals starten und ausdrücklich `full` wählen. Die Reihenfolge 100, 1.000, 5.000 Filme wiederholt sich fünfmal. Das ergibt 15 unabhängige Sitzungen mit 45 Proben. Der vollständige Lauf dieses Werkzeugs umfasst genau eine UI-Testmethode.

Alternativ im Projektordner im Terminal ausführen. `SIMULATOR_ID` jeweils durch dieselbe ID aus der Liste ersetzen. Ohne `--destination` fragt der Starter die Nummer ab.

```bash
Tools/TMCRecommendations/MESSEN.command --list
Tools/TMCRecommendations/MESSEN.command --mode quick --destination SIMULATOR_ID
Tools/TMCRecommendations/MESSEN.command --mode full --destination SIMULATOR_ID
```

Der Starter gleicht die verfügbare CoreSimulator-Liste mit dem Debug-Scheme ab und verwendet ausschließlich `platform=iOS Simulator` mit konkreter ID. Der Starter übernimmt die Werkzeugwahl des Simulatorrunners nur für diesen Prozess. Die Sprachreihenfolge wird gelesen, nie gesetzt. Bei unlesbarer Ausgangslage findet kein Test statt. Abweichungen, ein offener Vergleich oder CFPreferences-Zugriffsfehler sperren die Auswertung als gültigen Lauf.

Die mit einer Eigentumsmarke geschützte temporäre Kopie verwendet die drei Swift-Quellbäume, das Projekt und das gemeinsame Scheme. Nur die Kopie bekommt einen seriellen Messplan mit `TMC_DISCOVERY_MODE` und behaltenen Anhängen. Das Originalprojekt samt `TMC-Deutsch.xctestplan` bleibt unverändert. Gestartet wird ausschließlich `filmfreaksUITests/RecommendationPerformanceUITests/testDiscoveryPerformance`. Ohne Messmodus prüft diese Methode im normalen Testlauf nur den Aufbau der Matrix. DataSafety, UUID, Sitzungsmarkierung und einmalige Phasenfreigaben begrenzen die Testdaten. Die Bereinigung löscht nur eigene Ressourcen. Bei einem Abbruch keine fremden Suites, Simulatoren oder Ergebnisordner löschen.

## Was eine Probe erfasst

Die Vorbereitung schreibt die synthetische `PerformanceCollection` v1 mit sechs Mitgliedern und 80 Prozent gesehenen Filmen. Die separaten Antworten v1 enthalten drei lokale Seiten mit jeweils zwei gemeinsamen Treffern, zwei bekannten Filmen und 16 unabhängigen Treffern. Es bleiben 56 verschiedene Rohfilme und nach den sechs lokalen Ausschlüssen 50 Kandidaten für zwölf Plätze. Vorbereitung, Start des Prozesses und Laden der Stores liegen vor der Öffnung. Vor der ersten Probe gibt es weder eine Navigation zu Entdecken noch einen geladenen Vorschlag.

| Cache | Ablauf pro Sitzung | Lokale Quellaufrufe | Disk-Treffer | RAM-Wiederverwendung | Rangläufe |
| --- | --- | ---: | ---: | ---: | ---: |
| empty | Neuer Prozess mit leerem Discovery-Appcache | 3 | 0 | 0 | 1 |
| disk | Neustart mit vorbereitetem Diskcache | 0 | 1 | 0 | 1 |
| ram | Verlassen und unveränderte Rückkehr im selben Prozess | 0 | 0 | 1 | 0 |

Jede Dreiergruppe teilt eine `sessionID`. Nach der RAM-Öffnung folgen eine echte Bewertungsänderung und das Ausblenden der ersten Karte. Erwartet sind zwei weitere Rangläufe, kein weiterer Quellenaufruf und genau ein nachrückender Film.

| Messfeld | Grenze der verstrichenen Zeit in Millisekunden |
| --- | --- |
| `openMS` | Im App-Prozess ab dem Laden der Reihe bis zur Rückkehr mit gültiger Veröffentlichung, bei RAM mit derselben Veröffentlichung |
| `hittableMS` | Im UI-Test ab Beginn des Öffnungstipps bis die erste Detailaktion existiert, bedienbar und aktiviert ist. Der anschließende Tipp prüft Identität und Aktionsfreigabe außerhalb dieser Zeit |
| `sourceMS` | Lokale Aufbereitung des Quellenplans, der Anfrage und der Eingabe in der Discovery-Bindung |
| `profileMS` | Aufbau der lokalen Ranking-Eingabe und des Geschmacksprofils einschließlich Initialisierung der Rangberechnung |
| `filterMS` | Aufbau des gefilterten Pools für die gewichtete Projektion |
| `rankMS` | Auswahl und Reihenfolge der Varianten aus diesem Pool |
| `ratingChangeMS`, `hideMS` | Jeweils im App-Prozess ab der lokalen Mutation einschließlich Speichern bis zur neuen Projektion |

Die Teilintervalle werden nur bei tatsächlichem Aufbau erfasst und ergeben keine additive Zerlegung. `hittableMS` enthält auch XCUITest, Anzeige und Abfragen der Bedienungshilfen. Alle Prozesszeiten sind verstrichene Zeiten, keine CPU-Zeiten. Aussagen über OS-Dateicache, HTTP, FPS, Release-Geschwindigkeit oder den persönlichen Nutzen erfordern eigene Untersuchungen.

## Ablesen und zurückgeben

Jeder Start erhält ein eigenes Verzeichnis unter `~/TMC-Empfehlungsmessungen` mit UTC-Zeit, Modus und Zufallsanteil. Ein gültiger Lauf benötigt `valid=true`, `matrix=complete`, genau eine bestätigte bestandene Testmethode am gewählten Simulator, erfolgreiche Exporte, erfolgreiche Umgebungsprüfung und alle 3 bzw. 45 eindeutigen Proben. Ein Einzellauf beschreibt keine Streuung. Die vollständige Stichprobe hat fünf Werte je Größe und Cachezustand.

Für die Nachprüfung pro Modus die jeweilige `PR11-Messwerte.zip` zurückgeben. Sie enthält `SUMMARY.md`, `summary.csv`, `samples.jsonl`, `environment.json`, `status.json` sowie die verfügbare `observation.json`. Ausgewiesen sind Rohwerte, n, Median, MAD als Median der absoluten Abweichungen vom Median, Minimum und Maximum. Die Swift-Prüfsumme folgt dem Verfahren von `Tools/TMCPerformance/project.py` für alle drei Quellbäume. Die Simulator-ID wird als SHA-256 abgelegt. Fehlende Zeiten bleiben offen. Ungültige Läufe dienen nur der Fehlersuche.

Bei Fehlern zusätzlich die verfügbaren `summary.json`, `tests.json`, `xcodebuild.log` und `xcresulttool.log` nach Prüfung auf persönliche Pfade oder Geräteangaben zurückgeben. Falls der Starter vorher abbricht, genügt zunächst die Terminalausgabe samt gewähltem Modus. `Measurement.xcresult` und `Attachments` lokal aufbewahren. Sie können Screenshots und weitere Diagnosedaten enthalten.

## Ohne Xcode

```bash
Tools/TMCRecommendations/MESSEN.command --check
Tools/TMCRecommendations/MESSEN.command --mode full --check
python3 -B -m unittest discover -s Tools/TMCRecommendations/tests -v
```

`--check` prüft nur Projektkopie und Messkonfiguration. Alle Auswertungs- und Runner-Tests verwenden synthetische Eingaben und simulierte Werkzeugantworten. Die Beispiele enthalten keine gemessenen App-Zeiten.
