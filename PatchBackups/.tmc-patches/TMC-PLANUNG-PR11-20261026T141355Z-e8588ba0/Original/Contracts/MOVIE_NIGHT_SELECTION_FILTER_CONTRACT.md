# Lokale Filmauswahlfilter – TMC-PLANUNG-PR 10/12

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
