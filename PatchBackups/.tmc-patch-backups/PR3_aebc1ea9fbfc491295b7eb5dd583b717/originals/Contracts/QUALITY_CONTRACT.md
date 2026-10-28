# TMC-QUALITAET – verbindliche Darstellungsregeln

## Gültigkeit ab PR 1/7

Dieser Vertrag ergänzt die bestehenden Fach-, Runtime- und Bewertungsverträge.
PR 1 betrifft ausschließlich lesende Bewertungsübersichten und ihre direkten
Hosts. Weitere Qualitäts-PRs werden hierdurch nicht vorweggenommen.

## Platzangebot und Schrift

- Maßgeblich ist die tatsächlich angebotene Containerbreite, einschließlich
  Sheets, Split View und Mehrfensterbetrieb. Gerätemodell und UIScreen sind keine
  Layoutgrundlage.
- Kriterien stehen bei allen Accessibility-Schriftgrößen immer untereinander.
  Sonst sind höchstens zwei gleich breite Spalten zulässig: erst ab zweimal
  160 Punkten, mit der Caption-Schriftgröße skaliert, zuzüglich des gemeinsamen
  Zwischenraums. Kennzahlkarten verwenden dieselbe Regel mit 180 Punkten.
- Alle sieben Kriterien bleiben in ihrer bestehenden Reihenfolge vorhanden,
  auch ohne Zahlenwert. Das kleine Grid misst alle Inhalte unmittelbar; es
  besitzt keine Lade-, Scroll-, Geometriezustands- oder Persistenzaufträge.
- Kriterientitel, Namen, Kennzahlen und Beitragszahlen haben natürliche
  Zeilenumbrüche und mitwachsende Höhen. Keine einzeilige Begrenzung,
  feste Texthöhe oder Verkleinerung zur erzwungenen Einpassung.
- Mitgliedsname, Du-Kennzeichnung, Aktualisierung und Zahlenwert bleiben
  vollständig sichtbar. Ein nicht passender Mitgliederkopf stapelt sich;
  Accessibility-Schrift stapelt zusätzlich Avatar und Identität. Bestehende
  Leseaktionen können umbrechen und bleiben mindestens 44 Punkte hoch.
- Bewertungsinhalte benötigen keine horizontale Navigation. Der vorhandene
  vertikale Scrollbereich und der vollständige Rezensionenreader bleiben bestehen.

## Gemeinsame Darstellung und Accessibility

Abstände, Rundungen und Schriftentwurf kommen aus DisplaySettings; Tints aus
dem bereits übergebenen Darstellungskontext beziehungsweise der Fazitskala.
MovieRatingCardStyle teilt die vorhandene Reader-Regel: Material wird bei
reduzierter Transparenz durch secondarySystemBackground ersetzt. Erhöhter
Kontrast verstärkt Umrisse und inaktive Kriterienmarkierungen. Maßgeblich ist
MovieDetailAccessibility, einschließlich seines lokalen Test-Overrides.
Es gibt keine zweite unabhängige Reader-Oberflächenlogik.

Jede Kriterienkachel ist ein zusammenhängendes VoiceOver-Element mit Name und
tatsächlichem Wert auf der bestehenden Dreierskala, bei Gruppenmitteln außerdem
mit Beitragszahl. Fehlende Zahlen heißen Nicht bewertet beziehungsweise Kein
Zahlenwert vergeben; sie sind keine Nullwertung. Kennzahlen enthalten ihren
Titel, Wert und die zugehörige Anzahl numerischer Wertungen. Dekorative
Markierungen, Icons und bereits durch den Namen erklärte Avatare sind verborgen.

## Erhaltene fachliche und technische Grenzen

MovieRatingGroupSummary, Mitgliedergleichgewicht, Reihenfolge, Kriterien- und
Fazitskala sowie die Unterscheidung von Beiträgen und Zahlenwerten bleiben
unverändert. Reine Textbeiträge sind weiterhin vollständige Beiträge und über
denselben vorhandenen Rezensionslink vollständig lesbar. Die begrenzte Vorschau
ersetzt den vollständigen Reader nicht.

Fünf Tabs, dauerhafte Stores, View-/Navigationsidentitäten, Ratinghosts,
Entwürfe, Speichern & weiter, Checkpoints, tatsächliches Sheetende und
Mehrfenstergrenzen gelten unverändert. Keine neuen Bewertungsaktionen oder
Navigationswege, keine CloudKit-/Persistenz-/Sichtungs-/Syncänderungen und keine
Projekt-, Scheme-, Sprach-, Signing-, Deployment- oder Concurrencyänderungen.
Die beiden TMC-WARNUNGEN-83-PRs bleiben erhalten; keine Warnungsunterdrückung
oder pauschale Sendable-Ausnahme.

## Prüfung und Nachweis

Bestehende GroupSummary-, ReviewPresentation-, ScorePresentation- und
MemberSelection-Tests werden unverändert erhalten. Neue Hostingtests prüfen
280/320/768/1024 Punkte, normale und größte Accessibility-Schrift, alle sieben
Gridkinder, lange Namen einschließlich Du, Oberflächenwechsel und reine
Textbeiträge. Die Labeltests prüfen die tatsächlich von den Views verwendeten
semantischen Helfer; sie behaupten keine ausgelesene VoiceOver-Hierarchie.

Locale, Dynamic Type, Accessibility und Bildquellen werden lokal injiziert.
Eigene Testdefaults dürfen ausschließlich testbezogene Werte enthalten.
Keine persistenten AppleLanguages-/AppleLocale-Werte, Prozess-/Gerätesprache,
Systemeinstellungen, produktiven Dateien, Defaults oder Netzabfragen.

Native Typprüfung, Builds, Hostingtests, vollständige bestehende Suite und
VoiceOver-/Geräteabnahme werden nur nach tatsächlicher Ausführung bestätigt.
Die Lieferung benennt ausgeführte Checks und offene native Prüfungen getrennt.

## Erweiterung ab PR 2/7: Timelinekarten

Die folgenden Regeln ergänzen ausschließlich die Timelinepräsentation. Sämtliche
PR-1-Regeln sowie WATCHED_DATE_CONTRACT, RATING_CONTINUATION_CONTRACT und
RUNTIME_ISOLATION_CONTRACT gelten weiter.

### Lesbare Komposition

- Die tatsächliche Kartenbreite und eine native Messung der vollständigen
  Information bestimmen die Anordnung. Bildschirmmodell und Gerätekategorie
  sind keine Entscheidungsgrundlage. Die Messfläche enthält weder Bilder noch
  Aktionen, Scrollkoordinaten oder zugängliche Inhalte.
- Bei normaler Schrift bleibt die vertraute Überlagerung erhalten, sofern die
  Karte mindestens 300 Punkte breit ist und die vollständige Information in
  höchstens 36 Prozent der Posterhöhe beziehungsweise 150 × Schriftfaktor Punkte
  passt. Es wird nichts gekürzt, um dieses Kriterium zu erfüllen.
- Ab xxLarge oder bei schmaler angebotener Breite stehen die Informationen
  unter dem Poster, sofern keine ausreichend breite Anordnung nebeneinander
  möglich ist. Auf breiten Containern darf die Anordnung
  nebeneinander stehen, wenn mindestens 240 + 320 × Schriftfaktor + zweimal
  Padding + Zwischenraum Punkte verfügbar sind. Accessibility-Schrift erzwingt
  unabhängig von der Breite eine vertikale Anordnung.
- Die Informationshöhe wächst natürlich. Vollständiger Titel, Datum, Ort und
  Jahr haben weder feste Zeilenzahl noch erzwungene Verkleinerung. Datum und Ort
  können umbrechen und untereinander stehen. Poster sind in vertikalen
  Informationskarten höchstens 360, nebeneinander höchstens 280 Punkte breit.
- Abstände, Rundungen und Schriftentwurf stammen aus DisplaySettings. Die
  zusätzliche Informationsfläche ist opak und verwendet secondarySystemBackground;
  erhöhter Kontrast verwendet die bestehende gemeinsame Umrisshilfe. Keine neue
  Ansichtseinstellung und kein neuer Blur-/Filmlook. Die dunkle Informationsbasis
  auf dem Poster wird bei reduzierter Transparenz oder erhöhtem Kontrast opak.

### Projektion, Bewegung und Navigation

TimelineCardPresentation liefert dieselben tatsächlichen Inhalte für Text und
VoiceOver: Titel, Jahr, Datum, vorhandener Ort und optionaler angezeigter Wert.
showRatings, showTMDbRatingsInLists und ratingDisplayMode gelten gemeinsam für
beide Ausgaben. Verborgene Werte sind auch aus der Beschreibung ausgeschlossen;
Gruppen-/TMDb-Auswahl und Bewertungsberechnung bleiben bei den bestehenden
Funktionen. Poster, Messfläche und dekorative Elemente werden nicht zusätzlich
vorgelesen. Die Karte bleibt ein einziges vorhandenes Navigationsziel.

nil beim Sichtungsdatum bedeutet Datum unbekannt; es wird kein Datum erfunden
oder gespeichert. Der unveränderte TimelineSnapshotBuilder schließt undatierte
Filme weiterhin aus seinen Datumsgruppen aus. Fehlender/blanker Ort wird wie
bisher weggelassen; nichtleere Werte werden nur gelesen. Fehlendes oder nicht
ladbares Poster behält den Filmicon-Fallback.

MovieDetailAccessibility bestimmt die Bewegungspräferenz einschließlich lokaler
Testinjektion. Bei reduceMotion ist der statische Posterzweig maßgeblich: nur
Größenmessung, keine Scrollkoordinate, kein Offset und kein Überhang. Nur der
normale Zweig liest die bestehende Scrollkoordinate und verwendet die subtile
begrenzte Parallaxbewegung mit ausreichendem Überhang. Beide Zweige verwenden
die tatsächliche Viewportgröße und korrekten Bildzuschnitt.

TimelineRowView behält genau seinen bisherigen NavigationLink.
TimelineMovieDestination und TimelineMovieDetailDestinationView behalten
Film-UUID, Gruppe, activationID, aktuelle Auflösung im bestehenden MovieStore
und Ablehnung alter Ziele einschließlich A → B → A. Keine unabhängige Detailroute,
kein zusätzliches Sheet und kein neuer Navigations- oder Domainbesitzer.
Filter, Monatsordnung, Statistik, Ratinghosts, Entwürfe, Checkpoints, Handoffs,
Push, Syncqueues, Datenformate und CloudKit bleiben unverändert.

### Nachweis PR 2

Neue native Layoutprüfungen umfassen schmale/breite Container, größte Schrift,
lange Titel/Orte, unbekanntes Datum und fehlendes Poster. Die reine Layoutregel,
statischer/bewegter Posterpfad und die gemeinsame zugängliche Projektion mit
ein-/ausgeblendeten Bewertungen werden gezielt geprüft. Gemountete Karten müssen
nach den Geometriecallbacks beurteilt werden; eine erste synchrone Größenmessung
allein belegt keine endgültige Komposition. Labeltests ersetzen keine native
VoiceOver-Abnahme. Die bestehenden Timeline- und PR-1-Tests bleiben unverändert.
Alle Daten, Defaults und Bildquellen sind isoliert; Locale, Schrift und
Accessibility bleiben lokale Injektionen. Keine Sprach- oder Systemänderung.
