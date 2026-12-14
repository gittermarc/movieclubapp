# PR 5 · Ergebnis der Vergleichsmessung

**Die drei Optimierungen beibehalten.** Der Vergleich vom 14.12.2026
bestätigt kürzere lokale Berechnungszeiten, besonders bei großen Sammlungen.
Für einen Umbau des Bildcaches oder der Startpräsentation liefern die Daten
keine ausreichende Grundlage.

## Gemessene Wirkung

Median in Millisekunden, jeweils FIX10 → PR 5. Für Statistik und Stores
liegen je Größe und Stand 20 Sitzungen vor. Bei der Besetzung sind es
je Ausgang zehn. Die letzte Spalte bezieht sich auf 5.000 Filme und wurde
vor der Rundung aus den Rohwerten berechnet.

| Messpunkt | 100 Filme | 1.000 Filme | 5.000 Filme | Zeitänderung |
|---|---:|---:|---:|---:|
| Erste lokale Statistik | 377,7 → 370,2 | 430,7 → 402,0 | 682,3 → 547,5 | −19,8 % |
| Besetzung nach Freigabe, Erfolg | 20,8 → 13,6 | 124,3 → 106,4 | 719,9 → 453,2 | −37,1 % |
| Besetzung nach Freigabe, Fehler | 4,4 → 3,8 | 39,3 → 30,7 | 347,0 → 148,5 | −57,2 % |
| MovieStore | 10,7 → 8,4 | 35,6 → 30,8 | 137,0 → 129,3 | −5,6 % |
| Gesamter lokaler Storeaufbau | 21,9 → 15,7 | 44,9 → 39,0 | 144,8 → 137,3 | −5,2 % |

Für die lokale Statistik, die Besetzung und den MovieStore sank der Median
in jeder der zwölf Kombinationen aus Größe, Cachezustand und Ausgang.
Bei 5.000 Filmen blieb sogar der höchste PR5-Wert jeweils unter dem
niedrigsten FIX10-Wert. Bei 100 Filmen überschneiden sich die Wertebereiche.

| 5.000 Filme · ms | FIX10 Min–Max | PR 5 Min–Max | MAD vorher → nachher |
|---|---:|---:|---:|
| Statistik | 657,4–1.129,9 | 533,7–557,5 | 15,2 → 6,0 |
| Besetzung erfolgreich | 652,0–801,5 | 438,4–571,5 | 59,6 → 14,8 |
| Besetzung fehlgeschlagen | 333,5–444,2 | 146,8–150,7 | 11,1 → 0,7 |
| MovieStore | 134,3–247,9 | 127,3–131,9 | 2,3 → 0,3 |

Die Statistik enthält weiterhin den 200-ms-Debounce. Nach Freigabe der
Personenabfrage blieb deren aktive Dauer über alle Größen fast gleich
(37,14 → 37,11 ms). Die Besetzung umfasst bei 5.000 Filmen 200 lokale
Aufträge pro Probe. Bei Erfolg wurden alle 200 Ziele aktualisiert, im
Fehlerfall keines. Der MovieStore enthält neben dem Journal unter anderem
Dateizugriffe und Dekodierung. Ein isolierter Zeitgewinn für das Journal lässt
sich daraus nicht ableiten.

## Start, Scrollen und Speicher

- Bei 5.000 Filmen lagen die beiden internen Startbedingungen im Median
  nach 1.100,3 → 1.050,7 ms vor. Dafür zählt pro Probe der spätere Zeitpunkt
  von Splashfreigabe und gültigem Clubstand. In allen 20 neuen Proben kam
  der Clubstand zuletzt, im Median 110,9 ms nach Freigabe. Ob in diesem
  Zeitraum ein sichtbarer Hänger auftritt, ist damit offen.
- Bis zur bestätigten Bedienbarkeit der Planungsaktion vergingen
  5.683,5 → 5.441,9 ms einschließlich Prozessstart, XCTest-Warten und
  UI-Abfragen. Dieser Wert lässt sich nicht auf den Homescreen-Start
  einer Release-App übertragen.
- Die sechs Scrollgesten der Matrix dauerten bei 5.000 Filmen im Median
  18,511 → 18,523 s. Die separate XCTest-Strecke im laufenden Prozess
  ergab 18,219 → 18,056 s. Die Bereiche überlappen sich. Eine Aussage
  zur Bildrate oder zu kurzen Rucklern erfordert eine Geräteaufzeichnung.
- Der Median des von XCTest erfassten physischen Spitzenwerts sank von
  130.059 auf 128.109 kB. Der separat erfasste residente Speicher nach dem
  Scrollen stieg von 531,6 auf 538,6 MiB. Bei 1.000 Filmen stieg der
  Median der Club-Stichprobe von 337,1 auf 368,3 MiB. Das Maximum änderte
  sich dort von 379,0 auf 380,3 MiB. Ein allgemeiner Speichergewinn oder
  ein Leck lässt sich daraus nicht ableiten.

## Auffällige erste Bildprobe

Bei 5.000 Filmen, leerem Appcache und erfolgreicher Besetzung gab es in
beiden Läufen kurze und lange Durchgänge. Jeder Durchgang lädt 16 Bilder.

| Stand | Fünf aufsteigend sortierte Zeiten in ms |
|---|---|
| FIX10 | 30,3 · 33,0 · **37,7** · 306,9 · 504,7 |
| PR 5 | 30,2 · 30,5 · **256,1** · 264,7 · 503,8 |

Der mittlere Wert lag bei FIX10 in der schnellen, bei PR 5 in der langsamen
Gruppe. Das Maximum blieb fast gleich. Bei der warmen Wiederholung gab es
je Stand 960 von 960 RAM-Treffern ohne erneute Quellenzugriffe.

Als Gegenprobe wurden je Sitzung die zeitlich aufeinanderfolgenden Intervalle
für Besetzung ab Freigabe, Schreibabschluss und beide Bild- und
Metadatendurchgänge addiert. Erst danach wurde der Median gebildet.
In genau der auffälligen Kombination sank er von 843,5 auf 717,3 ms, bei
vorbereitetem Diskcache von 931,8 auf 736,9 ms. Das sind nachträglich
berechnete Teilsummen. Prüfungen zwischen den Intervallen fehlen. Eine
Verlagerung von Arbeit zwischen den Abschnitten bleibt möglich.

Vor weiteren Eingriffen auf dem Gerät die Listenaktualisierung und den
ersten Bilddurchgang im Time Profiler zeitlich zuordnen. Mit Animation
Hitches, Hangs und Allocations sichtbare Aussetzer und Speicherverlauf
prüfen. Die [Geräteabnahme](TMC_ABSCHLUSS_PR5_ABNAHME.md) bleibt separat.

## Nachweis und Aussagegrenzen

Beide Messmethoden bestanden je Stand. Debug, iPhone 17 Pro Simulator
(`iPhone18,1`), iOS 26.5, Xcode 27.1 (27A9275), macOS 26.7.3 arm64,
Datenversion 1 und 402 × 399 Punkte Scrollfläche stimmen überein. Die
konkrete Simulator-ID und die laufende Last des Macs fehlen im Export.

- FIX10 · `5641c86360b1f396a9e03eeb05ccda075357b76fde66935405371510e28a9f49`
- PR 5 · `0fdbef23c13adbce18dcde920578fdfd81a4479cadfe1fe8d63f3f2125986e15`

Die Prüfsummen stimmen mit den drei Swift-Quellbäumen der jeweiligen
Projektkopie überein. Je Stand 60 unabhängige Sitzungskennungen, fünf
Proben je Kombination. 39 Größen × 12 Kombinationen und vier separate
Scrollreihen ergeben 472 Vergleiche. Stichprobenzahl, Median, MAD
(Median der absoluten Abweichungen vom Median), Minimum, Maximum und
Mediandifferenz wurden aus den Einzelwerten beider Stände bestätigt.
Alle Extremwerte sind enthalten. Je Stand liegt ein kompletter Lauf vor.

[Implementierung und reproduzierbarer Messweg](TMC_ABSCHLUSS_PR5.md)
