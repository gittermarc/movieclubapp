# Empfehlungen PR 02 · FIX14 · 17.12.2026

## Anlass

Auf dem iPad Pro 13 Zoll (M5) im Simulator 26.5 bestanden zwölf von
dreizehn Methoden. Bei maximaler Schrift bestätigte die Shell zunächst
alle vier Wechsel zu den Einstellungen und zurück im breiten Fenster.
Nach dem Begrenzen auf 540 Punkte gelangen auch die Runden über Club,
Filme und Entdecken. Beim anschließenden Wechsel zu Statistik endete
die Prüfung von `shell.fixture.selectedTab` nach acht Sekunden.

Im Log hatten die beiden erfolgreichen Wechsel zu Statistik jeweils
eine Zelle als Ziel. Im schmalen Fenster protokollierte XCTest eine
Taste mit demselben Symbolnamen `chart.bar.fill`. Der gemeinsame Helfer
akzeptierte die erste bedienbare Taste mit passendem Titel aus dem
gesamten Fenster, bevor er die Seitenleiste prüfte. Welches konkrete
Element den Tipp verarbeitete, lässt sich aus dem Export nicht ablesen.

## Eingriff

- Einzige Swift-Änderung ist `AppShellSettingsAdaptiveUITests.swift`.
  Die überschriebene Methode `selectTab` verwendet die native Tableiste
  oder die betitelte Zelle der bei Bedarf geöffneten Seitenleiste.
  Sie protokolliert Ziel und Weg mit `TMC-PR02-FIX14`.
- `AppShellSettingsUITestCase.openDirectSettings` und `leaveSettings`
  rufen dieselbe Methode auf. Die Prüfung der einzelnen Navigation,
  der Auswahlanzeige, der Filmpfad- und Detailzähler bleibt erhalten.
  Vor den beiden Runden mit maximaler Schrift wird zusätzlich die
  Breitenvorgabe des bestehenden Testaufbaus kontrolliert.
- Die Wartezeiten für Existenz und Auswahl, das Größenkriterium von
  900 Punkten, die Drehungen und alle Testmethoden bleiben erhalten.
  Kein zweiter Tipp auf das Ziel, kein erzwungener Tab und keine
  zusätzliche App-Schnittstelle.

## Testzuordnung

Beide Methoden liegen in `AppShellSettingsAdaptiveUITests`.

| Methode | Auf FIX13 | Was der Nachlauf prüft |
|---|---|---|
| `testMaximumAccessibilityTextKeepsSettingsTabReachableInNarrowAndWideIPadWindows` | fehlgeschlagen | Bei maximaler Schrift aus allen vier Bereichen die Einstellungen öffnen und zurückkehren. Anschließend den einzelnen Filmpfad erhalten. |
| `testSettingsStaysReachableWhileTheSelectedMovieChangesWindowWidth` | bestanden | Kontrollfall für den gleichen Helfer mit ausgewähltem Film, Wechsel breit–schmal–breit, gleichbleibender Film-ID und genau einem Detail. |

Der externe Starter bietet mit `fix14` genau diese zwei Methoden an
und behält alle 31 früheren UI-Auswahlen sowie `unit`. Für `fix14` und
`ipad` ist ein bestätigter iPad-Simulator erforderlich. Die beiden
Tests und der anschließende iPhone-Gesamtlauf stehen für FIX14 offen.
Die Prüfschritte, Belegstellen und die Rücknahme sind in den
Lieferbeilagen beschrieben.
