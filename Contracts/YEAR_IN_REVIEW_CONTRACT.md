# Persönliche Club-Rückblicke und teilbare Karten

Stand 18.12.2026 · Roadmap 8 · PR 02/09 · Datenquelle und Clubregeln jeweils Version 1

## Vom Gesehen-Bestand zur Karte

| Schritt | Grundlage und Verantwortung | Stand |
| --- | --- | --- |
| Lokaler Bestand | Die gemeinsame Momentaufnahme bindet die veröffentlichten Filme und Mitglieder an dieselbe Aktivierung. | PR01 |
| Jahresdaten | Ein Index trennt Sichtungen nach Jahr und Monat, ordnet Beiträge zu und hält die entsprechenden Vorjahresmengen bereit. | PR01 |
| Unser Jahr | Clubkennzahlen aus den ausgewählten Film-IDs und ihren bereinigten Beiträgen ableiten. Je Kennzahl den Nenner und die belastbaren Belege behalten. | PR02 |
| Jahreswahl | Nur angebotene Jahre verwenden. Vor Übernahme und Anzeige die ursprüngliche Quelle, den lokalen Tag und das aktuelle Fenster prüfen. | Später |
| Mein Jahr | Das aktuelle Profil anhand der eindeutigen Mitglieds-ID prüfen. Nur dessen zugeordnete Beiträge verwenden. Ein Beitrag belegt keine Teilnahme am Filmabend. | Später |
| Vergleich | Die gleichen Regeln auf beide Zeitfenster anwenden. Lücken, fehlende Zahlen und echte Nullwerte auseinanderhalten. | Später |
| Karte | Nur ausdrücklich erlaubte Werte in eine eigene Vorschau übernehmen. Interne Schlüssel, Namen und private Belege bleiben in der App. Vor der bewussten Freigabe den Kontext erneut prüfen. | Später |

Die Schritte PR01 und PR02 starten keine Berechnung beim Appstart, bei
einem Refresh oder beim Wechsel eines Tabs. Nur Tests rufen den Rechner auf.
Sichtbare Navigation, Bildaufbereitung und Teilen folgen separat.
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
- Ein späterer asynchroner Verbraucher muss zusätzlich seine Generation,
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
