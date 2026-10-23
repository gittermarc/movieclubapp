# Bewertungsentwürfe: lesender Katalog und spätere Fortsetzung

Verbindlich ab TMC-CLUB-ALLTAG-PR 6/8. Die bestehenden Entwurfs-, Speicher-,
Baseline-, Checkpoint-, Rating-Sync-, ACK-, Handoff- und Kontextverträge gelten
weiter. PR 6 liefert ausschließlich die Leseschnittstelle und ihre Besitzeranbindung.
Home-Darstellung und neue Fortsetzungsaktionen sind nicht Bestandteil dieses PRs.

## Besitzer und Injektion

`RatingDraftStore` bleibt der einzige Besitzer von Rohentwürfen, Staging,
Pendingwerten, Fehlern und serieller Dateiarbeit. Es gibt keinen weiteren
Entwurfsspeicher, Editor, Katalog auf Disk oder eine zweite Beitragsprojektion.

Die Shell löst ihren optional injizierten Store einmal auf. Nur an dieser Grenze
ist der bisherige Livefallback `.shared` zulässig. Derselbe aufgelöste Store wird
an den fensterbesessenen `RatingDraftCatalogModel`, die bestehenden Filmziele und
den bestehenden Ratinghost weitergegeben. Das Katalogmodell verlangt die Instanz
ausdrücklich; weder es noch seine Storebindung verwenden einen Singletonfallback.
Mehrere Fenster behalten eigene Präsentationsgenerationen und können dieselben
appweiten Domain- und Entwurfsbesitzer verwenden. Tab-, Split-, Sheet- und
Handoffidentitäten sowie der zentrale Domainrefresh bleiben unverändert.

## Explizite Leseberechtigung

`RatingDraftCatalogScope` enthält ausschließlich:

- ausdrücklich erlaubte Gesehen-Film-UUIDs,
- kanonische optionale Gruppe und stabile Reviewer-UUID,
- ursprünglichen vollständigen `MovieRatingWriteContext` einschließlich `activationID`,
- persönliche Aktivierungs-ID und die ursprüngliche UserStore-Gruppenaktivierung.

Sein Initialisierer weist einen Widerspruch zwischen Gruppe und Schreibkontext ab.
Die Storebindung verwendet `RatingDraftContextResolver`: aktuelles ausgewähltes
Mitglied muss tatsächlich zum aktuellen Mitgliederbestand und zur passenden
Movie-/Usergruppe gehören. Namen sind keine Katalogidentität. Fehlendes Profil,
abweichende Usergruppe oder ein nicht bestätigbarer Sammlungscache liefert
`unavailable`, niemals einen behaupteten leeren Erfolg. Die erlaubte Menge ist
`MovieStore.movies` ohne eventuell gleichzeitig vorhandene Backlog-UUIDs.

`nil` und die benannte Gruppe `default` bleiben verschiedene Schlüssel und Pfade.
Weder fremde Mitglieder/Gruppen noch entfernte oder Backlog-Filme werden entdeckt,
angeboten oder wegen dieser Übersicht gelöscht. Eine vorhandene gespeicherte
Bewertung ist kein Ausschlussgrund: tatsächlich vorhandene lokale Änderungen
bleiben fortsetzbar. Bloßes Laden eines Editors, eine unveränderte Bewertung oder
eine erfolgreich geladene Abwesenheit erzeugt keinen fortsetzbaren Eintrag.

## Leseschnittstelle und Zustände

`RatingDraftStore.loadSummaries(in:requestID:retryFailures:)` wartet einen
gebündelten Read ab. `summaries(in:requestID:)` projiziert synchron ausschließlich
bereits bekannte Metadaten. Beide geben unveränderliche
`RatingDraftCatalogSnapshot`-Werte zurück, mit ursprünglichem Scope, Request-ID,
Storeänderungsrevision und Zustand `unavailable`, `loading`, `loaded`, `partial`
oder `failed`. Der rohe Storeaufruf prüft keine fremden UI-Lebenszyklen: seine
Rückgabe ist ein revisionsmarkierter Snapshot und keine dauerhaft gültige
Handlungsberechtigung. Das gebundene Modell übernimmt die Gültigkeitsprüfung.

`RatingDraftSummary` enthält Schlüssel, optionale Draft-ID, Revision, `updatedAt`
und `loading`/`ready`/`failed(message)`. Text, Kriterien, Fazit und Baseline fehlen
in der Übersicht. Unbekannte erlaubte Schlüssel sind während des Reads als
Ladezeilen gekennzeichnet; bestätigte Abwesenheiten haben keine Zeile.
Beschädigte, zukünftige, falsch zugeordnete oder unlesbare Dateien behalten ihre
Problemzeile ohne erfundene Identitätsmetadaten. `canResume` verlangt eine
wirklich bekannte Draft-ID und Revision. Ein bekannter In-Memory-Entwurf kann
trotz Schreib-/Löschfehler weiter vorhanden sein; seine Fehleranzeige bleibt erhalten.

Lesbare Entwürfe und Probleme erscheinen gemeinsam. Erst ohne offene Reads ist
der Stand abgeschlossen. Probleme mit einem lesbaren Entwurf liefern `partial`,
Probleme ohne einen lesbaren Entwurf `failed`. Kein Einzelfehler wird als leere
erfolgreiche Inventur ausgegeben. Ordnung: Änderungszeit absteigend, fehlende Zeit
zuletzt, anschließend Film-UUID aufsteigend als stabile Gleichstandsregel.

## Gebündelte Dateiarbeit und Cache

Nur unbekannte erlaubte Schlüssel gehen in einen gemeinsamen seriellen
Utility-Queueauftrag des vorhandenen `RatingDraftDiskStorage`. Jeder Schlüssel
behält sein eigenes Resultat und die bestehende Schema-/Identitätsvalidierung.
JSON-Decoding und Datei-I/O laufen außerhalb des MainActor. Es gibt keine
Verzeichnisinventur, keinen Read pro sichtbarer Zeile und keine Dateiarbeit aus
`body`. Reads legen weder Ordner noch Dateien an.

Editor- und Katalogreads teilen passende laufende Lesereceipts. Aktuelle
In-Memory-/Pendingentwürfe und bestätigte Löschungen gewinnen immer. Bekannte
Abwesenheit und Fehler sind ebenfalls gecacht. Unveränderte Neuvermessung,
Storemetadatenupdates und Rendern starten keine weiteren Reads. Ausdrückliches
`retryFailedReads()` erneuert ausschließlich nicht erfolgreich geladene Schlüssel;
es schreibt, löscht und repariert nichts. Der bestehende Einzel-Editorread darf
einen fehlgeschlagenen Read weiterhin ausdrücklich erneut versuchen.

## Änderungsveröffentlichung und Rennen

`catalogRevision` ändert sich nach tatsächlich geändertem Staging, erfolgreich
revisionsgebundener Entfernung, angenommenen Readresultaten und relevanten
Fehleränderungen einschließlich erfolgreicher Fehlerbereinigung. Identisches
Staging und ein abgewiesenes Compare-and-remove erzeugen keine Änderung.
`catalogChanges` meldet erst den vollständig kohärenten Zustand nach Zuweisung
der neuen Revision; dies umgeht die willSet-Semantik von `@Published`.

Lesereceipts tragen Request-ID, Originalschlüssel und individuelle Leserevisionen.
Neuere Generationen, Stagings, Fehler und Entfernen entwerten ältere Rechte.
Mehrfachwartende nehmen dasselbe Resultat höchstens einmal in den Store auf.
Ein alter Removefehler darf weder neuere Eingaben noch deren Fehlerstatus ersetzen.
Fehlgeschlagenes aktuelles Entfernen behält die bestehende Generationenneuausgabe:
der erhaltene Entwurf kann beim nächsten Checkpoint tatsächlich gespeichert werden.

Das Modell entwertet Rechte synchron in den vorhandenen Quellenpublishern,
bevor die willSet-Mutation beendet ist. Erfassung der fertig geänderten Quellen
erfolgt zusammengefasst im MainActor-Modell, ohne Polling oder Viewtask.
Profil-/Mitglieder- und Gruppenrundläufe erhalten neue persönliche bzw.
Movie-/Useraktivierungen. A → B → A reaktiviert keine frühere Request-ID.
`snapshot` prüft zusätzlich die tatsächlich aktuell gelesenen Quellen vor jeder
Ausgabe. Gestoppte oder ersetzte Modelle geben ausschließlich `unavailable` aus.

Vor Beginn und nach jedem Readawait prüft das Modell ursprünglichen Scope,
Requestgeneration und Livequellen. Nach dem Await projiziert es den dann aktuellen
Store erneut; ein zwischenzeitlich neueres Staging, Remove oder ein Fehler kann
nicht durch die früher gemessene Rückgabe ersetzt werden. `isCurrent(snapshot)`
verlangt auch die unveränderte Storemetadatenrevision. Abbruch eines Verbrauchers
entwertet dessen Veröffentlichung, aber nicht von anderen benötigte gemeinsame
Reads. Die Storecacheübernahme eines korrekten Originalschlüssels ist keine neue
Präsentationsberechtigung für einen inzwischen anderen Kontext.

## Schreibkompatibilität und Datenschutz

Der Katalog führt weder `stage`, `remove`, Submissionbeginn, Baselinewechsel noch
automatische Konfliktwahl aus. Dateien und Schema 1, Pfadaufbau, Debounce,
Generationenschutz, Compare-and-remove, Checkpoints, ACK-Cleanup und Syncqueues
bleiben kompatibel. Unlesbare Dateien werden nicht zurückgesetzt oder gelöscht.
Bewertungsspeicherung, reine Textbeiträge und `OwnMovieRatingResolver` bleiben
unverändert. Keine CloudKit-Felder, keine Migration und keine manuellen
Development-/Production-Schritte sind für PR 6 erforderlich.

## Anschluss an PR 7/8

PR 7 verwendet ausschließlich das bereits an die Shell gebundene Katalogmodell
und dessen aktuelle Metadaten. Es darf keine eigenen Datei-/Zeilentasks oder
zusätzlichen Editoren/Stores erzeugen und keine Beiträge aus Entwürfen ableiten.
Vor und nach dem bestehenden Checkpoint-/Sheet-Handoff müssen Originalaktivierung,
Reviewer, Requestgeneration, Filmverfügbarkeit und Draft-ID/Revision erneut
stimmen. Der vorhandene `MovieRatingFlowHost` bleibt der einzige Ratingeinstieg;
Konfliktwahl und gespeicherte Baseline bleiben vollständig beim Editor.
Weder Snapshot noch `canResume` ist eine Speichervollmacht. PR 8 erhält dieselben
Schreib-, Schutz- und Handoffverträge und erfolgt auf einem erneut gelieferten Projekt.

## Abnahme

Neue Tests unter `filmfreaksTests/RatingDrafts/Catalog` besitzen eigene
`DataSafetyResources`, injizierte Draftwurzeln, lokale FileAccessquellen,
kontrollierte Uhren und suspendierbare Gates. Sie prüfen Neustart, Grenzen,
Reihenfolge, unveränderte Reads/Dateien, Problemteilerfolge, aktives Staging,
Entfernung samt Neuausgabe, ältere Fehler, gemeinsame Reads sowie echte
Movie-/Userstorebindungen und synchrone Rundlaufentwertung. Bestehende Tests,
Assertions und Timeouts bleiben unverändert. Es gibt in PR 6 keine neue UI;
UI-/VoiceOverabnahme der Fortsetzungsfläche folgt mit PR 7.

Tatsächlich ausgeführte Grammatik-, Quellintegritäts- und Installerprüfungen stehen
im Lieferpaket. Ohne Apple-Toolchain bleiben Debug/Release, gezielte native Tests,
vollständige Unit-/UI-Suite und Geräte-/Performanceabnahme lokal offen. Ein grüner
nativer Testlauf oder ein Messgewinn wird nicht behauptet.
