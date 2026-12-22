# Filmjahr 09/09 · Beide Rückblicke auf iPhone und iPad abnehmen

Stand 22.12.2026 · filmfreaks · iOS 26 · auf PR08 FIX01. **Die native Abnahme steht aus.** Der [Prüfplan](TMC_FILMJAHR_PR09_ABNAHME.md) ordnet Code und Tests zu. Die [Geräteprüfung](TMC_FILMJAHR_PR09_PRAXISCHECK.md) ist getrennt zu protokollieren.

## Entscheidungen

- Die Kapitel folgen den verfügbaren Belegen. Maßgeblich bleiben [Jahresvertrag](../Contracts/YEAR_IN_REVIEW_CONTRACT.md) und [Gestaltung](TMC_FILMJAHR_DESIGN/Gestaltung.md). Die feste Seitenzahl und die Beispieldaten der Illustration haben keinen Einfluss auf die Auswertung. Es gibt keine zusätzliche Auszeichnung.
- Zwei XCUITests verbinden die bisherigen, weiterhin einzeln auswählbaren Prüfungen in jeweils einem App-Start. Gemeinsame Helfer für Kalender, Rätsel, Abspann und Ticket behalten ihre Prüfungen. Die dritte Methode prüft den Kapitelindex neben der Bühne und den Wechsel über 320 pt zurück zur Fensterbreite auf dem iPad.
- Im Debug-Simulator erhielt der lokale Covergeber einen eng begrenzten weiteren Startfall. Zuvor konnten Porträts und Testfreigabe getrennt, aber nicht gemeinsam geprüft werden. Ausschließlich Rückblick, lokale Poster, Credits und Ticket zusammen erlauben im kombinierten Fall das gezeichnete Flut-Motiv mit passender Film-ID und Pfad. Die Basishistorie, holdPeople und die Negativfälle bleiben getrennt. Es gibt weiterhin keine Freigabe fremder Gewinnerposter im normalen App-Betrieb.
- YearInReviewAcceptanceTests legt vor jeder Öffnung über MovieRatingFlowSession einen ungesendeten Entwurf zu Licht an. YearInReviewJourneyState vergleicht nach jedem Schritt Aktivierungen, Revision, Filme mit Sichtungsdaten und Beiträgen, Backlog, Mitglieder, Filmabende, Antworten, Stimmen, Journale, Koordinatoren, Warteschlangen, Einstellungen und Dateien. Zum Schluss lädt ein neuer RatingDraftStore denselben Stand. Nur der frühere Journey-Test ändert im eigenen Ablauf tatsächlich die Bewertung und das Sichtungsdatum.
- A prüft im Modell auch den Abbruch. B verwirft nach der Titelabwahl die alte Freigabe und verlangt eine neue Wahl. Die UI prüft die Übergabe mit und danach ohne Motiv. Vor und nach jedem Empfang müssen alle Textzeilen stimmen. Die einzige Nutzlast ist die geprüfte PNG-Datei. Ein späterer Abruf darf nach Entlassung keine Bytes liefern.
- YearInReviewExportBoundaryTests betreibt parallel eine Sammlungsvorschau an denselben Teststores. Nach dem Entzug des Bildrechts scheitert der ausstehende PNG-Abruf. Die JSON- bzw. CSV-Datei mit Semikolon oder Komma bleibt in ihrer bestätigten Generation bytegleich. Die normalen Felder des Sammlungsexports bleiben erhalten. Es gelangen keine zusätzlichen Vergleichswerte, Personenbelege oder Bilddaten aus dem Rückblick hinein.
- Die beiden Änderungen im App-Ziel betreffen ausschließlich den isolierten Testbetrieb. Debug und Simulator begrenzen die Testfreigabe. Der Bildbeobachter erfordert zusätzlich TMC_FILMJAHR_VISUAL. Keine Änderung an Live-Adaptern, Systemübergabe, Persistenz, CloudKit, Bewertung, Datenmodell oder Sammlungsexport. Die Regeln in [Laufzeitisolation](../Contracts/RUNTIME_ISOLATION_CONTRACT.md) und [Qualität](../Contracts/QUALITY_CONTRACT.md) gelten weiter.

## Jahresmessung v1 · eigener Prüfweg

Menü 4 ruft Tools/TMCYearInReview/MESSEN.command --mode quick auf. Menü 5 ruft separat --mode full auf und prüft vorher eine lokale erfolgreiche Probe mit passendem Swift-Bestand, Vorlage und Simulator. Die [Messanleitung](../Tools/TMCYearInReview/README.md) beschreibt die Intervalle in Millisekunden. review_workspace.py und YearReviewPerformanceUITests.swift.template ergänzen nur die temporäre Kopie. Messmethode, serieller Plan, Projektdatei, Scheme, Generator, Manifest, Referenzdaten und frühere Ergebnisse bleiben unverändert.

YearReviewMeasurementRoot, YearReviewMeasurementRun, YearReviewMeasurementMeter, YearReviewMeasurementCard und YearReviewMeasurementChecks verwenden PerformanceCollection v1 am 18.10.2030 um 12 Uhr UTC. Eine Probe umfasst eine Sitzung mit 100 Filmen. Die große Messung umfasst fünf unabhängige Sitzungen je Größe. Die eine UI-Methode ist nicht mit der Anzahl der Messsitzungen gleichzusetzen.

| Bestand | Gesehen / datiert | Belegte Jahre | 2030 | 2029 bis Stichtag / ganz | Nach Korrektur 2030 / 2029 / Profil 2 in 2030 |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 100 | 80 / 64 | 1 | 64 | keine Auswahl / 0 | 63 / 1 / 31 |
| 1.000 | 800 / 640 | 3 | 233 | 233 / 292 | 232 / 293 / 115 |
| 5.000 | 4.000 / 3.200 | 12 | 233 | 233 / 292 | 232 / 293 / 115 |

Vor Eröffnung keine Arbeit. Insgesamt zwei Indexaufbauten, bei 100 zwei und sonst vier Clubberichte, drei persönliche Berichte, ein Standardrender in 4:5 und keine zusätzlichen Quellenabrufe. Bei 100 entfällt der Jahreswechsel samt Zeiten. Die zweite Sichtung wechselt im Datumseditor vom 17.10.2030 auf den 17.10.2029. Die erneute Lektüre der Speicherung muss den Wechsel samt Textbeitrag bestätigen. Keine zuordenbaren Genres. Die Zahlen dieser Messung sagen nichts über die Bildleistung aus.

## Bildlauf · Menü 6

Nur in diesem Modus setzt der Starter für den separaten Debug-Build das Swift-Flag TMC_FILMJAHR_VISUAL. Die Tests liegen in filmfreaksTests/YearInReview/VisualPerformance. YearInReviewVisualPerformanceTests/measureLocalArtwork hat drei Argumente. Der Aufbau läuft abbrechbar außerhalb des MainActor. Die Messuhr für das Jahr entspricht v1, der Bestand ist eigenständig. Alle Filme sind von Januar bis Mai 2030 datiert und haben je eine Wertung. Fünf gezeichnete PNGs mit je 640 × 960 Pixeln liefern fünf unterschiedliche Startmotive. Die Dateiquelle ist lokal und isoliert. Eine zweite, anfangs leere Instanz prüft Defekte.

Ein vorbereitetes Testfenster mit 402 × 760 pt, Skala 2, dunkler Oberfläche, large und reduzierter Bewegung zeigt YearInReviewStoryView. Das Zeitintervall beginnt vor dem Öffnen inklusive Index und Bericht. Erzeugung der Ausgangsdaten, Bereitstellung des Fensters und Prozessstart liegen davor. Eine neue Öffnung erhält einen neuen Bericht und denselben isolierten Bildspeicher. Die App nutzt YearInReviewPosterBinding, YearInReviewImageClient, ImageCacheStore und ImagePreparationWorker. Der einmalige lokale Aufbau des Jahresindexes und Bildkatalogs darf den Bestand lesen. Die eigentlichen Bildzugriffe der Szene bleiben auf sichtbare Motive beschränkt.

Pro Größe genau eine JSON-Zeile mit Kennung TMC_FILMJAHR_VISUAL_V1. Der Starter übernimmt nur die folgenden ganzzahligen Felder in Ergebnis.json. Zeiten sind monotone Mikrosekunden. Überlappende Intervalle nicht addieren.

| Felder | Messgrenze und Soll |
| --- | --- |
| size | 100, 1.000 oder 5.000 Filme, jede Größe genau einmal |
| coldSceneUS, warmSceneUS | Vom Öffnen bis zur ersten gemessenen Vorspannfläche mit Weiter und Schließen von mindestens 44 × 44 pt |
| coldMotifUS, warmMotifUS | Vom Öffnen bis zur ersten gültigen Bildübergabe an die SwiftUI-Darstellung. Kalt einschließlich Bereitschaftsabfrage und bewusster Aktion für fehlende Bilder. Warm ist bereits vor der Layoutmeldung ein lokaler Treffer möglich. |
| coldReads, coldTransfers, coldPreparations | Fünf lokale Prüfungen, danach fünf ausdrücklich ausgelöste Lieferungen der lokalen Quelle und fünf Aufbereitungen |
| warmReads, warmHits, warmTransfers, warmPreparations | Fünf Prüfungen und fünf Treffer, keine weitere Lieferung oder Aufbereitung |
| swipeReads, swipeTransfers, swipePreparations, backPreparations | Die Aktionen eines Kapitelwechsels vor und zurück ergeben drei plus fünf Lesezugriffe, null Lieferungen, höchstens drei andere Aufbereitungen im Kalender und null auf dem Rückweg. |
| bitmapW, bitmapH, bitmapBytes | Größte vorbereitete Breite und Höhe in Pixeln sowie summierte Bytekosten der fünf Startbilder. Der Decoder prüft gegen die angeforderte Größe. |
| render45US, render916US | Je erster Auftrag bis zur geprüften, dekodierten Vorschau mit Kinosaal, 1080 × 1350 bzw. 1080 × 1920. Zweites Paar zur Lebensdauerprüfung. |
| peak, liveRequests | Höchstens zwei gleichzeitige Arbeiten. Zwei blockierte Antworten müssen beide Plätze nachweisen. Null Live- oder zusätzliche erfasste Gruppen-/Cloudanfragen. |
| delayed, staleImages | Zwei fertige Treffer bis nach Schließen und Neustart zurückhalten. Null alte Bilder, anschließend genau fünf gültige Treffer. |
| missing, corrupt | Eine fehlende und eine defekte Datei. Drei gültige Motive nach genau fünf Versuchen. Doppelter oder alter Tipp startet keine Schleife. |
| retainedPreviews | Null verbliebene Vorschauobjekte. Nach jeder Karte sind Ergebnis und Task entfernt, die schwache Referenz ist leer. Im vorbereiteten Cache verbleiben nur die fünf Poster. |

Die Bereitschaftsabfrage im kalten Lauf nutzt die bestehende Bedingungsprüfung im 10-ms-Raster. Die Messung endet am Layout bzw. der Übergabe an SwiftUI. Reale Anzeigeframes, Gestendauer und die Freigabe unabhängiger CoreGraphics- oder GPU-Ressourcen sind damit nicht gemessen. Die Kartenvorschau wird für die Lebensdauerprüfung ohne montierte Vorschauansicht verwendet. Speichermaximum, Hänger, Bildwechsel und Wiederöffnung auf Hardware bleiben für Instruments offen. Die drei Einzelproben begründen keinen Geschwindigkeitsgrenzwert.

## Auswertung

Ergebnis.json trennt Quellbestand, Gerätemodell, Betriebssystem, Ziel, Methoden, Argumente, Auslassungen, Wiederholungen und Diagnosen. Der Prüfstarter vergleicht summary.json, den vollständigen Baum in tests.json und die erkennbaren Protokollsummen, XCTest-Ergebnisse und Abschlussmarker. Abweichungen, Abstürze, Diagnosefehler, Warnungen und unvollständige Anlagen sind getrennt nachzusehen. Bei Buildabbruch bleibt der lokale Log maßgeblich. Ergebnisarchive enthalten weder Rohprotokoll noch Screenshots, Nutzdaten oder Geräte-UUID. Für v1 kommt das eigene geprüfte Messarchiv hinzu.

Der Freigabestand ist in der [Abnahmematrix](TMC_FILMJAHR_PR09_ABNAHME.md) festgehalten. Für eine Entscheidung müssen die offenen Simulator- und Gerätebefunde mit demselben Projektstand ergänzt werden.
