# Persönliche Club-Rückblicke und teilbare Karten

Stand 20.12.2026 · Roadmap 8 · PR 09/09 · Datenquelle, Clubregeln, Jahreswahl, persönliche Auswertung, Vergleich, Karteninhalt, Textformat und Ticketlayout jeweils Version 1

## Vom Gesehen-Bestand zur Karte

| Schritt | Grundlage und Verantwortung | Stand |
| --- | --- | --- |
| Lokaler Bestand | Die gemeinsame Momentaufnahme bindet die veröffentlichten Filme und Mitglieder an dieselbe Aktivierung. | PR01 |
| Jahresdaten | Ein Index trennt Sichtungen nach Jahr und Monat, ordnet Beiträge zu und hält die entsprechenden Vorjahresmengen bereit. | PR01 |
| Unser Jahr | Clubkennzahlen aus den ausgewählten Film-IDs und ihren bereinigten Beiträgen ableiten. Je Kennzahl den Nenner und die belastbaren Belege behalten. | PR02 |
| Jahreswahl | Nur angebotene Jahre verwenden. Vor Übernahme und Anzeige die ursprüngliche Quelle, den lokalen Tag und das aktuelle Fenster prüfen. | PR03 |
| Mein Jahr | Das aktuelle Profil anhand der eindeutigen Mitglieds-ID prüfen. Nur dessen zugeordnete Beiträge verwenden. Ein Beitrag belegt keine Teilnahme am Filmabend. | PR04 |
| Vergleich | Die gleichen Regeln auf beide Zeitfenster anwenden. Lücken, fehlende Zahlen und echte Nullwerte auseinanderhalten. | PR05 |
| Karteninhalt | Eigene Positivliste für Club und Profil. Vollständigen Text prüfen, bis zu drei Highlights wählen und Einwilligungen bei jeder neuen Auswahl zurücksetzen. | PR06 |
| Bild | Nur die erlaubte Ausgabe gestalten, das erzeugte PNG dekodieren und mit der vollständigen Textfassung prüfen. | PR07 |
| Übergabe | Nach „Karte teilen“ genau die gültige PNG im auslösenden Fenster anbieten. | PR08 · Version 1 |

Die Auswertung beginnt beim Öffnen der Statistik-Destination über Statistik oder Club.
Appstart, Clubaufbau und das normale Dashboard starten keine Jahresberechnung.
Die persönliche Auswertung startet nach ausdrücklichem Wechsel zu „Mein Jahr“.
Bildaufbereitung und Teilen erfordern jeweils eine eigene Aktion.
Änderungen an den fachlichen Regeln und ihren Beispielen hier versionieren.

## Leserecht und Gültigkeit

- Nach Abschluss der Store-Veröffentlichung synchron auf dem MainActor
  `YearInReviewSource.capture` mit dem **erwarteten** `MovieRatingWriteContext`
  und der ursprünglichen `UserStore.groupActivationID` aufrufen. Der Aufrufer
  übergibt die vorhandenen Stores. Ein späterer Auftrag darf sich keine neuen
  Aktivierungen aus den dann aktuellen Stores beschaffen.
- `MovieTasteSource.capture` prüft den Filmkontext, `activeRefreshContext`,
  Mitgliederaktivierung, kanonische Gruppe, Reparatur und gruppenbezogene
  `cacheLoadErrors` und `ratingRestoreErrors`. Ein Fehlschlag liefert
  `nil`. Auch während einer Neuausrichtung darf daraus kein leerer Club werden.
  Eine zulässige leere Liste liefert hingegen einen Index mit laufendem Jahr.
- Die Quelle hält die drei publizierten Arrays kurzzeitig als unveränderliche
  Copy-on-write-Werte. Die synchrone Erfassung durchläuft keine Filme.
  `index(calendar:)` lässt sich mit diesen Werten außerhalb des MainActors
  ausführen. Die Methode selbst plant keine Task ein.
- `movies` und `backlogMovies` erhöhen beide die `libraryRevision`.
  `isCurrent(movies:users:)` prüft die Revision, die ursprüngliche
  Leseberechtigung und den Mitgliederbestand erneut. Ein Umbenennen kann
  Beiträge ohne ID betreffen. A → B → A entwertet den alten Auftrag.
  Die persönliche Auswahl schränkt die gemeinsame Quelle nie ein.
- Eine lokal angenommene Speicherung oder Löschung wirkt ab Veröffentlichung,
  auch bei `.savedPendingSync`. Schlägt die lokale Annahme fehl, bleibt der
  veröffentlichte Beitrag maßgeblich. Keine Wiederholung von Datei-, Cloud-,
  Entwurfs- oder Journalzugriffen und keine Synchronisationsaktion.
- Jeder asynchrone Verbraucher muss zusätzlich seine Generation,
  die gewählte Perspektive und den Kalenderstand prüfen. Bei Tages- oder
  Zonenwechsel die Zeitzuordnung neu aufbauen. Eine unveränderte
  Store-Revision allein sagt nichts über den heutigen Tag aus.

## Filme und Beiträge

1. Alle lokalen Film-UUIDs der vollständigen Gesehen-Liste zählen und alle
   im Backlog vorkommenden IDs sperren. Nur genau ein Gesehen-Vorkommen
   ist zulässig. Die Prüfung umfasst auch fremde, undatierte, zukünftige
   und unbewertete Zeilen. Titel und TMDb-ID verbinden keine lokalen UUIDs.
2. Gruppen über `RatingDraftKey.canonicalGroupId` vergleichen. Nur ein
   fehlendes historisches Gruppenfeld darf die Gruppe der gebundenen Liste
   übernehmen. Lokal `nil` und die benannte Gruppe `default` bleiben getrennt.
3. Ein `MovieTasteReviewerIndex` erfasst den gesamten heutigen Kader.
   Mehrfache Mitglieds-UUIDs sind unklar. Auch bei leerem Kader und ohne
   Beiträge bleiben eindeutige Filme erhalten. Das engere
   `MovieTasteSource.input()` eignet sich dafür nicht.
4. `resolve` liefert höchstens einen Beitrag pro Film und Mitglied.
   Eine echte aktuelle UUID hat auch nach Umbenennung Vorrang. Keine fremde
   ID nach Namen umhängen. Ein synthetischer Cloud-Schlüssel ist allein
   kein Identitätsnachweis. Nur ein eindeutiger Altname beim selben
   passenden Mitglied darf seine Legacy-Prüfung bestehen. Ohne ID müssen
   sowohl der Name im Kader als auch der Altbeitrag eindeutig sein.
   `OwnMovieRatingResolver` erhält keine Entwurfs-Baseline.
5. Bei mehreren echten Beiträgen gewinnt das jüngste bekannte `updatedAt`.
   Bekannt schlägt fehlend. Bei Gleichstand oder zweimal fehlendem Datum
   gewinnt die spätere Arrayposition. Erst danach wird der Wert betrachtet.
   Ein neuerer Text ersetzt auch eine frühere Zahl.
6. `YearInReviewContribution` übernimmt ausschließlich `value`, `source`
   und `ownership` aus `MovieTasteContribution`. Das individuelle Fazit
   hat Vorrang. Sonst zählt der Mittelwert positiver Kriteriensterne,
   geteilt durch drei und mit zehn multipliziert. Ein Text zählt als Beitrag
   mit `nil` und `.unscored`. Keine Interpretation des Wortlauts und
   kein Ersatz durch Film-, TMDb- oder Anzeigewerte.

## Reduzierte Fakten und Index

`YearInReviewFilm` enthält lokale ID, lokalen Titel, originales optionales
Sichtungsdatum, Genre-IDs, Regie und Besetzung sowie die nach Mitglieds-ID
geordneten Beiträge. Positive Genre-IDs werden je Film einmal übernommen.
Nur ohne positive ID gilt der exakte Katalogabgleich über
`MovieSelectionGenre.id(forExactName:)`. Unbekannte positive IDs bleiben
unbeschriftet. Getrennte Namens- und ID-Arrays werden nie positionsweise gepaart.

Für beide Personenrollen zählt jeweils die erste brauchbare lokale
Namensangabe je positiver ID. Gleiche Namen verschiedener Personen bleiben
getrennt. Es gibt keine Ranggrenze für die Besetzung. `memberDisplayNames`
liefert bei Bedarf eine separate Zuordnung eindeutiger Profil-IDs für die
interne Anzeige. Der Index enthält keine Profilnamen, Kommentare, Orte,
Poster, rohen Modelle oder externen Filmkennungen. Er bleibt flüchtig.

| Zugriff | Inhalt |
| --- | --- |
| `films[id]` | Ein reduzierter Film je gültiger UUID, einschließlich undatierter Filme |
| `undatedFilmIDs.count` | Undatierter Gruppenbestand außerhalb aller Zeitfenster |
| `futureFilmIDs.count` | Ausgelassene künftige Kalendertage. Nur IDs bleiben erhalten |
| `availableYears` | Laufendes Jahr und belegte frühere Jahre, absteigend |
| `selection(for:)` | Nur für wählbare Jahre. Liefert Grenzen und die zwei passenden Mengen |
| `selected` und `previous` | Jeweils `filmIDs`, `byMonth` und `byMember` als Zugriffe auf UUID-Mengen |

Eine vollständige Identitätsprüfung und ein Durchgang über die eindeutigen
Filme genügen. Die eine verkürzte Vorjahresmenge entsteht gleichzeitig.
Jahreswahl, Monats- und Mitgliedszugriff durchsuchen die Sammlung nicht
erneut. Mengen haben keine Rangfolge. Die Clubregeln unten legen den
Umgang mit Gleichständen und die Reihenfolge der Ausgabe fest.

## Zeiträume

`YearInReviewCalendar` friert Uhrzeit, Zeitzone und Locale für einen
gregorianischen Kalender ein. Nur `watchedDate` bestimmt die Zuordnung.
`addedAt`, Erscheinungsjahr, Termin und Bewertungszeit sind unerheblich.
Der lokale heutige Tag zählt vollständig, auch für eine spätere Uhrzeit.
Unbekannte Daten bleiben `nil`. Zukünftige Kalendertage besetzen kein Jahr.

Grenzen sind halboffen. Der lokale Jahresanfang ist enthalten, die nächste
Grenze ist ausgeschlossen. Abgeschlossene Jahre werden mit dem vollständigen
Kalenderjahr davor verglichen. Im laufenden Jahr gilt im Vorjahr derselbe
lokale Monatstag einschließlich. Der 29. Februar entspricht im Vorjahr
dem 28. Februar. Am 28. Februar 2025 bleibt der 29. Februar 2024 draußen.
Kalendergrenzen berücksichtigen die Zeitumstellung ohne feste Sekundendauer.
Ein fehlendes Vorjahr bleibt leer, auch wenn ein älteres Jahr Filme enthält.

[Beispiele und Testzuordnung für die Quelle](../PR_NOTES/TMC_RUECKBLICK_PR01.md)

## Unser Jahr · Clubregeln Version 1 · PR02

`YearInReviewClubRules.version` kennzeichnet die Berechnung. Änderungen
der fachlichen Gewichtung, Zulassung oder Vergleichsregeln erhalten eine
neue Version mit Beispielen. Sämtliche Werte und Belege bleiben lokal
und flüchtig. Sie geben weder Besucherzahlen noch Anwesenheit oder die
Anzahl wiederholter Vorführungen an.

### Zeitfenster und Nenner

`YearInReviewClubCalculator.calculate(index:year:period:)` gibt bei einem
nicht angebotenen Auswahljahr `nil` zurück. Ein gültiges Fenster ohne
Filme ergibt einen Bericht mit Nullzählungen und fehlenden Mittelwerten.
`.selected` ist die Voreinstellung. `.previous` verwendet die ebenfalls
von PR01 berechnete Menge für Jahr minus eins. Im Bericht stehen das
tatsächliche Jahr des Fensters und die halboffenen lokalen Datumsgrenzen.

| Feld | Was gezählt wird |
| --- | --- |
| `filmCount` | Verschiedene lokale Gesehen-UUIDs im Zeitraum, auch ohne Beiträge |
| `filmsWithContributions` | Filme mit mindestens einer gesichert zugeordneten Beitragszeile |
| `contributionCount` | Pro Film und aktueller Mitglieds-UUID höchstens ein Beitrag, auch bei reinem Text |
| `numericMemberCount` im Clubbericht ab PR06 | Verschiedene aktuelle Mitglieds-UUIDs mit mindestens einer individuellen Zahl im Zeitraum |
| `numericCount` und `scoreSum` | Anzahl und Summe der individuellen Zahlen. Nur bei positivem Nenner ist `average` definiert |
| `activeMemberCount` | Verschiedene Mitglieder mit mindestens einem Beitrag im jeweiligen Zeitraum |
| `memberCount` | Eindeutige Mitglieder des gebundenen heutigen Kaders, auch inaktive |
| `undatedClubFilmCount` | Gesamter gültiger undatierter Gruppenbestand. Er liegt außerhalb beider Zeiträume und darf beim Vergleich nicht addiert werden |

Der Bericht enthält die Monate 1 bis 12 in dieser Reihenfolge. `.past`
und `.current` haben eigene Summen und Nenner, selbst wenn alle Zähler
null sind. `.upcoming` im laufenden Jahr und `.outsideComparison` nach
dem Vorjahresstichtag haben keine Summen. Der Monat des Vorjahresstichtags
ist vergangen und enthält nur die Tage im Fenster. Im laufenden Jahr gilt
der eingefrorene lokale Monat auch am Monatsletzten. Der stärkste Monat
hat die meisten Filme. Ein leerer Monat kann nie führen.

### Individuelle Werte und Filmwert

1. Für Jahres- und Monatsmittel zählt jede individuelle Zahl aus PR01
   einmal. Durch die Anzahl dieser Zahlen teilen. Ein Film mit drei
   Zahlen hat damit dreimal das Gewicht eines Films mit einer Zahl.
2. `YearInReviewFilmEvidence` hält für einen Film Beitragszahl,
   Zahlensumme, Zahlenanzahl, individuellen Mittelwert und Streuung bereit.
   `rating` folgt der Gruppenregel von `Movie.groupAverage(for:)` im Modus
   `.fazitAverage` auf bereinigten Zeilen. Sobald ein Fazit vorliegt, zählen
   ausschließlich Fazits. Sonst zählt der Kriterienwert jeder Person einmal.
   Keine Zahl ergibt `nil`. `source` und `voteCount` belegen den verwendeten Weg.
3. „Am besten bewertet“ setzt mindestens zwei tatsächlich verwendete
   Filmstimmen voraus. `eligibleFilmCount` zählt qualifizierte Filme.
   Das Ergebnis sagt nichts über eine persönliche Favoritenmarkierung aus.
4. „Hier wart ihr euch am wenigsten einig“ betrachtet alle individuellen
   Zahlen eines Films, auch bei gemischten Quellen. Mindestens zwei
   verschiedene Profile sind nötig. `comparableFilmCount` enthält auch
   einheitlich bewertete Filme. Maß ist die Populationsstandardabweichung
   `√(Σ(x − Mittelwert)² / n)`, stabil fortgeschrieben mit Welfords Verfahren.
   Nur eine positive Streuung oberhalb der numerischen Toleranz kann führen.
5. „Meiste Beiträge“ zählt pro Mitglied die Größe seiner Filmmenge mit
   gesichertem Beitrag. Auch Text zählt. Der Bericht enthält nur interne
   IDs. `leadingMemberName(for:)` löst ausschließlich einen alleinigen
   Spitzenplatz mit eindeutigem, nicht leerem aktuellen Namen auf.
   Rand-Leerraum und Groß-/Kleinschreibung unterscheiden keine Namen.
   Auch inaktive Namensvetter zählen. Bei Mehrdeutigkeit die Anzahl oder
   einen neutralen Gleichstand zeigen. Vor Anzeige `isCurrent` der
   ursprünglichen Quelle prüfen. Die Listenrevision allein genügt nicht.

### Genres, Belege und Gleichstände

`YearInReviewGenreCounter` erwartet jeden Film der gewählten Teilmenge
einmal. Die übergebenen Genre-IDs sind bereits durch PR01 dedupliziert.
Nur Treffer in `MovieSelectionGenre.catalog` erscheinen in den Häufigkeiten.
Eine fremde positive ID bleibt unbekannt, auch bei einem vorhandenen
bekannten Namen. Nur ohne positive IDs verwendet PR01 `id(forExactName:)`.
Mehrere bekannte Genres erhöhen die jeweiligen Häufigkeiten, die Abdeckung
`coveredFilmCount` steigt pro Film höchstens einmal. Bezug ist die Anzahl
aller Filme der Teilmenge. Ein häufiges Genre ist keine Beliebtheitsaussage.

Die fünf Ranglisten erhalten die volle Anzahl aller Spitzenplätze und
höchstens drei Beispiele. Die Rückgabe ist nach Monatsnummer, numerischer
Genre-ID oder aufsteigender lokaler UUID-Zeichenfolge geordnet. Die Grenze
bevorzugt keinen Gewinner. Der Katalog begrenzt zusätzlich die vollständige
Liste bekannter Genre-Häufigkeiten. Einzelfilme sind über `index.films[id]`
und `YearInReviewFilmEvidence` separat überprüfbar.

Ganze Anzahlen vergleichen wir exakt. Filmwerte und Streuungen bleiben
ungerundet. Ein Abstand von höchstens `1e-9` zum tatsächlichen Maximum
gilt als Gleichstand. Die Toleranz wird nie von einem Nachbarn zum nächsten
weitergereicht. Die Summationsreihenfolge ist Monat, Film-UUID und dann
Mitglieds-UUID. PR01 hat zu diesem Zeitpunkt bereits über die ursprüngliche
Reihenfolge der Bewertungszeilen entschieden.

| Grund bei fehlender Spitze | Bedeutung |
| --- | --- |
| `noFilms` | Das Zeitfenster enthält keinen Film |
| `noMembers` | Es gibt Filme, aber keine eindeutigen aktuellen Mitglieder |
| `noContributions` | Kein gesicherter Beitrag |
| `noNumbers` | Nur Beiträge ohne Zahlen |
| `insufficientRatingVotes` | Kein Film erreicht zwei verwendete Filmstimmen |
| `insufficientIndividualScores` | Kein Film hat zwei individuelle Zahlen |
| `noDisagreement` | Bei vergleichbaren Filmen ist die Streuung innerhalb der Nulltoleranz |
| `noKnownGenres` | Kein Film hat einen zuordenbaren Genreeintrag |

[Handrechnung, Abgrenzung zur Statistik und Tests für PR02](../PR_NOTES/TMC_RUECKBLICK_PR02.md)

## Jahreswahl und Darstellung · Version 1 · PR03

### Geltung pro Öffnung

1. Im Statistik-Tab unter „Weitere Ansichten“ öffnet „Jahresrückblick“
   das Ziel „Unser Jahr“. Der normale Shell-Pfad behält Gruppenkontext
   und Toolbar. Es entsteht kein Scrollauftrag im Dashboard. Dessen
   Zeitraum, Ort, geöffnete Bereiche und bisheriges Scrollziel bleiben
   Eigentum derselben Statistikansicht.
2. Jedes neue Ziel startet mit der automatischen Auswahl des aktuellen
   lokalen Jahres. Das Menü zeigt dieses Jahr auch ohne Film und danach
   nur die belegten früheren Jahre in absteigender Reihenfolge.
3. Eine bewusste Auswahl gilt nur für diese Öffnung in diesem Fenster.
   Auch das Antippen des bereits angezeigten aktuellen Jahres ist eine
   bewusste Wahl. Tab- und Größenwechsel behalten sie. Beim Jahreswechsel
   folgt die automatische Auswahl dem neuen Jahr. Eine ausdrückliche
   Auswahl bleibt bestehen, solange sie weiter angeboten wird.
4. Entfällt das ausdrücklich gewählte Jahr, wechselt die Ansicht zur
   automatischen aktuellen Auswahl und erklärt den Wechsel. Der Hinweis
   endet mit der nächsten bewussten Wahl oder wenn das Jahr wieder verfügbar
   ist. Seine Rückkehr erzwingt keinen zweiten Wechsel.
5. Zurück, Zielersetzung, Fensterende und neue Gruppenaktivierung beenden
   die Öffnung. Ein späteres Ergebnis oder eine alte Menüaktion kann sie
   weder wiederherstellen noch die Wahl eines neuen Ziels überschreiben.
   Zwei Fenster teilen die Domain-Stores und entscheiden unabhängig.

### Gültigkeit zwischen Eingabe und Anzeige

Die synchronen Veröffentlichungen von `movies`, `backlogMovies`,
`currentGroupId` des MovieStore, `ratingGroupActivationID`,
`isRepairingMovieCache`, `users` und `groupActivationID` entwerten
die alte Generation vor der Übernahme neuer Werte. Beim UserStore
signalisiert die Aktivierung den Gruppenwechsel. Die Wahl eines einzelnen
Profils ändert die gemeinsame Auswertung nicht.

Nach der zusammengehörigen Veröffentlichung erfasst nur der jüngste Auftrag
die PR01-Quelle. Er führt Indizierung und Berechnung außerhalb des
MainActors aus. Beide Stufen haben Abbruchpunkte. Vor der Übernahme
müssen die ursprüngliche Generation, Quelle samt Kader, Gruppenbindung,
Mitgliederaktivierung, Listenrevision und Zeitgrenzen weiterhin gelten.
Der View-Body vergleicht keine Filmlisten. Vor jeder Anzeige und Jahreswahl
werden Leserecht, Aktivierungen, Revision und Tag live geprüft. Ein altes
Menü verliert mit seiner Generation die Berechtigung. Ein gültiger Index
bleibt für weitere Jahreswahlen desselben Ziels verwendbar.

Beim lokalen Tageswechsel, beim Wechsel der Systemzeitzone, bei einer
wesentlichen Zeitänderung sowie beim Aktivwerden des Fensters prüft
die Shell die lokale Uhr erneut. Bei einem anderen Tag oder einer
anderen Zone wird der Index neu aufgebaut. Uhrzeitänderungen innerhalb
desselben Kalendertags ändern die Tagesgrenze nicht. Ein bereits laufender
Auftrag prüft den Tag auch unmittelbar vor der Übernahme.

### Sichtbare Zustände und Erklärungen

| Lage | Anzeige |
| --- | --- |
| Erstaufbau oder ungültig gewordener Auftrag | „Wird berechnet“. Frühere Belege und Aktionen sind entzogen |
| Nicht ausgerichtet, Reparatur oder Lesefehler | „Daten nicht verfügbar“. „Erneut versuchen“ prüft ausschließlich den lokalen Stand |
| Lesbar, aber kein Film im gewählten Jahr | Null Filme und eine weiterhin erreichbare Jahreswahl |
| Bis zum Stichtag nur undatierte Filme | Eigener Hinweis und undatierter Clubbestand außerhalb der Jahreszahlen |
| Filme ohne gesicherte Beiträge oder ohne eindeutige Mitglieder | Film- und Monatszahlen bleiben sichtbar. Die Erklärung unterscheidet Kader und Beiträge |
| Nur Text | Beiträge bleiben sichtbar, Mittelwert und Zahlenrang fehlen mit Erklärung |
| Offline mit lesbarem Bestand | Gewöhnliche lokale Berechnung einschließlich lokal angenommener Änderungen |

Die Ansicht beginnt mit Jahr, Stichtag beziehungsweise abgeschlossenem
Jahr und Filmzahl. Danach folgen Aktivität, stärkster Monat und alle
Monate mit lesbaren Textwerten, Jahresmittel mit Basis, Spitzenfilm,
Streuung, Genrehäufigkeit mit Abdeckung und Beiträge. Mittlere Werte
und Streuungen werden erst für die deutsche Anzeige auf höchstens drei
Nachkommastellen gerundet. Berechnungsregeln, Stimmennachweise und
Gleichstände bleiben die von PR02. Beiträge stammen von heute
zuordenbaren Mitgliedern und erlauben keine Aussage über Anwesenheit.
Die Ansicht löst aus dem ursprünglichen Bestand nur die für die
Beispiele benötigten Titel sowie gegebenenfalls den eindeutigen Namen
auf. Keine Verbindung zu optionaler Personenanreicherung, TMDb,
Statistikfiltern oder dem gewählten Bewertungsanzeigemodus.

[Anschlüsse, Beispiele und Abnahme von PR03](../PR_NOTES/TMC_RUECKBLICK_PR03.md)

## PR04 · Mein Jahr · Regeln Version 1

### Wer die persönliche Ansicht öffnen kann

Der Einstieg ist „Unser Jahr“. Maßgeblich ist die UUID aus `selectedUser`
im aktuell lesbaren Gruppenkontext. Sie muss im heutigen Mitgliederbestand
genau einmal vorkommen. Name, Benachrichtigungsidentität, Entwurf und
historische Bewertung begründen keine Auswahl. Ohne gültiges Profil bleiben
Club und Jahreswahl bedienbar. „Mehr“ und „Mitglieder & Profil“ führen zur
vorhandenen Auswahl. Es gibt keine zweite Profilwahl.

Die Perspektive gilt für eine Öffnung in einem Fenster. Beim Umschalten
bleiben Jahr, gültiger Index und Clubergebnis erhalten. Eine Änderung der
ausgewählten ID oder ihrer Eindeutigkeit entzieht sofort persönliche Inhalte,
offene Aktionen und ausstehende persönliche Ergebnisse. Alle offenen Fenster
kehren zum Club ihres eigenen Jahres zurück. Das gilt auch bei A → B → A
im selben Actor-Durchlauf und nach Entfernen und Wiedereinfügen derselben ID.
Die ursprüngliche Gruppenbindung aus PR03 gilt weiterhin.

Eine bloße Umbenennung bei gleichbleibender eindeutiger ID erhält die
Perspektive. Jede Änderung des Kaders kann die Zuweisung alter Beiträge
verändern. Bis zur neuen Auflösung sind alte Namen und Ergebnisse entzogen.
Profil und Anzeigenamen folgen der aktuellen Mitgliederliste. Bei fehlendem
eindeutigem Namen eines Gegenübers bleibt die Bezeichnung neutral.
Gruppen- und Mitglieds-IDs verlassen die interne Auswertung nicht.

### Beiträge und persönliche Zahlen

Zuerst löst PR01 alle Beiträge mit dem **vollständigen** Kader auf. Für
die persönliche Menge zählt danach jede lokale Film-ID im Jahresfenster
genau einmal, wenn ein solcher Beitrag der gewählten UUID vorliegt.
Das Sichtungsdatum bestimmt auch den Monat. Unbekannte Daten bleiben im
separaten Clubbestand. Ein Text zählt für Filmzahl, Monat und Häufigkeiten.
Er stellt weder eine Nullnote noch einen Beleg für Teilnahme dar.

Die Anzahl der eigenen Zahlen ist der Nenner des eigenen Mittels. Jede
individuelle Note folgt dem Fazit mit Kriterienersatz aus PR01. Der stärkste
Monat folgt der Filmzahl mit eigenem Beitrag, die höchste Wertung der
eigenen Note. Kein Beitrag, nur Text und ein einziger Zahlenfilm sind
getrennte Zustände. Im letzten Fall erscheint ausdrücklich der Einzelwert.
Bei fehlenden Zahlen entfallen Zahlenrang und Vergleich.

### Vergleich mit anderen individuellen Noten

- Für einen Zahlenfilm ist mindestens eine weitere individuelle Zahl nötig.
  Von der eigenen Note wird der Mittelwert **aller übrigen** individuellen
  Zahlen desselben Films abgezogen. Das Vorzeichen zeigt höher oder niedriger.
  Der maximale Betrag entscheidet. Für jeden Beleg bleiben eigener Wert,
  fremder Mittelwert und Zahl fremder Stimmen erhalten. Bei einer Stimme
  lautet der Bezug „eine andere Bewertung“. Ohne vergleichbaren Film fehlt
  die Basis. Bei durchweg null Abstand wird Übereinstimmung erklärt.
- Für jedes andere Mitglied zählen nur Filme mit Zahlen beider Mitglieder.
  Die Summe der absoluten paarweisen Differenzen geteilt durch die gemeinsame
  Filmzahl ist der Abstand. Ab drei gemeinsamen Filmen und höchstens 1,4
  Punkten qualifiziert sich ein Paar. Der kleinste Abstand führt. Null ist
  hier zulässig. Keine globale Paarsuche. Fehlende gemeinsame Filme und
  zu große Abstände werden getrennt erklärt.
- Es gelten ungerundete Werte und die absolute Toleranz aus PR02 von
  `1e-9` Punkten. Sie schützt auch die inklusive Grenze bei Kriterien in
  Dritteln. Liegt nur das Rechenrauschen darüber, wird der Beleg auf 1,4
  begrenzt. Gleichstände beziehen sich jeweils auf das tatsächliche Extrem.
  Die Ausgabe nennt die Gesamtzahl und zeigt bis zu drei Beispiele,
  geordnet nach Monat, Film- oder Mitglieds-UUID beziehungsweise Sach-ID.
  Erst die deutsche Anzeige rundet auf bis zu drei Nachkommastellen.

### Häufigkeiten in der persönlichen Menge

Der Nenner für jeden Abdeckungswert ist die Zahl der Filme mit eigenem
Beitrag. Für Genres gelten Katalog und Ersatzregel aus PR02 unverändert.
Regie und Besetzung werten alle lokal verknüpften Einträge separat aus,
einschließlich der Besetzung nach dem fünften Platz. Eine positive
Personen-ID zählt je Film und Rolle höchstens einmal. Je Rolle gilt ein
Film mit wenigstens einem verwendbaren Eintrag als abgedeckt.

Innerhalb eines Films zählt pro ID der erste verwendbare, beschnittene
Name. Leerraum, reine Satzzeichen und die Platzhalter „unbekannt“,
„unknown“, „keine Angabe“ und „n/a“ entfallen unabhängig von Großschreibung.
Zwischen Filmen gilt je Rolle der jüngste verwendbare Beleg nach Sichtung,
bei gleichem Zeitpunkt die kleinere lokale Film-UUID. Gleichnamige IDs
bleiben getrennt. Nur Personen auf mindestens zwei Filmen derselben Rolle
können führen. Häufigkeit erlaubt keine Aussage über Beliebtheit.
Keine externen Personen-, Beliebtheits- oder Bilddaten werden nachgeladen.

Bis einschließlich PR04 zeigt die Ansicht keine Vorjahresdifferenz. Persönliche Ergebnisse
und Namen begründen keinerlei Freigabe. Für den Karteninhalt gilt ab PR06
die gesonderte Positivliste. Eine externe Freigabe steht weiter aus.

[Handrechnung, Testzuordnung und offene Prüfungen](../PR_NOTES/TMC_RUECKBLICK_PR04.md)

## PR05 · Vergleich Version 1 und zweiter Einstieg

### Eine Sammlung für zwei Zeiträume

Für beide Seiten gelten dieselbe veröffentlichte Quelle, Aktivierung,
Revision, heutige Zuordnung der Beiträge und lokale Uhr aus PR01.
Nachträgliche Berichtigungen können beide Werte ändern. Es gibt keine
gespeicherten Zwischenstände des früheren Jahres. Beide Seiten zeigen
das Intervall vom 1. Januar bis zum letzten eingeschlossenen Datum.
Intern bleiben die oberen Grenzen exklusiv.

- Abgeschlossenes Jahr Y gegen das gesamte Jahr Y minus eins.
- Laufendes Jahr gegen das Vorjahr bis einschließlich desselben lokalen
  Monatstags. Am 29. Februar endet das nicht schaltende Vorjahr am 28.
  Februar. Der Hinweis steht bei den Daten. Der 28. Februar erhält im
  schaltenden Vorjahr keinen zusätzlichen Tag.
- Ein fehlendes Vorjahr bleibt leer. Die Auswertung überspringt keine
  Lücke. Unbekannte Daten und künftige Kalendertage liefern keine Basis.
  Wechsel des Tages oder der Zeitzone erneuern beide Zeitfenster gemeinsam.

### Filmzahl und Noten

„Unser Jahr“ zählt alle eindeutigen gültigen Filme. „Mein Jahr“ zählt
die Filme mit eigenem gesicherten Beitrag, Text eingeschlossen. Differenz
ist Auswahl minus Vorjahr. Fehlt im Vorjahr ein Filmbeleg, entfällt die
Differenz. Bei belegtem Vorjahr darf das laufende Jahr null Filme haben.

Die Clubnote gewichtet jede individuelle Zahl einmal. Die persönliche Note
verwendet nur die Zahlen der gewählten Mitglieds-UUID. Maßgeblich bleiben
die Regeln aus PR01, PR02 und PR04. Pro Zeitraum gehören Notensumme,
Anzahl der Noten und Anzahl verschiedener Filme mit Note zusammen.
Ohne Zahl ist der Schnitt unbekannt. Für eine Differenz braucht es pro
Seite mindestens drei verschiedene Filme mit Note. Mehrere Stimmen zum
selben Film erfüllen diese Bedingung allein nicht. Kleinere Stichproben
erscheinen als Einzelstände mit Basis. Verglichen wird vor dem Runden,
mit der Toleranz aus PR02 für Gleichheit. Persönliche Aussagen beschreiben
nur die vergebenen Noten in dieser Filmauswahl. Keine Wachstumsquote
oder Folgerung über den Charakter eines Mitglieds.

### Filme mit zuordenbaren Genres

Die jeweils gleiche Filmmenge wie bei der Filmzahl durchläuft die
Genrezuordnung aus PR02. Der Nenner umfasst jeden Film mit mindestens
einem identifizierten Genre genau einmal. Der Zähler umfasst jeden
dieser Filme mit der jeweiligen Katalog-ID genau einmal. Ohne positive
IDs ist die bekannte exakte Namensauflösung zulässig. Unbekannte IDs
werden nicht aus danebenstehenden Namen ergänzt. Mehrfachgenres können
zusammen über 100 Prozent ergeben.

Erst bei mindestens drei abgedeckten Filmen auf **jeder** Seite ist eine
Änderung belegbar. Für das Genre g seien a und b seine Filmzahlen, A und B
die Nenner in Auswahl und Vorjahr. Die Änderung in Prozentpunkten ist
`100 × (a × B − b × A) / (A × B)`. Bei ausreichender Abdeckung darf ein
einzelnes Genre auf einer Seite fehlen. Für die größte Verschiebung zählt
der Betrag des ungerundeten gemeinsamen Zählers. Beide Richtungen können
gleichauf liegen. Anzahl aller Treffer und höchstens drei Beispiele nach
aufsteigender ID mit Richtung und beiden Brüchen anzeigen. Durchgehend
gleiche Anteile ergeben keinen Gewinner. Fehlende Angaben sagen nichts
über Ablehnung oder Beliebtheit aus.

### Öffnung, Lesbarkeit und Lebensdauer

Unter „Euer Filmjahr“ bleiben Jahresziel, bisheriger Jahreszähler, Hinweis
auf undatierte Filme und Einblick erhalten. Der Club zählt weiterhin nach
seinen Kalenderregeln. Der Rückblick prüft zusätzlich Datum und eindeutige
lokale Film-ID. Die Werte können abweichen. Die Schaltfläche braucht
einen lesbaren, ausgerichteten Bestand, aber weder eine Profilwahl noch
eine eigene Note oder einen Film im laufenden Jahr. Ein Leseproblem
sperrt den Einstieg mit einem Hinweis.

Für jede Clubaktion gilt der ursprüngliche Kontext des sichtbaren
Snapshots bis nach Sicherung des Entwurfs und tatsächlichem Schließen
der Präsentationen. Profilwechsel und Gruppenwechsel, auch mit Rückkehr
zur alten Auswahl, entwerten die Aktion. Eine neuere Navigation hat Vorrang.
Ein ausdrücklicher Einstieg öffnet pro Fenster eine frische Statistikroute
mit „Unser Jahr“ im laufenden Jahr. Reiner Tabwechsel, Breitenwechsel
und Rotation bewahren die geöffnete Auswahl. VoiceOver benennt Perspektive,
Zeitraum und Jahr. Die Vergleichsdaten bleiben lokal in der App. Für eine
Karte oder Weitergabe besteht weiterhin keine Freigabe.

[Handrechnung, Tests und offene Prüfungen zu PR05](../PR_NOTES/TMC_RUECKBLICK_PR05.md)

## PR06 · Karteninhalt Version 1

### Geltung und Grundlage

„Karte zusammenstellen“ erscheint in der jeweiligen Jahresansicht bei
mindestens einem Film im Club bzw. mindestens einem Film mit eigenem
zugeordneten Beitrag. Reiner Text genügt für den persönlichen Filmbeleg.
Für einen Club mit Filmen sind weder ein Profil noch eine Bewertung nötig.
Eine ausstehende persönliche Berechnung hat keine Ersatzkarte aus Clubwerten.
Es gilt immer die ausgewählte Periode. Das Vorjahr aus dem Vergleich
dient nicht als Quelle einer Karte für das gewählte Jahr.

### Vollständige Positivliste

`YearInReviewCardContent` enthält nur `year`, `perspective`, `cutoff`,
`filmCount` und `highlights`. Der feste Schriftzug „The Movie Club“ gehört
zur kontrollierten Ausgabe. „Unser Jahr“ oder „Mein Jahr“ bezeichnet die
Perspektive. Das laufende Jahr erhält den lokalen Stichtag als Monat und
Tag aus derselben Berechnung. Ein abgeschlossenes Jahr erhält keinen
Stichtag. Die Beschriftung der Filmzahl ist „Filme im Club“ oder
„Filme mit meinem Beitrag“. Die Karte darf mit diesen Angaben allein stehen.

Genau diese vier Arten von Highlights sind zulässig, in der folgenden
Reihenfolge und mit zusammen höchstens drei gewählten Einträgen.

| Art | Ausgabe | Zulassung und Startwert |
| --- | --- | --- |
| Monat | Monat und Filmzahl | Ein einziger stärkster Monat nach Filmzahl der Perspektive. Dann anfangs an. |
| Genre | Katalogname und Filmzahl | Genau ein häufigstes Genre nach PR02 bzw. PR04. Pro Film einmal je bekannter ID. Dann anfangs an. |
| Durchschnitt | Mittelwert, Anzahl individueller Zahlen und Anzahl verschiedener Filme mit Note | Club mit mindestens drei unterschiedlichen numerisch beitragenden Profilen **und** drei Zahlenfilmen. Persönlich mindestens drei Filme mit eigener Zahl. Anfangs aus. |
| Spitzenfilm | Genau ein unveränderter lokaler Filmtitel | Club mit genau einem Sieger nach PR02 und mindestens zwei tatsächlich in seine Filmwertung eingeflossenen Stimmen. Persönlich genau ein Sieger nach PR04 bei mindestens zwei Filmen mit eigener Zahl. Anfangs aus. |

Für Gleichstände zählt die vollständige Anzahl Führender vor Begrenzung
der Beispiele. Ein Gleichstand entfernt die betreffende Möglichkeit.
Es gibt keinen Ersatz aus einer anderen Rangliste. Die Clubnote gewichtet
jede bereinigte individuelle Zahl einmal. Die drei Zahlenfilme und die
drei Profile müssen sich nicht auf dieselben Filme beziehen. Im Profil
entspricht eine eigene Zahl genau einem Film. Für beide Perspektiven wird
erst bei der Ausgabe auf höchstens drei Nachkommastellen gerundet.
Eine Einzelwertung, ein Stimmenverlauf oder ein Vergleich mit anderen
gehört nie zum Karteninhalt.

### Titel und bewusste Auswahl

Jeder Auftrag beginnt erneut mit den zulässigen Standardwerten. Titel und
Durchschnitt benötigen voneinander unabhängige Aktionen. Ist die Grenze
erreicht, erklärt die Ansicht direkt bei der verbleibenden Option, dass
zuerst ein Highlight abgewählt werden muss. Die Zulassung gilt auch bei
direktem Aufruf der Auswahllogik. Es wird nichts automatisch verdrängt.

Vor Aktivierung erscheinen der genaue Titel und die Warnung, dass er
auf der Karte sichtbar wird und etwas Persönliches verraten kann. Auch
eine Karte ohne Namen bietet keine Garantie für Anonymität. Der Titel
ist der einzige frei formulierte Wert. Er stammt vom eindeutigen
Filmbeleg in der jeweiligen Perspektive. Keine Eingabe, Ergänzung,
Verkürzung, Ersetzung oder Neuinterpretation als Link. Leere und rein
unsichtbare Titel, Rand-Leerraum, Zeilenumbrüche, Steuerzeichen,
Richtungsmanipulationen und irreführende unsichtbare Zeichenfolgen
sperren die Titeloption. Sinnvolle Schriftverbindungen, kombinierte
Zeichen und Emoji-Folgen bleiben erhalten. Für zugelassene Titel gibt es
keine Kürzung nach Zeichenzahl. Die Darstellung muss umbrechen können.

### Verbotene Felder und Folgeschritte

Die vollständige Textfassung einschließlich VoiceOver entsteht ausschließlich
aus der erlaubten Ausgabe und fester lokaler Formatierung. Die lokale
Titelvorschau ist ein getrenntes Bedienelement. Ungewählte Kandidaten,
Gruppen- oder Mitgliedsnamen, Personenvergleiche, Orte, Kommentare, IDs,
Vorschlagende, Entwürfe, Poster, URLs, interne Hinweise und Rohmodelle
gehören weder in die Karte noch in Dateinamen, Systemvorschauen,
Bildbeschreibungen, Metadaten oder Diagnosen. Der Renderer darf später
nur `YearInReviewCardContent` und die kontrollierte Formatierung erhalten.
Auch zu Diagnosezwecken werden keine Karteninhalte protokolliert.
Einladung und Zugriff auf die Gruppe bleiben getrennt.

### Lebensdauer

- Die bestehende Statistiköffnung besitzt genau den aktuellen Auftrag.
  Auftrags-ID, Generation, Leserecht und Profilbindung bleiben lokal.
  Ein späterer Rückruf muss zum ursprünglichen Auftrag passen.
- Ein Wechsel der Aktivierung, des Profils oder der Mitgliedschaft,
  eine Änderung des veröffentlichten Film- oder Backlogbestands, der
  Jahreswahl, des Stichtags, der Zone, der Perspektive oder des Ziels
  verwirft die Auswahl. Das gilt auch bei Rückkehr zum alten Wert.
  Erkennbarer Verlust des Leserechts verwirft die Auswahl unmittelbar.
- Schließen, Verlassen des Statistik-Tabs, neue Shell-Präsentation,
  Ersetzung des Ziels und Fensterende entfernen den Auftrag. Beim bloßen
  Tabwechsel bleiben Jahreswahl und Perspektive des Rückblicks erhalten.
  Fensterbreite, Rotation und Dynamic Type ändern die Zulassung nicht.
  Zwei Fenster führen unabhängig voneinander eigene Aufträge.
- Es gibt keine dauerhafte Ablage und keine Freigabe im Hintergrund.
  PR06 endet bei kontrollierbarem Text. PR07 übernimmt die Bildgestaltung.
  PR08 benötigt eine gesonderte bewusste Übergabe mit erneuter Prüfung.

[Handrechnungen, Testfälle und offene Nachweise zu PR06](../PR_NOTES/TMC_RUECKBLICK_PR06.md)

## PR07 · Verbindliche Bildvorschau, Textformat 1 und Ticketlayout 1

### Auswahl und Datenbegrenzung

Nur „Vorschau erstellen“ oder der ausdrücklich gewählte Neuversuch löst
eine Berechnung aus. Die gesamte Positivliste von PR06 gilt weiter.
Keine Ergänzung durch Bilder, Personen, Titelkandidaten, private Fakten
oder Kennungen. Reihenfolge und Inhalte sind dieselben wie im Text.
Der Trennpunkt zwischen Beschriftung und Wert wird auf der Karte durch
die räumliche Trennung ersetzt. Ein Punkt im Titel bleibt Titelbestandteil.
Zahlen, Monatsnamen, Stichtag und Basis der Durchschnittsnote stammen
aus dem gemeinsamen deutschen Format. Auch bei 5000 Filmen bleiben alle
Ziffern sichtbar. Volle frühere Jahre haben keine Stichtagszeile.

### Darstellung und Korrektur

Es gibt genau eine deckende sRGB-PNG in 1080 × 1350 Pixeln mit 8 Bit
je Farbkanal. Diese Ausgabe ist unabhängig von Fenster, Geräteskalierung,
Darstellungsmodus, Kontrast- und Schriftgrößeneinstellung. Das Ticket
trägt den festen Schriftzug, ausgeschriebene Perspektive und Jahr, die
Filmzahl mit ihrer Bedeutung und nur die gewählten Highlights. Die
Grundversion nutzt ihren eigenen Platz für die Zahl. Keine leeren Felder.
Die PNG entsteht aus einem neuen Bitmap ohne Eigenschaften eines fremden
Bilds. Technische Farbraum- und Kodierungsinformationen sind erlaubt,
Textmetadaten, Personenbezug, Ortsdaten und unsichtbare Textlagen nicht.

Das Layout misst die tatsächlich verwendeten Glyphen. Die äußerste
Textfläche liegt mindestens 86 Pixel von den Seiten und 66 Pixel vom
oberen Rand entfernt. Der untere Rand bleibt ab y = 1238 für die
Filmperforation frei. Kein Text unter 32 Pixel Schriftgröße. Wortumbruch
geht vor einem Umbruch innerhalb eines langen Wortes. Zusammengehörige
Zeichen bleiben ganz. Die Anzeige ersetzt und verkürzt keinen Titel.
Die Textfassung aus PR06 bleibt auch dann vollständig, wenn der Satz
eines Titels scheitert. Bis zu fünf Layoutvarianten sind möglich.
Als Arbeitsgrenze für den Bildsatz gelten 4096 UTF-16-Einheiten pro Wert
und zwölf Zeilen, die tatsächliche Passung hängt vom gemessenen Platz ab.
Bei Überschreitung oder fehlenden darstellbaren Glyphen gibt es kein Bild.
Der Nutzer kann den Titel abwählen, die übrige Auswahl anpassen oder
zurückkehren. Die Freigabe wird nie automatisch erweitert oder verkleinert.

Die Vorschau zeigt nur das in Originalgröße aus den erzeugten PNG-Daten
dekodierte Bild im Verhältnis 4:5. Die komplette lesbare Textfassung folgt
in der Ansicht und wächst mit Dynamic Type. Sie ist die einzige Ansage
der Karteninhalte. Das Bild ist für VoiceOver dekorativ. Die Aktionen
bleiben separat zugänglich. „Auswahl ändern“ behält die Wahl und verwirft
das Ergebnis. Ein technischer Fehler bewahrt die Wahl und lässt einen
expliziten Neuversuch zu. Ohne gültige Dekodierung keine Vorschau.

### Besitz und Ende des Auftrags

Auftrags-, Bedien- und Versionsmerkmale bleiben außerhalb der Grafik.
Pro Statistiköffnung gibt es höchstens einen aktuellen Bildauftrag und
ein aktuelles Ergebnis. Wiederholte Tipps starten keine Bildserie.
Eine Änderung von Freigabe, Daten, lokaler Zeitgrundlage, Gruppe, Profil,
Mitgliedschaft, Perspektive, Jahr, Ziel, Auswahl, Textformat oder
Layoutversion entwertet das Ergebnis bereits während der Berechnung.
Das gilt auch bei A → B → A. Veraltete Rückgaben und Fehler bleiben
wirkungslos. Abbruch, Korrektur und Verlassen geben die gehaltenen
Bilddaten frei. Es gibt keinen Disk- oder Prozesscache für Karten.

PR07 endet bei der lokalen Kontrolle. PR08 benötigt eine neue bewusste
Aktion und eine erneute Prüfung durch denselben Fensterbesitzer. Grundlage
sind dann genau die bereits betrachteten PNG-Daten. Keine erneute Rasterung,
keine Gruppenfreigabe und kein Zugriff auf die Filmsammlung über die Karte.

[Gestaltung, Nachweise und Grenzen von PR07](../PR_NOTES/TMC_RUECKBLICK_PR07.md)

### PR07 FIX02 · Endgültige PNG-Struktur und Lesefassung

Für beide Perspektiven wird nur ein lokal in sRGB gezeichnetes Raster
verarbeitet. In die Vorschau gelangen PNG-Signatur, ein IHDR für das
deckende 8-Bit-RGB-Bild, genau eine sRGB-Kennzeichnung, die ursprünglichen
IDAT-Blöcke und IEND. Diese engere Regel ersetzt die allgemeine Zulassung
technischer Zusatzblöcke. Der Encoder darf weitere Eigenschaften erzeugen.
Sie werden nicht in die endgültigen Bytes übernommen. Transparenz,
Animationsblöcke, ein unbekannter kritischer Block oder eine unvollständige
Struktur verhindern die Vorschau. Die Dekodierung prüft die endgültigen
Bytes. Eine spätere Übergabe muss genau diese Daten verwenden.

Die Grafik wird aus diesem dekodierten Ergebnis gezeichnet. Die fertige
Seite bildet eine eigene zugängliche Gruppe im Editor. Der Kartentext
bleibt ein einziges lesbares Element. Die Grafik selbst hat keine weitere
Ansage. Die Prüfung umfasst die vollständige Inhaltsgruppe und kontrolliert
die Einmaligkeit des Textes zusätzlich über den gesamten Scrollbereich.

## PR08 · Verbindliche Übergabe der geprüften Karte · Version 1

Dieser Abschnitt konkretisiert die in PR06 und PR07 noch ausstehende
Übergabe. Die Zulassung, Zahlen, Textfassung und Bildgestaltung bleiben
unverändert.

### Was den Rückblick verlassen darf

1. Nur die fertige, aktuell zulässige Bildvorschau enthält „Karte teilen“.
   Die Person löst jeden Versuch selbst aus. Weder Öffnen noch Rendern,
   Wiederkehr, Fehler oder Freigabe eines Fensters starten einen Versuch.
2. Genau ein Objekt mit einer Datenrepräsentation vom Typ `public.png`.
   Dessen Inhalt sind unverändert die Bytes der angezeigten Vorschau
   (1.080 × 1.350 Pixel, sRGB, deckend). Als Dateinamen schlägt die App
   `Filmjahr-2026.png` mit dem jeweiligen Kartenjahr vor.
3. Kein Beitritt, Freigabelink, Sammlungsexport, Zusatztext, Betreff,
   Personenbezug im Dateinamen, weiteres Vorschaubild, Screenshot oder
   alternativer Bildtyp. Die App erzeugt keine Übergabedatei. Ein explizit
   gewählter Filmtitel ist auf dem Bild sichtbar. Eine Karte kann persönliche
   Vorlieben verraten.
4. Eine Ziel-App kann bereits erhaltene Daten behalten, umbenennen oder
   umwandeln. Widerruf sperrt weitere Abrufe. Bereits ausgegebene Kopien
   lassen sich nicht zurückholen. Es gibt keine Versandbestätigung,
   Empfängerhistorie oder Inhaltsprotokollierung.

### Wann ein Versuch gilt

Die App prüft vor der Reservierung, nach der Unterbrechung zum Anzeigen,
unmittelbar vor der Anzeige und bei jedem Abruf den konkreten Versuch.
Er gehört genau einer Statistiköffnung, einem Fenster und dessen
Übergabekoordinator. Aktivierung der kanonischen Gruppe, aktuelle
Mitgliedschaft und Profil, Lesbarkeit einschließlich Reparatur, Cache
und Journal, Revision beider Filmlisten, Jahr, lokaler Tag und Zone,
Perspektive, Inhaltswahl, Format- und Layoutversion, Renderauftrag
und Identität des angezeigten Ergebnisses müssen erhalten bleiben.
Eine Rückkehr zu denselben Werten belebt keine frühere Berechtigung.

Der sichtbare Anker stammt aus der gedrückten Taste. Ein fremder,
fehlender oder belegter Host verhindert die Anzeige. Nach dem Öffnen
darf eine Systemaktivität die Taste verdecken oder das Fenster vorübergehend
inaktiv machen. Die Zuordnung zum selben Host und zur selben Öffnung bleibt
erforderlich. Verlust entzieht die Berechtigung sofort und beendet die eigene
Präsentation geordnet. Die App öffnet keine andere Präsentation als Ersatz.

### Besitzer und Ende

| Ereignis | Verbindliche Wirkung |
| --- | --- |
| Tipp bei gültigem Zustand | Einen Versuch mit eigener ID im auslösenden Fenster reservieren. Doppeltipps ignorieren. |
| Anzeige abgelehnt oder vor Montage entwertet | Bytes sperren und nur die eigene unmontierte Reservierung zurücknehmen. |
| Anzeige angenommen | Montage beim bestehenden Handoff bestätigen. Nur jetzt darf der Anbieter bei positiver Prüfung Daten liefern. |
| System meldet ein Ergebnis | Weitere Abrufe sperren. Die Registrierung bleibt bis zum Dialogende bestehen. |
| Tatsächliches Ende ohne Ergebnis | Fenster freigeben. Ein spätes Ergebnis darf ausschließlich den noch unveränderten letzten Versuch betreffen. |
| Abbruch oder technischer Fehler | Abbruch still behandeln. Fehler lokal anzeigen. Nur mit weiter gültiger Vorschau und erneutem Tipp wiederholen. |
| Push, Erinnerung oder andere Navigation | Die vorhandene Übergabe darf die Karte schließen. Eigene Entwurfsprüfungen der Bewertungseditoren bleiben wirksam. |

Die Kartenaktion selbst löst keinen globalen Kontextwechsel aus.
Live-Zugriff erfordert die Produktionsumgebung und eine erneute positive
DataSafety-Prüfung an der Systemgrenze. In automatisierten Prüfungen
bleiben sämtliche realen Übergaben gesperrt. Der lokale Empfänger prüft
Typ, Anzahl, Dateinamen und den vollständigen Inhalt.

[Implementierung und Prüfzuordnung](../PR_NOTES/TMC_RUECKBLICK_PR08.md)

## Serienabnahme und Messvertrag v1 · PR09 · 20.12.2026

Die fachlichen Regeln und Korrekturen von PR01 bis PR08 gelten fort. Der letzte Schritt ergänzt folgende überprüfbare Bedingungen.

1. Dieselbe lokale Film-ID wechselt erst mit dem Abschluss von der Merkliste in den Gesehen-Bestand. Ein Entwurf allein trägt nichts bei. Ein lokal gespeicherter Text erhöht die Zahl der Beiträge und der eigenen Filme. Eine spätere Zahl für dasselbe Mitglied erhöht nur die Zahlenbasis. Die lokal angenommene Löschung gilt einschließlich des Neustarts bei offenem Sync. Nur die bewusste Korrektur des Sichtungsdatums verschiebt den Film ins andere Jahr.
2. Öffnen, Vergleichen, Auswählen, Zeichnen und Abrufen der genehmigten PNG lassen die fachlichen Veröffentlichungen, Aktivierungen, lokalen Dateien, Entwürfe, Journale und ausstehenden Operationen unberührt. Für Inhalte gilt allein die Positivliste. Eine gleichnamige Person, eine erneuerte Aktivierung oder ein anderes Fenster kann keinen alten Auftrag übernehmen. Eine verspätete Rückgabe darf keine ungültige Auswahl wiederherstellen.
3. Der Shelltest nutzt ausschließlich den lokalen PNG-Empfänger. Die technische Kontrolle vergleicht dieselben Bytes. Der [Praxischeck](../PR_NOTES/TMC_RUECKBLICK_PR09_PRAXISCHECK.md) bleibt für native Übergabe, tatsächliches Vorlesen und zwei gleichzeitig sichtbare Fenster eigenständig.
4. Eine gültige Messung setzt die unveränderte Sammlung v1, den 18.10.2030 um 12 Uhr UTC, das gregorianische Datum und de_DE voraus. Je isolierter Sitzung zuerst den Bestand prüfen, dann öffnen, gegebenenfalls das Vorjahr aufrufen und zurückkehren, persönlich auswerten, Profil wechseln, PNG prüfen und zuletzt genau eine lokale Datumsänderung vornehmen. Bei 100 Filmen fehlt das zweite Ausgangsjahr. Es gibt dafür weder Umschaltprobe noch Ersatzwert.
5. Monotone App-Intervalle, Bedienzeiten und Aufrufzahlen getrennt berichten. Der Erstaufbau liegt innerhalb der Clubzeit. Eine Berechnung umfasst ihren Vergleich. Kein Addieren überlappender Intervalle, keine absolute Laufzeitschranke. Die [Definitionen und Sollzahlen](../Tools/TMCYearInReview/README.md) gelten für die separate Rückblickmessung. Pro Größe sind fünf eigenständige Sitzungen erforderlich. Die kurze Funktionsprobe zählt separat. Nur vollständige, eindeutig zugeordnete und störungsfreie Messreihen mit bestätigter Isolation auswerten. Keine Inhalte, Pfade, Gerätekennungen oder Bilder in den weitergegebenen Bericht aufnehmen.

Der [Abnahmenachweis](../PR_NOTES/TMC_RUECKBLICK_PR09_ABNAHME.md) führt frühere, lokale und noch ausstehende native Befunde getrennt. Das Ende der Implementierung ersetzt keine Praxisfreigabe.

## TMC-FILMJAHR PR01 · Lokale Szenenbilder · 21.12.2026

Diese Ergänzung betrifft allein die flüchtige Versorgung künftiger Szenen. Jahresregeln, Auswahl, Text, Ticket, Übergabe und Messvertrag v1 gelten unverändert. Kein Bildabruf durch Start, Club, Dashboard, Berechnung, v1-Messung oder Kartenrenderer. In PR01 gibt es keine sichtbare Auslösung.

1. Das Modell der ursprünglichen Öffnung erteilt `imageAccess` nur für den aktuell lesbaren fertigen Stand. Persönliche Anfragen benötigen die bewusst gewählte Perspektive und das bestätigte Profil. Keine ID aus der Szene bestimmt die Mitgliedschaft.
2. Ausschließlich angeforderte lokale Film-UUIDs der ausgewählten Jahresmenge sind zulässig. Für das Profil gilt `selected.byMember[memberID]`, bei einem Monat zusätzlich `selected.byMonth[month]`. Auch ein Textbeitrag zählt. Titelbeispiele, Vergleichsjahr, externe IDs und Pfade erteilen keine Rechte. Eine gültige Leermenge ist ein normaler Zustand.
3. Der flüchtige Katalog übernimmt beim ersten zugelassenen Bedarf die noch aktuelle Veröffentlichung desselben Index. Maßgeblich sind dessen zugelassene IDs. Er setzt eine abgebrochene Reduktion fort und wird bei Jahres- oder Profilwahl mit diesem Index wiederverwendet. Der Index und alle Berichte bleiben frei von Bildern, URLs, externen Film-IDs und Rohmodellen.
4. Eine Aktion umfasst die aktuelle und optional die nächste Szene mit je bis zu sechs Eingabeplätzen. Höchstens zwei Bildvorbereitungen je Öffnung, einschließlich auslaufender Abbrüche. Eine ununterbrochen berechtigte identische Anfrage kann denselben Verbraucher behalten. Entfernte Verbraucher, veraltete Aufträge und ihre Fehler bleiben endgültig unsichtbar.
5. Die Gültigkeit hängt an der Öffnung, der ursprünglichen Gruppen- und Mitgliederaktivierung, Leserecht, Revision, Kader, lokalem Tag mit Zone, ausgewähltem Jahr, Perspektive, Profilaktivierung und Auftragsgeneration. Jede Prüfung vor Übergabe oder Anzeige gilt auch bei Rückkehr zum früheren Wert. Schon kurze Sperren von Cache, Journal oder Mitgliederausrichtung entziehen die Bildrechte unabhängig von einem Kartenentwurf. Sie lösen keine zusätzliche Clubberechnung aus.
6. Nur vorhandene lokale Pixel verwenden. Die [Cachegrenzen](QUALITY_CONTRACT.md) und die [Laufzeitisolation](RUNTIME_ISOLATION_CONTRACT.md) gelten auch für die Detailabfrage. Keine Neuberechnung fachlicher Werte, keine dauerhafte Zuordnung und keine Erweiterung der Freigabe auf Bilder.

[Anschluss, Entscheidungen und Prüfungen zu PR01](../PR_NOTES/TMC_FILMJAHR_PR01.md)

## Filmjahr · PR02 · Film ab! · 21.12.2026

### Dieselbe Öffnung

Club und Statistik öffnen den bisherigen Bericht „Unser Jahr“. Jahr und Profilwahl verbleiben beim Modell dieser Öffnung. „Film ab!“ wechselt innerhalb desselben Statistikziels zur ersten zugelassenen Szene. „Alle Zahlen“ zeigt den vollständigen Bericht und setzt den Fokus auf die zur Perspektive gehörende Filmzahl. Die normale Zurückgeste verlässt weiterhin das Statistikziel. Das Schließsymbol führt intern zum Bericht. Die Kapitelübersicht hat eine eigene Rückkehr zur Szene.

| Grundlage der ausgewählten Periode | Vorspann | Zweite Szene, falls positiv |
| --- | --- | --- |
| Unser Jahr | Filme mit Sichtungsdatum bis zum Stichtag | Zugeordnete Beiträge einschließlich reiner Texte |
| Mein Jahr | Filme mit Beitrag des bewusst gewählten Profils | Filme mit eigener Zahl aus Fazit oder Kriterien |

Die Filmzahl muss positiv sein. Der Club bleibt ohne Profil zugänglich. Persönlich müssen Mitglied, Gruppenbindung, Listenrevision, Jahr und Zeitfenster zum aktuellen Bericht passen. Fehlende, leere oder ausstehende persönliche Werte berechtigen zu keiner Clubersatzanzeige. Die vorhandenen Hinweise, Jahreswahl und direkte Kartenaktion bleiben beim Bericht. Der Abschluss führt bei Zulassung in denselben Karteneditor. Kein Motiv oder Szenentext wird dadurch zum Karteninhalt.

### Gültigkeit und Rückkehr

- Die Folge besteht aus fachlichen Szenenkennungen. Vor, zurück, Kapitelwahl und Wiederholung verwenden ausschließlich vorhandene Kapitel. Blättern startet weder Indexierung noch eine Berichtsberechnung.
- Die Szenenkennung ist ein Rückkehrpunkt. Die Berechtigung wechselt mit jedem Übergang. Der Aufrufer muss das aktuelle Bedienelement, die aktuelle Öffnung und den noch lesbaren Bericht besitzen. Die Rückkehr zur gleichen Szene lässt frühere Aktionen gesperrt.
- Der Editor behält seine eigenen Auftrags-, Vorschau- und Freigabeprüfungen. Nach dem Schließen kehrt er je nach Herkunft zur noch gültigen Szene oder zum Bericht zurück. Ein veralteter Abschluss beeinflusst keinen neuen Editor.
- Bei Tabwechsel, neuer Shell-Präsentation oder Hintergrund stoppt die lokale Bildarbeit. Kapitelmenü und alte Bedienelemente entfallen. Tab und Vordergrund müssen beide wieder freigegeben sein. Die bestehende Freigabesitzung behält die Verantwortung für ein bereits präsentiertes Systemblatt.
- Bei bewusster Wahl eines anderen Jahres oder einer anderen Perspektive aus dem Durchlauf beginnt die neue freigegebene Folge vorn. Ändert sich die Datenquelle, das Profil, das Leserecht oder der lokale Tag mit Zeitzone, verfällt die bisherige Position. Zielersetzung, Gruppenwechsel und Fensterende beenden weiterhin die ursprüngliche Öffnung. Die Statistikfilter, Aufträge und Entwurfsdialoge gehören der Shell.

[Umsetzung, Testdaten und Praxisprüfung](../PR_NOTES/TMC_FILMJAHR_PR02.md)

## Filmjahr · PR03 · Vorspann und Filmkalender · 21.12.2026

### Sichtbare Auswahl

Für die ersten beiden Szenen ersetzt dieser Abschnitt die vorläufige Szenenfolge aus PR02. Die positive Filmzahl der gewählten Perspektive eröffnet Vorspann und Filmkalender, auch bei null zugeordneten Beiträgen im Club oder ausschließlich Text im eigenen Jahr. Ein vorhandener Kartenzugang bleibt der Abschluss. Die kleine Montage unter der Filmzahl ist eine Vorschau. „Film ab!“ startet den großen Vorspann mit genau einer Jahreszahl. Blättern oder Kapitelwahl führt zum Kalender. „Alle Zahlen“ erhält die vollständige Auswertung einschließlich aller zwölf Monate. Zukünftige Monate haben dort keinen Messwert.

1. Maßgeblich sind der ausgewählte Zeitraum aus `YearInReviewIndex.selection(for:)`, seine Film- und Monatsmengen und bei „Mein Jahr“ zusätzlich die eigenen Beiträge aus `byMember`. Vergleich, Titelbeispiele und Bildschlüssel sind keine Auswahlgrundlage. Ein Kommentar zählt als Beitrag, nie als Nachweis für Anwesenheit oder eine Note.
2. Der lokale Tag kommt aus `watchedDate` im eingefrorenen Kalender dieses Index. Bei gleichem Tag stabilisiert die lokale Film-UUID die Darstellung. Damit ist keine Uhrzeit oder tatsächliche Sichtungsreihenfolge innerhalb des Tages belegt.
3. Der Vorspann verteilt maximal fünf unterschiedliche Filme in Runden über die belegten Monate. Bei Platzmangel erhalten gleichmäßig verteilte Positionen Plätze. Dasselbe Verfahren wählt die Filme innerhalb eines Monats. [Auswahl und Nachfüllen](../PR_NOTES/TMC_FILMJAHR_PR03.md) bleiben unabhängig von vorhandenen Bildern.
4. Die bisherige Monatsführung liefert Häufigkeit und Anzahl der Spitzenmonate. Der Kalender ergänzt alle dazu passenden Monate einschließlich der über die begrenzten Beispiele hinausgehenden. Er beginnt beim frühesten Führenden, zeigt eine geteilte Spitze nur bei den beteiligten Monaten und bietet nur belegte Monate an. Je Seite sind höchstens drei Filme mit vollständigem Titel und Tag erreichbar. Ein Monatswechsel setzt die Seite zurück.

### Optionaler Bildabruf

Die lokale Regel aus PR01 gilt weiterhin für Einstieg, Öffnen, Blättern, Vergleich, Kapitel, Vorschau, Karte und Export. Eine einzelne Ausnahme gilt in der sichtbaren Story für die Taste „Fehlende Bilder laden“ im Vorspann und im Kalender.

- Vor dem Tipp erklärt die Ansicht die Übermittlung öffentlicher Bildpfade an TMDB. Erst wenn die lokalen Nachschläge der Seite abgeschlossen sind und ein zulässiger Pfad fehlt, kann die Taste erscheinen. Bei fehlendem Pfad bleibt das Titelmotiv ohne Nachlademöglichkeit.
- Ein Tipp erlaubt ausschließlich fehlende öffentliche Poster dieser Seite, höchstens fünf verschiedene geprüfte Pfade, mit konkreter Zielgröße. Gleiche Pfade teilen sich den Abruf. Zulässige Quellen sind der bereits bekannte Posterpfad oder verwendbare positive lokale Detaildaten desselben Films. Keine Film- oder Personensuche, keine Anfrage nach Filmdetails, keine Übermittlung von Mitglieder- oder Bewertungsdaten.
- Ansicht, Größe, Bildauftrag, Gruppe, beide Aktivierungen, Leserecht, Profil, Zeitraum und lokale Tagesgrenze bleiben gebunden. Der Wechsel der Szene, des Monats oder der Seite entzieht auch gleichnamigen alten Bedienelementen die Freigabe. Verdeckung, Hintergrund, Editor und Schließen beenden die Bildarbeit. Ergebnisse und Fehler eines abgelösten Auftrags verfallen.
- Die Freigabe endet mit diesem Abruf. Eine Wiederholung nach Fehler benötigt einen neuen Tipp. Kein weiterer Abruf durch erneutes Anzeigen oder Neustart. Bildtreffer ändern weder Auswertung noch Filmdaten. Bilder und Ersatzmotive werden nicht in die Jahreskarte übernommen.

[Cache und Darstellung](QUALITY_CONTRACT.md) · [Testisolation](RUNTIME_ISOLATION_CONTRACT.md)

## Filmjahr · PR04 · Drei weitere Club-Kapitel · 21.12.2026

### Folge und Belege

Nach dem Filmkalender folgen bei „Unser Jahr“ in dieser Reihenfolge „Geteilte Meinungen“, „Unsere Filmwelt“ und „Auszeichnung“. Jedes dieser Kapitel benötigt mindestens einen Führenden in der zugehörigen Auswertung des ausgewählten Zeitraums. Fehlende Kapitel entfallen auch in Fortschritt und Kapitelwahl. Die Jahreskarte bleibt der Abschluss, wenn der Karteneditor zulässig ist. Der persönliche Durchlauf bleibt unverändert.

Der bisherige Bericht bestimmt auf ungerundeten Werten die Führenden und die vollständige Zahl aller Gleichstände. Eine Szene kann höchstens drei gleichrangige Beispiele zeigen. Sie nennt bei geteilter Spitze deren tatsächliche Größe und bei mehr als drei Treffern den Beispielcharakter. Die Jahresauswertung enthält weiterhin die Gründe für fehlende Werte.

### Geteilte Meinungen

- Maßgeblich ist die positive Populationsstandardabweichung über der bisherigen Toleranz aus mindestens zwei bereinigten individuellen Zahlen. Jede Person zählt einmal mit ihrem Fazit oder ersatzweise dem eigenen Kriterienwert. Ein Film mit Streuung null darf als Alternative dienen.
- Nur eine eindeutige Führung mit zwei weiteren vergleichbaren, unterscheidbaren Filmen aus demselben ausgewählten Jahr ermöglicht eine Frage. Die Titel müssen auch gesprochen unterscheidbar sein. Bekannte gemeinsame Posterpfade oder identische positive TMDB-Filmkennungen verhindern diese Kombination. Sind die drei Plätze nicht sicher zu besetzen, erscheinen die vorhandenen Ergebnisse direkt. Bei fehlender positiver Streuung entfällt die Szene.
- Die Antwortposition bleibt in einer Runde stabil. Vor der Auflösung enthalten die Ansichtsbelege der Frage ausschließlich die Alternativen. Alle haben gleichartige Bedienung und neutrale Beschriftungen. Ein gültiger Tipp oder „Auflösen“ zeigt den echten Spitzenbeleg. Bei einem falschen Tipp bleibt dasselbe Ergebnis maßgeblich. Weiterblättern ist ohne Tipp möglich.
- Intern sind bis zu sechs sortierte anonyme Einzelnoten zulässig. Bei mehr Stimmen erscheinen Anzahl und Streuung. Keine Zuordnung zu Personen, keine Kommentare, Teilnahme- oder Gesprächsaussagen. Die Runde behält lediglich die Position und ob mit oder ohne richtigen Tipp aufgelöst wurde. Es gibt keine Punkte, Ablage oder Übertragung.

### Filmwelt und Auszeichnung

Die Häufigkeit folgt `genres.mostFrequent` und den Einträgen in `frequencies`. Deren ID-Reihenfolge ist keine Rangfolge. Jedes sichtbare Motiv belegt die konkrete Genre-ID aus dem Katalog. Bezugsgröße ist die Gesamtzahl der ausgewählten Clubfilme. Die Zahl der Filme mit bekanntem Genre erscheint separat. Filme mit mehreren Genres dürfen mehrfach zugeordnet sein. Die Häufigkeiten ergeben keine Aussage zur Beliebtheit.

Der Preis verwendet `bestRated` und die dort hinterlegte Filmwertung. Bei mindestens einem Fazit zählen ausschließlich die Fazits dieses Films, andernfalls die persönlichen Kriterienwerte. Der Preis erfordert mindestens zwei tatsächlich verwendete Stimmen. Die Darstellung nennt den Titel, die Note von zehn, die Stimmenzahl und deren Quelle. „Drei Stimmen. Dreimal die 9.“ erfordert genau drei verwendete Einzelwerte von jeweils neun. Die Regel für den Jahresdurchschnitt bleibt eigenständig.

### Lebensdauer und Freigabe

Öffnung, Gruppe, Berechtigung, Revision, Profil, Perspektive, Jahr, Tag und Bedienkennung bleiben vor Anzeige und Aktion erforderlich. Ein Tipp entwertet die Frage samt Bildauftrag. Ein gültiger Rückweg im selben Bericht behält die Auflösung, eine Wiederholung startet eine neue Runde. Ein Quellenwechsel, selbst mit sofortiger Rückkehr, entzieht alten Aufrufen und Bildrückgaben die Berechtigung.

Die eng begrenzte Bildaktion aus PR03 gilt auch für die tatsächlich sichtbaren Motive der drei neuen Kapitel. Sie gilt weder für die Auflösung einer noch offenen Frage noch für andere Kapitel im Voraus. Ausschließlich der bisherige Editor bestimmt den Inhalt der Karte. Die dortigen Voreinstellungen und alle Regeln für Freigabe und Vorschau bestehen fort.

[Umsetzung, Beispiele und Abnahme](../PR_NOTES/TMC_FILMJAHR_PR04.md)

## Filmjahr · PR 05/09 · Persönliche Kapitel · 22.12.2026

Die kurze persönliche Folge aus PR04 wird im gewählten Zeitraum um die folgenden belegbaren Kapitel ergänzt. Vorspann, Kalender und Kartenabschluss behalten ihre bisherigen Bedingungen. Die ausführliche Vergleichsseite behält ihr tatsächliches Zeitfenster. Berechnung, Ranglisten und Kartenregeln bleiben unverändert.

- „Weißt du noch?“ setzt mehr als einen eigenen Zahlenfilm und einen von null verschiedenen größten Abstand im persönlichen Bericht voraus. Grundlage ist largestGap. Nur ein belegter Filmtitel und ein tatsächlich gespeichertes, ganzzahliges Fazit von 1 bis 10 erlauben eine Frage. Maßgeblich ist die Quelle des bereinigten eigenen Beitrags. Null als leere Eingabe ist keine Antwort. Historische Sonderwerte werden weder begrenzt noch in gültige Eingaben umgedeutet. Kriterien führen auch bei ganzzahligem Ergebnis zur direkten Auflösung mit Herkunft.
- Der Vergleich zeigt den eigenen Wert, den Durchschnitt der anderen ohne die eigene Stimme und die Anzahl der anderen Bewertungen. Richtung und Abstand folgen dem ungerundeten Bericht. Gleich aussehende gerundete Werte behalten den Richtungshinweis. Das Datum bezieht sich auf die Sichtung. Bei einem Gleichstand kann das erste geeignete Beispiel die Frage stellen. Die Auflösung nennt die Gesamtzahl und höchstens drei gleichrangige Beispiele.
- „Filmzwilling“ verwendet ausschließlich die zugelassenen Treffer aus mostSimilar, die Vergleichsbasis eligiblePeerCount und die aufgelösten Namen. Mindestens drei gemeinsam benotete Filme und ein mittlerer absoluter Abstand bis 1,4 Punkte einschließlich bisheriger Toleranz sind erforderlich. Null ist ein Treffer. Die Szene nennt die gemeinsame Anzahl und den Abstand. Mehrdeutige Namen erscheinen neutral als „Clubmitglied“. Ohne Treffer entfällt das Kapitel.
- „Deine Auszeichnung“ verwendet bestRated mit der eigenen Notenquelle. Bei genau einer Zahl lautet die Überschrift „Dein einziger Film mit Note“. Bei mehreren Zahlen lautet sie „Deine höchste Note“. Auch Filmzwilling und Auszeichnung nennen bei Gleichständen die Gesamtzahl und höchstens drei gleichwertige Beispiele. Ein reiner Text zählt als Beitrag zum Film und belegt weder eine Zahl noch die Teilnahme an einem Abend.

Die Szene gibt keine neuen Daten für die Jahreskarte frei. Die Kartenoptionen und ihre Voreinstellungen sowie die ausdrückliche Vorschau und Freigabe bleiben bestehen.

[Beispiele und Nachweise](../PR_NOTES/TMC_FILMJAHR_PR05.md)

## Filmjahr · PR 06/09 · Schon wieder du! · 22.12.2026

Nur in „Mein Jahr“ folgt nach den verfügbaren Vergleichsszenen und vor der persönlichen Auszeichnung der optionale Abspann. Die Grundlage je Rolle bleibt report.cast.mostFrequent bzw. report.directors.mostFrequent. Mindestens zwei eigene Filme mit derselben positiven Personen-ID in derselben Rolle sind nötig. Die Häufigkeit sagt nichts über Beliebtheit aus. Die Szene nennt die Gesamtzahl bei Gleichstand und lässt höchstens drei gleichrangige Beispiele je Rolle auswählen. Leere Rollen und eine leere Szene entfallen.

Für die Filme gilt die gesamte Mitgliedsmenge aus selection(for: year).selected.byMember im ausgewählten Zeitraum. PersonalReport.filmIDs enthält nur ausgewählte Notenbelege. Der persönliche Kalender liefert die Reihenfolge nach lokalem Sichtungstag und UUID. Die Prüfung umfasst auch reine Textbeiträge und alle Positionen im bereinigten Besetzungs- und Regieverzeichnis. Dieselbe ID zählt je Film und Rolle einmal. Verschiedene IDs bleiben auch bei gleichem Namen getrennt. Es gilt der jüngste brauchbare Name nach der bisherigen Regel von YearInReviewPeopleCounter.

Der Hintergrundauftrag gleicht Zeitraum, Gruppe, Revision, Profil, Filmmenge, Titel, Kalendertag, Rollenabdeckung und die Namen und Filmzahlen der angezeigten Beispiele ab. Der Bericht ist maßgeblich für den gesamten Gleichstand. Bei Widerspruch oder Abbruch wird kein gemischtes persönliches Ergebnis veröffentlicht. Die Bildverfügbarkeit hat keinen Einfluss auf die Auswahl.

Die ausdrückliche Bildaktion aus PR03 gilt im Abspann zusätzlich für die höchstens drei sichtbaren Personen einer Rolle. Pro Person dürfen bis zu drei zugehörige lokale Filmdetails zur Pfadprüfung dienen. Nur der Eintrag mit der passenden positiven Cast-ID des richtigen Films darf einen Profilpfad liefern. Bei Regie ist dazu ein passender Besetzungseintrag derselben Person im belegten Film nötig. Ohne Pfad darf die angekündigte ID erst nach der Aktion über fetchPersonDetails abgefragt werden. Ein Bild erfordert dabei die übereinstimmende Antwort-ID und einen gültigen Pfad. Für Clubmitglieder und Filmzwillinge gilt diese Erweiterung nicht.

Es gibt keine neuen Kartenoptionen. Personen, Porträts, IDs und zugeordnete Beleglisten bleiben außerhalb von Karteninhalt, Kartentext, PNG und Freigabe. Die bisherige ausdrückliche Filmtiteloption bleibt unabhängig davon verfügbar.

[Beispiele und Nachweise](../PR_NOTES/TMC_FILMJAHR_PR06.md)

## Filmjahr · PR 07/09 · Motivfreigabe 1 und Ticketlayout 2 · 22.12.2026

Diese Ergänzung ersetzt für die Jahreskarte die bisherige Beschränkung auf rein typografische Gestaltung und Ticketlayout 1. Karteninhalt 1, Textformat 1 und der bestehende Übergabeweg bleiben erhalten. Die einzige Ausgabe ist weiterhin die geprüfte Karte im Format 4:5 mit 1080 × 1350 Pixeln. Die Rückblickszenen sind keine Exportvorlage.

### Karteninhalt und Motiv

Die fünf Felder bleiben Perspektive, Jahr, gegebenenfalls Stichtag, Filmzahl und ausgewählte Highlights. Der Stichtag erscheint nur im laufenden Jahr. Monat und Genre sind nur bei eindeutiger Führung vorausgewählt. Durchschnitt und Spitzenfilm sind zunächst aus. Bei vier verfügbaren Highlights sind alle 15 Auswahlen mit null bis drei Einträgen möglich. Ein vierter Eintrag verdrängt keinen anderen.

Für den Durchschnitt braucht es mindestens drei Filme mit Zahlenwert, im Club zusätzlich mindestens drei numerisch beitragende Profile. Für den Titel muss die zugelassene Spitze eindeutig sein. Im Club braucht der Spitzenfilm mindestens zwei verwendete Stimmen, persönlich braucht das Profil mindestens zwei Filme mit Zahl. Die bisherigen Text- und Datenschutzregeln gelten auch für die illustrierte Karte.

Das Standardmotiv ist der mitgelieferte Kinosaal. Ein angewählter Titel ist mit diesem Motiv vollständig nutzbar. Nur bei gewähltem Titel erscheint „Filmcover hinzufügen“. Der Schalter beginnt aus und erklärt die Erkennbarkeit des Films. Das Cover ist eine separate visuelle Entscheidung. Personen, Porträts aus dem Abspann, Vergleiche, Einzelnoten, Gruppeninformationen und sonstige Bilder der Story bleiben ausgeschlossen.

Die Öffnung hält die lokale UUID des zulässigen Gewinners getrennt vom Inhalt. Für eine Bildwahl müssen die Zustimmung und eine gültige, widerrufbare Freigabe zur Weitergabe genau des Posters dieser UUID vorliegen. Der Posterpfad muss zum Beleg desselben Jahres und derselben Perspektive passen. Gleiche Namen oder Titel erlauben keine Zuordnung. IDs, Pfade, Berechtigungen und Bildbytes gehören nicht zu den fünf Feldern. Die Quellenfreigabe wird unabhängig vom Cache geprüft. Für fremde Filmplakate ist im Projekt keine Weitergabeerlaubnis belegt. Die Produktivumgebung erteilt dafür keine Freigabe. Das selbst gezeichnete Testplakat „Flut“ dient der isolierten Abnahme.

### Vorschau und Teilen

Nur „Vorschau erstellen“ oder der ausdrückliche Neuversuch startet die Arbeit. Der Renderer erhält die Inhaltswerte, die Version und höchstens die vorbereiteten Pixel des gewählten Posters. Er erzeugt eine deckende sRGB-PNG mit 8 Bit je Kanal. Die Vorschau zeigt die aus genau diesen bereinigten Bytes in voller Größe dekodierte Karte. Nur dieselben Bytes dürfen im bisherigen Freigabeweg angeboten werden.

Jede Motivänderung entwertet den alten Auftrag auch bei gleichem Text. Die Freigabe setzt bis zur Datenabholung die gültige Öffnung, Leseberechtigung, Perspektive, Profilaktivierung, Gruppe, Revision, Jahr, Bedienidentität, Motivrevision, Version und Vorschauidentität voraus. A → B → A reaktiviert keinen früheren Stand. Eine entzogene Bildfreigabe sperrt die Vorschau und die noch ausstehende Übergabe sofort. Ein fehlendes Bild erlaubt keine automatische Ersatzkarte. Der Editor bietet die ausdrückliche Korrektur und anschließend eine neue Vorschau an. Die Titelabwahl löscht auch bei der Fehlerkorrektur synchron die Bildwahl und den zugehörigen Auftrag. Eine erneute Titelwahl beginnt wieder ohne Cover.

[Entscheidungen und Abnahme](../PR_NOTES/TMC_FILMJAHR_PR07.md)

## Filmjahr · PR 08/09 · Bildformat und Übergabe · 22.12.2026

Diese Ergänzung erweitert die bisherige feste PNG-Geometrie der Jahreskarte auf zwei zulässige Formate. Karteninhalt 1, Textformat 1, die bisherigen Regeln des Ticketlayouts 2 für 4:5 und die Motivfreigabe 1 bleiben gültig. Für 9:16 kommt eine eigene Komposition hinzu. Die Freigabe bietet weiterhin genau ein Bild an.

### Auswahl und Lebensdauer

- Jede neue Karte beginnt mit „Karte · 4:5“. Vor der Vorschau kann die Person „Story · 9:16“ wählen. Das Bildformat gehört ausschließlich zum Entwurf in dieser Öffnung. Es belegt keinen Highlight-Platz und verändert weder Kartentext noch Titel- oder Coverzulassung. Ohne gesonderte gültige Motivfreigabe bleibt der Kinosaal das verfügbare Motiv.
- Die erneute Wahl desselben Formats ist wirkungslos. Eine Änderung verwirft sofort den alten Auftrag einschließlich Bildleser, Bedienidentität, Vorschau und noch abrufbarer Freigabedaten. Das gilt auch bei 4:5 → 9:16 → 4:5 und in Gegenrichtung. Alle früheren Antworten und Fehler verfallen. „Auswahl ändern“ erhält die weiterhin zulässige Auswahl. Schließen verwirft den Entwurf.
- Erst „Vorschau erstellen“ oder der bewusste Neuversuch startet die Arbeit. Drehung, Größenänderung und erneutes Anzeigen lösen weder einen zusätzlichen Renderauftrag noch eine Freigabe aus.

### Verbindliche Rastergrenzen

| Auswahl | Pixel | Arbeitsfläche in Byte | PNG höchstens in Byte |
| --- | --- | --- | --- |
| Karte · 4:5 | 1080 × 1350 | 5.832.000 | 7.290.000 |
| Story · 9:16 | 1080 × 1920 | 8.294.400 | 10.368.000 |

Die Bildmaße bestimmt der typisierte Auftrag. IHDR, ImageIO-Eigenschaften und dekodiertes Einzelbild müssen genau dazu passen. Auch eine gültige Datei des jeweils anderen Formats ist abzuweisen. Vor Dekodierung gelten die Datenobergrenze von fünf Byte pro Zielpixel, die bisherige PNG-Signatur und die Positivliste aus IHDR für deckendes 8-Bit-RGB, genau einem sRGB-Block, IDAT und abschließendem IEND. Metadaten, Transparenz, Animation und angehängte Inhalte sind ausgeschlossen. Der gemeinsame Rasterworker zeichnet ausschließlich das gewählte Bild. Die Arbeitsfläche mit vier Byte je Pixel und die Dateigrenze sind unterschiedliche Größen.

### Freigabe im ursprünglichen Fenster

YearInReviewShareTicket bindet zusätzlich zur bisherigen Berechtigung die Geometrie, die Vorschauidentität und die tatsächlich geprüften Maße. Die sichtbare Taste gehört zur aktiven Statistiköffnung und ihrem AppRatingHandoffCoordinator. Reservierung, Präsentation und jeder spätere Abruf prüfen den jeweiligen Besitz. Auf dem iPad folgt die Verankerung der tatsächlichen Quelltaste bei Drehung und Größenwechsel. Ein bereits geöffneter Systemdialog darf die Taste verdecken. Eine fremde Öffnung oder ein inzwischen abgelöster Anker berechtigen zu keiner Übergabe.

Es gibt genau eine Repräsentation public.png mit neutralem Jahresnamen wie Filmjahr-2026.png. Sie liefert die vollständigen bereits geprüften Bytes der sichtbaren Vorschau. Die App fügt weder weitere Bildtypen noch Links, Begleittext oder eine zweite Datei hinzu. Der bisherige Umgang mit Abbruch, Fehler, spätem Ergebnis und tatsächlichem Ende des Dialogs bleibt verbindlich. Eine gültige Vorschau kann nach Abbruch erneut verwendet werden. Bereits abgerufene Kopien bleiben außerhalb des Zugriffs der App. Die App bestätigt keine Veröffentlichung oder Ablage.

[Gestaltung und Abnahme](../PR_NOTES/TMC_FILMJAHR_PR08.md)

## Filmjahr · PR 09/09 · Integrierte Nachweise · 22.12.2026

Eine Story einschließlich Tipp, Auflösung, Wiederholung, Bildwahl und Übergabe verändert keine Bewertung, keinen Entwurf, keine Sichtung und keine Gruppen-, Backlog-, Journal- oder Sync-Daten. Beide Perspektiven verwenden weiter genau die Belege der gültigen Öffnung. Bereits zugelassene Lesefassung und PNG bleiben bis zur Rücknahme derselben Freigabe identisch. Bei Widerruf einer Coverfreigabe bleibt ein unabhängiger Sammlungsexport in einem anderen Fenster gültig.

Die Sitzung mit PerformanceCollection v1 und die neue Bildmessung haben getrennte Ausgangsdaten, Messpunkte und Berichte. Die v1-Anforderungen einschließlich Standardkarte, Datumskorrektur, Quellzählern und Dateihashes bleiben unverändert. Im Bildlauf werden je Öffnung nur die Motive des sichtbaren Ausschnitts angefragt. Die erste lokale Index- und Katalogbildung bleibt eine eigene, abbrechbare Arbeit. Kaltstart mit ausdrücklicher Bildaktion und erneute Öffnung mit warmem Bildspeicher sind getrennt auszuweisen.

[Bedingungen und Messgrößen](../PR_NOTES/TMC_FILMJAHR_PR09.md) · [Abnahme](../PR_NOTES/TMC_FILMJAHR_PR09_ABNAHME.md)
