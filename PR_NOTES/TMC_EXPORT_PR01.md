# TMC-EXPORT-PR01/08 · Den richtigen Gruppenbestand sicher erfassen

20.12.2026 · App, Target und Scheme `filmfreaks` · [Vertrag](../Contracts/COLLECTION_EXPORT_CONTRACT.md)

## Eingebundene Quellen

Die spätere Bedienung übergibt den vorhandenen Stores keine neuen Aufgaben. Die erste Produktionsgrenze ist `CollectionExportSource.capture`. Die Tests rufen genau diese Grenze mit lokalen Abhängigkeiten auf. Ein UI-Aufrufer folgt erst mit der Exportbedienung.

| Anschluss | Entscheidung |
| --- | --- |
| `MovieStore`, `+Persistence`, `+Selections` | Nur publizierte Listen nach der Übernahme erfassen. Beide verändern die Revision. Fehler der aktiven Gruppe und Reparatur sperren auch bei leeren Listen. |
| `+RatingMutations`, `+RatingSync`, `+RatingCheckpoint`, `MovieRatingCloudMerge` | Annahme oder Löschung gelten lokal. Ausstehende Zustellung ist zulässig. Abgelehnte Writes, Entwürfe und Journaldateien ergänzen die Ausgabe nicht. Backlog-Overlay erhalten. |
| `UserStore`, `+Selection`, `+CloudRefresh`, `MovieStore+CoordinatedRefresh` | Beide Aktivierungen und beide Sessions prüfen. Die einzige Änderung einer vorhandenen Swift-Datei ergänzt im UserStore einen flüchtigen Zähler für Mitglieder und Profil. Er erhöht sich vor bestehenden frühen Rückgaben. |
| `MovieTasteSource`, `YearInReviewSource` | Gemeinsames Leserecht übernehmen. Die Empfehlungs- und Jahresberechnungen würden Zeilen reduzieren und werden nicht verwendet. |
| `CloudKitGroupStore+Discovery`, `GroupDiscoveryValidation`, `AppRefreshCoordinator+Execution`, `MovieNightCalendarReadAccess` | Das vorhandene aktuelle Ticket ist maßgeblich. Alle zum Ziel gehörenden Adressen und Rootprobleme prüfen. Nur die bestätigte private oder geteilte Gruppe darf auch bei einer Teilinventur weiter. Öffentliche Altgruppen folgen dem vollständigen Routingfall. Keine Eigentümerpflicht. |

Die vier neuen App-Dateien liegen unter `filmfreaks/CollectionExport`. Das interne Ergebnis von `validated()` enthält vollständige, unveränderte Quellwerte. Seine Gültigkeit vor jeder späteren Verwendung erneut prüfen. Keine private Struktur ist als Dateiformat vorgesehen. Für die spätere Projektion bleiben Feldauswahl und eine eigene Positivliste erforderlich.

## Testbestand und unabhängige Sollwerte

`YearInReviewHistory` bleibt bytegleich. Die Tests verwenden `watched`, `members` und `now` direkt. Gregorianischer Kalender, UTC und de_DE dienen ausschließlich der Kontrollrechnung.

| Bestand | Filme | Beiträge | Gegenprobe |
| --- | ---: | ---: | --- |
| Gesehen | 10 | 19 | 9 Filme mit Beiträgen. A 9, B 7, C 3. 16 Fazits, 1 reiner Kriterienbeitrag und 2 reine Texte. |
| Davon 2026 datiert | 5 | 11 | Der Rückblick zählt bereinigt 10. Der Export erhält beide A-Zeilen bei „Nebel“. |
| Zusätzlicher Backlog | 2 | 1 | „Matinee“ leer, „Nachspiel“ mit Ehemalig, Fazit 7 und „Früher gesehen“. Beide 1998 und ohne Sichtungsdatum. |
| Vollständiger lokaler Eingang | 12 | 20 | Kein Filter vor der späteren ausdrücklichen Auswahl. |

Bei „Brücke“ bleiben A 8, B mit Action und Musik je 3 und C mit „Nur Text“ erhalten. „Licht“ bleibt leer. „Ohne Datum“ bleibt mit B 4 undatiert. „Eis“ behält den 31.12.2025 trotz Bearbeitung am 02.01.2026. Beschädigte und fremde Varianten sind vom gültigen Bestand getrennt.

## Testzuordnung im isolierten Simulator

| Neue Suite | Methoden / Fälle | Prüft |
| --- | ---: | --- |
| CollectionExportHistoryTests | 3 / 3 | Originalhistorie, exakte Positionen, Zeitbezug und entfernter Bewertender |
| CollectionExportIntegrityTests | 5 / 6 | Fremde Herkunft je Liste, doppelte UUIDs, Schnittmenge, fehlende Herkunft, nil und default, gleiche TMDb-ID, mehrfache identische Bewertungen |
| CollectionExportStoreTests | 4 / 4 | Leer gegen unausgerichtet, laufende Publikation, A → B → A, Profil- und Mitgliederwechsel, unabhängige Kopien und beide Listenrevisionen |
| CollectionExportAccessTests | 7 / 10 | Kontozustände, negative Roots, letzte bekannte Gruppen, Teilinventur, kollidierende Ziele, Public nur bei vollständiger Discovery |
| CollectionExportAccessValidityTests | 4 / 4 | Verifizierte geteilte Gruppe mit verweigerndem Schreibtransport, keine Schreibprobe, Anfrage-, Laufzeit-, Routing- und Sitzungswechsel |
| CollectionExportDurabilityTests | 5 / 7 | Echte Stores mit und ohne ausstehende Zustellung, Annahme, Ablehnung, Löschung, Neustart, Overlay und Sperre, Reparatur, beschädigter Cache, Journal und eingebettete Ratings |

Die vier neuen Methoden mit Argumenten prüfen zwei Listen, vier Kontozustände, beide Zustellungsarten und zwei Arten beschädigter Dateien. Hinzu kommen `MovieTasteStoreTests`, `YearInReviewStoreTests` einschließlich beider Varianten, `YearInReviewSourceTests`, `MovieRatingDurabilityIntegrationTests`, `MovieRatingCorruptCacheIntegrationTests`, `MovieRatingCloudMergeTests`, `GroupDiscoveryGenerationTests` und `AppRefreshDiscoveryIntegrationTests` sowie `DataSafetyHostedXCTestTests` und `DataSafetyIsolationTests`.

## Nachweis und Folgearbeit

Statisches Soll und frühere Ergebnisse sind in der [Serienabnahme](../SERIES_ACCEPTANCE.md) getrennt. Das Lieferpaket enthält die tatsächlichen Werkzeugprüfungen, die Sollkennungen und die Mac-Anleitung. Offen sind der native Debug-Build, die Warnungsdifferenz, der vollständige Unit-Lauf mit Testbaum, die Laufzeitisolation, die Protokoll- und Beobachtungsprüfung. Ein UI-Lauf ist für diesen Schritt nicht erforderlich. Messungen und Full bleiben zurückgestellt.

PR02 projiziert die gewählten Filme und Beiträge ohne interne Kennungen. Anschließend folgen JSON, CSV, geprüfte Datei und Vorschau, Einstellungen, bewusste Übergabe und Serienabnahme. PR01 schreibt keine Exportdaten und verändert weder Datenformate noch CloudKit, Ziele, Projektkonfiguration oder Testplan.
