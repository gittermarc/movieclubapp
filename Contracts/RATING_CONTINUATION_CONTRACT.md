# Bewertungsentwürfe und sicherer endlicher Bewertungsdurchlauf

## Vergleich und Fensterwechsel

Beim [Wechsel zur Festlegung](MOVIE_NIGHT_POLL_CONTRACT.md#terminvergleich-ab-abstimmungen-pr-05) bleibt bis zur geklärten Übergabe der Antworteditor zuständig. Nur der sichtbare Zweig registriert seinen Schutz im aktuellen Fenster. Auswahl, Prüfung und laufendes Speichern schützen vor dem Verlassen. Ein verworfener, stornierter oder veralteter Wechsel erzeugt keinen weiteren Handoff. Nur das passende bestätigte Ergebnis öffnet den ursprünglichen Abend über die vorhandene Route.

## Terminantworten und Fensterwechsel

Der [Antwortentwurf](MOVIE_NIGHT_POLL_CONTRACT.md#terminantworten-ab-abstimmungen-pr-04) verwendet die vorhandene Registrierung derselben Fenstersitzung. Auch eine Teilantwort, eine Sammelwahl und das Leeren eines gespeicherten Antwortsatzes schützen vor Wegwischen, Tabwechsel und Verlassen in Richtung Information oder Festlegung. Vollständiges Zurücknehmen auf den gespeicherten Stand beendet den Änderungsschutz. Während des Speicherns bleibt Schließen gesperrt. Eine unklare Annahme bleibt geschützt. „Weiter bearbeiten“ hebt den anstehenden Wechsel auf. Verwerfen wartet auf das tatsächliche Entfernen und macht keine bereits angenommene Speicherung rückgängig. Das Umschalten zwischen Karten und Tabelle erzeugt keine neue Registrierung.

## Einladungen und Fensterwechsel

Der [Abstimmungsentwurf](MOVIE_NIGHT_POLL_CONTRACT.md#einladung-und-vorschau-ab-abstimmungen-pr-03) verwendet die vorhandene Registrierung seines Fensters. Kalender und Vorschau teilen sich eine Sitzung. Ein offener Einladungseditor blockiert wie die Zeitwahl eine Übergabe, bis die Person übernimmt oder abbricht. Die Textkopie gehört weder zur Bewertung noch zum Bewertungsarchiv. Eine blockierte Übergabe meldet keinen fehlgeschlagenen Bewertungscheckpoint.

Nach dem Schließen des Editors gilt wieder der bestehende Verwerfschutz des Formulars. Der direkte Wechsel von der bestätigten Erstellung zur eigenen Antwort gibt die bisherige Registrierung frei. Die neue Sitzung wartet bei Bedarf auf diese Freigabe. Ein älterer Schließaufruf darf das neu geöffnete Detail nicht entfernen. Die Prüfung aller betroffenen Fenster vor einem gemeinsamen Kontextwechsel bleibt erhalten.

## Ergänzung 15.12.2026 · Empfehlungen PR02-FIX07

Für Laden, Schreiben und Entfernen gilt derselbe logische Schlüssel aus
kanonischer optionaler Gruppe, Film-UUID und Reviewer-UUID. Bei gültigen
Gruppen-UUIDs werden nur die kanonische Kleinschreibung und die von
`UUID.uuidString` erzeugte Schreibweise berücksichtigt. Wenn beide
Schreibweisen gleich sind, genügt der bisherige Pfad. Lokaler Kontext,
eine benannte Gruppe „default“ und alle anderen Nicht-UUID-Gruppen
behalten ihren bisherigen Pfad einschließlich der Trennung `local` und
`group`. Keine Suche über Namen oder andere Gruppen.

| Vorgefundener Bestand | Entscheidung |
|---|---|
| Kein Gruppenordner | Beim ersten Schreiben den bisherigen kanonischen Pfad anlegen. Lesen erzeugt keine Dateien oder Ordner. |
| Genau ein vorhandener UUID-Ordner | Seine Schreibweise für die Datei dieses Films und Mitglieds verwenden. |
| Zwei Namen für dasselbe Verzeichnis | Nur bei übereinstimmender, vollständiger Geräte- und Dateinummer zusammenfassen. Die sichtbare Schreibweise der Sammlung bevorzugen, sonst die sichtbare kanonische Form. |
| Zwei getrennte oder nicht als identisch belegte Verzeichnisse | Beide konkreten Entwurfsziele prüfen. Gibt es genau eine Datei, bleibt sie maßgeblich. Fehlen beide, gilt der kanonische Pfad. |
| Zwei Dateien für denselben Schlüssel | Konflikt anzeigen. Keine Auswahl nach Alter oder Inhalt, kein Überschreiben und kein Entfernen. |
| Unzulässiger Dateityp oder Zugriffsfehler | Fehler weitergeben. Keine Ausweichdatei anlegen. |

Die Auflösung bleibt auf der bestehenden seriellen Queue. Ein Leseauftrag
darf Verzeichnisentscheidungen für seine Schlüssel gemeinsam nutzen.
Es gibt keine Inventur und keinen dauerhaften Pfadcache. Die bestehende
Schema-, Schlüssel- und Versionsprüfung schützt die ermittelte Datei vor
Änderungen. Vorabprüfung und Mutation beziehen sich auf dieselbe URL.
Kein Umbenennen oder Zusammenführen historischer Ordner. Alle Regeln
zu Aktivierung, Entwurfsrevision, Checkpoints, Abgabe und Sync gelten fort.

## Serienabschluss ab TMC-CLUB-ALLTAG-PR 8/8

Dieser Abschnitt ergänzt die unveränderten PR-6/7-Lese-, Entwurfs- und
Fortsetzenregeln unten. Die Serie ist implementiert; native Abnahme ist getrennt
in `SERIES_ACCEPTANCE.md` ausgewiesen. Frühere Anschlusspläne beschreiben den
damaligen Stand. Keine neue Cloudspalte, persistierte Durchlaufwarteschlange,
Migration oder Schemaaktion in Development/Production entsteht durch PR 8.

### Auswahl und Fensterbesitz

Die Shell besitzt genau einen `MovieRatingContinuationModel` pro Fenster.
Er leiht dieselben Movie-/Userstores, den bestehenden persönlichen Homekontext
und denselben `AppRatingHandoffCoordinator`. Sein flüchtiger Run enthält UUID,
vollständigen ursprünglichen ClubHomeContext inklusive MovieRatingWriteContext
mit activationID und persönlicher Aktivierung, ursprüngliche Reviewer-ID über
diesen Kontext, Usergruppenaktivierung, aktuelle Request-/Film-ID und endliche
übrige Film-IDs. Es gibt keinen neuen Domain-, Entwurfs- oder Syncbesitzer.

**Alle fehlenden Bewertungen** bleibt der bisherige Filtereinstieg nach Gesehen.
Daneben startet **Fehlende nacheinander bewerten** eine Momentaufnahme. Im Editor
kann **Speichern & weiter** denselben Durchlauf beginnen. Dessen geöffneter
erster Film darf bereits einen Beitrag haben; alle Folgefilme müssen eindeutig
fehlende eigene Beiträge in der aktuellen Gesehen-Sammlung sein. Backlog,
fremde Gruppenfelder und mehrdeutige Zuordnungen werden nicht aufgenommen.
Textbeiträge zählen weiterhin als Beiträge. Der bestehende OwnMovieRatingResolver
und persönliche Kontext bestimmen den Beitragsstatus; lokale Entwürfe zählen
nicht als Abgabe und werden ausschließlich vom vorhandenen Editor geladen.

Die Anfangsordnung benutzt unmittelbar dieselbe `missingRatingOrder` wie Home:
bekannte Sichtung absteigend, unbekannte danach, Titelvergleich ohne Groß-/Klein-
und Akzentunterscheidung mit en_US_POSIX, schließlich UUID aufsteigend.
Später hinzugefügte Filme werden nicht angehängt. Direkt vor jeder Präsentation
nach dem tatsächlichen Sheetende werden alle übrigen IDs aus dem aktuellen
Store neu geprüft. Entfernte, anderweitig bewertete, fremde und Backlogziele
werden endgültig übersprungen. Eine verbrauchte ID wird nie wieder eingesetzt.
Der Restzähler liest nur diese noch passenden IDs aus dem Speicher.

### Submission und Abschlussbeleg

**Bewertung speichern** bleibt separat und schließt den Editor nicht.
Beide Aktionen verwenden genau denselben `submit`-Pfad mit `beginSubmission`,
`MovieStore.upsertRating` und `completeSubmission`. `.saved` und
`.savedPendingSync` sind lokal angenommen; ein Cloud-ACK ist keine Voraussetzung
für das bewusste Weitergehen. Nil, leere neue Formulare, lokale Fehler,
notAllowed und ungelöste Konflikte erteilen keine Weiterberechtigung.

`MovieRatingFlowSaveReceipt` ergänzt den bestehenden Submissionvertrag um
Session-ID, Saveoperation-ID, ursprüngliche Profilrevision/Usergruppenaktivierung
und die Eingaberevision. Die vollständige RatingDraftSubmission trägt weiterhin
Originalkontext, Reviewer, Film, Editoraktivierung, Entwurfslinie und Draftrevision.
`RatingDraftEditor.hasCompleted` verlangt die tatsächlich erfolgreich bereinigte
ursprüngliche Submission, unveränderte Eingaberevision, aktuelle Editoraktivierung,
passenden Kontext, Bearbeitbarkeit, keinen verbleibenden Entwurf und keinen Fehler.
Die erwartete erfolgreiche Entfernung darf draftRevision auf nil setzen, ohne
eine neue Eingabe vorzutäuschen. Eine eigene flüchtige inputRevision verändert
sich bei Benutzeränderung, Konfliktwahl, Verwerfen oder Aktivierung, nicht durch
erfolgreiches Save-Cleanup. Zurücktippen auf denselben Wert bleibt eine neue Revision.

Vor dem Handoff und nochmals nach seinem letzten asynchronen Checkpoint werden
Sitzung, Film, Reviewer, komplette Aktivierung, Saveoperation, Profilrevision,
Usergruppenaktivierung, aktueller gespeicherter Beitragsinhalt und Editorzustand
geprüft. Eine neuere Eingabe bleibt erhalten und verlangt ausdrücklich einen
erneuten Save. Cleanupfehler werden als solche angezeigt; die lokal angenommene
Bewertung wird nicht zurückgenommen. Der nicht bereinigte Entwurf erhält keine
Abschlussquittung. Die bestehende Konfliktwahl bleibt bei einem späteren
abweichenden Baselinestand erforderlich; es gibt keine automatische Wahl.

### Eine Navigationsgrenze und tatsächliches Dismissal

Die unveränderliche MovieRatingFlowRequest wird nie umfunktioniert. Erst am Ende
des vorhandenen Checkpoint-/Dismissprotokolls entsteht eine neue Request mit neuer
UUID und Run-ID. Alle beteiligten Sheetbesitzer (Shell, Contentrouter, Filmdetail)
melden `didDismiss` aus ihrem tatsächlichen `onDismiss`. Das onDisappear des Hosts
sichert weiterhin den Entwurf und entwertet seine sichtbare Session, öffnet aber
allein keinen Folgehost. Niemals zwei Ratingeditoren oder verschachtelte Sheets.

Der vorhandene AppRatingHandoffCoordinator erhält dafür eine Navigationsrevision
und eine optionale finale Zulassungsprüfung nach erfolgreichem Checkpoint vor
Dismissal. Ein neuer globaler Auftrag ersetzt diese Prüfung zusammen mit seiner
Operation und Cancellation. Alle alten Retry-/Fehler-/Cancelregeln bleiben gültig.
Eine abgewiesene Weiterprüfung lässt den aktuellen Editor offen, erhält den
endlichen Run und meldet den erforderlichen erneuten Save. Root-Sheet-Handoffs
prüfen zusätzlich nach dem tatsächlichen Ende noch Run, Originalkontext und
neueste Navigationsrevision. Ein neuerer Push, Tabauftrag oder Shellbefehl
entwertet den alten Run synchron; er kann später kein zweites Ziel öffnen.

Profil-/Mitglieds-/Gruppenwechsel, ursprüngliche Usergruppenaktivierung sowie
Movieactivation und persönliche Homeaktivierung begrenzen jeden Auftrag.
A → B → A, gleiche Namen oder lokale/namentliche default-Gruppen reaktivieren
keine Rechte. Die Session beobachtet Profil-/Mitgliederwechsel zusätzlich synchron
für die Veröffentlichung von Savefeedback. Doppeltaps teilen keinen zweiten Save;
die bereits belegte Operation wird abgewiesen. Andere Fenster besitzen eigene
Runs; appweite Kontext-/Pushaktionen verwenden dieselbe bestehende Registry und
warten auf alle beteiligten Checkpoints und tatsächlichen Sheetabschlüsse.

Beim letzten passenden Film heißt die Aktion **Speichern & abschließen** und
verwendet denselben Closepfad. Ein ausdrücklicher Erfolgsdialog bestätigt, dass
keine weiteren eigenen Bewertungen fehlen. Sind inzwischen neue Filme hinzugekommen,
erklärt der Dialog den beendeten Durchlauf und die separat offenen Aufgaben.
Kein Timer schließt Erfolg oder Fehler. Die Savebar bleibt in der Keyboard-Safe-Area,
verwendet natürliche Höhen und mindestens 44 Punkte hohe Aktionen und stapelt bei
schmalem Angebot oder Accessibility-Schrift beide Buttons. Bestehende DisplaySettings,
Tints, Savehaptik und Reduce-Motion-Regeln bleiben erhalten; keine neue Animation.
Gruppe und vollständige Rezensionen behalten ihren bestehenden Navigationsstack.

### Abnahme PR 8

Neue Tests unter `filmfreaksTests/MovieDetail/Continuation` besitzen jeweils eigene
DataSafetyResources, injizierte Persistenz/Defaults und ausschließlich lokale
Ratingtransporte/-reader, Dateigrenzen, Uhren und kontrollierte Gates. Sie prüfen
drei Filme, lokalen Textentwurf, Textabgabe, beide lokalen Erfolgswerte, lokale und
Cleanupfehler, Konfliktwahl, neue/identisch erneuerte Eingaberevisionen, finalen
Checkpoint, Doppeltap, spätes Ergebnis, entfernte/geänderte Ziele, Profil-/Gruppen-
rundläufe, Push während Save, supersedierte Navigation und zwei Fenster.
Neue UI-Tests ergänzen Filter/normalen Save gegenüber Durchlauf, letzte Bewertung,
Tastatur, schmale Breite, große Schrift und die erhaltene Gruppenbereichsnavigation.
Alle vorherigen Testdateien und Assertions bleiben bytegleich. Grammatik-,
Integritäts- und Installerprüfungen ersetzen keinen nativen Testlauf;
ausgeführte und lokal offene Prüfungen stehen im Lieferpaket und SERIES_ACCEPTANCE.

Verbindlich ab TMC-CLUB-ALLTAG-PR 6/8. Die bestehenden Entwurfs-, Speicher-,
Baseline-, Checkpoint-, Rating-Sync-, ACK-, Handoff- und Kontextverträge gelten
weiter. PR 6 liefert die Leseschnittstelle und ihre Besitzeranbindung. PR 7 ergänzt
die nachfolgende Home-/Listenprojektion und die eigene Fortsetzen-Absicht.

## Home- und Listenprojektion ab PR 7/8

Die Shell besitzt weiterhin genau ein `RatingDraftCatalogModel` pro Fenster und
reicht denselben aufgelösten Draft-Store an jeden Ratinghost weiter. Eine optionale
`ClubRatingDraftSource` verbindet ihre vorhandenen Besitzer mit dem Dashboard.
Der darin eingebettete Beobachter verwendet ausschließlich diese geliehenen
Instanzen. Eigenständig gehostete Dashboards ohne Quelle behalten die bisherige
Bewertungsprojektion; sie konstruieren keinen Ersatzstore. Die reine Berechnung
von `ClubHomeSnapshotBuilder` und ihre Eingaben bleiben unverändert und ohne I/O.

`ClubRatingDraftPresentation` verknüpft nur aktuelle Metadaten des Katalogs mit den
aktuellen Gesehen-Filmen und dem vollständigen Homekontext. Scope, Gruppe,
Reviewer-ID und vollständiger Schreibkontext müssen zusammenpassen. Ohne gültiges
Profil gilt der bestehende Auswahlhinweis; ein nicht verfügbarer Katalog ist kein
leerer Erfolg. Bestätigt null Entwürfe blendet den zusätzlichen Homeblock aus.

Unter **Bewertung fortsetzen** stehen höchstens drei tatsächlich fortsetzbare
Einträge: `updatedAt` absteigend, bei Gleichstand Film-UUID aufsteigend. Kleine
Poster, vollständige Filmtitel, absolute lokale Änderungszeitpunkte und eine
ausdrückliche mindestens 44 Punkte hohe Fortsetzen-Aktion haben natürliche Höhen.
Rezensionstext, Kriterien und Fazit erscheinen nicht in dieser Vorschau.
Eine vorhandene gespeicherte Bewertung erhält die Kennzeichnung **Angefangene
Änderung**. Der Beitragsstatus kommt weiterhin aus dem vorhandenen persönlichen
Kontext und `OwnMovieRatingResolver`, einschließlich reiner Textbeiträge.

Fehlende Beiträge behalten ihre unveränderte vollständige Anzahl und ihren
unveränderten Gesehen-Filterzugang. Nur die kleine offene Aufgaben-Vorschau lässt
Filme mit fortsetzbarem Entwurf aus und füllt aus den verbleibenden fehlenden IDs
auf. Alle fortsetzbaren Entwürfe werden dafür berücksichtigt, auch jenseits der
drei sichtbaren. Eine Erläuterung nennt die darin enthaltenen Entwürfe und erklärt,
dass erst Abgabe als Bewertung zählt. Beschädigte Dateien ohne lesbaren Entwurf
erfüllen keinen Beitrag und unterdrücken keine reguläre offene Aufgabe.

Bei mehr als drei lesbaren Einträgen führt **Alle Entwürfe** zu
`AppClubDestination.ratingDrafts` im vorhandenen Clubstack. Auch mehr als drei
Problem-/Ladezeilen behalten so einen vollständigen Zugang. Die Liste verwendet
denselben Katalog und dieselbe Quelle und bleibt unter dem vorhandenen Ratingsheet
erhalten. Es gibt keinen zusätzlichen Modalhost oder Domainstore. Einzelne Fehler
werden mit Film und Ursache sowie als Teilfehler erklärt; andere lesbare Entwürfe
bleiben bedienbar. Ausdrückliches Lesewiederholen prüft den Originalkontext und
den aktuellen Katalog und verwendet dessen vorhandenen Retry nur für Lesefehler.
Schreib-/Löschfehler verbleiben beim bisherigen Editor-/Checkpointbesitzer.

Staging, Abgabe, erfolgreiche Entfernung und Verwerfen aktualisieren ausschließlich
über `catalogChanges` und die bisherigen Home-Storebeobachter. Bekannte Werte und
Abwesenheiten bleiben im vorhandenen Cache. Darstellung, Größen-/Schriftänderung,
Tabwechsel und jede einzelne Eingabe verursachen keine neuen Dateiscans. Die
neue Übersicht besitzt weder Timer, Zeilentasks noch eine Refreshkaskade.
Filmabendkarte, Aktivitäten und Jahresfortschritt behalten ihre bisherigen Plätze,
Modelle und Quellen. Ein nach PR 5 neu gesehener Film bleibt ohne abgegebenen
Beitrag eine fehlende Bewertung; ein lokaler Entwurf erfüllt ihn nicht.

## Eigene Fortsetzen-Absicht und Handoffs ab PR 7/8

`ClubHomeAction.resumeRating(ClubRatingDraftSelection)` ist von `.ownRating`
getrennt. Die unveränderte missing-only-Zulassung von `.ownRating` gilt weiter.
Eine Selection enthält vollständigen ursprünglichen `ClubHomeContext`, den
ursprünglichen Katalogscope samt Movie-/Profil-/Useraktivierungen, Request-ID,
beobachtete Storemetadatenrevision sowie Draft-ID, Draftrevision und Änderungszeit.
Sie enthält keine editierbaren Werte und ist keine dauerhafte Schreibvollmacht.

Beim Tap, nach dem bisherigen Ratingcheckpoint und nach tatsächlichem Ende des
Root-Sheets wird frisch aufgelöst. Homekontext, ausgewähltes tatsächliches
Mitglied, ursprünglicher vollständiger `MovieRatingWriteContext` einschließlich
`activationID`, Katalogscope und Requestgeneration müssen unverändert sein.
Der Film muss weiterhin in Gesehen und im erlaubten Scope liegen. Der neueste
Katalog muss für genau diesen Schlüssel dieselbe Draft-ID, Revision und Zeit
bestätigen. Ältere Katalogrevisionen sind ungültig. Neuere Metadaten eines anderen
Schlüssels oder die Bereinigung eines Speicherfehlers erteilen keine neuen Rechte,
entwerten aber auch nicht eine weiterhin identische Zielrevision. Alle Quell- und
Profilrundläufe entwerten weiterhin die ursprüngliche Requestgeneration synchron.

Entfernte/geänderte Entwürfe, Filme oder Profile erzeugen eine verständliche
Verfügbarkeitsmeldung und eine aktuelle Übersicht. Sie erzwingen weder eine alte
Editorfassung noch einen leeren neuen Entwurf. Der bestehende Shellhandoff bleibt
zuständig: Ein fehlgeschlagener Checkpoint lässt Editor und wartende Navigation
bis ausdrücklichem Retry oder Abbruch bestehen. Ein späterer Retry prüft erneut
die ursprünglichen Zielrechte; bloßes Verschwinden ersetzt keinen Checkpoint.
Die vorhandenen fensterübergreifenden Kontextcheckpoints bleiben unverändert.

Das Ergebnis öffnet ausschließlich `MovieRatingFlowHost` mit einer UUID und der
Metadatenabsicht. Eine kurzlebige injizierte Zulassungsprüfung schützt zusätzlich
die Zeit zwischen Shellauflösung, Hostkonstruktion und dem asynchronen Laden des
vorhandenen Editors. Sie prüft vor und nach diesem Await die Originalrechte und
nachher die tatsächlich geladene Entwurfsrevision. Eine Fortsetzen-Request ohne
diese Zulassung scheitert geschlossen. Bei Ablehnung zeigt der Host einen
verständlichen Zustand ohne alte Entwurfsaktionen. Es wird nichts automatisch
gespeichert, übernommen, verworfen oder als Konflikt entschieden.

Nach erfolgreicher ursprünglicher Zulassung gelten wieder die bestehenden
Editor-/Memberselectionverträge. Eigene neue Eingaben dürfen neue Revisionen
erzeugen. Eine ausdrücklich im Editor gewählte Person durchläuft weiterhin den
vorhandenen Checkpoint. Aktuelle Baseline, Legacyzuordnung, Konfliktwahl,
Submissiontoken und Compare-and-remove bleiben vollständig beim bisherigen
Editor und seinen unveränderten Schreibdiensten. Die Homefläche kopiert keine
Entwurfsinhalte in einen zweiten Editor.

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

## Historischer Anschluss an PR 8/8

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
UI-/VoiceOverabnahme der Fortsetzungsfläche wird ab PR 7 zusätzlich verlangt.

PR 7 ergänzt isolierte Projektions-, Aktions-, Session-, Handoff-, Neustart-,
Lesewiederverwendungs- und Layouttests unter `filmfreaksTests/ClubHome/Drafts`.
Die explizite bestehende Shell-UI-Fixture erhält nur mit `-club-rating-drafts`
lokale Anfangsentwürfe und eine beschädigte Datei. Sie besitzt eigene
`DataSafetyResources`, deren zusätzlicher DEBUG-Initialisierer ausschließlich die
bereits verifizierte Shell-UI-Sitzung mit deren isoliertem Pfad und Defaults zulässt.
Eine Sitzungsmarkierung verhindert erneutes Seeding nach Abgabe/Verwerfen und
ermöglicht echte Neustartabnahme. Gewöhnliche Starts bleiben unverändert.
Die neuen UI-Tests prüfen echte Vorschau/Listenziele, Inhalt, Konfliktwahl, Abgabe,
Verwerfen, gewöhnliches Staging, große Schrift, entfernte Ziele, Profil-/Gruppen-
rundläufe und die Navigation aus einem Editor mit fehlgeschlagenem Checkpoint.
Alle bisherigen Unit-/UI-Testdateien und Assertions bleiben bytegleich.

PR 7 benötigt keine CloudKit-Felder, Migration oder Schritte in Development bzw.
Production. Die unveränderten Voraussetzungen des Filmabendabschlusses aus PR 3/5
gelten unabhängig davon weiter. PR 8 wird erst mit dem danach aktuellen Projekt
beauftragt; dessen fachlicher Umfang wird hier nicht vorweggenommen.

Tatsächlich ausgeführte Grammatik-, Quellintegritäts- und Installerprüfungen stehen
im Lieferpaket. Ohne Apple-Toolchain bleiben Debug/Release, gezielte native Tests,
vollständige Unit-/UI-Suite und Geräte-/Performanceabnahme lokal offen. Ein grüner
nativer Testlauf oder ein Messgewinn wird nicht behauptet.
