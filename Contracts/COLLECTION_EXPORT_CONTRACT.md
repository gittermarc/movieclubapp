# Sammlung und Bewertungen exportieren

Roadmap 11 · Vertrag v1 · 21.12.2026 · PR08/08

## Umfang und Reihenfolge

Eine Person startet den Export der aktuell aktiven Gruppe bewusst. Der Auftrag bezieht sich auf den lokal veröffentlichten Stand. Eine vollständige Cloud-Historie lässt sich daraus nicht ableiten. Kein Import, automatischer Versand, Backup oder Ersatz für die Synchronisation.

| Schritt | Entscheidung und Ergebnis | Stand |
| --- | --- | --- |
| 01 · Bestand | Ursprüngliche Aktivierungen, Lesbarkeit und Gruppenzugriff bestätigen. Beide Listen vollständig prüfen und als unveränderte lokale Werte bereitstellen. | Implementiert, native Prüfung offen |
| 02 · Felder | Gesehen, Backlog oder beide. Start mit „Nur Filme“. Alternativ eigene oder alle Clubbewertungen. Namen, vollständige Kommentare und Sichtungsorte einzeln wählen. Genau eine gemeinsame Projektion für beide Formate. | Implementiert, native Prüfung offen |
| 03 · JSON | Versionierte UTF-8-Datei mit Auswahl, Zeitbezug, Filmen und geordneten Bewertungsarrays. Nur freigegebene Felder und dateiinterne Zuordnungen. Fehlende Werte und Originaltexte erhalten. | Implementiert, native Prüfung offen |
| 04 · CSV | Eine Tabelle mit Semikolon oder Komma. Jede zugelassene Bewertung erhält eine Zeile. Filme ohne Beiträge bleiben enthalten. Anführungszeichen, Zeilenumbrüche, Trennzeichen und Tabellenformeln kontrollieren. | Implementiert, native Prüfung offen |
| 05 · Datei und Vorschau | Einen Auftrag im Ursprungsfenster halten, Änderungen beobachten und ungültige Arbeit abbrechen. Datei einmal vorbereiten und prüfen. Vorschau, Auswahl, Anzahl und geprüfte Bytes gehören zusammen. | Implementiert, native Prüfung offen |
| 06 · Einstellungen | „Sammlung exportieren“ öffnet die Auswahl im vorhandenen Fenster. „Datei vorbereiten“ zeigt effektiven Umfang, ausgeschlossene Inhalte und Fehler. Keine still fortgeschriebene Freigabe. | Implementiert, native Prüfung offen |
| 07 · Sichern und Teilen | Erst „Sichern oder teilen“ bietet genau eine geprüfte Datei im selben Fenster an. Berechtigung bei jedem Abruf erneut prüfen. Bereits übergebene Kopien können beim Empfänger bleiben. | Implementiert, native Prüfung offen |
| 08 · Abnahme | Vollständigen Ablauf mit synthetischen Daten, Formatvergleich, Rechtewechsel, Fensterwechsel, Abbruch, Neustart und lokalem Empfänger prüfen. Praxisprüfung gesondert dokumentieren. | Implementiert, native und praktische Prüfung offen |

PR01 bis PR06 liefern Quelle, Projektion, Auswahl, die vollständige Datei und ihre Kontrolle im Ursprungsfenster. Der Abschnitt zur Systemübergabe in PR07 ergänzt diese Grenze. Die bisherigen Formate bleiben unverändert.

## Was vollständig bedeutet

- „Alle Clubbewertungen“ übernimmt jede veröffentlichte Position der ausgewählten Filme, einschließlich mehrfacher IDs, älterer Beiträge, entfernter Profile, unklarer Zuordnung, reiner Texte und reiner Kriterien. Kein Profil-, Statistik-, Jahres- oder Durchschnittsfilter. Keine Wiederherstellung ersetzter Fassungen oder gelöschter Beiträge. Entwürfe bleiben privat.
- „Nur meine Bewertungen“ benötigt eine belastbare Zuordnung zur gewählten Person. Diese Prüfung darf die Clubausgabe nicht einschränken. Der Film bleibt auch ohne passende Bewertungen enthalten.
- Bei Backlog und gewählten Bewertungen ist eine ausdrückliche Entscheidung über die im Detail verborgenen Beiträge erforderlich. Vor der Entscheidung keine Inhalte oder abgeleiteten Zahlen zeigen. Einschließen muss vollständig möglich sein. Auslassen entfernt auch die entsprechenden Kennzahlen. Die Bearbeitungssperre im Filmdetail bleibt erhalten.
- Namen an der Bewertung, vollständige Kommentare und Sichtungsorte erfordern getrennte Entscheidungen. Die vollständige Wahl einschließlich Namen und Kommentaren muss erreichbar sein. Eine Auswahl für eine Datei erteilt keine Zustimmung für die nächste.
- Nur explizit freigegebene Ausgabefelder verwenden. Optionale Fazits und alle sieben Kriterien bleiben voneinander unterscheidbar. Ein fehlender Wert ist keine erfundene Zahl. Die Dateischlüssel werden neu für genau diese Datei vergeben. Interne UUIDs, Kontodaten, CloudKit-Felder, Freigabelinks, Medien, Rohmodelle, Mitgliederverzeichnis und Gültigkeitsmerkmale gelangen nie in die Ausgabe.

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

## PR02 · Auswahl und Prüfhinweise

Mit `CollectionExportOptions()` beginnt jeder Auftrag bei `both` und `none`. Namen, Kommentare und Orte sind aus. Die Auswahl wird ausschließlich als Wert im Arbeitsspeicher gehalten. Die spätere Oberfläche zeigt die effektiven Werte nach jeder Änderung.

| Eingabe | Verbindliches Ergebnis |
| --- | --- |
| `none` | Leeres Bewertungsarray je Film. Namens- und Kommentarfreigabe verfallen. `backlogRatings` ist falsch. |
| `watched` | Keine Backlog-Entscheidung erforderlich. `backlogRatings` ist falsch. |
| `both` oder `backlog` mit `mine` oder `all` | Vor `include` oder `exclude` liefert `resolved()` den Fehler `backlogDecisionRequired`. Das gilt auch bei leerem Bestand und vor jeder Profilprüfung. Keine Vorschau, Zählung oder Textprobe. |
| `include` | Die freigegebenen Backlog-Bewertungen folgen derselben Personenregel wie Gesehen. |
| `both` und `exclude` | Alle Filme bleiben enthalten. Nur Gesehen kann Bewertungen liefern. `excludedBacklogRatings` weist intern auf den eingeschränkten Umfang hin. |
| `backlog` und `exclude` | Sichtbar auf `none` wechseln. Namen und Kommentare entfallen. `reducedToFilmsOnly` und `excludedBacklogRatings` erklären die Einschränkung intern. |
| Wechsel | Eine andere Filmliste oder ein anderer Bewertungsumfang löscht die Backlog-Entscheidung. Beim Wechsel des Bewertungsumfangs müssen Namen und Kommentare neu freigegeben werden. Bei reinem Backlog verfällt die Ortsfreigabe. |

`CollectionExportProjector.project(_:options:time:)` akzeptiert ausschließlich den vollständig geprüften Bestand aus PR01. Der Aufrufer behält dessen Gültigkeitsnachweis. Die nebenläufige Berechnung ist abbrechbar und enthält keine Datei- oder Storezugriffe. Sie verarbeitet Gesehen vor Backlog, dann jeweils die erfasste Listenfolge und je Film die Arraypositionen. Ausgelassene Bewertungsarrays bleiben ungelesen. Auch Filme ohne passende Zeile erhalten ein Array.

`CollectionExportProjection.document` ist die gemeinsame Quelle für beide Formate und die spätere Vorschau. `review` enthält ausschließlich die Zahl ausgegebener Filme, der Filme mit Beiträgen und der ausgegebenen Beiträge sowie die beiden Einschränkungshinweise und `hasAmbiguousOwnRatings`. Der letzte Hinweis meldet eine unklare persönliche Zuordnung ohne fremde Details. Alle Prüfinformationen bleiben außerhalb des Dokuments.

## PR02 · Einzelbeiträge und Zuordnung

1. `all` übernimmt jede freigegebene Position. Fehlende Mitglieder oder eine fehlende aktive Wahl haben keinen Einfluss auf die Anzahl. Gleiche IDs, mehrere Beiträge einer Person, identische Zeitpunkte, ältere Zahlen, Text, Kriterien und leere Altzeilen bleiben erhalten. Es gibt keine Auswahl nach `updatedAt`.
2. Nur effektives `mine` erfordert ein im heutigen Kader genau einmal per UUID enthaltenes Profil. Andernfalls gilt `profileRequired`. Die heutige Schreibweise liefert der Kader. Jede echte direkte Position dieser Person zählt, auch nach Umbenennung. Eine unbekannte fremde UUID wechselt nie durch Namensgleichheit den Besitzer.
3. Der technische Gruppenschlüssel aus `GroupScopedStorage.syncGroupKey` dient hier ausschließlich der Erkennung historischer Schlüssel mit `StableID.deterministicUUID`. Geprüft werden der gespeicherte Name und die heutige Profilbezeichnung einschließlich ihrer kanonisch zusammengesetzten und zerlegten Form. Die Zwischenspeicherung historischer Namen unterscheidet die UTF-8-Bytes. Namensgleichheit folgt `StableID.canonical` und der Swift-Zeichenkettengleichheit.
4. Eine erkennbare synthetische UUID gilt höchstens als Namenshinweis. Nur auf der Prüfkopie wird sie entfernt. Ohne direkten Treffer ist genau eine passende historische Position im gesamten Film und genau ein passendes Mitglied im vollständigen Kader nötig. `OwnMovieRatingResolver.resolution` prüft ohne Entwurfs-Baseline. Eine gespeicherte synthetische UUID muss dabei derselben Mitglieds-UUID entsprechen. Die Beitrags-ID ist kein Besitznachweis.
5. Unsichere Beiträge erhalten bei `all` ein leeres optionales `profileKey`. Bei `mine` entfallen sie. Ein fehlender Namensverlauf oder eine vor der Veröffentlichung überschriebene Fassung lässt sich nicht rekonstruieren. Das Modell hat kein eigenes Herkunftsmerkmal für synthetische UUIDs. Eine Ableitung aus einer vollständig verloren gegangenen früheren Schreibweise lässt sich daher nicht sicher erkennen.

`F000001` und `R000001` beginnen je Projektion neu und laufen in Ausgabereihenfolge über beide Listen. `P000001` wird bei der ersten gesicherten ausgegebenen Zuordnung vergeben und pro Person wiederverwendet. Alle Nummern haben mindestens sechs Stellen. Echte gleichnamige Profile bleiben getrennt. Es gibt keine persistente Zuordnungstabelle. Auch ohne Namensfeld können Kürzel, Freitext, Zeiten und andere Inhalte Personen erkennbar machen.

## PR02 · Positivliste v1

| Wert | Vollständige Feldmenge |
| --- | --- |
| Dokument | `schemaVersion` als Zahl 1, `exportedAt`, `timeZone`, `selection`, `films` |
| Auswahl | `movies` mit `both`, `watched` oder `backlog`, `ratings` mit `none`, `mine` oder `all`, dazu die vier wirksamen Booleschen Werte `backlogRatings`, `reviewerNames`, `comments`, `locations` |
| Film | `filmKey`, `list` mit `watched` oder `backlog`, `title`, `year` als unveränderter Text, `tmdbId` nur positiv, `watchedDate`, `watchedDay`, `watchedLocation`, `addedAt`, `genres`, `directors`, `cast`, `ratings` |
| Bewertung | `ratingKey`, `profileKey`, `reviewerName`, `updatedAt`, `fazitScore`, `scores`, `comment` |
| Kriterien in CSV-Reihenfolge | `action`, `suspense`, `emotion`, `humor`, `music`, `ambition`, `erotic` |

- `films` und `ratings` sind immer Arrays. Fehlende und abgewählte optionale Werte entsprechen `nil` und JSON-`null`. Leere Listen, leere Zeichenketten und explizite Nullen bleiben erhalten. Alle sieben Kriterien bleiben auch bei fehlenden Einzelwerten vorhanden. Üblich sind 1 bis 3 Sterne, 0 für nicht vergebene Sterne und 1 bis 10 beim Fazit. Historische Abweichungen bleiben unverändert.
- Zeiten verwenden UTC mit drei Millisekundenstellen und `Z`. Die Rundung bleibt innerhalb der ursprünglichen Sekunde, höchstens bei 999 Millisekunden. `watchedDay` folgt dem tatsächlichen Sichtungszeitpunkt in der festgehaltenen Zeitzone, gregorianisch `yyyy-MM-dd`. Der Zeitpunkt kann auch im Backlog historisch vorhanden sein. Fehlende Sichtungen bleiben undatiert. Nicht darstellbare Zeitpunkte führen zu `unrepresentableDate`.
- Genres, Regie und Besetzung bestehen ausschließlich aus den lokalen Namen in Quellreihenfolge. Der Ort gilt nur für Gesehen. `reviewerName` ist bei Freigabe die gespeicherte Schreibweise an der Bewertung. Freigegebene Kommentare bleiben einschließlich Leerraum, Zeilenumbrüchen und Unicode vollständig.
- Ausgeschlossen bleiben insbesondere Vorschlagende, hinzufügende Personen, interne Schlüssel, Gruppen-, Konto- und Personendaten außerhalb der Positivliste, technische Metadaten, CloudKit-Felder, Freigabelinks, TMDb-Noten, Bilder, Pfade, Rohmodelle und Prüfinformationen. Ab PR03 verwenden die Encoder ausschließlich `CollectionExportDocument`.

## JSON v1

Stand PR03, 20.12.2026. Die Datei enthält genau ein JSON-Objekt in UTF-8 ohne BOM. Dateiendung `.json`, neutraler Namensvorschlag `Sammlung.json`. Der Stand ist die lokal veröffentlichte Auswahl der ursprünglichen Gruppe. Lokal angenommene, noch ausstehende Änderungen sind enthalten. Vollständigkeit gilt für die aufgenommenen Arraypositionen. Es gibt keine Versionshistorie, Wiederherstellung gelöschter Zeilen oder Ergänzung aus Cloud, Cache oder Entwürfen.

**Präzisierung PR04 FIX01.** Innerhalb einer Zeichenfolge ist U+FEFF Teil des Textes, auch an erster Stelle und bei mehreren direkt aufeinanderfolgenden Vorkommen. Das gilt ebenfalls für die Einträge der JSON-Listen in CSV-Zellen. Der Rückvergleich prüft die ursprünglichen UTF-8-Bytes. Die Regeln für den Dateianfang bleiben unverändert. [Prüfung im Simulator](../PR_NOTES/TMC_EXPORT_PR04_FIX01.md)

**Versionierung.** Der einzige zulässige Schemawert ist die Ganzzahl 1. In v1 sind sämtliche angegebenen Schlüssel Pflicht und die Mengen abgeschlossen. Neue, entfernte oder umbenannte Felder sowie geänderte Typen, Einheiten oder Bedeutungen erfordern eine neue Versionsnummer. Unbekannte Versionen dürfen nicht als v1 interpretiert werden.

### Aufbau und Typen

`Text?`, `Zahl?` und `Liste?` erlauben zusätzlich JSON-`null`. Dieser Wert steht für unbekannt oder nicht freigegeben. Ein leerer Text bleibt `""`, eine explizit leere Liste bleibt `[]`. Alle Zahlen sind ganze Dezimalzahlen. Boolesche Werte werden als `true` oder `false` geschrieben. Die Reihenfolge unten ist die feste Schreibreihenfolge. Für Leser entscheidet bei Objekten die exakte Menge der Schlüssel. Bei Arrays zählt die Reihenfolge.

| Objekt | Schlüssel | Typ und Bedeutung |
| --- | --- | --- |
| Wurzel | `schemaVersion` | Zahl 1 |
| | `exportedAt` | UTC-Zeitpunkt des Auftrags |
| | `timeZone` | Text mit der festgehaltenen Zeitzonenkennung |
| | `selection` | Objekt mit genau den sechs folgenden Auswahlfeldern |
| | `films` | Array von Filmobjekten, auch bei leerer Auswahl vorhanden |
| Auswahl | `movies` | Text `both`, `watched` oder `backlog` |
| | `ratings` | Text `none`, `mine` oder `all` |
| | `backlogRatings` | Boolesch. Bewertungen der vorgemerkten Filme ausdrücklich eingeschlossen |
| | `reviewerNames` | Boolesch. An der Bewertung gespeicherte Namen freigegeben |
| | `comments` | Boolesch. Vollständige Kommentare freigegeben |
| | `locations` | Boolesch. Orte der gesehenen Filme freigegeben |
| Film | `filmKey` | Text, laufendes Filmkürzel |
| | `list` | Text `watched` oder `backlog` aus der veröffentlichten Liste |
| | `title`, `year` | Jeweils Text in gespeicherter Schreibweise. Das Jahr bleibt auch bei ungewöhnlicher Schreibweise Text. |
| | `tmdbId` | Zahl? Nur positive TMDb-Film-ID |
| | `watchedDate` | UTC-Zeitpunkt? Tatsächliche Sichtung |
| | `watchedDay` | Text? Gregorianischer Tag `yyyy-MM-dd` dieser Sichtung in `timeZone` |
| | `watchedLocation` | Text? Nur bei Gesehen und Freigabe |
| | `addedAt` | UTC-Zeitpunkt? Aufnahme in die Sammlung |
| | `genres`, `directors`, `cast` | Jeweils Liste? Array lokaler Namen als Texte in Quellreihenfolge |
| | `ratings` | Array von Bewertungsobjekten, auch ohne passende Beiträge vorhanden |
| Bewertung | `ratingKey` | Text, laufendes Beitragskürzel |
| | `profileKey` | Text? Laufendes Profilkürzel bei gesicherter Zuordnung |
| | `reviewerName` | Text? Gespeicherter Bewertungsname einschließlich früherer Schreibweise |
| | `updatedAt` | UTC-Zeitpunkt? Gespeicherte Änderung der Bewertung |
| | `fazitScore` | Zahl? Fazit üblicherweise 1 bis 10 Punkte |
| | `scores` | Objekt mit den sieben Kriterien |
| | `comment` | Text? Ungekürzter gespeicherter Kommentar |
| Kriterien | `action`, `suspense`, `emotion`, `humor`, `music`, `ambition`, `erotic` | Sieben einzelne Felder vom Typ Zahl? Üblicherweise 1 bis 3 Sterne, ausdrücklich gespeicherte 0 für nicht vergeben, `null` für fehlend. Historische Abweichungen bleiben erhalten. |

Zeitpunkte tragen genau drei Millisekundenstellen und das UTC-Kennzeichen `Z`. Die Zeitwerte stammen aus PR02. Für den Sichtungstag zählt der ursprüngliche Zeitpunkt. Ohne Sichtung sind Datum und Tag gemeinsam `null`. `addedAt` und `updatedAt` bleiben unabhängige Angaben. Keine Ersetzung durch heutige Daten oder Platzhalter.

Die Filmfolge beginnt bei Gesehen und setzt sich im Backlog fort. Es gelten jeweils die Listenfolge und je Film die ursprünglichen Bewertungspositionen. `F000001` und `R000001` beginnen je Datei neu. `P000001` und weitere Profilkürzel folgen der ersten gesicherten Zuordnung in der Ausgabe. Sie sind nur innerhalb dieser Datei verwendbar. Gleiche Kürzel in mehreren Dateien sind kein Identitätsbeleg. Namen, persönliche Texte, Kürzel, Zeiten und Orte können Rückschlüsse ermöglichen. Es gibt keine Anonymitätszusage.

JSON maskiert Anführungszeichen, Backslash und Steuerzeichen unter U+0020. Nach dem Lesen bleiben Leerraum, Absätze, Unicode-Schreibweisen und Formelanfänge wie `=` unverändert. Die Kriterien sind ein Objekt mit englischen Schlüsseln. Interne IDs, Personendatensätze, technische Felder und Prüfinformationen sind ausgeschlossen.

### Vollständiges synthetisches Beispiel

Das folgende Beispiel ist für die Dokumentation eingerückt. In kompakter Schreibweise entspricht es der handgeschriebenen 712-Byte-Referenz der Tests. Der Film wurde nach Berliner Ortszeit am 1. Januar gesehen. In UTC war es noch der 31. Dezember. Der Name und der Ort wurden abgewählt. Die 0 bei Action, das fehlende Kriterium Emotion und die leere Regieliste haben unterschiedliche Bedeutungen.

```json
{
  "schemaVersion": 1,
  "exportedAt": "2026-09-30T12:00:00.000Z",
  "timeZone": "Europe/Berlin",
  "selection": {
    "movies": "watched",
    "ratings": "all",
    "backlogRatings": false,
    "reviewerNames": false,
    "comments": true,
    "locations": false
  },
  "films": [
    {
      "filmKey": "F000001",
      "list": "watched",
      "title": "März 🎬",
      "year": "1998/99",
      "tmdbId": 27,
      "watchedDate": "2025-12-31T23:15:00.125Z",
      "watchedDay": "2026-01-01",
      "watchedLocation": null,
      "addedAt": null,
      "genres": [
        "Drama"
      ],
      "directors": [],
      "cast": null,
      "ratings": [
        {
          "ratingKey": "R000001",
          "profileKey": "P000001",
          "reviewerName": null,
          "updatedAt": null,
          "fazitScore": 8,
          "scores": {
            "action": 0,
            "suspense": 3,
            "emotion": null,
            "humor": null,
            "music": 2,
            "ambition": null,
            "erotic": null
          },
          "comment": "=Echo\n\"Ja\" \\ 🎬"
        }
      ]
    }
  ]
}
```

### Dateigrenze und Fehler

`CollectionExportJSON.encode(_:byteLimit:)` verarbeitet ausschließlich `CollectionExportDocument`. Die kompakte Datei hat keinen abschließenden Zeilenumbruch. Der erste Durchlauf zählt die tatsächlichen UTF-8-Bytes einschließlich aller Maskierungen und Satzzeichen bis zum einstellbaren Limit. Erst bei Erfolg reserviert der zweite Durchlauf die ermittelte Länge und schreibt dieselbe Darstellung blockweise. Der zusätzliche Ausgabepuffer fasst höchstens 4.096 Bytes. Es gibt keinen Gesamttext neben der Datei.

Das Standardbudget beträgt **32 MiB beziehungsweise 33.554.432 Bytes**. Es begrenzt die Dateigröße. Der gesamte Arbeitsspeicherbedarf umfasst zusätzlich die bestehende Projektion und den Speicher der Laufzeitumgebung. Die [Herleitung aus der 5.000er-Rezeptur](../PR_NOTES/TMC_EXPORT_PR03.md#bytebudget) ist eine statische Abschätzung. Einzelne lange Kommentare können das Limit auch bei einer kleineren Sammlung erreichen.

Der exakt passende Umfang ist zulässig. Schon ein weiteres Byte oder ein nicht positives Limit führt zu `byteLimitExceeded`. Task-Abbruch ergibt `cancelled`. Ein ungeeigneter Schemawert, ein Widerspruch zu den Freigaben, eine falsche Zeitform oder ein Kodierfehler ergibt `encodingFailed`. Bei jedem Fehler entfällt das gesamte Ergebnis. Keine Inhalte in Fehlern, Protokollen oder Dateinamen.

PR03 liefert die fertigen Bytes lokal im Arbeitsspeicher. Für Vorschau und spätere Übergabe bleibt die Überprüfung der ursprünglichen Gruppe, des Fensters und des unveränderten Auftrags erforderlich. Der Export erteilt keine Berechtigung und löst keine Speicherung oder Freigabe aus.

## CSV v1

Stand PR04, 20.12.2026. `CollectionExportCSV.encode(_:separator:byteLimit:)` erzeugt eine vollständige Datei im Speicher. Namensvorschlag `Sammlung.csv`. Die Auswahl der späteren Bedienung lautet „CSV · Semikolon“ oder „CSV · Komma“. Beide Varianten haben dieselbe Feldfolge, dieselben Quellwerte und dieselben Zeilen. Nur das ausdrücklich angegebene Trennzeichen unterscheidet sich. Geräte- und Spracheinstellungen haben darauf keinen Einfluss.

### Dateiaufbau

- UTF-8 mit genau einer vorangestellten BOM (`EF BB BF`). Der erste logische Datensatz ist die Kopfzeile. Es gibt keine zusätzliche Trennzeichenanweisung.
- Inklusive Kopfzeile trägt jeder Datensatz genau 35 Zellen. Jede Zelle steht in zwei ASCII-Doppelanführungszeichen. Ein solches Zeichen im Nutzwert wird verdoppelt. Typografische Anführungszeichen bleiben unverändert.
- Hinter jedem Datensatz einschließlich des letzten steht CRLF (`0D 0A`). Innerhalb einer zitierten Textzelle bleiben CR, LF und CRLF erhalten. Ein Leser muss Feldgrenzen und verdoppelte Anführungszeichen beachten. Eine physische Textzeile kann mitten im Kommentar enden.
- Der Kommadialekt orientiert sich an [RFC 4180, Abschnitt 2](https://www.rfc-editor.org/rfc/rfc4180.html#section-2). Durchgängiges Zitieren, UTF-8-BOM, abschließendes CRLF und die Textmarkierung sind Festlegungen dieses Projekts. Semikolon ist ein eigener zweiter Dialekt.

### Spalten und Zuordnung

Verbindliche Feldnamen in Kommaschreibweise, hier zur Übersicht ohne technisches CSV-Quoting.

```text
schemaVersion,exportedAt,timeZone,movies,ratings,backlogRatings,reviewerNames,comments,locations,rowType,filmKey,list,title,year,tmdbId,watchedDate,watchedDay,watchedLocation,addedAt,genres,directors,cast,ratingKey,profileKey,reviewerName,updatedAt,fazitScore,action,suspense,emotion,humor,music,ambition,erotic,comment
```

| Spalten | Inhalt |
| --- | --- |
| 1–3 | Schemaversion 1, UTC-Zeitpunkt des Auftrags und festgehaltene Zeitzone |
| 4–9 | Listen, Bewertungsumfang und vier effektive Freigaben aus `selection` |
| 10 | `rowType` unterscheidet `rating` und `movie` |
| 11–22 | Vollständiger Filmteil einschließlich Datum, Ort und drei Namenslisten |
| 23–27 | Beitragsschlüssel, optionales Profilkürzel, gespeicherter Name, Änderungszeit und Fazit |
| 28–34 | Action, Spannung, Emotion, Humor, Musik, Anspruch und Erotik als Einzelwerte |
| 35 | Vollständiger freigegebener Kommentar |

Die Reihenfolge folgt dem Dokument aus PR02. Erst Gesehen, dann Backlog, je Liste in Quellreihenfolge und je Film in der veröffentlichten Bewertungsfolge. Der Datensatz `rating` wiederholt den gesamten Filmteil für genau einen Beitrag. Selbst eine inhaltlich leere gespeicherte Bewertung behält `ratingKey` und `rowType` gleich `rating`. Bei null ausgewählten Beiträgen gibt es für den Film genau einen Datensatz `movie` mit 13 leeren Zellen ab Spalte 23. Keine weiteren Kopf- oder Summenzeilen.

Die Filmzahl ist die Zahl unterschiedlicher `filmKey`. Die Beitragszahl ist die Zahl der `rating`-Datensätze. Bei null Filmen erzeugt der reine Schreiber nur BOM und Kopfzeile mit CRLF. Daraus lassen sich weder Zeit noch Auswahl rekonstruieren. In der späteren Oberfläche wird für diesen Fall keine Datei angeboten.

Die Einheiten, Profilgrenzen, Auswahlrechte und Versionsregeln von [JSON v1](#json-v1) gelten auch hier. Neue Spalten oder geänderte Bedeutungen erfordern eine neue Version. Ganze Zahlen werden dezimal ohne Gruppierung geschrieben, auch bei historischen negativen Werten. Echte 0 bleibt `0`. Boolesche Werte lauten `true` oder `false`. UTC-Zeiten behalten die drei Nachkommastellen und `Z`. Der örtliche Sichtungstag bleibt `yyyy-MM-dd`. Das Filmjahr ist Text. Fehlende und abgewählte Werte ergeben eine leere Zelle.

### Textmarkierung und Rücklesen

Die Textmarkierung ist das sichtbare ASCII-Präfix `TMC_TEXT|`. Für vorhandene Textwerte gilt vor dem CSV-Quoting genau eine zusätzliche Markierung in jedem der folgenden Fälle.

1. Der Wert ist eine echte leere Zeichenfolge.
2. Er beginnt wörtlich mit `TMC_TEXT|`. Auch mehrere ursprünglich vorhandene Präfixe bleiben erhalten.
3. Am Anfang steht `=`, `+`, `-`, `@`, eine der Vollbreitenformen `＝`, `＋`, `－`, `＠` oder ein Tabulator, CR oder LF. Bei der Erkennung zählen auch Anfänge hinter Leerraum, BOM, unsichtbaren Formatzeichen oder kombinierenden Markierungen. Kein Zeichen des Originals wird dabei entfernt.

Das gilt unter anderem für Titel, Jahr, Sichtungsort, gespeicherten Namen und Kommentar. Der Schreiber erzeugt keine Formeln. Fehlende Werte und vom Schreiber gesetzte Zahlen erhalten kein Präfix. Bei NUL, den übrigen C0-Steuerzeichen außer Tab, CR und LF sowie DEL und C1 (U+007F bis U+009F) scheitert die gesamte CSV-Ausgabe mit `unsupportedCSVText`. Der Hinweis empfiehlt JSON. Die Prüfung umfasst auch die einzelnen Namen in Listen und spätere Zeichen eines Textes.

**Nach dem CSV-Lesen** zuerst die fachliche Spaltenart bestimmen. Eine vollständig leere Zelle bedeutet fehlend. Bei einem vorhandenen Text genau ein anfängliches `TMC_TEXT|` entfernen. Das sind neun UTF-8-Bytes. Der Rest ist unverändert der ursprüngliche Text, auch wenn er mit einer kombinierenden Markierung beginnt. Kein wiederholtes Entfernen, kein Trimmen, keine Unicode-Normalisierung.

Beispiele nach dem Entfernen der äußeren CSV-Anführungszeichen.

- `TMC_TEXT|` ergibt eine vorhandene leere Zeichenfolge.
- `TMC_TEXT|TMC_TEXT|A` ergibt den wörtlichen Text `TMC_TEXT|A`.
- `TMC_TEXT|  =A1` ergibt den Text mit zwei führenden Leerzeichen vor dem Gleichheitszeichen.
- `-2` in einer Zahlenspalte bleibt die ganze Zahl −2. Der gleichlautende Text im Filmjahr würde als `TMC_TEXT|-2` ankommen.

**Listen** werden nach dem CSV-Lesen als kompaktes JSON gelesen. Fehlende Listen ergeben eine leere Zelle, vorhandene leere Listen `[]`. Bei einer vorhandenen Liste steht am Anfang die öffnende eckige Klammer. Namen innerhalb der Liste tragen keine zusätzliche Textmarkierung. So bleiben auch Namen mit Komma, Zeilenumbruch, Anführungszeichen oder wörtlichem Präfix eindeutig. Die CSV-Zelle `"[""A,B"",""C""]"` ergibt nach dem ersten Schritt `["A,B","C"]` und nach dem JSON-Lesen genau zwei Namen.

**Grenze des Schutzes.** Die Erkennung orientiert sich an den [OWASP-Hinweisen zu CSV Injection](https://owasp.org/www-community/attacks/CSV_Injection). Das sichtbare, umkehrbare Präfix ist eine projektspezifische Entscheidung. Tabellenprogramme können Werte als Datum oder Zahl interpretieren, Inhalte kürzen und beim Speichern die Maskierung verändern. Für die spätere Bearbeitung möglichst das Trennzeichen ausdrücklich wählen und Textspalten als Text importieren. Nach Entfernen des Präfixes oder erneutem Speichern besteht keine Schutzgarantie. JSON bleibt die Referenz für unveränderte Textinhalte. Auch eine Datei ohne Namensspalte kann Personen erkennbar machen.

### Dateigröße und Abbruch

Die gemeinsame Grenze aus PR03 gilt je vollständiger Datei. Standard 32 MiB beziehungsweise 33.554.432 Bytes. Die Prüfung zählt BOM, Kopfzeile, Trennzeichen, alle Quotes einschließlich Verdopplungen, UTF-8, Markierungen, wiederholte Filmfelder, Listenkodierung und sämtliche CRLF. Das Limit ist einschließlich. Ein weiteres Byte führt zu `byteLimitExceeded`. Dieselbe Auswahl kann als CSV mehr Platz brauchen als in JSON.

Der erste Durchlauf zählt, der zweite schreibt blockweise. Auch lange Textprüfungen sind abbrechbar und durch den noch verfügbaren Umfang begrenzt. Die Ausgabe hält keine vollständige zweite Stringtabelle oder Zeilenliste. Abbruch, Übergröße, ungeeignete Zeichen und Kodierfehler liefern keine Teildatei. Für die spätere Ausgabe ist die ursprüngliche Berechtigung erneut zu prüfen.

## Fensterauftrag

Stand PR05, 20.12.2026. Nur der bestehende Fensterzustand besitzt die Öffnung. Ein explizites Öffnen bindet die gemeinsamen Stores, den ursprünglichen Kontext, die lokale Uhr mit Kalender, Locale und Zone sowie den lokalen Schreiber. Es setzt weder eine Navigation noch eine Freigabe in Gang. Die Anzeige kann die aktuelle Gruppenbezeichnung separat abrufen. Ohne verwendbaren Namen erscheint ein neutraler Text. Weder Vorschau noch Dateiname oder Inhalt verwenden die Gruppen-ID.

### Zustände und zulässige Aktionen

| Zustand | Verhalten |
| --- | --- |
| `initial` | Beide Listen, nur Filme, alle Zusatzfelder aus, JSON. Änderungen starten keine Berechnung. |
| `working` | Genau ein Auftrag rechnet. Erneutes Tippen für dieselbe Wahl bleibt wirkungslos. Eine Änderung entfernt die bisherige Berechtigung vor dem Abbruch. Nur der jüngste ausdrücklich neu gestartete Auftrag darf nachrücken. |
| `empty` | Keine Filme im gewählten Umfang. Keine Datei und kein Schreiberaufruf. Ein persönlicher Filter ohne Beiträge bei vorhandenen Filmen bleibt dagegen eine gültige Datei. |
| `unavailable` | Quelle, Gruppenzugriff oder Ziel fehlen oder haben sich geändert. Auch die sensible Wahl ist gelöscht. Erneutes Prüfen erfordert eine neue Aktion bei weiterhin gültigen ursprünglichen Aktivierungen. Eine geschlossene Öffnung bleibt geschlossen. |
| `ready` | Ausschließlich die Prüfangaben sind sichtbar. Die Bestätigung gehört zur aktuellen Generation. Der spätere Abruf prüft diese Generation und die Berechtigung erneut. |
| `cancelled` | Keine Datei und kein Nachrücker. Bei weiterhin gültiger Quelle kann die Person die Wahl erneut verwenden. |
| `failed` | Fehlende Backlogentscheidung, uneindeutiges Profil, ungültiges Datum, Übergröße, ungeeigneter CSV-Text oder Kodierfehler. Keine technische Fehlermeldung mit Nutzdaten. Es bleibt nur die weiterhin gültige Wahl für einen bewussten Versuch. |

### Gültigkeit und Arbeit

Jede Generation gehört zu genau einer Öffnung, einem Profil- und Sitzungsstand, einer Bibliotheks- und Mitgliederrevision, der vollständigen Auswahl, der konkreten Formatvariante und Schema v1. Der Zeitpunkt wird beim ausdrücklichen Start festgehalten. Der Auftrag erfasst die PR01-Quelle einmal synchron. Beide Listen werden vollständig geprüft, auch wenn nur eine gewählt wurde. Die Projektion, die Text- und Datumsarbeit, die lokale Kodierung und die Ermittlung der Prüfangaben laufen außerhalb des MainActor. Der erste Schritt, die Rückkehr aus jeder Arbeitsstufe, die Veröffentlichung, jede Anzeige und jeder Abruf prüfen den ursprünglichen Bezug. Fehler durchlaufen dieselbe Prüfung.

Die Beobachtung widerruft in der laufenden Veröffentlichung. Sie darf dabei keinen alten Store-Wert als neuen Stand übernehmen. Beide Filmlisten, Mitgliederliste, aktives Profil, Gruppenaktivierungen und Reparatur werden direkt beobachtet. Unterbrechungen beim Lesen, Wiederherstellen und Ausrichten der Mitglieder sind auch dann wirksam, wenn sich der Zustand im selben Aufruf wieder erholt. Für benannte Gruppen gilt die PR01-Prüfung für das eingehende Discovery-Ergebnis. Ein gültiges Ziel bleibt bei einem fremden Teilfehler mit unverändertem Ticket verwendbar. Neue Tickets, geänderte Routingrevisionen, Konto- und Sitzungswechsel entwerten die bisherige Wahl. Tab-, Pfad-, Kontext- und Präsentationswechsel schließen die betroffene Öffnung.

### Prüfangaben und Übergabegrenze

Die fertige Datei bleibt einmal als unveränderliche Bytes im Speicher. Eine Vorschau umfasst den neutralen Dateinamen, Format, Bytezahl, Schemaversion, Zeitpunkt, Zone, effektive Auswahl und Zusatzfelder. Hinzu kommen Anzahlen für Gesehen, Backlog, Filme mit und ohne ausgewählte Beiträge und die einzelnen Beiträge. Bei CSV gilt `Datenzeilen = Beiträge + Filme ohne ausgewählte Beiträge`. Die Kopfzeile zählt separat. Die Markierungsanzahl zählt jede tatsächlich geschriebene Textmarkierung einmal, einschließlich wiederholter Filmzellen. Der Schreiber prüft diese Zahl in beiden Durchläufen. An den Dateibytes und Spalten ändert sich nichts.

Die Vorschau weist auf den lokalen Stand, bewusste Einschränkungen, die Einbeziehung verborgener Bewertungen und mögliche Zuordnungsprobleme hin. Sie enthält keine Stichprobe oder abgewählten Inhalte. Eine neue Wahl verwirft Bestätigung und Datei sofort. Das Fenster darf für die spätere Übergabe nur die bestätigte Generation verwenden. Erneutes Kodieren, Ersetzen durch spätere Ergebnisse und ein Abruf aus einem anderen Fenster sind ausgeschlossen. PR07 übernimmt den Systemdialog und die Grenze zur externen Kopie.

## Einstellungen und Kontrolle

Stand PR06, 21.12.2026. Nur der Einstellungen-Tab mit Bindung an den vorhandenen Fensterzustand und seine Stores bietet den typisierten Exportlink. Die Suche prüft ausschließlich feste Schlagwörter. Im unabhängigen Einstellungsblatt fehlen Zeile und Suchtreffer. Die Listenansicht, die Suche und das Öffnen starten weder einen Auftrag noch eine Aktualisierung.

Der Pfad enthält lediglich das Ziel. Tab-, Pfad-, Kontext- und Präsentationswechsel sowie ein ausstehender Navigationsauftrag beenden die Öffnung beim ersten Signal. Das gilt auch bei sofortiger Rückkehr. Der Tabwechsel erhält den üblichen Pfad, eine neue Gruppenaktivierung entfernt ihn. Bei gültiger Rückkehr gelten beide Listen, JSON, nur Filme und keine Zusatzfelder. Eine unlesbare Quelle erfordert eine ausdrückliche erneute Prüfung.

| Bedienung | Bindende Wirkung |
| --- | --- |
| Eigene Bewertungen | Nur bei genau einem Mitglied mit der gewählten UUID. Die Clubwahl bleibt unabhängig. |
| Alle Clubbewertungen mit Namen und Kommentaren | Wählt Clubumfang, Namen und Kommentare. Liste, Format und zulässige Ortswahl bleiben erhalten. Bei einem Wechsel des Bewertungsumfangs wird eine frühere Backlog-Entscheidung gelöscht. Bei gleichbleibendem Clubumfang bleibt eine ausdrücklich getroffene Wahl erhalten. |
| Backlog mit Bewertungen | Ohne ausdrückliche Entscheidung bleiben Vorbereitung und Mengenvorschau gesperrt. Bei reinem Backlog führt der Ausschluss zur sichtbaren Reduktion auf Filme. |
| Zusatzfelder | Jedes Feld lässt sich einzeln abwählen. Auch ohne Kommentartext bleibt jede freigegebene Textbewertung eine eigene Position. Sichtungsorte betreffen nur gesehene Filme. |
| Datei vorbereiten | Startet den Auftrag der angezeigten Generation. Abbruch und Fehler erlauben einen ausdrücklichen neuen Versuch. Eine leere Filmauswahl erzeugt keine Datei. |
| Auswahl ändern | Verwirft die Datei und behält die gültige Auswahl. Das Verlassen des Ziels verwirft beides. |

Die Kontrolle zeigt die Prüfangaben aus PR05 mit neutralem Namensvorschlag, UTC-Zeit und Sichtungszone. Es gibt keine Textproben, personenbezogenen Kennungen oder technische Fehlerdetails. Die Hinweise erläutern den lokalen Stand und mögliche Erkennbarkeit. Bis einschließlich PR06 erzeugt die App keine externe Kopie und ruft weder Bestätigung noch Dateiabholung aus der Oberfläche auf.

## Systemübergabe der geprüften Datei

Stand PR07, 21.12.2026. Nur der letzte Tipp auf „Sichern oder teilen“ bestätigt die angezeigte Vorbereitung. Die Kontrolle nennt unmittelbar zuvor den Umfang der Bewertungen, alle eingeschlossenen Personenfelder, die Entscheidung zu verborgenen Backlog-Bewertungen und den möglichen Verbleib von Kopien bei anderen Zielen. Die Anwendung versendet und speichert nichts automatisch.

| Auswahl | Einziger registrierter Datentyp | Beispiel des vorgeschlagenen Namens |
| --- | --- | --- |
| JSON | `UTType.json` | `TMC-Sammlung-20260930-120000Z.json` |
| CSV mit Semikolon | `UTType.commaSeparatedText` | `TMC-Sammlung-20260930-120000Z.csv` |
| CSV mit Komma | `UTType.commaSeparatedText` | `TMC-Sammlung-20260930-120000Z.csv` |

Ein `NSItemProvider` registriert eine Datenrepräsentation. Zeit und Endung stammen aus der geprüften Vorschau. Der Dialekt bleibt Bestandteil der bestehenden Bytes. Keine zweite Kodierung, Datei-URL, temporäre Datei, Nebenformate, Zielvorgabe, personenbezogenen Metadaten oder Begleittexte. iOS und das Ziel bestimmen den tatsächlichen Namen und die Ablage. Das Ergebnis meldet höchstens eine abgeschlossene Übergabe.

Die Berechtigung gilt nur für die ursprüngliche Öffnung im konkreten Einstellungsfenster, den registrierten Versuch und das identische vorbereitete Paar. Die gültige Quelle aus PR05, beide Gruppenaktivierungen, Discovery, Sitzung, Profil, Mitgliederstand, Bibliotheksrevision, Auswahl, Version, tatsächlicher Host und Laufzeit werden erneut geprüft. Bei jedem Abruf gilt zusätzlich die Bindung an das montierte Blatt. Änderungen entziehen den Zugriff auch bei sofortiger Rückkehr. Pro Abruf erfolgt genau eine Antwort. Bereits übergebene Bytes können außerhalb der App bestehen bleiben.

Der Bewertungskoordinator reserviert vor dem Anzeigen. Ein verweigerter Start gibt nur die unmontierte Reservierung zurück. Ein montiertes Blatt blockiert die Navigation bis zur tatsächlichen Entfernung. Ein zwischenzeitlich inaktives Fenster während der Systemfreigabe gilt weiterhin als belegt. Nach Abbruch oder Fehler darf allein die weiterhin gültige Vorbereitung für einen neuen ausdrücklichen Versuch bleiben. Nach Erfolg fallen Datei und sensible Auswahl weg. Ein spätes Ergebnis darf keine neue Vorbereitung, kein neues Blatt und kein anderes Fenster verändern.

Die Umgebung enthält standardmäßig keinen Presenter. Für automatisierte Tests bleibt die echte Freigabe gesperrt. Die explizite lokale DEBUG-Simulator-Fixture kontrolliert den einen Typ, den Namensvorschlag und den vollständigen Inhalt der registrierten Darstellung. Eine reale Ablage und ein erneutes Öffnen sind nur durch die getrennte manuelle Prüfung mit erfundenen Daten nachweisbar.

[PR07 · Systemübergabe und Abnahme](../PR_NOTES/TMC_EXPORT_PR07.md)

[PR01 · Quelle](../PR_NOTES/TMC_EXPORT_PR01.md) · [PR02 · Auswahl](../PR_NOTES/TMC_EXPORT_PR02.md) · [PR03 · JSON](../PR_NOTES/TMC_EXPORT_PR03.md) · [PR04 · CSV](../PR_NOTES/TMC_EXPORT_PR04.md) · [PR04 FIX01](../PR_NOTES/TMC_EXPORT_PR04_FIX01.md) · [PR05 · Fensterauftrag](../PR_NOTES/TMC_EXPORT_PR05.md) · [PR06 · Bedienung](../PR_NOTES/TMC_EXPORT_PR06.md) · [Serienabnahme](../SERIES_ACCEPTANCE.md)

## PR08 · Nachweis für v1

Die bisherigen Vertragsabschnitte beschreiben ihre jeweiligen Umsetzungsschritte. Für den Gesamtstand gilt die [Abnahmematrix](../PR_NOTES/TMC_EXPORT_PR08_ABNAHME.md). Format und Bedienregeln bleiben unverändert. Die Erfassung liest die gegenwärtige Veröffentlichung. Ein lokal angenommener, noch ausstehender Schreibvorgang wirkt sofort, eine abgelehnte Löschung lässt den bisherigen Beitrag bestehen. Ein neuer Entwurf und eine ältere Fassung im Cache erweitern den Umfang nicht.

- In jedem Format müssen 216 Eingaben zu 184 auflösbaren und 32 noch unvollständigen Zuständen führen. An der Dateigrenze sind 61 von 144 Kombinationen korrekt. Beide Schreiber müssen die übrigen 83 ablehnen.
- Die Dateiprüfung vergleicht jede Position, ihre freigegebenen Felder und die dateiinternen Schlüssel. Die 12-Filme-Referenz ergibt bei Clubwahl mit und ohne Backlogbeiträge je 22 CSV-Datenzeilen. Erst die Position von Nachspiel unterscheidet 20 von 19 Bewertungen.
- Ein vorübergehender Verlust der Leseberechtigung widerruft auch einen späteren Providerzugriff. Ausschließlich ausbleibende Schreibberechtigung sperrt die weiterhin bestätigte Lesequelle nicht. Verschiedene Fenster teilen die Domain-Stores. Keine Öffnung erbt eine Bestätigung oder einen Empfänger.
- Automatisierte Abnahmen enden beim isolierten lokalen Empfänger. Eine bestätigte Ablage und eine geprüfte Endung setzen den [Praxischeck](../PR_NOTES/TMC_EXPORT_PR08_PRAXISCHECK.md) voraus. Für die Beispiele und das Auslesen gilt die [Beschreibung von v1](../PR_NOTES/TMC_EXPORT_V1.md).

[PR08 · Zuordnung und Prüfgrenzen](../PR_NOTES/TMC_EXPORT_PR08.md)

## PR08 FIX01 · Direkte Ablage und Freigabe

In der geprüften Vorschau bestätigt die Person genau einen Weg. „In Dateien sichern“ öffnet die systemeigene Ordnerwahl direkt über SwiftUI. „Teilen“ öffnet weiterhin die iOS-Freigabe. Das ersetzt die gemeinsame Taste aus PR07. Der unmittelbare Weg in die Dateien-App benötigt keine Auswahl im Teilen-Menü.

- Pro Versuch gelten dieselbe Öffnung, Generation, Bestätigung und Reservierung. Jede Taste bindet ihren eigenen Quellanker. Die Freigabe verwendet einen Provider, der direkte Weg eine typisierte Datenrepräsentation. Jeder Versuch liefert ausschließlich den gewählten Typ. Weder der lokale Namensstamm noch der Typ können das Trennzeichen oder die Bytes ändern.
- Für den direkten Export muss der SwiftUI-Exporter der konkreten Ansicht den Versuch aufgenommen haben. Das System kann die Bytes bereits zur Vorbereitung des Dialogs abrufen. Auch dann prüft die Sitzung die ursprüngliche Berechtigung vor der Antwort. Das Zurücksetzen der Bindung sperrt weitere Abrufe. Das Ergebnis und die Entfernung sind getrennte Ereignisse. Eine Bestätigung ohne erfolgreiche Datenabholung verbraucht die Vorschau nicht.
- Keine von der App erzeugte temporäre Datei, kein Dateipfad im Zustand, keine Weitergabe der vom System zurückgemeldeten Ziel-URL. Die App hat keinen Einfluss auf bereits an iOS übergebene Kopien. Die persönliche Kontrolle im gewählten Ordner bleibt erforderlich.
- Im isolierten Simulator läuft die Aktion über den ausdrücklich eingesetzten lokalen Empfänger. Eine produktive Dateiauswahl bleibt dort gesperrt. Der [Praxischeck](../PR_NOTES/TMC_EXPORT_PR08_PRAXISCHECK.md) erfasst Ablage, erneutes Öffnen und Inhalt separat.
