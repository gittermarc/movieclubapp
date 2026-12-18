# Persönliche Club-Rückblicke und teilbare Karten

Stand 18.12.2026 · Roadmap 8 · PR 01/09 · Datenquelle und Zeiträume, Version 1

## Vom Gesehen-Bestand zur Karte

| Schritt | Grundlage und Verantwortung | Stand |
| --- | --- | --- |
| Lokaler Bestand | Die gemeinsame Momentaufnahme bindet die veröffentlichten Filme und Mitglieder an dieselbe Aktivierung. | PR01 |
| Jahresdaten | Ein Index trennt Sichtungen nach Jahr und Monat, ordnet Beiträge zu und hält die entsprechenden Vorjahresmengen bereit. | PR01 |
| Unser Jahr | Clubkennzahlen aus den ausgewählten Film-IDs und ihren bereinigten Beiträgen ableiten. Je Kennzahl den Nenner und die belastbaren Belege behalten. | Später |
| Jahreswahl | Nur angebotene Jahre verwenden. Vor Übernahme und Anzeige die ursprüngliche Quelle, den lokalen Tag und das aktuelle Fenster prüfen. | Später |
| Mein Jahr | Das aktuelle Profil anhand der eindeutigen Mitglieds-ID prüfen. Nur dessen zugeordnete Beiträge verwenden. Ein Beitrag belegt keine Teilnahme am Filmabend. | Später |
| Vergleich | Die gleichen Regeln auf beide Zeitfenster anwenden. Lücken, fehlende Zahlen und echte Nullwerte auseinanderhalten. | Später |
| Karte | Nur ausdrücklich erlaubte Werte in eine eigene Vorschau übernehmen. Interne Schlüssel, Namen und private Belege bleiben in der App. Vor der bewussten Freigabe den Kontext erneut prüfen. | Später |

PR01 startet keine Berechnung beim Appstart, bei einem Refresh oder beim
Wechsel eines Tabs. Die API hat in diesem Schritt ausschließlich Testaufrufer.
Kennzahlen, sichtbare Navigation, Bildaufbereitung und Teilen folgen separat.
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
erneut. Mengen haben keine Rangfolge. Ein späterer Rechner muss Gleichstände
und die Reihenfolge der Ausgabe ausdrücklich festlegen.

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

[Beispiele, Testzuordnung und offene Prüfungen](../PR_NOTES/TMC_RUECKBLICK_PR01.md)
