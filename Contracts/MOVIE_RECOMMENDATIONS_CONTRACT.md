# Empfehlungen für Filme

Stand 14.12.2026 · Roadmap 7 · PR 01/11 · Heuristik 1

Dieser Vertrag trennt vorhandenes Discovery-Verhalten, implementierte Berechnung
und spätere Anschlüsse. Bei einer Änderung der Formel, Grenzen oder Gewichtung
die Version in `MovieTasteHeuristic` anheben und Beispiel sowie Tests fortschreiben.

## Weg von der Bewertung zur Karte

| Stufe | Stand und Verantwortung |
|---|---|
| Gespeicherte Bewertung | Der bestehende MovieStore veröffentlicht den lokal angenommenen Stand einschließlich ausstehender Änderungen. |
| Projektion und Auswertung | PR 01 liefert `MovieTasteSource`, `MovieTasteInput` und `MovieTasteCalculator`. Ergebnisse enthalten persönliche Filmbelege, direkte Ausgangsfilme und eine nach Merkmalen indizierte Auswertung für die Zielgruppe. |
| Heutige Quellen | Unverändert mischt `MovieDiscoverySeedBuilder` zuletzt gesehene und nach Gruppenwert bewertete Filme. `MovieDiscoveryService+Requests` nutzt bis zu drei Ausgangsfilme nacheinander. Bleiben die Empfehlungen leer, fragt er ähnliche Filme zum ersten Ausgangsfilm ab. Anbieter, Trends, Kinofilme, Topliste und Popularität sind eigene Reihen. |
| Spätere Quellenauswahl | Geeignete lokale Film-UUIDs auf tatsächlich verfügbare TMDb-IDs auflösen. Je Kandidat die beitragende Quelle und ihre Ausgangsfilme bewahren. Der Titel des ersten Ausgangsfilms allein erklärt keinen zusammengeführten Treffer. |
| Spätere lokale Rangfolge | Echte Kandidatenmerkmale mit dem lokalen Profil abgleichen. Treffermengen, Deduplizierung, aktuelle Bestandsausschlüsse und Limit koordinieren. Quellenherkunft, lokale Passung, Abdeckung und Widerspruch getrennt halten. Für fehlende Evidenz eine neutrale Alternative vorsehen. |
| Spätere Anzeige | Den passenden Beleg mit dem Treffer über die vorhandene Reihe zur Karte reichen. Der aktuelle Weg verläuft über `MovieSearchIdleContentView`, `MovieSearchDiscoveryShelfView`, `MovieSearchDiscoveryCardView` und `MovieSearchRecommendationCardView`. |

Die produktiven Aufrufer, Reihenfolge, Texte und Aktionen bleiben in PR 01
unverändert. `match` berechnet nur die Übereinstimmung mit einer übergebenen
Merkmalsmenge. Es gibt keinen neuen Abruf, Sortiervorgang der App oder Kartenhinweis.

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

Die [PR-Notiz](../PR_NOTES/TMC_EMPFEHLUNGEN_PR01.md) ordnet die Regeln den
Tests und der weiterhin offenen nativen Abnahme zu.
