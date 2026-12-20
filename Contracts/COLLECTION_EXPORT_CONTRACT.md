# Sammlung und Bewertungen exportieren

Roadmap 11 · Vertrag v1 · 20.12.2026 · PR01/08

## Umfang und Reihenfolge

Eine Person startet den Export der aktuell aktiven Gruppe bewusst. Der Auftrag bezieht sich auf den lokal veröffentlichten Stand. Eine vollständige Cloud-Historie lässt sich daraus nicht ableiten. Kein Import, automatischer Versand, Backup oder Ersatz für die Synchronisation.

| Schritt | Entscheidung und Ergebnis | Stand |
| --- | --- | --- |
| 01 · Bestand | Ursprüngliche Aktivierungen, Lesbarkeit und Gruppenzugriff bestätigen. Beide Listen vollständig prüfen und als unveränderte lokale Werte bereitstellen. | Implementiert, native Prüfung offen |
| 02 · Felder | Gesehen, Backlog oder beide. Start mit „Nur Filme“. Alternativ eigene oder alle Clubbewertungen. Namen, vollständige Kommentare und Sichtungsorte einzeln wählen. Genau eine gemeinsame Projektion für beide Formate. | Offen |
| 03 · JSON | Versionierte UTF-8-Datei mit Auswahl, Zeitbezug, Filmen und geordneten Bewertungsarrays. Nur freigegebene Felder und dateiinterne Zuordnungen. Fehlende Werte und Originaltexte erhalten. | Offen |
| 04 · CSV | Eine Tabelle mit Semikolon oder Komma. Jede zugelassene Bewertung erhält eine Zeile. Filme ohne Beiträge bleiben enthalten. Anführungszeichen, Zeilenumbrüche, Trennzeichen und Tabellenformeln kontrollieren. | Offen |
| 05 · Datei und Vorschau | Einen Auftrag im Ursprungsfenster halten, Änderungen beobachten und ungültige Arbeit abbrechen. Datei einmal vorbereiten und prüfen. Vorschau, Auswahl, Anzahl und geprüfte Bytes gehören zusammen. | Offen |
| 06 · Einstellungen | „Sammlung exportieren“ öffnet die Auswahl im vorhandenen Fenster. „Datei vorbereiten“ zeigt effektiven Umfang, ausgeschlossene Inhalte und Fehler. Keine still fortgeschriebene Freigabe. | Offen |
| 07 · Sichern und Teilen | Erst „Sichern oder teilen“ bietet genau eine geprüfte Datei im selben Fenster an. Berechtigung bis zum Abruf erneut prüfen. Abbruch, Dialogende und Bereinigung behandeln. Bereits übergebene Kopien bleiben beim Empfänger. | Offen |
| 08 · Abnahme | Vollständigen Ablauf mit synthetischen Daten, Formatvergleich, Rechtewechsel, Fensterwechsel, Abbruch, Neustart und lokalem Empfänger prüfen. Praxisprüfung gesondert dokumentieren. | Offen |

Die späteren Formate und UI-Schritte sind Planungsstand. PR01 erzeugt weder eine Datei noch eine Ansicht oder eine Systemübergabe.

## Was vollständig bedeutet

- „Alle Clubbewertungen“ übernimmt jede veröffentlichte Position der ausgewählten Filme, einschließlich mehrfacher IDs, älterer Beiträge, entfernter Profile, unklarer Zuordnung, reiner Texte und reiner Kriterien. Kein Profil-, Statistik-, Jahres- oder Durchschnittsfilter. Keine Wiederherstellung ersetzter Fassungen oder gelöschter Beiträge. Entwürfe bleiben privat.
- „Nur meine Bewertungen“ benötigt später eine belastbare Zuordnung zur gewählten Person. Diese Prüfung darf die Clubausgabe nicht einschränken. Der Film bleibt auch ohne passende Bewertungen enthalten.
- Bei Backlog und gewählten Bewertungen ist eine ausdrückliche Entscheidung über die im Detail verborgenen Beiträge erforderlich. Vor der Entscheidung keine Inhalte oder abgeleiteten Zahlen zeigen. Einschließen muss vollständig möglich sein. Auslassen entfernt auch die entsprechenden Kennzahlen. Die Bearbeitungssperre im Filmdetail bleibt erhalten.
- Namen an der Bewertung, vollständige Kommentare und Sichtungsorte erfordern getrennte Entscheidungen. Die vollständige Wahl einschließlich Namen und Kommentaren muss erreichbar sein. Eine Auswahl für eine Datei erteilt keine Zustimmung für die nächste.
- Nur explizit freigegebene Ausgabefelder verwenden. Optionale Fazits und alle sieben Kriterien bleiben voneinander unterscheidbar. Ein fehlender Wert ist keine erfundene Zahl. Die Dateischlüssel werden später neu für genau diese Datei vergeben. Interne UUIDs, Kontodaten, CloudKit-Felder, Freigabelinks, Medien, Rohmodelle, Mitgliederverzeichnis und Gültigkeitsmerkmale gelangen nie in die Ausgabe.

## PR01 · Erfassung und Lesegrenze

Nach abgeschlossener Store-Veröffentlichung ruft der spätere Auftraggeber auf dem MainActor synchron `CollectionExportSource.capture(movies:users:groups:expected:memberActivationID:)` auf. Er übergibt die gemeinsamen Stores und die bei der Aktion erwarteten Aktivierungen. Alte Aufträge dürfen diese Werte beim Wiederaufnehmen nicht durch aktuelle ersetzen.

1. `CollectionExportValidity.read` prüft die ursprüngliche Movie-Aktivierung, `users.activeRefreshContext`, Mitgliederaktivierung und gegebenenfalls den Kontextlieferanten. Laufende synchrone Übernahmen der Listen sind gesperrt. `MovieTasteSource.capture` liefert die bestehende Lesebedingung einschließlich kanonischer Gruppe, Reparatur und gruppenbezogener Lade- und Wiederherstellungsfehler. Der technische Store-Schlüssel dient ausschließlich der Fehlerzuordnung.
2. `CollectionExportAccess.check` entscheidet unabhängig von Profil, Schreibrechten und Netzstatus über den Zugriff. Bei einem Fehler erhält der Aufrufer einen typisierten Grund. Ein leerer ausgerichteter Bestand ist ein gültiger Erfolg.
3. Dieselbe synchrone Erfassung hält `movies`, `backlogMovies`, Mitglieder und Profil als Swift-Wertkopien. Die Arrays teilen ihren Speicher bis zur Änderung. Keine Iteration über Filme, Beiträge oder Mitglieder beim Erfassen oder erneuten Prüfen. Auf dem MainActor werden für Cloud-Ziele nur die vorhandene Discovery und lokale Routingmetadaten geprüft.
4. `try await source.validated()` prüft beide Listen auf dem nebenläufigen Executor über `@concurrent` und beachtet Task-Abbruch. Nur ein vollständig geprüfter `CollectionExportInventory` stellt die Werte der lokalen Projektion zur Verfügung. Validierung gibt einer alten Kopie keine neuen Veröffentlichungsrechte.
5. Vor jeder weiteren Nutzung nach einer Unterbrechung müssen Aufrufer `source.isCurrent(movies:users:groups:)` oder denselben Vergleich über `inventory.validity` im ursprünglichen Kontext aufrufen. PR05 ergänzt die dauernde Beobachtung einschließlich vorübergehender Lesesperren, Fenster und Auftrag. Die punktuelle Prüfung allein ersetzt diese Beobachtung nicht.

Die Quelldaten werden ausschließlich im Arbeitsspeicher für Prüfung und Projektion gehalten. Kein erneuter Zugriff auf Filmdateien, Journal, Entwürfe oder Cloud. Keine zweite Sammlung, keine Reparatur, keine aktive Aktualisierung und kein automatischer Start.

## PR01 · Entscheidung über die Gruppe

| Bedingung | Entscheidung |
| --- | --- |
| Nur tatsächliches lokales `nil` in den ausgerichteten Stores | Ohne Discovery und ohne Ticket möglich. Eine leere oder außen mit Leerraum versehene aktive ID ist ungültig. Eine Gruppe namens `default` bleibt eine benannte Gruppe. |
| Benanntes Ziel | Aktuelle Discovery und aktuelles Ticket, Konto `.available`, kein Kontofehler. Laden, veraltete oder ungeklärte Ergebnisse erteilen kein Recht. |
| Private oder geteilte Zone | Genau ein verifizierter, gültiger und zum Scope passender Zieleintrag, exakte Adresse wie im lokalen Routing. Auch eine verifizierte Nicht-UUID-Zone folgt dieser Regel. Leserecht genügt. Ein Problem eines anderen Ziels darf die Bestätigung bei `.partial` bestehen lassen. |
| Widerspruch | Beide Scopes, gleichwertige UUID-Schreibweisen und beide Root-Fehlerlisten prüfen. Kein erster Treffer gewinnt. Fehlende Berechtigung, bestätigtes Fehlen, `.lastKnown`, unauflösbare oder doppelte Route sperren. |
| Öffentliche Altgruppe | Ausschließlich Nicht-UUID ohne Zoneneintrag oder gespeicherten Routenschlüssel, auch keinen defekten. Nur bei `.loaded`, zwei vollständigen Scopes, ohne offenes Problem und ohne Zielfehler. Ein abgeschlossenes `.missing` einer anderen Gruppe zählt gemäß Discovery-Vertrag als geklärt. Eine UUID fällt niemals auf Public zurück. |

Der Kalender darf in manchen vorübergehenden Fehlerlagen noch lokal lesen. Für die spätere Weitergabe gilt die hier verlangte positive Bestätigung. Der Export veranlasst weder einen Cloud-Schreibtest noch eine erneute Discovery. Ein gewähltes Profil genügt nicht als Berechtigung.

## PR01 · Gültigkeit und Herkunft

Der Vergleich bindet `MovieRatingWriteContext` samt Aktivierung, die daran ausgerichtete Mitgliedersitzung, `groupActivationID`, `libraryRevision`, ausgewähltes Profil, `memberStateRevision`, `cloudRefreshRuntimeID` und `refreshSessionID`. Für benannte Gruppen gilt zusätzlich das vollständige `GroupDiscoveryTicket` aus `requestID`, `runtimeID` und `contextRevision`. Die Lesebedingungen und die Zugriffsentscheidung werden erneut ausgewertet. Gleicher Gruppenname oder eine Rückkehr A → B → A reichen nicht.

`UserStore.memberStateRevision` ist ein flüchtiger Zähler. Jede Veröffentlichung des Mitgliederarrays und jeder tatsächliche Profilwechsel erhöht ihn. Auch eine erneute Veröffentlichung gleichwertiger Mitglieder entwertet konservativ die alte Kopie. Weder Defaults noch gespeicherte Modelle erhalten ein neues Feld.

`RatingDraftKey.canonicalGroupId` vergleicht Filmherkunft und gebundene Gruppe. Ein historisch leeres Feld erbt seine Herkunft ausschließlich aus der bestätigten Liste. Das Modell selbst bleibt unverändert. Ordnername und Sync-Schlüssel sind keine Gruppenidentitäten. Vor jeder Auswahl gelten für beide vollständigen Listen folgende Abbruchgründe.

| Grund | Wirkung |
| --- | --- |
| `foreignMovie` | Explizit andere Filmgruppe. |
| `duplicateMovieID` | Lokale Film-UUID innerhalb derselben Liste mehrfach vorhanden. |
| `overlappingLists` | Lokale Film-UUID in beiden Listen vorhanden. |

Es gibt keinen Teilerfolg. Verschiedene Film-UUIDs mit gleichem Titel oder gleicher TMDb-ID bleiben erhalten. Reihenfolge ist Gesehen vor Backlog, dann die jeweilige Listenfolge und je Film seine unveränderte Bewertungsfolge. Listenzugehörigkeit ergibt sich allein aus der Veröffentlichung. Datumslose oder zukünftig datierte Filme bleiben erhalten. Ein Änderungsdatum ersetzt kein Sichtungsdatum.

## PR01 · Bedeutung lokaler Speicherung

`MovieStore+RatingMutations` publiziert erst nach lokaler Annahme. Sowohl `.saved` als auch `.savedPendingSync` gelten sofort für Änderungen und Löschungen. Bei `.localFailure` gilt der alte Stand. `ratingOperationErrors` markiert keinen fehlgeschlagenen Restore. `MovieStore+RatingSync`, `MovieRatingCloudMerge` und `MovieStore+RatingCheckpoint` können beide Listen einschließlich Backlog aktualisieren. Die Quelle liest nur deren Ergebnis.

`cacheLoadErrors`, `ratingRestoreErrors` der aktiven Gruppe und `isRepairingMovieCache` sperren die Erfassung. Ein bereits von `Movie.init(from:)` als leer veröffentlichtes unlesbares Bewertungsarray kann die Quelle nicht erkennen oder ergänzen. Auch die Herkunft fehlender historischer Felder ist nur im Rahmen der gebundenen Veröffentlichung belegbar.

[Implementierung und Testzuordnung](../PR_NOTES/TMC_EXPORT_PR01.md) · [Serienabnahme](../SERIES_ACCEPTANCE.md)
