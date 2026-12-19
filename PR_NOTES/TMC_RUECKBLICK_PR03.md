# TMC-RUECKBLICK-PR 03/09 · „Unser Jahr“ in der Statistik öffnen

18.12.2026 · Roadmap 8 · App, Target und Scheme `filmfreaks`

## Erreichter Stand

Unter **Statistik → Weitere Ansichten → Jahresrückblick** öffnet sich
**Unser Jahr**. Die Ansicht zeigt die gemeinsame Jahresbilanz der
veröffentlichten lokalen Sammlung. Die Auswahl wirkt ausschließlich auf
das offene Ziel. Auch ohne Netzwerk kann die Gruppe ihre Jahre ansehen.

Der Eingangsstand stimmt mit der abgenommenen PR02-Fassung überein.
[PR01](TMC_RUECKBLICK_PR01.md) liefert die Quelle und Kalendergrenzen,
[PR02](TMC_RUECKBLICK_PR02.md) die Clubregeln. Die Berechnung verwendet
weiterhin die bereinigten Beiträge. Die neuen Varianten mit Abbruchpunkten
geben bei einem Abbruch keine Teilmenge zurück. Bestehende synchrone
Aufrufer behalten ihre bisherigen Schnittstellen.

## Produktive Anschlüsse

| Typ oder Anschluss | Verantwortung |
| --- | --- |
| `StatsView.secondaryDestinations`, `AppStatisticsDestination.yearInReview` | Einstieg über `onNavigate` im bestehenden `statsStack`. Die Route trägt ausschließlich eine Öffnungs-UUID |
| `AppShellState.apply`, `statsPath`, `AppShellView.statsDestination` | Bestehende Statistiknavigation einschließlich Kontext und Toolbar. `StatsPresentationState` behandelt die Route nie als Scrollziel. `StatsSheetView` kann weiter `StatsView()` ohne Callback verwenden |
| `YearInReviewOpening` und `YearInReviewDestination` | Modell erst bei der ersten Darstellung erzeugen. Das Pfadelement hält die Wahl auch über erneutes Einhängen der View. Pfadwechsel und Fensterende schließen das Modell |
| `YearInReviewModel` und `YearInReviewObservation` | Das Modell gehört zu einer Öffnung in einem Fenster. Gemeinsame Store-Publikationen entwerten die alte Generation sofort. Erst der jüngste Auftrag liest die zusammengehörigen Werte |
| `YearInReviewClock` und `YearInReviewMoment` | Uhr, Zeitzone und Locale als Einheit erfassen. Lokalen Tag vor der Veröffentlichung, vor Anzeige und Bedienung sowie über die bestehenden Shell-Ereignisse prüfen |
| `YearInReviewWork`, `YearInReviewJob` und `YearInReviewResult` | Injizierbare Indizierung und Auswertung abseits des MainActors. Abbruch weiterreichen, bei bloßer Jahreswahl gültigen Index wiederverwenden |
| `YearInReviewPhase` und `YearInReviewSnapshot` | Laden, Lesesperre und gültiger Bericht einschließlich Stichtag, erlaubter Jahre, Rückfallhinweis und begrenzter Beschriftungen |
| `YearInReviewContentView` und `YearInReviewPageView` | Scrollbereich und getrennt messbarer Inhalt. Getrennte Ansichten für Zusammenfassung, Monate, Bewertungsbelege und Gemeinschaft |
| `YearInReviewViewText` | Deutsche Stichtags-, Zahlen- und Fehltexte. Die Rangfolge steht vor der Formatierung fest |

Die beobachteten Listen und Aktivierungen sind im
[fachlichen Vertrag](../Contracts/YEAR_IN_REVIEW_CONTRACT.md) beschrieben.
`activeRefreshContext` und beide Fehlerbestände werden bei der Verwendung
über die PR01-Quelle geprüft. Ein noch offener Personenabruf des Dashboards
hat keinen Einfluss auf die Freigabe. Der Rückblick beauftragt weder
Personen- noch Bild-, TMDb-, CloudKit- oder App-Refresh-Arbeit.

### Was im Beispiel sichtbar ist

Am 30. September 2026 zeigen die gemeinsamen Daten fünf Filme, vier mit
Beitrag, zehn Beiträge von drei Mitgliedern und ein Mittel von 8,625
aus acht Zahlen. März führt mit drei Filmen und einem Monatsmittel von
8,5. Flut hat 9 aus drei Fazitstimmen. Hafen zeigt eine Streuung von 1,633
über drei Einzelnoten. Thriller kommt dreimal vor. Vier der fünf Filme
haben bekannte Genres. A führt mit vier Beiträgen. Ein undatierter Film
steht außerhalb des Jahres.

Bei Wahl von 2025 zählt das ganze Jahr mit vier Filmen und 47 / 7, angezeigt
als 6,714. Bei einer Korrektur aller vier Daten auf unbekannt erklärt die
Ansicht den Wechsel zurück zu 2026. Werden die alten Daten wieder gültig,
verschwindet die Erklärung. Die automatische Auswahl bleibt bestehen.

## Nachweise im Quellstand

| Neue Unit-Suite | Methoden | Schwerpunkt |
| --- | ---: | --- |
| `YearInReviewNavigationTests` | 4 | Pfad, Gruppenbindung, verspätete Navigation, Scrollzustand, Tabwechsel, Zurück, Zielersetzung und Fensterende |
| `YearInReviewModelStoreTests` | 4 | Angenommene und abgelehnte Offline-Schritte, echte lokale Speicherung und Löschung, korrupter und wieder lesbarer Cache, Wiederherstellungsfehler, Datumskorrektur |
| `YearInReviewModelRaceTests` | 5 | Abbruchpunkte, kombinierte Publikation, spätes Ergebnis, Kader, Umbenennung, veraltete Menüaktion, Jahr und Gruppe A → B → A |
| `YearInReviewModelTimeTests` | 4 | Tagesgrenze, UTC und Berlin, automatische und bewusste Jahreswahl, Uhrwechsel vor Übernahme |
| `YearInReviewModelWindowTests` | 3 | Zwei unabhängige Besitzer derselben Stores, Index- und Berichtszähler, Schließen, blockierte Personenanreicherung |
| `YearInReviewLayoutTests` | 4 | SwiftUI-Hosting bei 280, 340, 540 und 1.024 Punkten, lange Namen, große Schrift bis AX5, Hell/Dunkel, fehlende Werte und Textausgabe |
| `YearInReviewFixtureParityTests` | 1 | IDs, Mitglieder, Beiträge, Daten, Merkmale und Stichtag des UI-Beispiels gegen die Historie aus PR01 |

`YearInReviewModelSupport` verwendet die isolierten PR01-Stores, steuerbare
Zeit und die vorhandenen Testschranken. Die Anzahl der Aufbauten wird mit
Zählern und abgeschlossenen Tasks geprüft. Die vier UI-Methoden verwenden
`AppShellUITestCase`. Nur die ausdrücklich aktivierte Simulatorvariante
`-shell-ui-year-in-review` innerhalb der isolierten AppShell-Fixture
verwendet diese Sammlung. Die globale Clubuhr und die bisherige
Statistik-Fixture bleiben unverändert.

| `YearInReviewUITests` auf iPhone und iPad | Sichtbarer Nachweis |
| --- | --- |
| `testClubHighlightsWhilePeopleArePending` | Echte Schaltfläche, Handwerte und Monatsbeschriftungen. Ein lokaler Besetzungseintrag hält die optionale Statistikabfrage an. Die Zahl der Aufrufe bleibt eins |
| `testYearSelectionSurvivesTabsAndResizing` | Wahl von 2025, Tabwechsel, schmaler und breiter Container, Rückfall nach Korrektur |
| `testChangesAndRecoveryUpdateTheVisibleYear` | Eine 3 für Licht ergibt 72 / 9 = 8. Die Löschung stellt 69 / 8 wieder her. Strikter Lesefehler und Wiederherstellung derselben lokalen Bytes. Ohne C bleiben sieben Beiträge und 50 / 6 = 8,333 |
| `testReturnKeepsStatsFiltersAndDisclosure` | Echte Navigation hin und zurück, Zeitraum, Ortsfilter „Ohne Angabe“, offener Mitgliederbereich und Scrollposition |

## FIX01 · Jahresmittel mit höchstens drei Nachkommastellen · 19.12.2026

Vor FIX01 bestanden alle 2.717 Unit-Methoden. Auf beiden Simulatoren
erreichte der UI-Test das Feld `yearInReview.average`. Die Prüfung des
exakten Textes in `YearInReviewUITests.swift` in Zeile 212 scheiterte
bei zwei Werten. Die Protokolle enthalten die Solltexte und die Rahmen
der Elemente. Der tatsächliche Text fehlt. Die zusätzliche Breite von
rund 18,5 Punkten gegenüber „8,625 von 10“ bei gleicher Ziffernbreite
spricht für eine weitere Nachkommastelle.

| Fall | Zähler | Nenner | Anzeige |
| --- | ---: | ---: | --- |
| 2025 einschließlich Dezember | 47 | 7 | 6,714 von 10 |
| 2026 nach Entfernung von C | 50 | 6 | 8,333 von 10 |

`YearInReviewViewText.number` verwendet jetzt einen Dezimalformatierer
mit null bis drei Nachkommastellen. Bei genau halbem Abstand wird zur
geraden Endziffer gerundet. Die gemeinsame deutsche Instanz wird nach
der Konfiguration nur gelesen. Abweichende Locales verwenden einen
eigenen Formatierer. Die Darstellung gilt auch für Monatsmittel,
Filmwert und Streuung. Die Werte im Bericht, seine Rangfolge und
Gleichstände bleiben unverändert.

`YearInReviewLayoutTests.cutoffBasisAndAbsencesUseSeparateGermanLabels`
prüft zusätzlich beide ungerundeten Quotienten aus der gemeinsamen
Historie, Zähler und Nenner, die deutsche Ausgabe, eine andere Locale
sowie Aufrunden und das Weglassen von Endnullen. Alle UI-Solltexte,
Zeitgrenzen und die Auswahl bleiben gleich.

## FIX02 · Kino in der Statistikprüfung erreichen · 19.12.2026

Auf FIX01 haben alle vier Rückblick-UI-Tests auf beiden Simulatoren
bestanden. Das bestätigt auch „6,714 von 10“ und „8,333 von 10“ sowie
die anschließenden Prüfungen der Tabwahl, Breite und Datumskorrektur.

Auf dem iPhone scheiterte die getrennte Statistikprüfung
`StatsPresentationUITests.testExistingGenreLocationAndSuggesterFilmListsAndSecondaryDestinationsRemainReachable`
vor der Ortsliste. Nach Schließen von „Drama“ wurde das Ziel
`stats.location.Kino` wiederholt gefunden. Der Test erkannte es
bei keiner der 40 Prüfungen als antippbar und wischte stets aufwärts.
Im vorigen Lauf genügten zwei Gesten. Die Lage des Ziels wurde in
diesem Ablauf nicht protokolliert. Ein Überscrollen ist plausibel.

FIX02 ändert ausschließlich die Suche nach diesem Button. Die vorhandene
Hilfe `revealInViewport` prüft die Lage im sichtbaren Ausschnitt und
kann die Richtung wechseln. Fehlt der Rahmen, dient der nachfolgende
Mitgliederabschnitt zur Orientierung. Es bleiben maximal 40 Gesten.
Vor dem einzigen Tipp wird die Bedienbarkeit nochmals verlangt. Alle
Film-, Titel-, Navigations- und Zeitprüfungen bleiben bestehen. Bei
einem Fehler liefert die Hilfe zusätzliche Angaben zur Lage des Ziels
und lokale XCTest-Anlagen.

## Offene Prüfungen und Folgearbeiten

Unit- und iPhone-Prüfung einschließlich der getrennten Beobachtung
erneut ausführen. Die 49 Zugriffsfehler des Unit-Laufs traten in
isolierten `filmfreaks.isolated.completion-workflow`-Domänen auf.
Der Grund der Schreibfehler bleibt offen. FIX02 verändert weder
Einstellungen noch die Auswertung dieser Fehler. Die
[Abnahmekriterien](../SERIES_ACCEPTANCE.md) und die Mac-Anleitung
beschreiben den Nachlauf. Der bestätigte iPad-Lauf bleibt gültig.

Kein sechster Tab, kein zusätzlicher Navigationsstack, keine persistierten
Jahresprofile. „Mein Jahr“, Einstieg vom Club, persönlicher Vergleich,
Kartenauswahl, Vorschau und Freigabe sind spätere Schritte. Die frühere
Abnahme der Empfehlungs- und Abschlussserie bleibt separat dokumentiert.
