# Empfehlungen für Filme

Stand 17.12.2026 · Roadmap 7 · PR 02/11 · FIX15 · Heuristik 1

Dieser Vertrag trennt vorhandenes Discovery-Verhalten, implementierte Berechnung
und spätere Anschlüsse. Bei einer Änderung der Formel, Grenzen oder Gewichtung
die Version in `MovieTasteHeuristic` anheben und Beispiel sowie Tests fortschreiben.

## PR02 · FIX15 · Gesamtabnahme

Die Unit-Suite auf FIX14 bestand vollständig. Die beiden offenen
UI-Tests betreffen die Darstellung von Synchronisierungsfehlern und
die Tageswahl im Kalender. Weder der Abruf der Diagnoseansicht noch
die Auswahl eines Kalendertags erzeugt eine Bewertung oder verändert
die Herkunft der Treffer. FIX15 beschränkt sich auf den UI-Testweg
und dessen Nachlauf. Profildaten, TMDb-Transport, Cache, lokale
Projektion und Kartenreihenfolge bleiben unverändert.

## PR02 · FIX14 · Abnahme des Tabwechsels auf dem iPad

Der Wechsel von „Entdecken“ zu „Statistik“ über Tableiste oder
Seitenleiste ist reine Navigation. Er gilt weder als Bewertung für
das Profil noch als Herkunftsbeleg für einen Treffer. FIX14 betrifft
ausschließlich die Bedienung der adaptiven Einstellungstests und deren
Nachlauf. Die Regeln für TMDb-Quellen, Cache, lokale Projektion,
Reihenfolge und Karten sowie die Heuristik aus PR01 gelten unverändert.

## PR02 · FIX13 · UI-Prüfung von Sammlung und Entwürfen

Das Aufrufen einer Filmzeile, die Pull-Geste und das Fortsetzen eines
Entwurfs bleiben ohne eigene Bedeutung für die Geschmacksevidenz. Die
UI-Tests verwenden ausschließlich lokale Testdaten. Die geänderten
Gesten führen keine direkte Aktualisierung oder Abgabe aus. An produktiven
Anfragen, Herkunftsbelegen, Cache, Filtern, Reihenfolge, Karten und
Heuristik ändert sich nichts. Die native Abnahme der drei Fälle steht aus.

## PR02 · FIX12 · Filmauswahl und Entwurf

Das Navigationsziel der Filmsammlung ist eine lokale Filmauswahl mit
Gruppenaktivierung. Öffnen, Zurückkehren, Behalten und erneutes Anzeigen
desselben Films liefern weder eine eigene Bewertung noch eine TMDb-Quelle.
Das Lesen eines fortgesetzten Entwurfs bleibt ohne Einfluss auf das
Geschmacksprofil. Der Nachlauf prüft diese Bedienwege getrennt von der
Discovery-Logik. Anfrageplan, Quellenbelege, Cache, Filter, Reihenfolge,
Poster und Karte bleiben unverändert. Die lokale Rangfolge und persönliche
Begründungen bleiben für spätere Schritte vorgesehen.

## PR02 · FIX11 · Grenzen der UI-Abnahme

Eine geänderte Auswahl im Abschlussformular, ein abgebrochener
Schließversuch, die Anzeige eines Filmdetails und eine weitere Eingabe
während der Entwurfsbereinigung liefern keine neue Bewertung. Für den
Geschmack bleibt der publizierte Bestand der aktuellen Gruppe maßgeblich.
Die UI-Prüfung verlangt weiterhin genau eine Abgabe und einen separat
wieder lesbaren Entwurf mit der übernommenen Bewertungsbasis.

Die Korrekturen am Split, am Kalender und an den Testhilfen ändern weder
Anfrageplan, Herkunft, gemeinsame Antworten und Cache noch lokale Filter,
Reihenfolge oder Karten. Lokales Ranking und persönliche Gründe bleiben
späteren Schritten vorbehalten. Die native Abnahme von FIX11 steht aus.

## PR02 · FIX10 · Abgabe und spätere Eingabe

Bei einer Navigation während des Speicherns bleibt die lokal übernommene
Bewertung der einzige neue Beitrag. Während der Bereinigung eingegebene
Änderungen bleiben bis zur nächsten ausdrücklichen Abgabe im Entwurf.
Die Anpassung der Entwurfsbasis erzeugt keine weitere Bewertung.
Ein Wechsel der Filmspalte, eine Aktualisierung oder die Anzeige eines
entfernten Push-Ziels liefert ebenfalls keine Geschmacksevidenz.
PR02-FIX10 ändert weder TMDb-Anfrageplan und Quellen noch Reihenfolge,
Cache, Poster oder die Berechnung aus PR01.

## PR02 · FIX09 · Abnahme der isolierten Testumgebung

Die Testumgebung setzt den Beobachter für angehaltenes Entfernen
erst nach der Initialisierung aller Modelle. Der Beobachter meldet
ausschließlich den Zustand der Testablage. Er erzeugt keine Bewertung
und liefert keine Daten für Profil, TMDb-Herkunft oder Rangfolge.
Die Regeln von PR01 und PR02 bleiben gültig. Ein Abbruch vor dem
Start der Tests lässt deren Abnahme offen.

## PR02 · FIX08 · Bedienung und Datengrenze

Ein angehaltener Schreibvorgang, „Weiter bearbeiten“, das Öffnen
einer Mitgliedsauswahl und ein wiederaufgenommener Filmabendabschluss
erzeugen keine Bewertung. Eine begonnene Eingabe bleibt dem bestehenden
Entwurf zugeordnet. Bei der Abgabe zählt weiterhin nur der publizierte
Bestand der aktuellen Gruppe. Die vormals betroffene Filmliste bestätigt
eine Löschung ausschließlich für die gespeicherten IDs ihrer Aktivierung.

Die UI-Prüfung wählt Sichtungsjahr, aktive Sortierung und Statistikblatt
gezielt aus. Diese Bedienhandlungen liefern keine Empfehlungssignale.
PR02 behält Herkunft, öffentliche Schlüssel, Antwortdaten, Transportbudget,
Filter und Reihenfolge bei. Lokales Ranking und Gründe bleiben spätere
Schritte. Ein UI-Abbruch ist kein Nachweis eines fehlenden TMDb-Ursprungs.

## PR02 · FIX07 · Gruppenidentität bei der lokalen Ablage

Eine Gruppen-UUID bleibt unabhängig von der Schreibweise ihres
Verzeichnisses derselbe Entwurfsschlüssel. Die Wahl des vorhandenen
Ordners stellt keine Zugangsprüfung dar und ändert den aktiven
Gruppenkontext nicht. Mehrdeutige Entwurfsdateien bleiben unberührt.
Weder die Pfadentscheidung noch ein Entwurf liefern eine Stimme oder
einen Empfehlungsgrund. Profilberechnung, Herkunft, öffentliche Schlüssel,
Cache, Filterung und Kartenreihenfolge bleiben auf dem Stand von PR02.

## PR02 · FIX06 · Entwürfe im Gruppenbestand

Eine lokal gespeicherte Entwurfsdatei bleibt auch neben der Gesehen-Datei
vom publizierten Bewertungsbestand getrennt. Weder ein Schreibfehler
noch ein erfolgreicher Checkpoint oder eine erneute Bearbeitung erzeugen
einen Geschmacksbeleg. Der lokale Schlüssel und die tatsächliche
Bewertungsabgabe behalten ihre bisherigen Regeln.

Die Drehung mit geöffneter Tastatur prüft die Bedienbarkeit der Suche.
Es gibt keine Änderung an TMDb-Anfragen, Herkunft, Cache, Filter,
Kartenreihenfolge oder Heuristik. Das lokale Ranking bleibt offen.

## PR02 · FIX05 · Bedienung der Verbraucherseite

Die Lage des Clubkopfs, die Tastatur, das Aufklappen der Besetzung und
das Öffnen einer Person liefern keine Empfehlungssignale. Der gewählte
Darsteller bleibt ein Ziel der Filmansicht. Die Einstellung „Automatisch“
behält die bisherige regionale Auflösung. Der Schalter hat jetzt eine
eindeutige Kennung für die Bedienprüfung.

Das Scrollen im Gruppenblatt verifiziert keine Gruppe und startet keine
eigene Prüfung. Weiterhin entscheiden die vorhandenen Gruppen- und
Aktivierungsprüfungen, welcher lokale Kontext eine Antwort verwenden
darf. Die Regeln für Herkunft, gemeinsame Anfragen, Cache, lokale
Filterung und Trefferreihenfolge gelten unverändert. Das persönliche
Ranking bleibt einem späteren Schritt vorbehalten.

## PR02 · FIX04 · Entwurf und Abgabe getrennt nachweisen

Die Bestätigung eines lokalen Schreibvorgangs im isolierten Editortest
ist ausschließlich ein Nachweis für den Entwurf. Die Anzahl abgegebener
Bewertungen muss weiterhin null bleiben. Der Test erhält Kommentar
und Mitgliedsbezug über die Wiederholung hinweg. Aus der lokalen Sicherung
entstehen weder ein Geschmacksbeleg noch ein Grund für eine Empfehlung.
Der Nachweis zur Herkunft eines TMDb-Treffers bleibt davon unabhängig.
Quellen, Cache, Filter, Darstellung und Reihenfolge sind unverändert.

## PR02 · FIX03 · Abnahme nebenläufiger Bedienung

Ein geöffneter Bewertungsentwurf bleibt beim erneuten Lesen erhalten.
Der isolierte Test muss den unveränderten Kommentar vor und nach Ende
der Wiederholung sowie nach dem Wiederöffnen nachweisen. Die Zahl der
abgegebenen Bewertungen bleibt null. Damit gelangt dieser Entwurf
weiterhin nicht ins Geschmacksprofil.

Der Lauf `start` prüft zusätzlich die Erreichbarkeit von Filmabendaktionen.
Er enthält keine Prüfung der TMDb-Herkunft oder der Suchkarten. Die
erweiterte Suche bleibt ein eigener Lauf. FIX03 verändert weder die
Quellenpläne noch die Zuordnung von Belegen, Cachefristen, Filter,
Kartenreihenfolge oder die noch ausstehende lokale Rangfolge.

## PR02 · FIX02 · Grenzen der UI-Abnahme

Die acht ursprünglichen Suchtests waren am 15.12. auch im gesamten
UI-Target erfolgreich. Zwei weitere Wege sind davon getrennt zu prüfen.
Beim Drehen mit geöffneter Tastatur muss der Kontext unter der Navigation
bleiben. Beim Öffnen der Besetzung im Suchdetail muss die echte Personenaktion
erreichbar sein. Die weiteren Prüfungen für Trailer, Land und Anbieter
folgen erst nach der Rückkehr aus dem Personenziel.

Der gezielte Nachlauf `suche` aus FIX02 enthält diese beiden Wege, die
bisherigen acht Fälle und drei Geometrieprüfungen. Teil- und Cacheantworten,
Belege, lokale Filter und Reihenfolge bleiben unverändert. Die übrigen
Fehler der Gesamtprüfung sind separat in der Serienabnahme erfasst.

## PR02 · FIX01 · Abnahme der Suche

Die isolierte Großschriftprüfung verwendet weiterhin die reale Suchkarte,
die größte Barrierefreiheitsschrift, den vollständigen zugänglichen Titel
und die Backlog-Aktion mit mindestens 44 Punkten Höhe. Der Test muss
die aktive Schaltfläche tatsächlich antippen und die Rückmeldung
„Im Backlog“ abwarten. Eine nicht erreichbare Karte bleibt ein Testfehler.
Die Orientierung am zweiten Treffer gilt ausschließlich für die feste
Reihenfolge der lokalen Suchdaten. Sie hat keinen Einfluss auf die
Herkunft von Empfehlungen, die Cachepolitik oder eine spätere Rangfolge.

## Weg von der Bewertung zur Karte

| Stufe | Stand und Verantwortung |
|---|---|
| Gespeicherte Bewertung | Der bestehende MovieStore veröffentlicht den lokal angenommenen Stand einschließlich ausstehender Änderungen. |
| Projektion und Auswertung | PR 01 liefert `MovieTasteSource`, `MovieTasteInput` und `MovieTasteCalculator`. Ergebnisse enthalten persönliche Filmbelege, direkte Ausgangsfilme und eine nach Merkmalen indizierte Auswertung für die Zielgruppe. |
| Heutige Quellen | PR02 bewahrt für „Für euch empfohlen“ die tatsächlich beteiligten Ausgangsfilme, Endpunkte und Positionen. Anbieter, Trends, Kinofilme, Topliste und Popularität bleiben eigene Reihen. |
| Heutige Anzeige | Der bisherige Bestandsfilter und das Kartenlimit gelten je Verbraucher. Der Reihenkopf kann bei eindeutigem Ursprung dessen lokalen Titel zeigen. Teilergebnisse erhalten einen eigenen Hinweis und eine Wiederholungsaktion. |
| Spätere Quellenauswahl | Geeignete lokale Film-UUIDs des Profils auf tatsächlich verfügbare TMDb-IDs auflösen. Den öffentlichen Anfrageplan weiterverwenden. |
| Spätere lokale Rangfolge | Echte Kandidatenmerkmale mit dem lokalen Profil abgleichen. Treffermengen, Deduplizierung, aktuelle Bestandsausschlüsse und Limit koordinieren. Quellenherkunft, lokale Passung, Abdeckung und Widerspruch getrennt halten. Für fehlende Evidenz eine neutrale Alternative vorsehen. |
| Spätere Anzeige | Den passenden Beleg mit dem Treffer über die vorhandene Reihe zur Karte reichen. Der aktuelle Weg verläuft über `MovieSearchIdleContentView`, `MovieSearchDiscoveryShelfView`, `MovieSearchDiscoveryCardView` und `MovieSearchRecommendationCardView`. |

Die Geschmacksberechnung aus PR01 bleibt getrennt. `match` berechnet die
Übereinstimmung mit einer übergebenen Merkmalsmenge. PR02 führt weder
persönliche Gründe auf der Karte noch eine lokale Neusortierung ein.

## PR02 · Öffentliche Herkunft und lokale Titel

### Ein Plan pro Anfrage

`MovieDiscoverySeedBuilder` mischt weiterhin kürzlich gesehene und hoch
bewertete Filme nach `averageFazit ?? averageRating`. Nur positive TMDb-IDs
nehmen teil. Der Builder liefert höchstens fünf verschiedene IDs in der
bisherigen Reihenfolge. Der unveränderliche Plan im Request verwendet
davon bis zu drei mit den zugehörigen lokalen Titeln. Eingabevergleich,
Schlüssel und Transport verwenden diesen Plan. Für öffentliche Arbeit
werden nur die IDs übergeben. Die Varianten `seeds-<IDs>` und `no-seeds`
sowie die gesonderten Varianten anderer Reihen bleiben erhalten.

Pro Ausgangsfilm läuft seriell ein Abruf von Seite 1 des Endpunkts
`recommendations`. Das Budget endet nach 80 Rohplätzen. Auch Dubletten,
ungültige Darstellungen und später ausgeschlossene Treffer zählen mit.
Eine überschießende Seite wird an der Grenze abgeschnitten. Bei vollständig
erfolgreichen und insgesamt leeren Rohantworten folgt genau ein Abruf
`similar` auf Seite 1 für den ersten Ausgangsfilm. Bei leerem Plan erfolgt
kein Abruf. Weder lokale Ausschlüsse noch Fehler lösen Similar aus.
Es gibt keine Detailanfragen für einzelne Kandidaten.

### Belege und Beispiel

Ein `MovieDiscoveryOrigin` enthält die positive Kandidaten-ID, die
Ausgangsfilm-ID aus dem Plan, die Quellart und die ab 1 gezählte Position
auf der unveränderten Seite. Pro Film, Ausgangsfilm und Quellart gilt die
erste gültige Position. Ein wiederholter Treffer behält seine erste gültige
Darstellung. Leerer Titel, nichtpositive ID, nichtendlicher TMDb-Wert oder
Selbstverweis ergeben keinen gültigen Treffer. Widersprechen sich gelieferte
Genre-Mengen, gilt das Merkmal als unbekannt. Das optionale `genre_ids` im
DTO braucht keine ergänzende Abfrage. Fehlende Angaben bleiben unbekannt.

| Ausgangsfilm | Rohseite in `MovieDiscoveryOriginFixture` | Neue Karten | Verbleibende Belege dieser Seite |
|---|---|---|---|
| 11 | 201, 202, 201 | 201, 202 | 201 auf 1, 202 auf 2 |
| 12 | 203, 201, 203 | 203 | 203 auf 1, 201 auf 2 |
| 13 | 204, 202 | 204 | 204 auf 1, 202 auf 2 |

Der öffentliche Bestand ist 201, 202, 203, 204 mit sechs Belegen.
Steht 201 bereits im Backlog und gilt das Limit zwei, erscheinen 202 und
203. Film 202 behält beide Quellen. Kein einzelner Ausgangsfilm erklärt
diese Reihe. Die öffentliche Antwort bleibt im Ereignis vor dem lokalen
Filter und dem Limit vollständig erreichbar.

### Vertrauensgrenze

`MovieDiscoveryResponse` kann `seedIDs` und `origins` enthalten.
`MovieDiscoveryStoredResponse.value(for:)` prüft die exakte Reihenfolge
des Plans und die Zuordnung aller Kandidaten. Pro Seitenplatz ist nur ein
Film zulässig. Die belegten Plätze müssen im Budget liegen und die
Reihenfolge der ersten gültigen Vorkommen reproduzieren. Similar ist nur
für die erste ID und ohne parallele Recommendations-Belege möglich.
Unlesbare Zusatzfelder, unvollständige oder widersprüchliche Belege lassen
die lesbaren Karten bis zur regulären Aktualisierung generisch erscheinen.
Ein früheres `seedTitle` wird beim Lesen ignoriert und nie zurückgeschrieben.
Alte positive und negative Dateien behalten Schlüssel und Fristen.

Nur wenn alle sichtbaren Treffer belegt sind und ihre Belege genau eine
Ausgangsfilm-ID nennen, erhält die Reihe den zugehörigen nichtleeren Titel
aus dem lokalen Plan des Verbrauchers. Profile, Bewertungen, Kommentare,
lokale Titel, Ausschlüsse und persönliche Gründe bleiben aus dem geteilten
Transport, den Cacheantworten und der Protokollierung heraus. Die
öffentlichen TMDb-Titel gehören zur Darstellung der Kandidaten.

### Abschluss, Zeit und Wiederholen

| Fall | Regel |
|---|---|
| Vollständig mit Treffern | Positiv speichern, 24 Stunden frisch und insgesamt sieben Tage nutzbar. Auch vollständig lokal ausgefilterte Rohdaten bleiben positiv. |
| Vollständig leer | Negativ speichern, sechs Stunden frisch und insgesamt 24 Stunden nutzbar. |
| Einzelne Quelle fehlerhaft | Weitere zulässige Quellen prüfen. Falsche Seite, widersprüchliche Leermeldung oder vollständig unbrauchbare nichtleere Seite gelten als Fehler. Keine Cacheänderung. |
| Brauchbarer vollständiger Stand bei Fehler | Zur Fehlerzeit erneut lesen und Frist prüfen. Noch gültige sichtbare vollständige Karten im Fenster ebenfalls schützen. Meldung und Retry bleiben auch im Sammelergebnis erkennbar. |
| Teiltreffer ohne vollständige sichtbare Karten | Vorübergehend im Fenster für höchstens 15 Minuten ab Abschluss behalten. Kein Frischestatus und kein Eintrag auf Disk. Erneut versuchen bleibt auch nach Ablauf möglich. Die Frist startet keinen Abruf. |
| Ausfall ohne Treffer | Fehlermeldung mit Wiederholung. Eine frühere negative Antwort bleibt nur innerhalb ihrer eigenen Frist nutzbar und verdrängt keine sichtbaren Teiltreffer. |
| Globaler Fehler oder Abbruch | Fehlender API-Key, ungültige Grund-URL und gesperrte Livezugriffe beenden die Reihe direkt. Abbruch bleibt Unterbrechung, auch nach Treffern. Der Sammelzugang markiert ihn separat. |

Die Zeitgrenzen sind einschließlich ihres Endzeitpunkts gültig. Erneut
prüfen bei Lieferung, Übernahme, Anzeige und Rückgabe des Sammelergebnisses.
Ein explizites `forceRefresh` fragt auch bei frischem Eintrag nach.
Der inkrementelle Weg revalidiert veraltete Einträge. `loadShelves` bleibt
endlich und gibt ohne explizite Anforderung auch nutzbare veraltete Einträge
direkt zurück. Abmeldung betrifft nur das jeweilige Abonnement. Gleiche
öffentliche Aufträge teilen einen Abruf. Es laufen höchstens zwei Reihen.

## Gültiger Bestand und Gruppe

- `MovieTasteSource.capture` liest synchron auf dem MainActor dieselben Movie-
  und Userstores nach abgeschlossener Veröffentlichung. Erwarteter
  `MovieRatingWriteContext`, aktive Mitgliederausrichtung und
  `groupActivationID` müssen stimmen. Reparatur, fehlerhafter Filmcache oder
  fehlgeschlagene Wiederherstellung des Bewertungsjournals dieser Gruppe
  liefern keinen gültigen Stand. Eine ausstehende Cloud-Bestätigung ist zulässig.
- Die Rohlisten sind eine kurzlebige Wertkopie. `input()` benötigt keinen
  Storezugriff. Grundlage ist ausschließlich die veröffentlichte Gesehen-Liste.
  Beide lokalen Speichererfolge, auch `.savedPendingSync`, und angenommene
  Löschungen wirken mit der nächsten Momentaufnahme. Kein erneutes Lesen von
  Dateien, Journalen, Rohentwürfen oder Cloud-Snapshots.
- Gruppen wie in `RatingDraftKey.canonicalGroupId` vergleichen. Lokales
  `nil` und die benannte Gruppe `default` unterscheiden. Ein leeres historisches
  Gruppenfeld darf seine Gruppe allein aus der gebundenen Liste erben. Fremde
  Felder, mehrfach vorkommende Film-UUIDs und Überschneidungen mit dem Backlog
  sperren die jeweilige Film-UUID. Zwei verschiedene lokale UUIDs bleiben auch
  bei gleicher TMDb-ID getrennt. Unbekanntes Sichtungsdatum bleibt `nil`.
- `.club` umfasst alle eindeutigen aktuellen Mitglieds-UUIDs. `.member`
  und `.subset` schneiden ihre Vorgabe mit dieser Menge. Mehrfach vorhandene
  Mitglieds-UUIDs sind unklar. Eine leere Auswahl bleibt leer. Für gültige
  Mitglieder ohne Zahlen bleibt ein Profil mit optionalem Mittelwert erhalten.

## Genau ein Beitrag je Film und Mitglied

1. Vor der Zielgruppenauswahl alle Mitglieder nach UUID und vollständigem
   Namensschlüssel indexieren. Der Schlüssel entfernt äußere Leerzeichen und
   Zeilenumbrüche und verwendet Kleinschreibung wie `OwnMovieRatingResolver`.
2. Echte aktuelle Reviewer-UUIDs haben Vorrang, auch bei Umbenennung. Fremde
   UUIDs fallen aus. Der Cloud-Merge erzeugt für Namen einen deterministischen
   Schlüssel. Einige ältere Lesepfade haben ihn im Beitrag materialisiert.
   Ein solcher Treffer ist allein kein Nachweis. Nur wenn genau das Mitglied
   mit dieser UUID den eindeutigen Namen trägt, darf der Beitrag die
   Legacy-Prüfung durchlaufen. Nie eine gespeicherte UUID auf ein anderes
   Mitglied übertragen. Die Herkunft ist im Datenformat nicht markiert.
   Nach einer Umbenennung kann ein ausschließlich mit dem alten Namenshash
   belegter Beitrag deshalb ausfallen. Die Originaldaten bleiben unverändert.
3. Für mehrere gesicherte Beiträge derselben UUID gilt die Zeitregel der
   Geschmacksstatistik. Ein bekanntes `updatedAt` schlägt ein fehlendes.
   Bei zwei bekannten Zeiten gewinnt die spätere. Bei Gleichstand oder zwei
   fehlenden Zeiten gewinnt der letzte Eintrag im ursprünglichen Array.
   Erst danach den Zahlenwert ermitteln. Neuer Text verdrängt eine ältere Zahl.
4. Ohne gesicherten UUID-Beitrag gilt die Eindeutigkeit des
   `OwnMovieRatingResolver` im vollständigen Namensbestand. Genau ein Mitglied
   und genau ein Altbeitrag zum nichtleeren Namen sind erforderlich. Keine
   Entwurfs-Baseline, keine Wahl des ersten Namens wie in der Statistik.
   Ein namensgleiches Mitglied außerhalb einer Teilgruppe bleibt relevant.

## Zahlen und Merkmale

`RatingCalculation.value(for:displayMode:)` verwendet fest `.fazitAverage`.
Das gespeicherte Fazit hat Vorrang. Fehlt es, ergibt der Mittelwert der
positiven Kriteriensterne geteilt durch drei und mal zehn genau eine Zahl.
Unbelegte Kriterien mit null fallen weg. Reiner Text und leere gespeicherte
Beiträge bleiben mit Herkunft und Beitrags-ID ohne Zahl erhalten. Die
allgemeine Ausgangsfilmauswahl verwendet weiter `averageFazit ?? averageRating`
auf Filmebene. Der individuelle Ersatzwert ändert diese Regel nicht.

Kriterien liegen separat je Beitrag und je Mitglied als Anzahl und mittlere
Sterne vor. Sie bringen keine zweite Stimme und belegen keine Eigenschaften
eines unbekannten Kandidaten. Kommentar, Darstellungsmodus, TMDb-Note und
Anzeigeschalter, Vorschlagende, Suchverlauf, Entwürfe und Abstimmungen gehen
nicht in den Rechner ein. Weder Sichtungsdatum noch Änderungszeit geben Punkte.

Eine positive ID zählt je Film und Rolle einmal. Gültige Genre-IDs haben
Vorrang. Nur ohne solche IDs gilt der exakte Katalog von
`MovieSelectionGenre.id(forExactName:)`. Regie und Besetzung benutzen positive
Personen-IDs in getrennten Rollen. Die ersten fünf unterschiedlichen gültigen
Besetzungs-IDs in gespeicherter Reihenfolge zählen. Für Keywords zählen nur
positive IDs. `MovieMetadataLoadedMoviePatch` bereinigt Namen und IDs getrennt.
Parallele Arraypositionen oder ähnliche Namen beweisen keine Zuordnung.

## Heuristik 1

| Größe | Regel |
|---|---|
| Vergleichsnote μ | Arithmetisches Mittel der persönlichen Zahlen über verschiedene lokale Filme. Ohne Zahl bleibt μ leer. |
| Filmabweichung | Persönliche Zahl minus μ. Positive und negative Film-UUIDs getrennt sammeln. Beträge unter 10⁻¹⁰ gelten als Rundungsnull. |
| Direkter Ausgangsfilm | Tatsächliches Fazit ab 8 für genau diesen Film, auch bei nur einer Zahl. Eine 10 aus Kriterien allein genügt dafür nicht. Keine Favoritenmarkierung. |
| Merkmal | Mindestens zwei Filme mit Zahl im Profil. Für ein Merkmal mit n verschiedenen Zahlenfilmen gilt D = (Mittelwert dieser Filme − μ) × n / (n + 3). Auch ein einziger Treffer innerhalb eines größeren Profils trägt vorsichtig bei. |
| Persönlicher Wert | D durch neun teilen und auf −1 bis +1 begrenzen. Neun ist die Spanne der Fazitskala. Beiträge und Rohwerte bleiben unverändert. |
| Mehrere Treffer | Pro Mitglied zuerst die belegten Werte innerhalb jeder Rolle mitteln, dann die belegten Rollen mitteln. Identische oder korrelierte Treffer werden nicht aufaddiert. |
| Club und Teilgruppe | Mittel der belegten persönlichen Werte. Jedes Mitglied zählt einmal. Die Anzahl seiner Filme bestimmt keine zusätzlichen Gruppenstimmen. |
| Abdeckung | Mitglieder mit einem Wert geteilt durch die aktuelle Zielgröße. Bei leerer Zielgruppe bleibt der Anteil undefiniert. Ein belegter Wert null zählt zur Abdeckung. |
| Widerspruch | Positive und negative Stimmen separat zählen. Mindestens eine pro Seite bedeutet Widerspruch, auch bei Mittelwert null. Ohne Treffer bleibt der Wert leer. |

Die Film- und Mitglieds-UUIDs bestimmen die Additionsreihenfolge, bei Treffern
Rolle und ID. Die ursprüngliche Reihenfolge der Bewertungen bleibt für die
beschriebene Gleichstandsentscheidung maßgeblich.

## Nachrechenbares Beispiel

Die sechs Filme aus `MovieTasteClubFixture` tragen abwechselnd Action und Drama.
Der erste hat kein bekanntes Sichtungsdatum. Ein Strich bezeichnet eine fehlende Zahl.

| Mitglied | Film 11 | 12 | 13 | 14 | 15 | 16 | μ | Action-Filme | D für Action |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Jan | 6 | 2 | – | – | – | – | 4 | 1 | (6 − 4) / 4 = 0,50 |
| Mira | 8 | 10 | – | – | – | – | 9 | 1 | (8 − 9) / 4 = −0,25 |
| Lea | 9 | 3 | 7 | 5 | 8 | 4 | 6 | 3 | (8 − 6) × 3 / 6 = 1 |
| Noa | Text | – | – | – | – | – | – | 0 | – |

Miras 10 stammt aus drei Sternen für Humor. Leas 5 stammt aus einem und zwei
Sternen bei einem weiteren unbelegten Kriterium. Für Film 12 bleibt der
allgemeine Fazitschnitt aus 2 und 3 bei 2,5. Für Action ergibt sich im Club
(0,50 − 0,25 + 1) / 9 / 3 = **5/108**. Abdeckung **3/4**, zwei positive
und eine negative Stimme. Für Jan und Mira allein gilt **1/72** bei
vollständiger Abdeckung. Für Lea ergeben Action und zwei ausschließlich in
Film 11 belegte Keywords zusammen (1 + 0,75) / 2 / 9 = **7/72**.

## Grenzen für Folge-PRs

Profil und Indizes leben nur für eine Berechnung. Für spätere asynchrone
Veröffentlichungen ursprüngliche Aktivierung, Mitgliederauswahl, aktuelle
Bewertungen und Metadaten sowie die fensterbezogene Reihengeneration erneut
prüfen. Ein Gruppenwechsel hin und zurück erteilt keine alten Rechte.
Persönliche Belege bleiben lokal. Vorhandene Cache-, Anfrage-, Länder-,
Anbieter- und Mitgliedschaftsregeln der Discovery weiterverwenden. Keine
Profilwerte in öffentliche Antwortcaches aufnehmen. Keine Aussagen zu
Spannung oder Humor aus unbekannten Kandidatendaten ableiten.

Testzuordnung und Abnahme stehen in den Notizen zu
[PR01](../PR_NOTES/TMC_EMPFEHLUNGEN_PR01.md) und
[PR02](../PR_NOTES/TMC_EMPFEHLUNGEN_PR02.md).
