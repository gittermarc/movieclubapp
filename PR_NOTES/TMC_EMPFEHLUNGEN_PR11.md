# Empfehlungen 11/11 · Die Serie zusammenhängend prüfen und messen

18.12.2026 · Roadmap 7 · App, Target und Scheme `filmfreaks`

[Matrix aller elf Schritte](../SERIES_ACCEPTANCE.md) · [Fachvertrag](../Contracts/MOVIE_RECOMMENDATIONS_CONTRACT.md) · [Architektur](../ARCHITECTURE_NOTES.md)

## Abschluss der automatisierten Prüfung · 18.12.2026

[Die Auswertung](TMC_EMPFEHLUNGEN_PR11_ABNAHME.md) ordnet die Rückläufe
bis FIX02 und die Messwerte den elf Schritten zu. Auf dem iPhone bestanden
3 von 3, auf dem iPad 13 von 13 Methoden. Für die automatisierte Prüfung
bleibt damit keine Methode ohne Erfolgsbeleg. Der erste Gesamtlauf behält
seinen Status. Der [Praxischeck](TMC_EMPFEHLUNGEN_PR11_PRAXISCHECK.md)
enthält die nächsten manuellen Schritte und eine Vorlage für Rückmeldungen.
Die folgenden Angaben zum damaligen Prüfbedarf sind historisch.

## Gesamtlauf auf FIX01 · FIX02

Die 45 Messproben und die Unit-Prüfung liegen vollständig vor. Die vier
UI-Methoden für Empfehlungen bestanden erneut. Zwei andere UI-Methoden
scheiterten und 13 iPad-Fälle blieben auf dem iPhone offen.
[Auswertung, Korrektur und Nachläufe](TMC_EMPFEHLUNGEN_PR11_FIX02.md)
ergänzen die früheren Einträge. Für die gezielte Prüfung den neuen
Starter `PRUEFEN.command` aus FIX02 verwenden.

## Nachtrag zum ersten Lauf · FIX01

Der Nutzerlauf im Unit-Target und alle vier UI-Fälle haben bestanden.
Die kurze Messreihe ist vollständig. Drei Layoutfälle in zwei Methoden
erfordern einen Nachlauf mit `unit`. [Befund und Messwerte](TMC_EMPFEHLUNGEN_PR11_FIX01.md)
ergänzen den ursprünglichen Stand unten. Dessen `PRUEFEN.command` ist an
die damaligen Prüfsummen gebunden. Für `unit` den Teststarter im Projekt
verwenden. FIX01 enthält bei Bedarf einen passenden Starter für dieselben
vier UI-Tests.

## Was der Abschluss belegt

Die neue Prüfung stellt drei getrennte Fragen. Bleibt es vom ersten
Treffer bis zur Bewertung derselbe Film? Was kostet eine Öffnung oder
lokale Änderung im isolierten Simulator? Welche Vorschläge empfinden die
Mitglieder als passend? Den ersten beiden Fragen sind eigene Tests
zugeordnet. Die dritte braucht Rückmeldungen aus dem Club. Für diese
Lieferung liegen noch keine neuen Apple-Läufe oder Mitgliedsurteile vor.

Ausgangsstand ist PR10 FIX01. Die 1.971 Vergleichspfade der letzten
Lieferung stimmen überein. Marc meldete den korrigierten Lauf erfolgreich.
Die [frühere Umgebungswarnung](TMC_EMPFEHLUNGEN_PR10_FIX01.md) bleibt
für den damaligen Lauf dokumentiert. Datenformat, Journal, Entwürfe,
CloudKit, fünf Tabs, Navigationsbesitz, Ranggewichte und Testplan bleiben
unverändert.

## Funktionsprüfung im Unit-Target

`AcceptanceRecommendationJourneyTests.aReweightedHitKeepsItsStoreIdentityThroughTwoPollsTransferAndRating`
verwendet die eigene Variante der `AcceptanceJourneyFixture`. Die
ursprüngliche Abnahme mit festen Film-IDs bleibt eigenständig.

1. `AcceptanceJourneyDiscovery` liefert dem `MovieDiscoveryService` lokale
   erste Seiten zu 11 und 12. `AcceptanceJourneySearch` verwendet
   `TMDbMetadataCacheFileStore`, `MovieSearchViewModel`, `MovieSearchCollection`,
   `MovieFeedbackStore` sowie die Stores der Abnahme. Beide Quellen
   enthalten 203 auf Platz 2. Die Karte nennt beide Titel und die Plätze.
   201 hat Genre 28, 202 Genre 18. Es gibt 13 verschiedene Treffer für 12 Plätze.
2. Das gespeicherte Fazit für 11 wechselt von 9 auf 1. Der zweite Film
   bleibt bei 3. Die ersten drei Plätze wechseln von 203, 201, 202 auf
   203, 202, 201. Für 201 ergibt sich anfangs 1 + 3/36 + 3/240 = 263/240,
   danach 1 − 1/36 − 1/240 = 697/720. Plan, Rohantwort und zwei
   Seitenaufrufe bleiben gleich. Die beiden Vorzeichen wechseln mit.
3. Die Backlogaktion auf 202 liefert die lokale UUID. Ein anderer Treffer
   rückt nach. Der Detailabruf bleibt angehalten und wird abgebrochen.
   Nach Dateineustart fehlen 202 und das ausgeblendete Gegenbeispiel 201.
   Nur 201 kehrt nach Rücknahme zurück. Die erneute Aufnahme von 202
   findet denselben Eintrag. Der zweite lokale Detailabruf ergänzt Genre 18.
   Eine neue Subscription darf aus dem Cache lesen.
4. `AcceptanceJourneyFixture+RecommendedFilm` erzeugt über die echten
   Mutationen einen Termin aus einer Abstimmung. Nach Verschiebung müssen
   zwei gleichnamige Mitglieder neu antworten. Eines sagt zu, eines ab.
   Der Picker berücksichtigt genau die gültige Zusage. 202 steht vorn.
   Die bewusste Auswahl beginnt mit der Alternative. Erst nach Freigabe
   der Kandidaten, Abstimmung und ausdrücklicher Übernahme erscheint die
   gespeicherte UUID am Abend.
5. Die Testuhr erreicht den Beginn. Der Abschluss überträgt die UUID nach
   Gesehen. Der Editor sichert die letzte von zwei Textfassungen.
   `AcceptanceJourneyRatingCheck` prüft die Fortsetzung mit „Speichern &
   weiter“. Nach erneutem Laden gibt es genau einen vollständigen Text,
   keine Zahl, keinen Doppelbestand und keine erneute Karte für 202,
   obwohl die Seite zu 12 den Film weiter enthält. Die frühere undatierte
   Sichtung bleibt undatiert.

### Unterbrechungen und unabhängige Kontrollen

| Tests | Was bei einem Fehler zu prüfen ist |
|---|---|
| `MovieSearchRecommendationRecoveryTests`, `MovieSearchClubLifetimeTests` | Alte JSON-Datei mit Fremdtitel bleibt bytegleich und generisch. Kein Disk-Erfolg bei Teilfehler. Erst Retry füllt die Datei. Abgelaufene Karten dürfen keine Aktion ausführen. |
| `MovieSearchRecommendationIsolationTests` | Zwei Abonnenten vor Freigabe der ersten Seite. Ein Abruf je Quelle, gleiche öffentliche Daten, gegenläufige persönliche Reihenfolgen und getrennte Gründe. Alte Aktion nach Jan → Mira → Jan gesperrt. |
| `MovieSearchClubProjectionRaceTests`, `MovieSearchClubProjectionLifetimeTests`, `MovieSearchViewModelProgressRaceTests` | A → B → A bei Gruppen, Tabwechsel, gehaltene Rangarbeit und veraltete Veröffentlichungen. Anker der übrigen Reihen bleiben erhalten. |
| `MovieSearchRecommendationRecoveryTests.aDelayedUndoCannotReplaceTheSecondWindowsNewDecision`, `MovieFeedbackActionsTests`, `MovieFeedbackRaceTests`, `MovieFeedbackRetryTests` | Nach Freigabe über Einstellungen und erneutem Ausblenden im zweiten Fenster löst die alte Rücknahme keinen Schreibvorgang aus. Beide Fenster und die Datei behalten die neue Entscheidung. |
| `MovieSearchRecommendationIsolationTests`, `ContentMovieItemsModelTests`, `FilmPollRecommendationWorkTests` | Keine Vorbereitung oder Rangarbeit bei Fokus, inaktivem Fenster oder Suspend. Keine neue Bibliotheksberechnung allein für geänderte Genre-IDs bei Standardsortierung. Ausgeschaltete Rundensortierung bleibt bei Filterwechsel ohne Rangauftrag. Aktive Kontrollfälle müssen Arbeit auslösen. |
| `FilmPollRecommendationSourceTests`, `FilmPollRecommendationFilterTests`, `FilmPollRecommendationBoundaryTests`, `MovieNightEditRecommendationTests` und `MovieNightEditRecommendationBoundaryTests` | Geänderte Quelle, Preset, Suche, Filter, Termin, Rechte oder Übertrag. Keine alte Aktion und keine automatische Auswahl. |
| `AcceptancePlanningJourneyTests`, `AcceptanceRatingPersistenceTests`, `AcceptanceRecoveryTests`, `ReminderJourneyOpeningTests`, `ReminderJourneyInvalidationTests` und `ReminderRatingHandoffTests` | Unveränderte separate Nachweise für Unterbrechung, Übergabe, Erinnerung, Fortsetzung und zuletzt gesicherten Entwurf. |

### Synthetische Topliste für zwei Plätze

`MovieRecommendationAcceptanceComparisonTests` führt die Historie aus
`MovieTasteClubFixture` aus PR01 durch die Herkunftserfassung aus PR02
und die überlappenden Seiten aus `MovieRecommendationFixture` aus PR03.
Die unabhängige Handrechnung verwendet dieselben vier Kandidaten. Auf
Seite 11 stehen X, Y, Z, Y, auf Seite 12 stehen Y, W und auf Seite 13
steht W. X = 201, Y = 202, Z = 203, W = 204. Keine Genres in diesem Fall.

| Stufe | Platz 1 | Platz 2 | Beleg |
|---|---|---|---|
| Früherer Filter bis zum Limit | X | Y | Erste gültige Darstellung. W erscheint erst hinter der Grenze. |
| Quellen ohne Profil | Y · 21/11 | W · 21/11 | Je einmal Rang 1 und Rang 2 aus zwei unabhängigen Listen. Beim Gleichstand bleibt Y zuerst. Die Wiederholung von Y auf 11 zählt nicht. |
| Club mit Profil v1, Standard | W · 757/396 | Y · 755/396 | Für W zählt Platz 1 von 13 positiv. Bei Y stammt Platz 1 von 12 mit leicht negativem Signal. Beide bringen noch eine unverbrauchte Quelle ein. |

Jan, Mira und Lea haben die Vergleichsnoten 4, 9 und 6. Noa gibt nur
Text ab. Bei 11 sind die Abweichungen +2, −1, +3 und bei 12 umgekehrt.
Mit Dämpfung und Konflikt ergeben sich +1/18 und −1/18. Bei 13
trägt nur Lea +1 bei, gedämpft +1/18. Die Faktoren für 11, 12, 13
sind damit 37/36, 35/36, 37/36. Rang 1 zählt einfach, Rang 2 mit 10/11.
W erhält (350 + 407)/396, Y erhält (370 + 385)/396. Der Abstand von
2/396 ist klein. Er begründet keine Aussage über Zustimmung im ganzen Club.

## Bedienung und vier kurze UI-Fälle

`RecommendationLayoutTests` enthält `discoveryAndDetails`,
`feedbackAndSettings`, `library` und `nightPickers`. Je 280, 320, 768
und 1024 Punkte effektive Breite, je normale Schrift und AX5, jeweils
hell und dunkel mit der zweiten Variante für erhöhten Kontrast, reduzierte
Transparenz und Bewegung. Lokale Bilddaten, transiente DisplaySettings,
lange Titel und deutsche Locale gehören zum Aufbau. Die Messung liest
stabile Rechtecke im gleichen Koordinatensystem und prüft Mindestfläche
44 × 44 Punkte für Aktionen, Überlappungen und Begrenzung. Sie prüft
auch die aufgeklappten Gründe, beide Detailhosts, drei Bibliotheksstile,
Einstellungen sowie beide Filmabend-Picker. Der hohe Testcontainer misst
Inhalte unabhängig von der Höhe eines Geräts. Sichtbare Ausschnitte,
systemeigene Menüpunkte und tatsächlicher VoiceOver-Fokus bleiben manuell.

Die bisherige Backlog-Schaltfläche in `MovieRecommendationCardView`
hatte nur die Höhe der Caption zuzüglich 14 Punkten und keine gesicherte
Mindesthöhe. Die Karte garantiert jetzt die Mindestfläche und gibt dem
Poster den vollständigen Titel als Label. Keine neuen Navigationsebenen.

`PRUEFEN.command` bündelt genau diese Methoden in `filmfreaksUITests`.

- `MovieRecommendationJourneyUITests/testBacklogActionKeepsItsMovieIDAndReplacementAcrossRelaunch` prüft die zwei Quellen von „Blaue Stunde“, Nachrücken, Tabwechsel und gespeicherte UUID nach Prozesswechsel.
- `MovieRecommendationJourneyUITests/testExplicitPollAdoptionUsesTheRecommendedMovieID` prüft dieselbe Backlogaktion in einer eigenen Sitzung, die echte Zweierwahl, bewusste Bestätigung und die erneut geladene UUID.
- `MovieFeedbackUITests/testRelaunchRestoresHiddenFilmFromSettingsAndKeepsTheListEmpty` prüft Wiederherstellung in den Einstellungen nach Prozesswechsel.
- `MovieFeedbackUITests/testHidingARecommendationPromotesTheThirteenthAndUndoRestoresTheOrder` prüft Nachrücken und direkte Rücknahme.

Der DEBUG-Zweig von `AppShellUITestFixtureRoot` nutzt für die beiden
neuen Methoden `AppShellUITestConfiguration`, `AppShellUITestFixture`,
`AppShellUITestSessionSeed` und die Filmwahlvariante in
`AppShellUITestFixture+AcceptanceFilm`. Die zusätzlichen
`AppShellUITestRecommendationJourneyControls` zeigen Teststatus und
öffnen die echte Abstimmungsliste.

## Auf dem Mac ausführen

ZIP außerhalb des Projekts entpacken. `INSTALL.command` öffnen und den
Ordner mit `filmfreaks.xcodeproj` wählen. Sicherung aufheben. Alle Tests
nacheinander in Debug und ausschließlich auf einem dedizierten iOS-Simulator
mit DataSafety und lokalen Abhängigkeiten ausführen. Keine produktiven
Defaults, Dateien, CloudKit-, TMDb- oder Bildserverzugriffe. Sprache und
Geräteeinstellungen unverändert lassen.

1. Im Projekt `Tools/TMCSimulator/TEST.command`, bei Bedarf `quick` für
   den Umgebungstest, dann `unit`. Keine Fehler oder Auslassungen.
2. Im entpackten Lieferordner `PRUEFEN.command`. Vier von vier UI-Fällen
   müssen bestehen. Bei unlesbarer oder geänderter Sprachfolge oder
   CFPreferences-Zugriffsfehlern anhalten und den Lauf getrennt auswerten.
3. Im Projekt `Tools/TMCRecommendations/MESSEN.command` mit `quick`.
   3 von 3 Proben bestätigen den Messweg.
4. Den regulären Funktionslauf `full` über `Tools/TMCSimulator/TEST.command`
   auf diesem Stand protokollieren. Die dortige Auswahl `ui` prüft nur
   die bisherige Auswahl mit 14 Methoden. Der allgemeine Testplan prüft
   bei der neuen Messmethode ohne Modus nur den Matrixaufbau.
5. Für belastbarere Zahlen `Tools/TMCRecommendations/MESSEN.command` erneut
   öffnen und ausdrücklich `full` wählen. 45 von 45 Proben und `valid`
   gleich `true` in `status.json` erwarten. Den vollständigen Funktionslauf
   und die vollständige Messung getrennt aufbewahren.

### Messgrenzen

`RecommendationPerformanceUITests/testDiscoveryPerformance` steuert
`DiscoveryMeasurementRequest`, `DiscoveryMeasurementRun` und
`DiscoveryMeasurementSession` im isolierten Simulator. `PerformanceCollection`
v1 liefert 80 Prozent Gesehen, 20 Prozent Backlog und sechs Mitglieder.
`DiscoveryMeasurementPages` v1 liefert getrennt vorbereitete drei Seiten
mit je 20 Einträgen. 60 Ursprünge ergeben 56 Treffer. Sechs sind lokal
bekannt. Aus den 50 verbleibenden werden 12 angezeigt. Der kurze Lauf
nutzt 100 Filme einmal. Der vollständige Lauf wiederholt 100, 1.000 und
5.000 Filme fünfmal mit je eigener Sitzungs-ID.

| Cacheprobe je Sitzung | Lokale Quellaufrufe | Disk | RAM | Rangläufe |
|---|---:|---:|---:|---:|
| `empty` nach Vorbereitung ohne Discovery-Appcache | 3 | 0 | 0 | 1 |
| `disk` nach Beenden und erneutem Start | 0 | 1 | 0 | 1 |
| `ram` nach Verlassen und Rückkehr im Disk-Prozess | 0 | 0 | 1 | 0 |

- `sourceMS` misst die Quellenvorbereitung. `profileMS` umfasst die
  lokale Eingabe und Profilrechnung. `filterMS` erfasst den Kandidatenpool
  der Rangprojektion und `rankMS` die Reihenfolgen. Die neutrale
  Vorprüfung wird in der Öffnungszeit mit erfasst.
- `openMS` läuft im App-Prozess ab dem expliziten Laden bis zur gültigen
  Veröffentlichung. `hittableMS` läuft im UI-Test ab dem Öffnungstap
  bis zur aktivierten, erreichbaren ersten Detailaktion. Der anschließende
  Prüftap bestätigt ID und Gültigkeit. Er gehört nicht zur gemessenen Zeit.
- Danach folgen `ratingChangeMS` für das gespeicherte Fazit 7 → 1 und
  `hideMS` für das Ausblenden mit genau einem nachgerückten Treffer.
  Zusammen zwei neue Rangläufe und null neue Quellaufrufe. Der Quellenplan
  8100000, 8100058, 8100001 bleibt gleich. Mindestens ein Wert desselben
  Treffers muss sich ändern. Die Platzierung kann gleich bleiben.
- Intervalle nicht addieren. Nicht ausgeführte Berechnungen bleiben leer.
  Pro Größe und Cachezustand gibt es im Volllauf fünf unabhängige
  Sitzungen. Die drei Werte derselben Sitzung gehören zusammen.
  Median, Median der absoluten Abweichungen (MAD), Minimum und Maximum
  jeweils mit Stichprobenzahl betrachten. Der Betriebssystem-Dateicache
  ist unkontrolliert. Lokale Seiten liefern keine HTTP-Zeiten. Keine
  FPS-Ableitung, keine pauschalen Gerätegrenzen.

## Manuelle Sichtprüfung und Clubvergleich

Diese Punkte bleiben bis zu einem eigenen Protokoll offen. Keine
automatisierten Tests auf physischen Geräten.

| Manuell | Vorgehen und erwartbare Beobachtung |
|---|---|
| Release und Instruments | Release separat bauen. In einer kontrollierten Sitzung mit Time Profiler und Allocations Öffnung, Rückkehr und lokale Änderung beobachten. Arbeit auf dem Hauptthread, Spitzen und zurückgehaltene Fenster festhalten. Debug-Messungen getrennt lassen. |
| Kleines iPhone und schmales iPad | In Hell und Dunkel bei normaler und maximaler Schrift alle eigenen Schaltflächen, lange Gründe, Rücknahme, „Warum“, Detailmenüs, Schließen und beide Picker erreichen. Kontrast erhöhen, Bewegung und Transparenz reduzieren. Bei normalem und gezieltem Detailaufruf Startpunkt und Rücksprung prüfen. |
| Zwei echte Fenster | Unterschiedliche Perspektiven und Scrollpositionen wählen. In einem Fenster ausblenden, im zweiten zurücknehmen und neu entscheiden. Alte Aktion im ersten Fenster darf nichts überschreiben. Nach Profil- und Gruppenwechsel Inhalt und Fokus prüfen. |
| Gehörtes VoiceOver | Vom Filmtitel über Grund und Aktionen bis zur Rücknahme navigieren. Ausgewählten Zustand, Ansage von Fehlern, Fokus nach Nachrücken, Wechsel, Scrollen und Schließen wörtlich protokollieren. Automatisierte Labelprüfungen reichen hierfür nicht aus. |
| Reale Daten | Außerhalb des Testprozesses mit freigegebenen privaten und geteilten Testgruppen und echten TMDb-Seiten prüfen. Herkunft, fehlende Genres, Offlinebetrieb, gegenseitige Sichtbarkeit und lokales Feedback vergleichen. Keine echten Namen, Schlüssel, Kommentare oder Profile zurücksenden. |

**Kurzer Clubvergleich.** Vorher die beiden synthetischen Profile Jan
(Action bevorzugt) und Mira (Drama bevorzugt) aus
`MovieSearchPerspectiveExamples.sharedPlan` festlegen. Beide haben 11
und 12 mit 9 bewertet. Nur die beiden rein lokalen Filme unterscheiden
die Profile. Kandidaten 201 (Action) und 202 (Drama) bleiben identisch.
Vorab erwarten wir für Jan 201 und für Mira 202 zuerst. Ohne
Genrepräferenz erwarten wir bei gleicher Quellenstärke die erste
Darstellung. Für die Abwechslung zusätzlich dieselben drei Kandidaten
mit Genres 28, 28, 18 in Standard- und Entdeckungsreihenfolge zeigen.

Die Teilnehmer sehen jeweils beide Listen in wechselnder Reihenfolge,
zunächst ohne Erklärung, anschließend mit denselben belegten Gründen.
Je Person ohne Namen notieren, welcher Film gewählt würde, welche
Variante abwechslungsreicher wirkt, welcher Grund nachvollziehbar war
und welcher überraschte oder irreführte. Auch „kein Unterschied“ und
„keiner“ zulassen. Festhalten, ob das Ergebnis zur vorab dokumentierten
Erwartung passt. Die kleine Stichprobe dient als Gesprächsgrundlage.

## Dateien für die Nachprüfung

- Installation oder Rücknahme scheitert. Vollständige Terminalausgabe
  und betroffenen relativen Pfad senden. Sicherung und Paket lokal behalten.
- Funktionstest unter `~/TMC-Simulatortests/`. Bei gezieltem UI-Fehler
  `TMC-UI-Ergebnis.zip`, bei Unit-, Gesamt-, Build- oder Umgebungsproblemen
  `observation.json`, `summary.json`, `tests.json` und `xcodebuild.log`,
  soweit erzeugt. Modus und Simulator nennen.
- Entdecken unter `~/TMC-Empfehlungsmessungen/`. Je Messlauf
  `PR11-Messwerte.zip` mit `SUMMARY.md`, `summary.csv`, `samples.jsonl`,
  `environment.json`, `status.json` und der verfügbaren `observation.json`.
  Bei Fehlern zusätzlich `xcodebuild.log`, `xcresulttool.log`,
  `summary.json` und `tests.json` desselben Ordners. Falls vor dem
  Ergebnisordner abgebrochen wird, die Terminalausgabe senden.
- `Tests.xcresult` bzw. `Measurement.xcresult` und Anlagen lokal aufheben.
  Wenn die Diagnose eine Anlage benötigt, nur die betroffene Anlage
  nach Prüfung auf private Daten weitergeben. Sichtprüfung separat mit
  Gerät, System, Fensterbreite, Einstellung, Schritt, Soll und Ist melden.
