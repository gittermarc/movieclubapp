# Sammlung und Bewertungen exportieren · Abnahme PR08 FIX01

Stand 21.12.2026 · Roadmap 11 · App und Scheme `filmfreaks` · Schema v1

**Die Ergebnisse vor FIX01 sind dokumentiert. Die neuen Läufe und die praktische Abnahme stehen aus.** Diese Liste beschreibt Sollwerte und ihre Nachweise. Die Testergebnisse aus PR07 stehen getrennt in der [Serienabnahme](../SERIES_ACCEPTANCE.md). Für Installation, Werkzeug und statische Prüfungen gilt das Prüfprotokoll der PR08-Beilage.

## Vom Menü zur gelesenen Datei

| Station | Was geprüft wird | Beleg im Projekt |
| --- | --- | --- |
| Einstellungen → Export → Sammlung exportieren | Fünf Tabs, dieselben Stores, genau ein Fensterpfad. Das eigenständige Einstellungsblatt bietet keinen Export. | `AppSettingsNavigationTests`, `SettingsSearchSectionTests`, `CollectionExportDestinationTests`, UI über `testSwitchGroupDiscardsReadyPreviewAndSharesOnlyNewGroup` |
| Einstellungen → Suche nach CSV oder Export → Sammlung exportieren | Feste Suchbegriffe, derselbe typisierte Link. Der Aufruf erzeugt keine Datei. | `testSearchAndSafeJSON` und `testSearchAndRestrictClubCSVAfterCancellation` |
| Auswahl → Datei vorbereiten | Vor Freigabe weder Mengenvorschau noch automatische Übergabe. Nach jeder Änderung zählt ausschließlich die aktuelle Generation. | `CollectionExportFormTests`, `CollectionExportMatrixTests`, `CollectionExportConsentTests`, `CollectionExportReferenceTests` |
| Kontrolle → In Dateien sichern oder Teilen | Der Dateiname, der einzige registrierte Typ und die tatsächlich gelieferten Bytes müssen zur bestätigten Vorschau gehören. Der lokale Empfänger prüft eine feste Erwartung und die gespeicherten Bytes. | `CollectionExportSaveTests`, `CollectionExportShareItemTests`, `CollectionExportReceiverTests`, `CollectionExportPersistenceTests` und die beiden UI-Klassen |
| Zurück, Abbruch, Neuöffnung, Gruppenwechsel | Abbruch erlaubt einen neuen bewussten Versuch. Erfolg, Zielverlust oder eine andere Gruppe entziehen die bisherige Berechtigung. | `CollectionExportShareSessionTests`, `CollectionExportShareWindowTests`, `CollectionExportInterruptionTests`, neue UI-Reisen |

Die neue eingeschränkte CSV-Reise vergleicht zuerst die vollständigen Bytes und meldet anschließend einen Abbruch. Danach werden verborgene Beiträge, Namen, Kommentar und Ort abgewählt. Die zweite Übergabe muss die neue Datei liefern. Der Gruppenwechsel beginnt mit fertiger Vorschau ohne Übergabe. Nach Wechsel und Neuöffnung dürfen trotz wiederverwendeter lokaler Kennungen ausschließlich „Nordlicht“ und „Wolke“ mit jeweils einem Beitrag ankommen.

## Matrix der Eingaben

Alle Zeilen gelten getrennt für JSON, CSV mit Semikolon und CSV mit Komma. `N` steht für Namen, `K` für vollständige Kommentare, `O` für Sichtungsorte. Jede angegebene Schaltergruppe umfasst alle Teilmengen einschließlich der leeren. Eine leere Freigabe lässt auch reine Textbeiträge als Bewertungspositionen bestehen, soweit die Personenwahl sie einschließt.

| Filme | Bewertungen | Entscheidung über Backlogbeiträge | Wählbare Zusatzfelder | Verschiedene gültige Dateiauswahlen je Format |
| --- | --- | --- | --- | ---: |
| Gesehen | none | entfällt | O | 2 |
| Gesehen | mine oder all | entfällt | N, K, O | 16 |
| Backlog | none | entfällt | keine | 1 |
| Backlog | mine oder all | einschließen | N, K | 8 |
| Backlog | mine oder all | ausschließen | keine, sichtbare Reduktion auf none | bereits gezählt |
| Beide | none | entfällt | O | 2 |
| Beide | mine oder all | einschließen oder ausschließen | N, K, O | 32 |
| Backlog oder beide | mine oder all | noch offen | keine Vorbereitung | 0 |

- **Bedienung.** Drei Listen × drei Bewertungsumfänge × drei Entscheidungen × acht Feldmasken ergeben je Format 216 Eingaben. Davon sind 32 unvollständig und 184 auflösbar. Darunter sind 16 Reduktionen auf reine Backlogfilme. Ohne ein eindeutig zugeordnetes eigenes Profil bleibt eine wirksame persönliche Auswahl gesperrt. Die Clubwahl hängt davon nicht ab. Die Prüfung umfasst die Formaktionen und die direkt erzeugten Optionen.
- **Dateigrenze.** Der fertige Schalter für Backlogbeiträge ist boolesch. Aus drei Listen × drei Umfängen × zwei Werten × acht Masken ergeben sich 144 Kombinationen. Genau 61 sind zulässig. Die anderen 83 müssen auch bei leerem Modell am jeweiligen Schreiber scheitern. Dazu zählen Namen oder Kommentare ohne Bewertungen, Backlogfreigabe ohne passende Liste oder ohne Bewertungen, Orte bei reinem Backlog und reine Backlogbewertungen ohne Einschluss. Das Formular räumt unwirksame Schalter vorab auf.
- **Dateiinhalte.** Für alle 61 Freigaben pro Format werden unabhängige Sollwerte, eingefrorene Projektion, tatsächlicher Schreibereingang und dekodierte Datei verglichen. Weitere 24 Fälle je Format prüfen Gleichnamige, doppelte IDs, eine ehemalige synthetische Kennung, unklare Zuordnung, leere Werte, Nullpunkte, führendes U+FEFF, kombinierende Zeichen, Tab und Zeilenwechsel. Der CSV-Leser prüft die 35 Spalten, Wiederholungen und Beziehungen nach dem Einlesen vollständiger Datensätze.

## Von Hand gezählte Referenzen

`YearInReviewHistory.watched` bleibt zusammen mit `members` und `now` in UTC unverändert. Neun von zehn Filmen tragen zusammen 19 Beiträge. A hat neun, B sieben, C drei. Es gibt 16 Fazits, einen reinen Kriterienbeitrag und zwei reine Texte. Die fünf datierten Filme von 2026 enthalten elf Positionen. Der getrennt geprüfte Rückblick zählt zehn bereinigte Beiträge. Seine Verdichtung gilt ausschließlich für den Rückblick.

| Film | Prüferwartung |
| --- | --- |
| Brücke | A mit Fazit 8, B mit Action und Musik je 3, C mit „Nur Text“ |
| Nebel | A mit 9 und A mit „Noch einmal sehen“ bleiben zwei getrennte Schlüssel |
| Licht | Kein Beitrag, in CSV eine Filmzeile |
| Ohne Datum | Beide Sichtungsdaten fehlen, B behält 4 |
| Eis | Sichtung 31.12.2025, Änderung 02.01.2026 |
| Matinee und Nachspiel | Nur Nachspiel hat einen Backlogbeitrag. Das entfernte Profil behält bei voller Wahl Name und Text, ohne Profilkürzel. |

| Freigabe | Filme | Mit Beitrag | Bewertungen | Reine Filmzeilen | CSV-Datenzeilen |
| --- | ---: | ---: | ---: | ---: | ---: |
| Gesehen, all | 10 | 9 | 19 | 1 | 20 |
| Beide, all, einschließen | 12 | 10 | 20 | 2 | 22 |
| Beide, all, ausschließen | 12 | 9 | 19 | 3 | 22 |
| Beide, mine für A, einschließen oder ausschließen | 12 | 8 | 9 | 4 | 13 |
| Beide, none | 12 | 0 | 0 | 12 | 12 |

Bei beiden 22-Zeilen-Fällen ist `F000012` entscheidend. Nur bei Einschluss hat die letzte Zeile den Typ `rating` und den Schlüssel `R000020`. Bei Ausschluss steht dort `movie` mit vollständig leeren Bewertungsfeldern. Die Kopfzeile zählt separat. Siehe [Format und Beispiele](TMC_EXPORT_V1.md).

## Unterbrechungen, Persistenz und Fenster

| Testgruppe | Abnahmekriterium |
| --- | --- |
| `CollectionExportPersistenceTests` und `CollectionExportDurabilityTests` | Produktive lokale Annahme mit und ohne ausstehende Synchronisierung, Änderung, neuer gespeicherter Entwurf, abgelehnte und angenommene Löschung. Nach Wiederaufbau aus derselben isolierten Ablage bleibt der angenommene Stand maßgeblich, auch bei älterem Filmcache. Die Backlogsperre bleibt erhalten. |
| `CollectionExportPersistenceState` mit den beiden Persistenzreisen | Für jedes Leseintervall eigener Ausgangsstand. Auswahl, laufender Writer, Vorschau, Bestätigung, Anbieterabruf, Abbruch, Fehler, Erfolg und Schließen gegen Stores und Revisionen, Dateien, Defaults, Entwürfe, Journale, ausstehende Operationen, Transporte, Startseite, Empfehlungen und Rückblick prüfen. Abweichungen nur mit Schritt und Feldnamen ausgeben. |
| `CollectionExportInterruptionTests` | Kurzzeitiger Cache- oder Wiederherstellungsfehler, Reaktivierung derselben Gruppe, Konto, Ticket, Entzug des Leserechts und Inhaltskorrektur bei unverändertem Profil. Quelle erneut prüfen. Schon bei kurzer Sperre müssen Auswahl, angehaltene Arbeit, fertige Vorschau und wartender Abruf verfallen. Ein isoliert abgewiesener Schreibversuch bei weiterhin bestätigter Lesbarkeit erhält die Freigabe. |
| `CollectionExportCheckpointTests`, `CollectionExportBytesTests`, `CollectionExportCSVLimitTests`, `CollectionExportPreparedErrorTests` | Vor Validierung, nach Validierung, nach Projektion und nach echtem Schreiben widerrufen. Kein späteres Ergebnis. Zähl- und Schreibdurchlauf, letzte Bytegrenze, exaktes Limit und ein Byte darunter separat prüfen. |
| `CollectionExportShareHandoffTests` und `AppWindowRatingHandoffsTests` | Push vor Montage, konkurrierender Editor, misslungene Entwurfssicherung und bewusste Wiederholung. Ein montierter Dialog hält die Übergabe bis zur Entfernung. |
| `CollectionExportReceiverTests` und `YearInReviewShareHandoffTests` | Dieselben Domain-Stores mit unabhängigen Präsentationen. Eine registrierte PNG-Darstellung für die geprüfte Karte, genau JSON oder CSV für die Sammlung. Tatsächlicher Abruf, Dekodierung und einseitiger Widerruf bei zwei wartenden Anfragen. |

## Kleine Korrektheitsprüfung und spätere Sollwerte

`CollectionExportRecipeTests` ruft die unveränderte Rezeptur direkt auf. Für 100 Filme entstehen 80 gesehene und 20 Backlogfilme. 16 Gesehen-Filme haben kein Sichtungsdatum. 68 Filme tragen Beiträge, 32 bleiben ohne. Von 234 Beiträgen bestehen 45 nur aus Text. Die beiden CSV-Dateien haben jeweils 266 Datenzeilen. Zusätzlich muss ein Budget von 512 Bytes je Format ohne Vorschau und Datei scheitern. Die reguläre Datei der anderen Öffnung bleibt identisch. Keine Uhrmessung und kein Messstart.

| Größe | Beiträge bei voller Freigabe | CSV-Datenzeilen | Status |
| ---: | ---: | ---: | --- |
| 100 | 234 | 266 | ungetakteter Unit-Test, nativ offen |
| 1.000 | 2.395 | 2.710 | später separat, nicht ausgeführt |
| 5.000 | 11.994 | 13.566 | später separat, nicht ausgeführt |

## Erforderliche Nachweise

1. Debug auf geprüftem iPhone-Simulator mit `TMC-Deutsch`. Soll sind 3.059 Unit-Methoden, davon 296 parametrisiert mit 1.029 Argumentkombinationen. Das ergibt 3.792 Ausführungen. Davon gehören 179 Methoden mit 296 Ausführungen zur Exportserie, darunter zwölf aus PR08 mit 42 Ausführungen und fünf weitere mit je einer Ausführung aus FIX01. Die internen Matrixschleifen erhöhen die Zahl der Swift-Testing-Fälle nicht.
2. Auf dem iPhone 25 und auf dem iPad im Querformat ab 900 pt 19 UI-Fälle. Jeweils 14 Exportreisen, acht bzw. zwei Einstellungsfälle und drei Rückblickfälle. Die drei vollständigen Formatfälle prüfen nach „Teilen“ jeweils auch „In Dateien sichern“ mit einer neu vorbereiteten Datei und einem zweiten bestätigten lokalen Empfang. Die vollständigen Kennungen und Parameter enthält `PR08_KENNUNGEN.json` im Lieferpaket. Keine Auswahl nach einer bloßen Gesamtzahl.
3. Je Lauf Summary, vollständigen Testbaum und Log gegen IDs, Geräteklasse, Simulator-ID, Plan und Ergebnis prüfen. Kein Fehler, Skip, zusätzlicher Fall, fehlender Fall, Neustart oder Wiederholung. Keine neue Compilerwarnung. Sprachreihenfolge und CFPreferences getrennt beurteilen. `DataSafetyIsolationTests` und `DataSafetyLiveServiceGuardTests` müssen bestehen.
4. Bei `CollectionExportHostingTests` und `YearInReviewHostingTests` sowie den zugehörigen Hosts im gesamten Log keine unausgeglichenen UIKit-Übergänge. `MovieNightCompletionLayoutTests` muss das Symbol für „Ohne Film abschließen“ in allen sechs Varianten auflösen. Das Protokoll darf keinen Symbolfehler enthalten. `PerformanceCollectionTests` bleibt unverändert.
5. Die bisherigen 16 Unit-Hinweise anderer Hosts sind ausschließlich Vergleichsdaten. Je ein Treffer für `PreparedPosterImage`, `ContentCompactMovieRowView` und `MovieSearchDiscoveryCardView`, neun für `TimelinePosterCardView` und vier für `TimelinePosterViewport`. Das Werkzeug vergleicht vollständigen Controllertyp ohne Adresse, Ursprungssuite und Häufigkeit pro Typ. Neue Herkunft, neuer Typ oder zusätzliche Meldungen müssen untersucht werden. In UI-Läufen gilt dieser Vergleichsbestand nicht.
6. Den [Praxischeck](TMC_EXPORT_PR08_PRAXISCHECK.md) separat abschließen. Erst dann lassen sich tatsächliche Ablage und Bedienung am Systemziel bestätigen. Full-Lauf und Leistungsprüfungen sind nicht Bestandteil dieser Abnahme.
