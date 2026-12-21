# TMC-EXPORT-PR08/08 · Vollständigkeit und Zusammenspiel

21.12.2026 · Roadmap 11 · `filmfreaks`

**Ursprünglicher PR08-Lieferstand.** Die drei automatisierten PR08-Läufe sind inzwischen bestanden. Der [Stand von FIX01](../SERIES_ACCEPTANCE.md) und die weiterhin offene Ablageprüfung sind getrennt dokumentiert. Der Lieferumfang ergänzt Prüfungen und Dokumentation. Der Ausgabevertrag v1, die Produktoberfläche und die produktiven Speicherwege bleiben unverändert.

## Abgleich am gelieferten Stand

Die übergebenen Quellen enthalten PR01 bis PR07 einschließlich PR04 FIX01 für führendes U+FEFF, den korrigierten Test für die Mindesthöhe im iPhone-Layout und den lokalen Übergabeempfänger aus PR07. Der Vergleich mit den 42 PR07-Lieferdateien ist identisch. Der einzige Unterschied des Projektbestands zur damaligen Arbeitskopie außerhalb der Archivmetadaten betrifft den privaten Xcode-Fensterzustand. Er bleibt außerhalb der Lieferung.

| Schritt | Aufrufer und Grenze | Ergänzender Nachweis |
| --- | --- | --- |
| 01 | `CollectionExportSource.capture` prüft mit `CollectionExportValidity` und `CollectionExportAccess` die ursprünglichen Aktivierungen, Lesbarkeit, Discovery und Gruppenzuordnung. `validated()` kontrolliert beide Listen. | Änderung und Wiederherstellung während laufender Arbeit, Journalstand nach Neustart |
| 02 | `CollectionExportOptions` und `CollectionExportForm` lösen den effektiven Auftrag auf. `CollectionExportProjector` bewahrt die Reihenfolge. `CollectionExportReviewers` entscheidet nur über Zuordnung und persönliche Filterung. | Eingabe- und Dateimatrix, Mehrfachpositionen, gleichnamige Profile und historische Kennung |
| 03 und 04 | `CollectionExportWriter.standard` verteilt dasselbe v1-Dokument an JSON oder CSV. Die CSV-Variante ist Teil des Auftrags. | Handgeschriebene Referenz je Feld und Position, unabhängige Leser und Prüfung der Freigaben, 100 Filme ohne Messung |
| 05 | `CollectionExportWindow` und `CollectionExportOpening` binden die Öffnung. `CollectionExportPreparation` prüft vor und nach jedem Arbeitsschritt. | Vier Widerrufspunkte, tatsächliches Bytebudget und unterbrochener Schreiber |
| 06 | `AppShellView+Tabs` bindet die gemeinsamen Stores und den Fensterpfad. Übersicht und Suche in `SettingsView` führen über `SettingsDestination.collectionExport` zur gleichen `CollectionExportDestination`. | Auswahl einschränken und Gruppe vor Übergabe wechseln, beide Formfaktoren |
| 07 | `CollectionExportShareSession` autorisiert den Versuch, `CollectionExportShareItem` registriert genau eine Darstellung. Die Quelle bleibt beim Abruf an die konkrete Vorschau und den Host gebunden. | Echte lokale Providerantwort, konkurrierende Rückblickkarte, getrennte Fenster und späte Antworten |

## Entscheidungen in PR08

- Nur für DEBUG im Simulator liest `MovieCloudSyncCoordinator.pendingTokensForTesting` die vorhandenen Tokens der aktiven Gruppe direkt. Ein Journal- oder Refresh-Aufruf könnte selbst Fehlerstände verändern. Der Lesezugang veröffentlicht keine Änderungen, startet keine Arbeit und gibt keine Filme aus.
- Die isolierte AppShell-Fixture erhält zwei zusätzliche Szenarien. Der erste Empfänger bestätigt die volle Semikolon-Datei vor dem simulierten Abbruch und erwartet beim zweiten Versuch die eingeschränkte Datei. Das zweite Szenario verwendet für Gruppe B eigene Werte und dieselben lokalen Kennungen wie Gruppe A. Die erwarteten Werte stehen vor dem ersten Tippen fest.
- Die UI-Fixture verwendet den Standardschreiber zum Vergleich einer separat beschriebenen Erwartung. Die unabhängigen Unit-Leser und die handgeschriebenen Zeilen prüfen die Formatsemantik zusätzlich. Eine erfolgreiche lokale Providerantwort kann keinen Speichererfolg in der Dateien-App bescheinigen.
- Alle neuen Testdateien liegen in synchronisierten Target-Ordnern. Die aus Release ausgeblendete Instrumentierung ändert weder den Testplan noch Datenmodelle, CloudKit, Sprache, Region oder die bestehenden Sperren. Kein neuer Produktfehler wurde beim statischen Abgleich festgestellt.

## Neue Tests und Nachweise

| Suite im Ordner `filmfreaksTests/CollectionExport` | Neue Methoden | Ausführungen | Schwerpunkt |
| --- | ---: | ---: | --- |
| `CollectionExportMatrixTests` | 2 | 6 | Bedienzustände und unzulässige Dateiauswahlen |
| `CollectionExportReferenceTests` | 2 | 6 | Originalhistorie und Profile, Projektion und Datei |
| `CollectionExportPersistenceTests` | 2 | 2 | Lokale Speicherung, Entwürfe, Neustarts und unveränderte Stores |
| `CollectionExportInterruptionTests` | 2 | 8 | Sieben Unterbrechungen und separates Schreibproblem |
| `CollectionExportReceiverTests` | 1 | 3 | Karten- und Dateianbieter bei konkurrierenden Abrufen |
| `CollectionExportCheckpointTests` | 1 | 12 | Vier Gültigkeitsprüfungen in drei Formaten |
| `CollectionExportRecipeTests` | 1 | 3 | Unveränderte 100er-Rezeptur und kleines Limit |
| `CollectionExportShareItemTests` | 1 | 2 | Beide neuen Erwartungen der UI-Fixture |
| **Summe** | **12** | **42** | **Die bisherigen Kennungen und Parameter bleiben erhalten.** |

`CollectionExportPhoneUITests` und `CollectionExportPadUITests` erhalten je zwei zusätzliche Reisen. Für die automatisierten Läufe gilt ausschließlich der isolierte Simulator. Der tatsächliche Testbaum, die einzelnen Parameter und das Protokoll müssen mit dem für PR08 erzeugten Soll übereinstimmen. Das Lieferpaket enthält die Mac-Anleitung und das statische Prüfprotokoll.

## Abschluss und Folgearbeiten

- [Abnahmematrix, Regressionen und Sollmengen](TMC_EXPORT_PR08_ABNAHME.md)
- [Datei am Systemziel und Bedienhilfen praktisch prüfen](TMC_EXPORT_PR08_PRAXISCHECK.md)
- [Format v1 mit JSON und beiden CSV-Varianten](TMC_EXPORT_V1.md)
- [Exportvertrag](../Contracts/COLLECTION_EXPORT_CONTRACT.md) und [Serienstand](../SERIES_ACCEPTANCE.md)

Die größeren Datensätze bleiben einer gesonderten späteren Prüfung vorbehalten. Kein Full-Lauf und kein Start eines Messprogramms. Die vorherigen Abschluss-, Empfehlungs- und Rückblicknachweise bleiben ihren jeweiligen Ständen zugeordnet.
