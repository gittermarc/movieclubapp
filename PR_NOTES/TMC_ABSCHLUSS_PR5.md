# TMC-Abschluss 5/5 · Weniger wiederholte Arbeit

Stand 14.12.2026 · App und Scheme `filmfreaks`

**Vergleich abgeschlossen.** Beide Messmethoden bestanden unter FIX10 und
PR 5. Der [Ergebnisbericht](TMC_ABSCHLUSS_PR5_MESSERGEBNIS.md) umfasst die
Messwerte, mögliche Nebenwirkungen und die Empfehlung für die weitere Abnahme.

## Referenz vor den Änderungen

Der PR-4-Runner berechnete für die drei Swift-Quellbäume des vorliegenden
FIX10-Stands denselben SHA-256 wie in `PR5-Messwerte.zip`.
`5641c86360b1f396a9e03eeb05ccda075357b76fde66935405371510e28a9f49`

Die 60 Sitzungen enthalten alle zwölf Kombinationen, jeweils fünfmal. Die
folgende Übersicht fasst zur Orientierung je Größe 20 Werte zusammen, beim
Cast je Ausgang zehn. Angegeben ist der Median in ms mit MAD in Klammern.

| FIX10 | 100 Filme | 1.000 Filme | 5.000 Filme |
|---|---:|---:|---:|
| Erste lokale Statistik | 377,7 (12,1) | 430,7 (10,8) | 682,3 (15,2) |
| Besetzung nach Freigabe, Erfolg | 20,8 (5,5) | 124,3 (4,6) | 719,9 (59,6) |
| Besetzung nach Freigabe, Fehler | 4,4 (0,3) | 39,3 (2,5) | 347,0 (11,1) |
| MovieStore im Storeaufbau | 10,7 (2,1) | 35,6 (3,6) | 137,0 (2,3) |

## Änderungen und Regressionen

1. **Statistik** · Die gefilterten Filme liefern in einem gemeinsamen
   Durchgang die aktiven Rezensenten, Abdeckung, Profilwerte und geordneten
   Zahlenfolgen. Nur die Filmzahl pro Profil dedupliziert Film-IDs.
   Kriterienaggregate wachsen direkt im Dictionary. Die Auswahl des jüngsten
   Beitrags für Kriterien und Geschmacksvergleiche bleibt eigenständig.
   `StatsSnapshotParityTests` prüft auch Namensgleichheit, fremde UUIDs,
   Gastbeiträge, Text, spätere Beiträge ohne Zahl, Rangfolge und beide
   Anzeigemodi. Der 200-ms-Debounce und die Veröffentlichung vor dem
   Personennachlauf einschließlich Generationsschutz bleiben unverändert.
2. **Besetzung** · Fehlende Inhalte lösen keine Listensuche aus. Ab zwei
   verwertbaren Antworten wird nach der Freigabe je Liste einmal die erste
   Position jeder UUID erfasst. Eine UUID in beiden Listen bleibt gesperrt.
   Eine leere Besetzung bewahrt vorhandene Namen und kann Crew-Daten liefern.
   Quell- und Besetzungsrevision, Aktivierung, Lauf, Servicebelege, maximal drei
   Worker und Schreibgrenzen bleiben erhalten. `OptionalCastBatchTests` hält
   Antworten zurück, ordnet Filme um, ändert Quelle und Besetzung hin und
   zurück und prüft gemischte Antworten samt erneutem Dateiladen.
3. **Filmjournal** · Das strenge Lesen bleibt zwingend. Für ein leeres
   Journal entfallen beide Filmindizes und beide Backlogmengen. Nur alte
   Speicherabsichten ohne Film benötigen den Filmindex. Bei doppelten
   Cacheeinträgen gewinnt dort weiterhin der letzte Eintrag. Beim Einspielen
   haben Bewertungen im Zielcache Vorrang. `MovieJournalBaselineTests`
   deckt fehlende, leere und beschädigte Dateien, alte Saves, fremde Gruppen,
   Löschung und einen Transfer mit neuerer Bewertungsbestätigung ab.

## Vergleich auf dem Mac reproduzieren

1. Den installierten Stand im isolierten Simulator mit
   `Tools/TMCSimulator/TEST.command` prüfen. `unit` enthält die drei neuen
   Testsuiten. `ui` wiederholt die 14 FIX10-Methoden. Die übrigen Fälle
   stehen in der [Abnahmematrix](TMC_ABSCHLUSS_PR5_ABNAHME.md).
2. Im ursprünglichen PR5-Paket `PR5-VERGLEICH.command` starten. Den Ordner
   mit `filmfreaks.xcodeproj` und denselben **iPhone 17 Pro Simulator**
   auswählen. Mit Xcode 27.1 (27A9275), iOS 26.5, Debug und unveränderter
   Ausrichtung, Fenstergröße, Darstellungs- und Energieeinstellung messen.
   Referenzhost war macOS 26.7.3 arm64. Keine parallelen Builds starten.
   Der Export enthält keine Simulator-UDID. Die Auswahl derselben Instanz
   erfolgt manuell. Geprüft werden Modell, System, Xcode und die tatsächlich
   gemeldete Scrollfläche von 402 × 399 Punkten in jeder Probe.
3. Der Runner verwendet die [unveränderten Messgrenzen](TMC_ABSCHLUSS_PR4.md)
   in einer eigenen Arbeitskopie. Datenversion 1, drei Größen, `empty` und
   `disk`, zurückgehaltener Erfolg und Fehler, je fünf neue Sitzungen.
   Dazu kommt die separate XCTest-Scrollmessung mit 5.000 Filmen.
   Der RAM-Durchgang findet im selben Prozess statt. Es gibt keinen
   Betriebssystem-Cache-Reset. Die lokalen Aufrufe sind keine HTTP-Messungen.
4. Unter `~/TMC-Messungen` entsteht ein einmaliger PR5-Ordner.
   **Nur `Vergleich/PR5-Vergleich.zip` zurückgeben.** Es enthält den neuen
   Originalexport, `Vergleich.md` und `Vergleich.csv`. Das vollständige
   `Measurement.xcresult` und das Buildlog bleiben lokal erhalten.

## Wirkung und Grenzen

Je Kombination werden
Median, Median der absoluten Abweichungen vom Median (MAD), Minimum und
Maximum aus den fünf Rohwerten beider Stände berechnet. Die Differenz ist
PR 5 minus FIX10. Bei Verschiebungen in Größenordnung der Streuung den Lauf
wiederholen. Auch Extremwerte, Speicher, Schreibabschluss und Bedienbarkeit
prüfen. Die sich überschneidenden Zeiten lassen sich nicht addieren.

- Bei 5.000 Filmen gehen 3.200 datierte Filme mit 9.594 Beiträgen in die
  Statistik ein. `statsLocalMS` umfasst Debounce und Veröffentlichung.
  `castActiveMS` umfasst bei 200 Zielen auch den Dienst nach Freigabe.
  Die kontrollierten Wartezeiten und `flushMS` stehen separat in der CSV.
- `movieStoreMS` enthält auch Dekodierung und Aufbau der Quellidentitäten.
  Aus diesem Intervall allein lässt sich der Journalanteil nicht beziffern.
  Startablauf und Animation bleiben unverändert.
- **Erste Bildprobe** · Bei 1.000 Filmen und Diskcache lagen die Mediane
  nach Erfolg und Fehler unter FIX10 bei 324,1 bzw. 25,9 ms, unter PR 5
  bei 288,0 bzw. 23,9 ms. Die 16 Ladevorgänge folgen
  auf Besetzung und Schreibabschluss. Reaktionen auf Listenänderungen
  können hineinreichen. Je Stand trafen alle 960 warmen Bildzugriffe den RAMcache.
  Den Bildcache unverändert lassen und die erste Probe bei Bedarf separat
  mit Time Profiler und signierten Release-Builds untersuchen.
- Die eigene Scrollstrecke dauerte in FIX10 im Median 18,219 s bei 0,084 s
  MAD und in PR 5 18,056 s bei 0,135 s MAD, jeweils einschließlich sechs
  Gesten und Testautomation. Für sichtbare Hänger
  und Bildaussetzer die Instruments-Prüfung aus PR 4 verwenden.
