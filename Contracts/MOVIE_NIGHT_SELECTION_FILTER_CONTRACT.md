# Lokale Filmauswahlfilter – TMC-PLANUNG-PR 10–12/12

## PR 12/12 – produktiver Streamingfilter

Diese Ergänzung schließt die frühere PR-12-Anschlussplanung ab. Die darunter
stehenden PR-10/11-Aussagen zur damals fehlenden sichtbaren Streamingauswahl
beschreiben ihren historischen Umfang. Die bisherigen Genre-/Laufzeit-,
Auswahl-, Runtime-, Aktivierungs- und Domainverträge gelten weiter.

### Kriterien und persönliche Vorauswahl

Streaming ist ausdrücklich ein-/ausschaltbar. Ausgeschaltet schränkt es keinen
zulässigen Pool ein. Bewusst aktiviert werden eine gültige ausdrücklich gewählte
Region, mindestens ein positiver Anbieter und mindestens eine Angebotsart
benötigt. Eine leere oder ungültige aktive Auswahl zeigt einen Validierungshinweis
und autorisiert keinen ungefilterten Pool, auch bei Ungeprüfte einbeziehen.
Regionen werden nicht aus fehlenden Filmangeboten nach US oder DE ersetzt.

Ausgewählte Anbieter gelten ODER und ausgewählte Angebotsarten ebenfalls ODER.
Ein Film passt zur Streamingdimension, wenn mindestens ein ausgewählter Anbieter
in mindestens einer ausgewählten Art vorkommt. Streaming, Genre und inklusive
maximale Laufzeit gelten gemeinsam UND. Standardarten beim Aktivieren sind
flatrate (Abo), free (kostenlos) und ads (mit Werbung). rent (Leihen) und buy
(Kaufen) benötigen eine ausdrückliche Auswahl und sind entsprechend beschriftet.

WatchProvidersRegionSettings, WatchProviderPreferencesStore und der vorhandene
WatchProviderCatalogRepository bleiben die Quellen. Persönliche Geräteanbieter
werden ausschließlich durch eine sichtbare ausdrückliche Aktion übernommen.
Der Planungsfilter schreibt weder Anbieter- noch Regionseinstellungen zurück.
Es gibt keinen zweiten Präferenzstore, keinen persönlichen Cloudsync und keine
Behauptung, diese Auswahl entspreche Abos der ganzen Gruppe.

### Filmangebote, Region und Frische

Der Anbieterkatalog ist nur die Auswahlhilfe und belegt kein Filmangebot.
Definitive Treffer und Nichttreffer benötigen frische erfolgreich bestätigte
Providerfakten der exakt gewählten Region. Die tatsächliche Angebotsmenge,
Angebotsart, Region und Cachezeit bilden die Entscheidung. Ein frischer
erfolgreicher leerer Bestand ist passt nicht. Ein Angebot in AT ist kein
Nachweis für DE. Fehlende TMDb-ID, falsche Region, Fehler und Legacy-negative
Einträge ohne bestätigte Erfolgsherkunft bleiben unbekannt.

Stale positive und negative Daten werden höchstens als zuletzt bekannt mit
Land und gespeichertem Stand erklärt; sie begründen keinen aktuellen Treffer.
Die Frische richtet sich nach der vorhandenen Providerpolicy und wird bei der
nächsten ausdrücklichen Pool-/Ergebnisprüfung erneut gegen die aktuelle Uhr
bewertet. Eine während der offenen Wahl überschrittene Grenze bleibt nicht
durch eine früher berechnete fresh-Markierung gültig. Es gibt kein sekündliches
Frischepolling. Bestehende offizielle TMDb-/JustWatch-Hinweise und tatsächliche
Quellenlinks bleiben erhalten; keine erfundenen direkten Anbieterlinks.

### Begrenzte Arbeit und Verbraucherrechte

Vorhandene Cacheangebote werden zuerst gelesen. Ungeprüfte Filme bleiben separat
zähl-/prüfbar. Anbieterwahl, Region, Öffnen und Darstellung starten keinen
Abruf des ganzen Backlogs. Die ausdrückliche PR-11-Aktion begrenzt jeden Batch
weiter auf zwanzig unterschiedliche zulässige Film-IDs und den gemeinsamen
Planungsnetzverkehr auf drei tatsächlich laufende Requests. Kataloganfragen
werden ebenfalls begrenzt und dedupliziert, ohne je Filmzeile zu starten.
Katalogfehler, keine Treffer, ungeprüft und fehlgeschlagene/offline Prüfung
werden nicht zu derselben erfolgreichen leeren Datenmenge zusammengefasst.

Jede verzögerte Veröffentlichung bindet vollständige Originalaktivierung,
aktuelles Mitglied, Quellen-/Filterrevision, Region und Verbrauchergeneration.
Nach Awaits werden diese Grenzen erneut geprüft. A → B → A und DE → AT → DE
erneuern keine alten Rechte. Ein alter DE-Request darf im öffentlichen Cache
nützlich bleiben, aber keine aktuelle AT-Wahl oder neue DE-Generation ersetzen.
Keine neue Domainrefreshkaskade, Pollingschleife oder Providerqueue entsteht.

### Auswahl und Roulette

Alle PR-10-Planungspicker und klassisches Roulette verwenden dieselbe Semantik,
eine knappe Zusammenfassung, Treffer/ungeprüft und Reset. Ausführliche Anbieterwahl
liegt im Filterdialog. Bewusst gewählte inzwischen ausgeblendete Movie-UUIDs
bleiben erhalten und transparent prüfbar; Filter löschen keine Zusammenstellung.

Der konkrete aktuell zulässige Pool wird beim Spinstart festgehalten. Vor einer
ausdrücklichen Ergebnisübernahme müssen Pool, Filter, Region, Frische und
ursprüngliche Zulässigkeit dieselbe Entscheidung noch tragen. Andernfalls ist
erneute Prüfung nötig. Es gibt keinen stillen Neustart und bei null Treffern
keinen ungefilterten Ersatzpool. Das PR-09-Gleichstandsroulette bleibt an seine
veröffentlichte Siegermenge gebunden; spätere persönliche Filter verändern sie
ebenso wenig wie veröffentlichte Kandidaten oder Favoriten.

### Serienabschluss und Schema

PR 01–12 sind im Quellstand integriert. PR 12 ergänzt keine persistierten
Domainfelder, Snapshot-/Journal-/Payloadversionen, CloudKit-Typen, Felder,
Queryindizes, Parents oder Rechte. In Development und Production sind keine
neuen Schemaaktionen erforderlich. Die bestehenden PR-01–11-/Abschluss-
Voraussetzungen gelten unverändert. Alle aktiv planenden Geräte aktualisieren;
Quellrollback migriert keine Appdaten zurück und löscht keinen Cache.

Gezielte isolierte Tests ergänzen Landtrennung, OR/AND, Abo gegenüber rent/buy,
frische positive/leere Ergebnisse, stale/Legacy-negative/Fehler/fehlende ID,
leere aktive Wahl, persönliche Kopie ohne Präferenzwrite, Cachehit ohne Netz,
Batchgrenzen, Regions-/Kontextrennen und veraltete Gewinner. Tatsächlich
ausgeführte Checks stehen in VALIDATION.md des Lieferpakets. Native vollständige
Regression, kleines iPhone/iPad, große Schrift, VoiceOver, Hell/Dunkel, Reduce
Motion und Development-/Production-/Mehrgeräteabnahme bleiben bis zur tatsächlichen
Ausführung offen. Der durchgehende Serienweg steht in SERIES_ACCEPTANCE.md und
PR_NOTES/TMC_PLANUNG_PR12.md.

## Umfang und Besitzer

Genre und maximale Laufzeit grenzen ausschließlich die lokale Kandidatenauswahl
einer Planungssitzung ein. Klassisches Roulette, Backlog-/Presetpicker für neue
Filmabstimmungen, gespeicherte Roulette-Auswahlen sowie Vorschlagen/Bearbeiten
verwenden dieselbe reine Auswertung und denselben nativen Filterdialog.
Die kleine Vorschlagsvorschau öffnet über Filme filtern die vollständige Auswahl.
Der tatsächliche Abschluss-/Gesehen-Filmpicker bleibt unverändert.

MovieStore und MovieNightStore bleiben die bestehenden Domainbesitzer. Der
Filter besitzt kleine unveränderliche Fakten nach Movie-UUID, flüchtige
Filterwerte und einen nur lesenden Cacheadapter. Er enthält keine zweite
Filmdatenablage, persistierten Filterdefaults, Polloptionen oder Stimmendaten.
Fünf Haupttabs, Rating-/Entwurfs-/Checkpoint-/Push-/Mehrfensterhandoffs und der
zentrale Domainrefresh bleiben erhalten. Filtern startet keinen Domainrefresh.

## Verbindliche Wahrheit

- Mehrere ausgewählte Genres werden mit ODER verbunden. Genre und maximale
  Laufzeit werden mit UND verbunden. Das Laufzeitmaximum ist inklusiv:
  120 besteht bis 120, 121 besteht es nicht.
- nil oder Laufzeit kleiner/gleich null ist unbekannt. Movie hat weiterhin
  kein runtime-Feld. Positive Laufzeiten stammen ausschließlich aus bereits
  vorhandenem TMDbMovieDetails-Cache; keine Movie-/Cloudmigration.
- Ohne aktives Kriterium sind alle zuvor zulässigen Kandidaten passend.
  Fehlende Metadaten erzeugen dann keine zusätzliche Ausschlussregel.
- Pro aktivem Kriterium entsteht passend, passt nicht oder noch nicht prüfbar
  mit konkretem Grund. Ein bekannt verletztes Kriterium bestimmt passt nicht,
  auch wenn ein anderes unbekannt ist. Alle Kriterien erfüllt ergibt passend;
  andernfalls bleibt der Kandidat noch nicht prüfbar.
- Standardmäßig enthält der Trefferpool nur bestätigte passende Kandidaten.
  Ungeprüfte haben eine eigene Anzahl und zugängliche Liste mit Gründen.
  Nur Ungeprüfte einbeziehen nimmt sie ausdrücklich in den Pool auf.
  Dieser Zustand wird in der Zusammenfassung benannt. Keine passenden Filme
  und Noch nicht genug Daten bleiben verschieden. Zurücksetzen bleibt direkt
  erreichbar; bei null Treffern kein Spin und kein ungefilterter Ersatzpool.

## PR 11/12 – ausdrückliche begrenzte Nachprüfung

Die PR-10-Regeln zu Genrezuordnung, dreiwertiger Bewertung, nil/0-Laufzeit,
explizitem Einbeziehen ungeprüfter Filme und lokalen Auswahlrechten gelten
weiter. Die nachfolgenden PR-10-Aussagen zu ausschließlich movieDetails und
fehlendem Netzanschluss beschreiben den Vorgänger; PR 11 erweitert genau diese
Lesegrenze um den folgenden ausdrücklichen Auftrag.

### Start, Priorität und Ende

Fehlende Daten prüfen startet nur durch eine Benutzeraktion. Ein Batch enthält
höchstens zwanzig unterschiedliche positive TMDb-IDs aus dem aktuell zulässigen
Quellpool unter aktueller Suche und aktiven Kriterien. Die Reihenfolge ist
deterministisch; doppelte Movie-UUIDs derselben TMDb-ID verursachen keinen
zusätzlichen Abruf. Bereits frisch geprüfte Fakten werden wiederverwendet.
Fehlende TMDb-IDs und unzulässige historische Presetreferenzen erzeugen keinen
Request. Die Oberfläche erklärt, dass die Prüfung den aktuellen Such-/Quellpool
verwendet. Nach dem endlichen Batch stoppt die Arbeit. Weitere 20 prüfen braucht
eine neue bewusste Aktion; es gibt weder Folgeseiten noch Hintergrundauffüllung.

Öffnen, Scrollen, Zeilen-onAppear, Suche, Filteränderung, erneutes Rendern und
Layoutwechsel starten keine Netzwerkprüfung. Die lokale Cacheprojektion bleibt
sofort verwendbar. Nur aktive benötigte Genre-/Laufzeitdimensionen werden
geprüft. Providerarbeit verlangt einen ausdrücklichen Regionsauftrag über die
PR-12-API; PR 11 zeigt keine Streamingfilterauswahl.

### Prozessbudget und geteilte Arbeit

Die Liveumgebung hält einen gemeinsamen injizierbaren Planungsdienst.
Sein Requestbesitzer dedupliziert laufende Fakten nach Film-ID und Provider
nach Film-ID plus normalisierter Region. Insgesamt laufen in dieser neuen
Planungsanreicherung höchstens drei tatsächliche Netzwerkrequests gleichzeitig,
auch über Fenster/Verbraucher und beide Endpunkte hinweg. Ein Permit wird erst
nach dem tatsächlichen Transportende freigegeben; ein nicht kooperativ
abgebrochener Transport belegt es weiterhin. Cachehits belegen kein Permit.
Begrenzte Worker erzeugen keine Taskgruppe für den gesamten Backlog.
Diese Grenze gilt nicht für bisherige fremde Detail-/Discoveryrequests.

Verbraucher haben eigene Abbruchrechte. Nur der letzte Verbraucher darf einen
geteilten Transport abbrechen. Quellen-/Such-/Filterwechsel, Gruppen-/Profil-
oder Mitgliedswechsel und Schließen stoppen unbegonnene Arbeit. Alte Antworten
können gruppenunabhängig im Metadatencache nützlich sein; Veröffentlichung in
die konkrete Auswahl verlangt weiterhin Originalaktivierung, aktuelle
Sitzungs-/Quellenrevision und gültigen Verbraucher. A → B → A belebt keine
alten Rechte. Die bestehende Account-/Routingentwertung bleibt wirksam.
Während Nachladen ist kein Spinstart zulässig; während eines Spins startet
kein Nachladen. Tatsächliche spätere Pooländerungen entwerten alte Gewinner
weiter über die PR-10-Poolrevision.

### Facts-Endpunkt und Cache

Genre-/Laufzeitfakten verwenden GET /3/movie/{id} mit Sprache und API-Key,
ohne append_to_response. Keine Credits, Keywords, Videos, Images, Release Dates,
External IDs, Empfehlungen oder Collections werden angefordert. Weder
detailPage noch quickAdd wird als vermeintlich schmaler Transport verwendet.
Vorhandene frische vollständige Detailfakten erfüllen den Auftrag ohne Netz.
Frische schmale Antworten mit weiterhin unbekannten Werten sind erfolgreich
geprüft, aber kein Beweis passender Filterdaten; sie werden nicht endlos neu
angefragt. Ältere Fakten sind nur nach ausdrücklichem Start zu revalidieren.

Der vorhandene TMDbMetadataCacheFileStore erhält namespace planningFacts mit
movieID, eigener Nutzlast Schema 1 (schemaVersion, movieID, genreIDs,
runtimeMinutes). Die äußere v1-Schlüsselform bleibt erhalten. Frische entspricht
movieDetails: dreißig Tage frisch, bis neunzig Tage älter aber brauchbar, danach
kein Filterbeweis. Full-Details und schmale Fakten überschreiben einander nicht.
Frische Einträge haben Vorrang vor älteren/abgelaufenen. Bei gleicher brauchbarer
Frische bleibt eine vorhandene positive Laufzeit erhalten, danach ein
vorhandener Genresatz, ansonsten entscheidet der neuere Speicherzeitpunkt.
Alle Werte und der angezeigte Zeitpunkt stammen dabei aus genau einem echten
Eintrag; es entsteht kein erfundener gemeinsamer Erhebungszeitpunkt. Filmmodell,
Movie.runtime und Domain-Snapshot/-Journalversionen ändern sich nicht.

Strikte Reads unterscheiden fehlend, fehlerhaft, unbekannte Version und
Frische; sie löschen/reparieren keine beschädigten Dateien. Ein unbekannter
Facts-Payload wird nicht durch einen neuen Write ersetzt. Neue schmale Writes
werden atomar geschrieben und exakt zurückgelesen; ein nicht bestätigter
Write liefert einen Speicherfehler und keinen haltbaren Erfolgsnachweis.
Diskarbeit bleibt im Cacheactor außerhalb von MainActor. Tests/Previews
injizieren isolierte Ressourcen, Transport, Uhr und Requestbudget; Livezugriff
benutzt weiterhin die Runtimegrenze.

### Providerherkunft und PR-12-API

Der vorhandene watchProviders-Schlüssel bleibt regionsgebunden. Der optionale
Umschlagwert providerResult = successful-response-v1 belegt einen tatsächlichen
erfolgreichen Abruf. Alte Umschläge ohne dieses Feld bleiben lesbar. Alte
isNegative-Einträge ohne diese Herkunft liefern für die neue Filterentscheidung
unknown; sie sind kein bestätigtes Nichtangebot. Alte positive Antworten können
verwendet werden. Fehler, fehlender API-Key, Cancellation und Decodierprobleme
schreiben keinen negativen Eintrag und zerstören keinen brauchbaren positiven
Cache. Ein Länderobjekt mit ausschließlich leeren Angebotslisten gilt ebenfalls
als erfolgreich ohne Angebote; ein Link allein belegt kein Angebot.

cachedPlanningProviders liefert MoviePlanningProvidersResult mit country,
outcome (offers/noOffers/unknown), status und cachedAt. isConfirmedFresh ist
nur für frischen erfolgreichen Herkunftsstand wahr. planningProviders nimmt
Film-ID, ausdrücklich normalisierte Region, injizierte Uhr und Transport.
Nur frische bestätigte Ergebnisse erfüllen die Prüfung ohne Netz. PR 12 muss
stale/unknown/failed als ungeprüft behandeln und seine konkrete Angebotsart und
Providerentscheidung selbst aus country projizieren. Region gehört auch zum
geteilten Requestschlüssel; DE → US → DE entwertet alte Verbraucherrechte.
Die bisherigen Detail-/QuickAdd-Aufrufer behalten ihre optionalen Read-APIs.

### Fehler, Wiederholung und Abnahme

Der Fortschritt nennt erledigte Filme und den endlichen Batchumfang. Kleine
gebündelte Wertupdates halten Teilerfolge verwendbar; ein Fehler wird nicht zu
einer erfolgreichen leeren Ersatzantwort. Offline, fehlender API-Key, HTTP 429,
sonstige Transport-/Decodierfehler, Speicherfehler und Abbruch bleiben
unterscheidbar. Kein automatischer Retry. Eine ausdrückliche begrenzte
Wiederholung gilt einmal je fehlgeschlagener ID und aktueller Sitzung;
retryAfter ist frühester neuer
Versuch, kein Anlass für einen Hintergrundtimer oder endlosen Spinner.
Ein ausdrücklicher Abbruch derselben Sitzung übernimmt noch die tatsächlich
abgeschlossenen, bestätigten Ergebnisse aus dem finalen endlichen Snapshot,
auch wenn die nächste Dreier-Fortschrittsgruppe noch nicht erreicht war.
Unbegonnene IDs werden für eine spätere bewusste Aktion freigegeben.
Scope-/Spin-/Schließentwertung dagegen entzieht Veröffentlichung sofort.

Isolierte angehaltene Fake-Transporte prüfen Dreierlimit, zwanzig verschiedene
IDs, keine Folgerunde, Mehrfenster-Deduplizierung, Einzelverbraucherabbruch,
beide Endpunkte unter einem Budget, Cachehits, stale Revalidation, bestätigte
leere und fehlgeschlagene Providerantworten, Legacy-negative Herkunft,
429/Retrygrenze, fehlenden Key, Teilerfolge und veraltete Sitzungsantworten.
Endpunktzähler schließen Detail-/Credits-/Empfehlungs-/Collectionabrufe aus.
Vorhandene Detail-, QuickAdd-, Discovery- und Domainregressionen bleiben
erhalten. Tatsächlich ausgeführte Checks stehen im Lieferpaket VALIDATION.md.

Es gibt keine neuen CloudKit-Recordtypen, Felder, Queryindizes, Parents oder
Routing-/Rechteänderungen. In Development und Production sind für PR 11 keine
Schemaaktionen erforderlich. Ältere Appversionen ignorieren schmale Keys und
optionale Herkunft, können selbst aber wieder herkunftslose Legacy-negative
Einträge schreiben; deshalb muss die PR-12-Entscheidung stets die Herkunft
prüfen. Kein Public-Fallback für bekannte UUID-Gruppen. Quellrollback ist keine
Appdatenmigration und leert keine Caches oder Appdaten.

## Exakte Genrezuordnung

Vorhandene positive Movie.genreIds haben Vorrang. Ohne solche IDs werden
vorhandene Movie.genres ausschließlich exakt zugeordnet. Normalisierung ist
Unicode NFC, Entfernen umgebender Leerzeichen/Zeilenumbrüche und Kleinschreibung
mit en_US_POSIX. Keine Akzent-, Satzzeichen-, Bindestrich-, Teilwort- oder
unscharfe Normalisierung und keine Ableitung aus Titel oder Handlung.

| TMDb-ID | Exakt erlaubte normalisierte Namen |
|---|---|
| 28 | action |
| 12 | abenteuer, adventure |
| 16 | animation |
| 35 | komödie, comedy |
| 80 | krimi, crime |
| 99 | dokumentarfilm, documentary |
| 18 | drama |
| 10751 | familie, family |
| 14 | fantasy |
| 36 | historie, history |
| 27 | horror |
| 10402 | musik, music |
| 9648 | mystery |
| 10749 | liebesfilm, romance |
| 878 | science fiction |
| 10770 | tv-film, tv movie |
| 53 | thriller |
| 10752 | kriegsfilm, war |
| 37 | western |

Vollständig zuordenbare lokale Namen können auch eine negative Genreaussage
belegen. Nur teilweise bekannte Namen belegen höchstens einen tatsächlichen
positiven Treffer; fehlende Übereinstimmung ist dann unbekannt. Fehlen brauchbare
lokale Genres, können brauchbare Cache-Genre-IDs ergänzen. Moviewerte werden
dabei weder angereichert noch geschrieben.

## Cachelesegrenze und Datenfrische

Der spezielle Adapter liest nur bekannte positive TMDb-IDs und ausschließlich
den vorhandenen Schlüssel TMDbMetadataCacheKey.movieDetails. Er ruft weder
metadataResult, refreshMetadata, loadDetails noch Anbieter-, Collection-,
Empfehlungs- oder Netzwerkfunktionen auf. Es gibt keine Verzeichnisinventur,
keine Zeilentasks und keinen vollständigen zweiten Metadatenbestand.

Movie-Fakten stehen sofort zur Verfügung. Cachewerte werden außerhalb von
MainActor/SwiftUI-body in begrenzten Arbeitsblöcken gelesen und anschließend
gebündelt veröffentlicht. Schlüssel und Ergebnisse werden innerhalb des
Cachelesers wiederverwendet, einschließlich fehlender/fehlerhafter Werte.
Ohne aktive Kriterien startet kein Detailread. Bei ausschließlich vollständig
lokal bekannten Genres genügt ebenfalls die sofortige Movieprojektion; nur
aktive noch offene Kriterien veranlassen gezielte Cachearbeit.
Suche, Filteränderung, Resize und gewöhnlicher Tabwechsel erzeugen für bereits
bekannte Schlüssel keinen erneuten Dateiread. Fehlende TMDb-ID ist dauerhaft
lokal nicht prüfbar und erzeugt keinen Ladeversuch.

Nicht gelesen, fehlender Schlüssel, nicht verfügbarer Cache, Lesefehler,
abgelaufen, frisch und älter aber brauchbar bleiben verschiedene Zustände.
Der strikte Filterread löscht oder repariert beschädigte Dateien nicht.
Frische folgt ausschließlich der vorhandenen movieDetails-Policy: frisch bis
30 Tage, älter aber brauchbar bis 90 Tage seit Speicherung; anschließend werden
Detailwerte nicht als Filterbeweis verwendet. Angezeigt werden vorhandener
Cachezeitpunkt und Zustand, keine vermeintliche aktuelle Netzwerkprüfung.
Lokale Movie-Genrewerte haben keinen erfundenen Erhebungszeitpunkt.

Tests/Previews erhalten injizierte lokale Quellen. Der Standardadapter öffnet
bei Runtimeisolation keine produktive Cachewurzel und erlaubt keinen Livezugriff.
Die unveränderte Runtimeklassifikation und APP_REFRESH_CONTRACT.md gelten weiter.

## Sitzungen, Auswahl und Roulette

Jede Oberfläche/Fensterwahl besitzt ihren eigenen Filterzustand. Die Bindung
enthält vollständigen MovieRatingWriteContext einschließlich activationID,
aktuelles Mitglied und Profilaktivierung. Eine echte Gruppen-/Profilaktivierung
setzt den lokalen Filter passend zurück und entwertet laufende Ergebnisse.
A → B → A belebt keine alte Anfrage oder Auswahlberechtigung. Nach Cacheawaits
müssen ursprünglicher Kontext, Generation und Abbruchstatus noch stimmen.

Suche, Filter und ausgewählte Movie-IDs sind getrennte Zustände. Ein Wechsel
von Suchtext oder Kriterien löscht keine ausgewählte ID. Verdeckte gewählte
Filme werden erklärt und bleiben über einen ausdrücklichen Weg erreichbar bzw.
abwählbar. Unzulässige historische Presetreferenzen behalten ihre bisherigen
Gründe und werden durch Einbeziehen ungeprüfter Daten nicht neu zulässig.

Eine Änderung des tatsächlichen Roulettepools entwertet Spin und Gewinner über
eine Poolrevision. Verzögerte Spinabschlüsse und Vorschlagsaktionen benötigen
dieselbe aktuelle Revision sowie die Originalaktivierung. Ein alter Gewinner
wird nicht einem Filmabend zugeordnet. Gewinner entfernen und weiterdrehen
bleibt ausschließlich ein lokaler Sitzungsausschluss; Filter schreiben weder
Preset noch Backlog. Null Treffer bleibt ein leerer Pool.

Veröffentlichte PR-07-Polloptionen und Filmreferenzen bleiben unveränderlich.
Ein späterer Betrachterfilter ändert keine Kandidaten, Favoriten, Auswertung
oder Ergebnisübernahme eines vorhandenen Polls. Eine neue Abstimmung kopiert
ausschließlich die ausdrücklich gewählten UUID-Kandidaten nach der bestehenden
Vorschau und PR-07/08-Annahmegrenze. Filtern ist selbst kein Schreibauftrag und
liefert deshalb keinen künstlichen Commit-/Syncnachweis.

Eine Backlog-/Presetquelle zu öffnen oder auszuwählen markiert allein noch
keinen Kandidaten. Auch bei einer gespeicherten Auswahl beginnt die neue
Abstimmungswahl mit leerem gewähltem UUID-Satz; erst ausdrückliche Filmtaps
füllen ihn. Die bisherige automatische Presetvorwahl entfällt gezielt, damit
nur bewusst gewählte Filme veröffentlicht werden. Ein anschließender Filter-
oder Suchwechsel löscht diese ausdrücklichen Wahlen weiterhin nicht.

## Formate, CloudKit und Anschluss

Keine Snapshot-/Journal-/Payloadversion, Moviecodierung oder CloudKit-Spalte
ändert sich. Es gibt keine neuen Recordtypen, Feldtypen, Queryindizes, Parents,
Routingwege oder Rechte. Für PR 10 sind weder in Development noch Production
manuelle Schemaaktionen nötig. Bereits notwendige PR-01–09-Felder/-Indizes und
deren Grenzen für ältere Apps bleiben unverändert. UUID-Gruppen ohne gültiges
Routing erhalten weiterhin keinen Public-Fallback. Quellrollback ist keine
Appdatenmigration; dieser PR schreibt keine Filterwerte in Appdaten.

PR 11 kann einen kontrollierten ausdrücklich beauftragten Anreicherungsdienst
an die Faktenprojektion anschließen. Dieser muss eigene begrenzte Netzwerk-,
Abbruch-, Kontext- und Frischegrenzen mitbringen; bloßes Öffnen/Ändern des
Filters bleibt davon getrennt. PR 12 ergänzt Streamingsemantik erst in seinem
eigenen Auftrag. Weder Netzwerkauffüllung noch Streamingfilter sind PR-10-Umfang.

## Abnahme und Prüfgrenze

Gezielte isolierte Tests ergänzen Grenzwerte nil/0/120/121, OR/AND, exakte Namen,
unbekannte Daten, explizites Einbeziehen, Cachefrische/-fehler, Readwiederverwendung,
große deterministische Mengen und veraltete Kontext-/Spinabschlüsse. Injizierte
Netzwerkzähler müssen bei null bleiben. Bestehende Persistenz-/Poll-/Preset-
Regressionen gelten unverändert; keine Assertion oder Timeout wird abgeschwächt.

Die tatsächlich ausgeführten statischen, Paket-, Installer- und Rollbackprüfungen
stehen in VALIDATION.md des Lieferpakets. Ohne Swift/Xcode/Simulator bleiben
Debug/Release, Build for Testing, native Swift-/UI-Suite sowie Geräteabnahme auf
schmalem iPhone/iPad, Accessibility-Schrift, VoiceOver und Hell/Dunkel offen.
Es wird kein nativer Testerfolg oder gemessener Performancegewinn behauptet.
