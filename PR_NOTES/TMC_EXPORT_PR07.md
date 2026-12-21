# TMC-EXPORT-PR07/08 · Die geprüfte Datei sichern oder weitergeben

Stand 21.12.2026 · [Vertrag v1](../Contracts/COLLECTION_EXPORT_CONTRACT.md#systemübergabe-der-geprüften-datei) · [Serienabnahme](../SERIES_ACCEPTANCE.md)

## Ausgangsstand

Der Abgleich mit den 49 Projektdateien der PR06-Lieferung ergab 48 identische Dateien und genau die eingespielte UI-Korrektur in `CollectionExportUITestCase.swift`. Die Prüfung der 44-pt-Mindesthöhe berücksichtigt weiterhin die Rundung der Rahmenkanten. Die Quellen aus PR01, die Entscheidung zum Backlog, die Projektion, die JSON- und CSV-Schreiber, der korrigierte BOM-Testleser, die drei BOM-Tests und die Warteschlange aus PR05 bleiben erhalten.

## Produktiver Ablauf

1. Das Einstellungsziel nutzt die schon vorhandene Navigation, die gemeinsamen Stores und die Öffnung im eigenen Fenster. Der aktuelle Stand und die effektive Auswahl werden wie in PR06 geprüft. „Datei vorbereiten“ erzeugt keine Freigabe.
2. Die Kontrolle zeigt weiterhin Format, Umfang, Anzahlen, Bytezahl, Zeitpunkt, Sichtungszone und Einschränkungen. Am Ende nennt die App zusätzlich den für die Übergabe vorgeschlagenen Namen und die betroffenen Personeninhalte. Bereits ausgehändigte Kopien können außerhalb der App bleiben.
3. „Sichern oder teilen“ bindet die Bestätigung an die gezeigte Generation. Der transparente UIKit-Hintergrund der Taste liefert das tatsächliche Fenster und den Host. Das iPad-Popover folgt den aktuellen Tastenmaßen. Eine andere Präsentation, ein ausstehender Auftrag oder ein fehlgeschlagener Entwurfscheckpoint verhindern den Start.
4. Die Instanz des vorhandenen `AppRatingHandoffCoordinator` reserviert mit `isPresented: false`. Nach erneuter Prüfung und tatsächlicher Anbindung folgt `presentationDidMount`. Eine abgelehnte Anzeige endet mit `cancelUnpresented`. Nur die reale Entfernung des montierten Blatts führt einmalig zu `didDismiss`. Push und andere Fenster warten auf ihre eigenen bestehenden Abschlussbedingungen.
5. Der Systemadapter erhält einen einzigen Provider. JSON verwendet `UTType.json`. Beide CSV-Varianten verwenden `UTType.commaSeparatedText` und die Endung `.csv`. Der Name enthält ausschließlich den festen Präfix, die UTC-Zeit der Vorbereitung bis zur Sekunde und die Endung. Es gibt keinen erneuten Uhrzugriff. Die App erzeugt keine Übergabedatei, URL, Betreffzeile, Zusatzdarstellung oder Empfängerhistorie.

## Entscheidungen zur Gültigkeit

Der Aufruf prüft die tatsächliche Identität des PR05-Paars aus Datei und Vorschau. Die Kennung der Öffnung muss auch zum Button gehören. Die Auswahl muss zur Schema- und Formatversion, zum Trennzeichen und zur Bytezahl passen. Der bestehende Zugriff prüft Gruppe, beide Aktivierungen, Lesbarkeit, Discovery, Profil, Mitgliederstand, Bibliotheksrevision und Refresh-Sitzungen. Die bestehenden synchronen Beobachter entwerten einen Versuch auch bei einer sofortigen Rückkehr zum vorherigen Wert.

Der Provider hält einen schwachen Weg zum aktiven Versuch. Sein Abruf prüft auf dem MainActor nochmals Berechtigung, Fenster, Route, Host, tatsächliche Anbindung, Laufzeit und Bestätigung. Er liefert die vorbereiteten Bytes oder einen neutralen Fehler. Jeder Abruf wird einmal beantwortet. Mehrere gültige Abrufe nutzen dieselbe unveränderte Datei. Der Empfänger kann eine bereits gelesene Kopie behalten.

| Ereignis | Sichtbares Ergebnis und Lebensdauer |
| --- | --- |
| Doppeltipp | Kein zweiter Versuch und kein zweiter Schreibvorgang. |
| Abbruch oder Fehler | Kein weiterer Abruf. Bei unveränderter Berechtigung verbleibt die Vorschau. Nur ein neuer Tipp löst eine neue Übergabe aus. |
| Completion vor Entfernung | Die Datenfreigabe endet sofort. Die Reservierung bleibt bis zur Entfernung bestehen. |
| Entfernung vor Completion | Die Navigation wird freigegeben. Ohne Rückmeldung zeigt die App nur das Schließen an. Ein verspätetes Ergebnis gilt ausschließlich für diesen noch nicht ersetzten Versuch. |
| Erfolgreiche Übergabe | Nach Ergebnis und Entfernung werden Vorbereitung und sensible Auswahl verworfen. Die sichere Startauswahl ist wieder aktiv. Die tatsächliche Ablage ist vom Ziel abhängig. |
| Ungültige Quelle, neue Auswahl oder Zielverlust | Der laufende Versuch verliert sofort die Berechtigung. Nur das eigene Blatt wird geschlossen. Die Wahl folgt den bestehenden PR05-Regeln. |

Die neutrale UIKit-Technik verarbeitet ausschließlich die zugehörige Taste, das tatsächlich präsentierende Controllerpaar, Geometrie, Anbindung und Entfernung. Vorübergehende Inaktivität während einer Systemerweiterung beendet das Blatt nicht. Die Statistikroute, das Ticket für die Jahreskarte, die PNG-Daten und deren lokaler Testempfänger bleiben eigenständig. Am Prozessstart, an der Anzahl der Tabs, den Speicherformaten, Live-Diensten und der CloudKit-Freigabe ändert sich nichts.

## Automatisierte Nachweise

Die Umgebung enthält standardmäßig keinen Systemadapter. Nur der Live-Root darf ihn bereitstellen. Die Prüfung von `DataSafetyRuntime` gilt auch in der Factory, bei der Präsentation und am Datenabruf. Im expliziten isolierten DEBUG-Simulator-Szenario setzt `AppShellUITestStage` stattdessen den lokalen Empfänger ein. Der Empfänger liest die registrierte Darstellung und vergleicht Typ, Namen sowie sämtliche Bytes mit der aktuellen Datei und einem unabhängig aufgestellten synthetischen Dokument. Dieses Referenzdokument wird nur in der Testumgebung mit den bestehenden v1-Schreibern kodiert. Die Fixture sieht nur Status und Zähler.

| Unit-Suite | Methoden | Ausführungen | Schwerpunkt |
| --- | ---: | ---: | --- |
| CollectionExportShareItemTests | 4 | 11 | Typ, Name, zwei Abrufe, verspätete Lieferung, Live-Sperre, alle sechs synthetischen Referenzen |
| CollectionExportShareSessionTests | 5 | 5 | Einzelner Versuch, Ablehnung, beide Callback-Reihenfolgen, Wiederholung, veraltete Generation |
| CollectionExportShareWindowTests | 6 | 6 | Zwei Fenster, fremde Taste, Hostwechsel, Sichtbarkeit, temporäre Inaktivität, tatsächliche Entfernung, gesperrtes UIKit |
| CollectionExportShareStoreTests | 3 | 12 | Gruppen-, Konto-, Profil-, Mitglieder-, Listen- und Sitzungswechsel, Widerruf in der Factory |
| CollectionExportShareHandoffTests | 3 | 3 | Push vor und nach Montage, gescheiterte Entwurfssicherung, erneuter Checkpoint im anderen Fenster |

Alle bisherigen Exporttests und die fünf `YearInReviewShare`-Suiten für Item, Session, Handoff, Window und Store gehören zum vollständigen Unit-Lauf. Dazu kommen `AppRatingHandoffCoordinatorTests`, `AppWindowRatingHandoffsTests`, `DataSafetyLiveServiceGuardTests` sowie die vorhandenen Settings- und Isolationsprüfungen.

| Neue UI-Methode auf beiden Geräten | Erwarteter Befund beim lokalen Empfänger |
| --- | --- |
| testShareFullJSONAtMaximumText | Größte Schrift, beide Listen, alle Zusatzfelder und verborgenen Beiträge. 12 Filme, 20 Beiträge. |
| testShareFullSemicolonCSV | Dieselbe vollständige Auswahl, 22 Datenzeilen und eine markierte Textzelle. |
| testShareFullCommaCSV | Dieselbe Auswahl mit Komma, identische fachliche Werte. |
| testShareMinimalAndReturn | JSON ohne Beiträge. Nach Rückkehr und erneutem Öffnen bleibt es bei einer Übergabe. |
| testSharePersonalSelection | Gesehen, eigene Beiträge und Namen, CSV mit Komma. 10 Filme, 9 Beiträge in 8 Filmen, 11 Datenzeilen. |
| testShareCancelAndFailureRequireExplicitRetry | Vollständiges JSON. Drei bewusste Versuche mit derselben Datei. Zuerst Abbruch, dann Fehler, schließlich Erfolg. |

## Offene Prüfungen und Folgearbeit

Die Beilage `PRUEFEN.command` stellt Unit, iPhone und iPad getrennt bereit. Sollzahlen und Regressionsauswahl stehen in der Serienabnahme. Native Kompilierung, ausgeführte Kennungen und Parameter, Simulatorbeobachtung und Warnungsdifferenz bleiben auf dem Mac zu prüfen.

Außerhalb automatisierter Tests ausschließlich erfundene Daten verwenden. Pro Format den Dialog einmal abbrechen, erneut öffnen und das Ziel „In Dateien sichern“ auswählen. Die tatsächliche lokale Datei einschließlich Endung und Bytezahl prüfen und öffnen. Zeilen, Trennzeichen, Umlaute und gewählte Beiträge mit der Vorschau vergleichen. Auf dem iPad auch Rotation und Breitenwechsel kontrollieren. VoiceOver und größte Schrift einbeziehen. Die vollständige Checkliste steht in der Mac-Anleitung der Lieferung. PR08 übernimmt die gemeinsame Serienabnahme. Messungen und Full bleiben zurückgestellt.
