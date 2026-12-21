# Sammlung und Bewertungen exportieren · Dateiformat v1

**JSON** eignet sich zum Weiterverarbeiten mit allen Texten und Listen. **CSV** eignet sich für Tabellen. Wähle das Trennzeichen passend zum Import in dein Tabellenprogramm. Jede Vorbereitung ergibt höchstens eine Datei.

## Was kommt in die Datei?

Öffne **Einstellungen → Export → Sammlung exportieren**. Du findest das Ziel auch über die Suche im Einstellungen-Tab, etwa mit „CSV“. Am Anfang sind „Gesehen und Backlog“, „Nur Filme“ und „JSON“ gewählt. Alle drei Zusatzfelder sind aus.

- „Nur meine Bewertungen“ setzt ein eindeutig gewähltes Mitglied voraus. Unklare eigene Beiträge bleiben draußen. Die ausgewählten Filme bleiben auch ohne passende Beiträge in der Datei.
- „Alle Clubbewertungen“ enthält jeden lokal veröffentlichten Beitrag im gewählten Umfang. Dazu gehören ältere und mehrfache Bewertungen, reine Texte, einzelne Kriterien und Beiträge ohne zuordenbares Profil.
- Bei Bewertungen mit Backlog musst du über die im Filmdetail verborgenen Beiträge entscheiden. „Einschließen“ gibt sie im gewählten Umfang frei. „Ausschließen“ behält die Filme. Bei ausschließlicher Wahl des Backlogs bleiben dann nur Filme. Die Sperre im Filmdetail bleibt bestehen.
- „Alle Clubbewertungen mit Namen und Kommentaren“ wählt genau diese drei Optionen. Entscheide separat über **Sichtungsorte** und **verborgene Bewertungen im Backlog**. Nimm nur die Daten auf, die das Ziel wirklich bekommen soll.

**Datei vorbereiten** zeigt Auswahl, Zeitpunkt, Dateigröße und Anzahlen. **In Dateien sichern** öffnet die Ordnerwahl. **Teilen** öffnet die iOS-Freigabe für weitere Ziele. Kontrolliere die Kopie am Ziel. Dort kann sie auch nach einer Änderung oder Löschung in der App erhalten bleiben.

Die Datei zeigt den veröffentlichten Stand der aktuellen Gruppe auf diesem Gerät. Lokal angenommene Änderungen und Löschungen gelten schon vor der Synchronisation. Änderungen anderer Geräte können noch fehlen. Entwürfe, gelöschte oder ersetzte Fassungen, andere Gruppen, interne Kennungen, Kontodaten, CloudKit-Felder, Freigabelinks und Bilder bleiben außen vor. Die Datei enthält weder eine Versionshistorie noch eine Möglichkeit zur Wiederherstellung in der App.

## Felder nachschlagen

In JSON steht die Auswahl unter `selection`. Jeder Eintrag in `films` hat ein eigenes Array `ratings`. Ein Beitrag enthält das Objekt `scores`. Auch leere Film- und Beitragslisten sind Arrays. Die CSV-Tabelle löst diese Struktur in 35 Spalten auf. In der Spalte `ratings` steht die Auswahl, die einzelne Bewertung folgt ab `ratingKey`.

| Feld | Bedeutung |
| --- | --- |
| `schemaVersion` | Ganzzahl 1. Andere Versionen können andere Regeln haben. |
| `exportedAt`, `timeZone` | Zeitpunkt der Vorbereitung in UTC und die für die Sichtungstage verwendete Zeitzone. |
| `movies` | `both` für beide Listen, `watched` für Gesehen, `backlog` für Backlog. |
| `ratings` in der Auswahl | `none` für Filme ohne Bewertungen, `mine` für eigene, `all` für alle Clubbewertungen. |
| `backlogRatings`, `reviewerNames`, `comments`, `locations` | Jeweils `true` für eingeschlossen und `false` für ausgeschlossen. Die Reihenfolge steht für Backlog-Bewertungen, Namen, Kommentartexte und Sichtungsorte. |
| `rowType` | Nur CSV. `rating` für genau einen Beitrag. `movie` für einen Film ohne ausgewählte Beiträge. |
| `filmKey`, `list` | Filmkürzel und Liste des Films, `watched` oder `backlog`. |
| `title`, `year`, `tmdbId` | Titel und Jahr als Text. Falls vorhanden, die positive öffentliche TMDb-Filmnummer als ganze Zahl. |
| `watchedDate`, `watchedDay` | Sichtungszeitpunkt in UTC und örtlicher gregorianischer Kalendertag in der angegebenen Zeitzone. |
| `watchedLocation`, `addedAt` | Freigegebener Sichtungsort nur für Gesehen und Zeitpunkt der Aufnahme in die Sammlung. |
| `genres`, `directors`, `cast` | Listen der gespeicherten Genres, Regie- und Besetzungsnamen in ihrer ursprünglichen Reihenfolge. |
| `ratingKey`, `profileKey` | Beitragskürzel und, soweit zuordenbar, Profilkürzel. |
| `reviewerName`, `updatedAt` | Bei Freigabe erscheint der gespeicherte Name, auch in früherer Schreibweise. Der Änderungszeitpunkt bezieht sich auf den Beitrag. |
| `fazitScore` | Gespeichertes Fazit, üblicherweise 1 bis 10 Punkte. |
| `action`, `suspense`, `emotion`, `humor`, `music`, `ambition`, `erotic` | Action, Spannung, Emotion, Humor, Musik, Anspruch und Erotik. Üblich sind 1 bis 3 Sterne. Eine gespeicherte 0 steht für keine vergebenen Sterne. Frühere abweichende Werte bleiben erhalten. |
| `comment` | Vollständiger gespeicherter Text bei Freigabe, einschließlich Leerzeichen und Zeilenumbrüchen. Ohne Textfreigabe bleibt auch ein reiner Textbeitrag als Beitrag erhalten. |

Zeitpunkte enden mit `Z` für UTC und enthalten drei Millisekundenstellen. Die Rundung bleibt innerhalb derselben Sekunde. Im Beispiel ist der **31. Dezember 2025 um 23:15 Uhr UTC** in Berlin bereits der **1. Januar 2026**. Fehlt der Sichtungszeitpunkt, bleiben beide Sichtungsfelder leer. Weder das Änderungsdatum noch der Tag der Aufnahme ersetzt ihn. Für die Listenzuordnung zählt `list`, auch wenn ein vorgemerkter Film noch ein früheres Datum hat.

**Kürzel gelten nur innerhalb einer Datei.** Die Nummern für Filme (`F`), Beiträge (`R`) und Profile (`P`) beginnen bei jeder Ausgabe von vorn. Ein sicher zugeordnetes Profil behält in derselben Datei sein Kürzel. Gleichnamige können verschiedene Kürzel haben. Bei fehlender Zuordnung bleibt das Profilkürzel leer. Daraus lässt sich weder die Person noch die Anzahl unterschiedlicher unbekannter Personen ableiten. Vergleiche keine Kürzel zwischen Dateien. Auch ohne freigegebene Namen können Kürzel, Zeiten, Orte, Filme und Freitext Personen erkennbar machen.

## So zählst du richtig

Gesehen kommt vor Backlog. Innerhalb der Listen und je Film bleibt die vorhandene Reihenfolge erhalten. In JSON zählst du die Elemente in `films` und summierst die Längen der jeweiligen `ratings`-Arrays.

In CSV zählst du **verschiedene `filmKey`** für die Filme und **Datensätze mit `rowType` gleich `rating`** für die Beiträge. Titel, TMDb-Nummer und Profilkürzel sind dafür ungeeignet. Jeder Beitrag wiederholt die Filmdaten. Ein Film ohne ausgewählte Beiträge erhält genau eine Zeile vom Typ `movie` mit 13 leeren Zellen ab `ratingKey`. Die Kopfzeile zählt separat. Zeilenumbrüche innerhalb eines Kommentars beginnen keinen Datensatz.

Die drei Beispiele zeigen denselben frei erfundenen Bestand. Ein gesehener Film hat zwei Beiträge, ein vorgemerkter Film keinen und der zweite vorgemerkte Film einen Beitrag ohne Profilkürzel. Das ergibt **3 Filme, 3 Beiträge und 4 CSV-Datenzeilen**. Beim Ausschließen der Backlog-Bewertungen würde der letzte Datensatz zu `movie`. Es blieben **3 Filme, 2 Beiträge und weiterhin 4 Datenzeilen**.

## Fehlende und leere Werte unterscheiden

| Bedeutung | JSON | CSV nach dem Einlesen der Zelle |
| --- | --- | --- |
| Unbekannt oder nicht freigegeben | `null` | Leere Zelle |
| Gespeicherter leerer Text | `""` | `TMC_TEXT\|` |
| Gespeicherte leere Namensliste | `[]` | `[]` |
| Gespeicherte Zahl 0 | `0` | `0` |

Die Freigabefelder helfen bei der Deutung. Steht `comments` auf `false`, kannst du aus einem fehlenden Kommentar nicht schließen, ob jemand Text geschrieben hat.

### JSON

Die App schreibt ein einziges kompaktes Objekt in UTF-8 ohne Startmarkierung (BOM) und ohne abschließenden Zeilenumbruch. Hier ist es zum Lesen eingerückt.

```json
{
  "schemaVersion": 1,
  "exportedAt": "2026-02-01T10:15:30.000Z",
  "timeZone": "Europe/Berlin",
  "selection": {
    "movies": "both",
    "ratings": "all",
    "backlogRatings": true,
    "reviewerNames": true,
    "comments": true,
    "locations": true
  },
  "films": [
    {
      "filmKey": "F000001",
      "list": "watched",
      "title": "Morgen, überm Fluss",
      "year": "2024",
      "tmdbId": null,
      "watchedDate": "2025-12-31T23:15:00.000Z",
      "watchedDay": "2026-01-01",
      "watchedLocation": "Saal A",
      "addedAt": "2025-11-02T18:00:00.000Z",
      "genres": ["Drama", "Musik"],
      "directors": ["Demo, D."],
      "cast": [],
      "ratings": [
        {
          "ratingKey": "R000001",
          "profileKey": "P000001",
          "reviewerName": "Test A",
          "updatedAt": "2026-01-02T15:00:00.000Z",
          "fazitScore": 8,
          "scores": {
            "action": null, "suspense": null, "emotion": null, "humor": null,
            "music": null, "ambition": null, "erotic": null
          },
          "comment": "=Zugabe\n\"Ja\"; gern!"
        },
        {
          "ratingKey": "R000002",
          "profileKey": "P000002",
          "reviewerName": "Test B",
          "updatedAt": null,
          "fazitScore": null,
          "scores": {
            "action": 3, "suspense": null, "emotion": null, "humor": 0,
            "music": 3, "ambition": null, "erotic": null
          },
          "comment": ""
        }
      ]
    },
    {
      "filmKey": "F000002",
      "list": "backlog",
      "title": "Wolkentakt",
      "year": "",
      "tmdbId": null,
      "watchedDate": null,
      "watchedDay": null,
      "watchedLocation": null,
      "addedAt": null,
      "genres": null,
      "directors": null,
      "cast": null,
      "ratings": []
    },
    {
      "filmKey": "F000003",
      "list": "backlog",
      "title": "Licht im Koffer",
      "year": "2025",
      "tmdbId": null,
      "watchedDate": null,
      "watchedDay": null,
      "watchedLocation": null,
      "addedAt": null,
      "genres": [],
      "directors": null,
      "cast": null,
      "ratings": [
        {
          "ratingKey": "R000003",
          "profileKey": null,
          "reviewerName": "Test Gast",
          "updatedAt": null,
          "fazitScore": null,
          "scores": {
            "action": null, "suspense": null, "emotion": null, "humor": null,
            "music": null, "ambition": null, "erotic": null
          },
          "comment": "TMC_TEXT|Bleibt."
        }
      ]
    }
  ]
}
```

### CSV und die Markierung für Text

Beide Varianten verwenden UTF-8 mit einer BOM (`EF BB BF`) am Dateianfang. Jeder Datensatz endet mit CRLF, auch der letzte. Hier sind die Datensätze als lesbarer Text ohne Datei-BOM dargestellt. Ein CSV-Leser muss doppelte Anführungszeichen innerhalb der Zellen und mehrzeilige Texte beachten. Lies `genres`, `directors` und `cast` nach dem CSV-Einlesen als JSON-Listen. So bleibt „Demo, D.“ genau ein Name.

Die zusätzliche Markierung `TMC_TEXT|` hilft gegen die Ausführung von Text als Tabellenformel. Sie steht vor echtem Leertext, einem bereits so beginnenden Text und potenziellen Formelanfängen wie `=`, `+`, `-`, `@`, ihren Vollbreitenformen, Tabulator und Zeilenumbruch. Auch solche Anfänge hinter Leerraum oder unsichtbaren Zeichen werden erfasst. Eine Zahl und die Namen innerhalb einer JSON-Liste erhalten diese Markierung nicht.

**In der Tabelle die Markierung stehen lassen.** Für eine eigene Auswertung als reinen Text erst die CSV-Zellen lesen und dann in Textfeldern genau ein führendes `TMC_TEXT|` entfernen. Alle übrigen Zeichen bleiben erhalten. So ergibt `TMC_TEXT|TMC_TEXT|Bleibt.` den ursprünglichen Kommentar `TMC_TEXT|Bleibt.`. Die Beispiele enthalten je vier markierte Zellen, drei Kommentare und ein leeres Filmjahr. Wiederholte Filmfelder zählen pro markierter Zelle. Automatische Umwandlungen oder erneutes Speichern können den Schutz aufheben.

Bei bestimmten Steuerzeichen, etwa einem Nullzeichen, kann CSV den Text nicht zuverlässig übertragen. Verwende dann JSON. Für jedes Format gilt eine Grenze von **32 MiB (33.554.432 Byte)** pro Datei. Bei einem Fehler erhältst du keine Teildatei.

### CSV · Semikolon

```csv
"schemaVersion";"exportedAt";"timeZone";"movies";"ratings";"backlogRatings";"reviewerNames";"comments";"locations";"rowType";"filmKey";"list";"title";"year";"tmdbId";"watchedDate";"watchedDay";"watchedLocation";"addedAt";"genres";"directors";"cast";"ratingKey";"profileKey";"reviewerName";"updatedAt";"fazitScore";"action";"suspense";"emotion";"humor";"music";"ambition";"erotic";"comment"
"1";"2026-02-01T10:15:30.000Z";"Europe/Berlin";"both";"all";"true";"true";"true";"true";"rating";"F000001";"watched";"Morgen, überm Fluss";"2024";"";"2025-12-31T23:15:00.000Z";"2026-01-01";"Saal A";"2025-11-02T18:00:00.000Z";"[""Drama"",""Musik""]";"[""Demo, D.""]";"[]";"R000001";"P000001";"Test A";"2026-01-02T15:00:00.000Z";"8";"";"";"";"";"";"";"";"TMC_TEXT|=Zugabe
""Ja""; gern!"
"1";"2026-02-01T10:15:30.000Z";"Europe/Berlin";"both";"all";"true";"true";"true";"true";"rating";"F000001";"watched";"Morgen, überm Fluss";"2024";"";"2025-12-31T23:15:00.000Z";"2026-01-01";"Saal A";"2025-11-02T18:00:00.000Z";"[""Drama"",""Musik""]";"[""Demo, D.""]";"[]";"R000002";"P000002";"Test B";"";"";"3";"";"";"0";"3";"";"";"TMC_TEXT|"
"1";"2026-02-01T10:15:30.000Z";"Europe/Berlin";"both";"all";"true";"true";"true";"true";"movie";"F000002";"backlog";"Wolkentakt";"TMC_TEXT|";"";"";"";"";"";"";"";"";"";"";"";"";"";"";"";"";"";"";"";"";""
"1";"2026-02-01T10:15:30.000Z";"Europe/Berlin";"both";"all";"true";"true";"true";"true";"rating";"F000003";"backlog";"Licht im Koffer";"2025";"";"";"";"";"";"[]";"";"";"R000003";"";"Test Gast";"";"";"";"";"";"";"";"";"";"TMC_TEXT|TMC_TEXT|Bleibt."
```

### CSV · Komma

```csv
"schemaVersion","exportedAt","timeZone","movies","ratings","backlogRatings","reviewerNames","comments","locations","rowType","filmKey","list","title","year","tmdbId","watchedDate","watchedDay","watchedLocation","addedAt","genres","directors","cast","ratingKey","profileKey","reviewerName","updatedAt","fazitScore","action","suspense","emotion","humor","music","ambition","erotic","comment"
"1","2026-02-01T10:15:30.000Z","Europe/Berlin","both","all","true","true","true","true","rating","F000001","watched","Morgen, überm Fluss","2024","","2025-12-31T23:15:00.000Z","2026-01-01","Saal A","2025-11-02T18:00:00.000Z","[""Drama"",""Musik""]","[""Demo, D.""]","[]","R000001","P000001","Test A","2026-01-02T15:00:00.000Z","8","","","","","","","","TMC_TEXT|=Zugabe
""Ja""; gern!"
"1","2026-02-01T10:15:30.000Z","Europe/Berlin","both","all","true","true","true","true","rating","F000001","watched","Morgen, überm Fluss","2024","","2025-12-31T23:15:00.000Z","2026-01-01","Saal A","2025-11-02T18:00:00.000Z","[""Drama"",""Musik""]","[""Demo, D.""]","[]","R000002","P000002","Test B","","","3","","","0","3","","","TMC_TEXT|"
"1","2026-02-01T10:15:30.000Z","Europe/Berlin","both","all","true","true","true","true","movie","F000002","backlog","Wolkentakt","TMC_TEXT|","","","","","","","","","","","","","","","","","","","","",""
"1","2026-02-01T10:15:30.000Z","Europe/Berlin","both","all","true","true","true","true","rating","F000003","backlog","Licht im Koffer","2025","","","","","","[]","","","R000003","","Test Gast","","","","","","","","","","TMC_TEXT|TMC_TEXT|Bleibt."
```

[Datei lokal sichern, prüfen und als Text importieren](TMC_EXPORT_PR08_PRAXISCHECK.md) · [Technischer Vertrag](../Contracts/COLLECTION_EXPORT_CONTRACT.md)
