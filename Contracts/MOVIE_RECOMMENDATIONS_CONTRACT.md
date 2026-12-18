# Empfehlungen für Filme

Stand 18.12.2026 · Roadmap 7 · PR 11/11 · Profil 1 · Rangfolge 1 · Ablage 1

## PR11 · Abnahme bis FIX02

Die [Testmatrix](../PR_NOTES/TMC_EMPFEHLUNGEN_PR11_ABNAHME.md) belegt
das Zusammenspiel aller elf Schritte über mehrere Simulatorläufe. Der
Abgleich umfasst die lokale Neubewertung, die bewusste Übernahme derselben
Film-ID bis zur gespeicherten Bewertung, beide Feedback-Wege und die
breiten Fenster. Die nachgeholten iPad-Fälle betreffen die Fensterführung
im Simulator. Zwei reale Fenster und der gehörte Fokuswechsel bleiben
eigene Beobachtungen.

Der [Praxischeck](../PR_NOTES/TMC_EMPFEHLUNGEN_PR11_PRAXISCHECK.md)
trennt die technische Funktion von der Frage, ob die Vorschläge den
Mitgliedern helfen. Ein unveränderter erster Platz oder „keiner davon“
ist ein gültiges Ergebnis. Der Nachtrag ändert keine fachliche Regel.

## PR11 FIX02 · Abgrenzung der Nachweise

Die vollständige Messung für Entdecken auf FIX01 bestätigt die erwarteten
Quellaufrufe und Rangläufe in allen 15 Sitzungen. Bei der Rückkehr im
selben Prozess blieb die unveränderte Projektion erhalten. Änderung der
gespeicherten Bewertung und Ausblenden führten jeweils zu genau einer
lokalen Neuberechnung. Pro Sitzung rückte ein Film nach. Die Messung
verwendet feste lokale Seiten und bewertet keine reale Trefferqualität.

Der Funktionslauf `full` und die Messreihe `full` liefern getrennte
Ergebnisse. Die iPhone- und iPad-Nachläufe werden je Testmethode belegt.
Ein gezielter Nachlauf ändert den Status des früheren Gesamtlaufs nicht.
Profil, Gewichte, Quellen, Feedback und Speicherformate bleiben unverändert.

## PR11 FIX01 · Nachweis für scrollbare Seiten

Die geprüften Titel und Aktionen müssen im selben stabilen Ausschnitt
liegen. Der Test darf im Bibliotheksdetail und in der Liste ausgeblendeter
Filme zum letzten Abschnitt scrollen. Bei einem Sprungziel in der Suche
muss die Ansicht die Empfehlungen selbst erreichen. Abmessungen, Grenzen
und Toleranzen bleiben bestehen. Die Ergebnisse der kurzen Messreihe
gelten für den isolierten Testbestand mit 100 Filmen. Eine Aussage zur
Qualität der Empfehlungen oder zu größeren Beständen erfordert weitere
Nachweise. Profil, Rangfolge und Ablage bleiben auf Version 1.

## Ausgangsstand

Dieser Vertrag trennt vorhandenes Discovery-Verhalten, implementierte Berechnung
und spätere Anschlüsse. Änderungen an Profilwerten in `MovieTasteHeuristic`
versionieren. Für Ranggewichte, Auswahlregeln und Grenzen die Version in
`MovieRecommendationFormula` anheben. Beispiele und Tests jeweils mitführen.

## PR11 · Abnahmeregeln für die gesamte Serie

1. Nur die gespeicherte Bewertung beeinflusst den Geschmack. Gleicher
   öffentlicher Plan und geänderte Evidenz erlauben eine lokale Neuordnung.
   Der vollständige gültige Vorrat bleibt verfügbar. Ein alter Eintrag ohne
   Beleg bleibt allgemein. Teilantworten legitimieren keinen vollständigen
   Cacheeintrag. Ablauf, Profil- und Gruppenwechsel entziehen alten Karten
   das Handlungsrecht.
2. Der Club, einzelne Mitglieder und die aktuelle Runde dürfen denselben
   Ursprung unterschiedlich bewerten. Gemeinsam bleiben nur öffentliche
   Daten. Bestätigtes Ausblenden und Rücknahme folgen der aktiven Person.
   Eine ältere Rücknahme darf eine neuere Entscheidung nicht ersetzen.
3. Die Aufnahme in den Backlog ist eine bewusste Aktion. Maßgeblich ist
   die tatsächlich zurückgegebene lokale UUID. Nachrücken, optionaler
   Detailabruf und Wiederanlauf dürfen weder einen zweiten Film erzeugen
   noch das Ziel einer Abstimmung austauschen. Nach Transfer schließt der
   Gesehen-Bestand den Film weiter aus. Ein gesicherter Text ohne Zahl
   beendet die Bewertung und erzeugt keine numerische Stimme.
4. Nach Terminverschiebung zählen nur wieder gültige Zusagen. Sortieren
   ändert weder Auswahl noch Bestätigung, Vorschlagsrecht oder Termin.
   Die normale Bibliothek, die inaktive Suche und der ausgeschaltete
   Rundenschalter lösen keine zusätzliche Rangberechnung aus.
5. Für eigene Aktionen gelten mindestens 44 × 44 Punkte und getrennte
   Trefferflächen. Gründe müssen zum erreichbaren Film gehören. Labels,
   Fokus, sichtbarer Ausschnitt und tatsächlich gehörte Sprachausgabe
   erhalten jeweils einen eigenen Nachweis.

Für Entdecken sind Sammlung v1 und lokale Antwortdaten v1 unabhängig
versioniert. Jede Sitzung verbindet leeren Discovery-Appcache, Dateitreffer
nach Neustart und Rückkehr im selben Prozess. Zeiten, Zähler und
Mitgliedsurteile werden getrennt beurteilt. Fehlende Messwerte bleiben
offen. Es gibt keine automatische Gewichtsanpassung und keine Änderung
an den Formeln der PRs 01 und 03.

[Abnahmematrix](../SERIES_ACCEPTANCE.md) · [Referenzlisten und Messprotokoll](../PR_NOTES/TMC_EMPFEHLUNGEN_PR11.md)

## PR10 · Für diesen Filmabend

### Geltungsbereich und Rechte

Freiwillige Reihenfolge beim Erstellen einer Filmabstimmung und bei der
direkten Filmauswahl im Bearbeitungsentwurf. Die Ansicht startet in der
üblichen Ordnung. Schließen verwirft die Wahl. Das Ausschalten zeigt die
normale aktuelle Trefferliste. Abwahl, Quelle, Bestätigungen, Vorschau und
Speicherung folgen weiter den Planungs-, Filter- und Abstimmungsverträgen.

- In der Abstimmung muss `draft.eventID` eindeutig zu `currentEvent` führen.
  Der Abend muss zu `targetEvents` gehören und `targetWasInvalidated` muss
  falsch sein. Gruppenzugehörigkeit, Vorschlagsrecht, Bearbeitbarkeit und
  Sperren sind verbindlich. Bei Wegfall und Rückkehr eines ungültig
  gewordenen Ziels gilt weiter die erforderliche erneute Wahl. Die
  Reihenfolge bestätigt keinen Zielabend.
- Im Editor gelten die ursprüngliche Autorisierung und Präsentation,
  `canEdit`, eine eindeutige unveränderte Basis, `!requiresReview` und
  `currentIssue == nil`. Ein anderer Start in kanonischen Millisekunden
  sperrt die alte Runde schon vor dem Speichern. Nach Verschiebung wird
  nur die neue Terminidentität ausgewertet, auch bei Rückkehr zur alten Uhrzeit.
- Bei fehlender eindeutiger Zuordnung, veralteter Berechtigung oder
  Konflikt gibt es keine Rundenbegründung. Es gibt keine automatische
  Wahl des nächsten Abends. `ProposeMovieNightSheet` bleibt unverändert.

### Wer zählt

Die Antwortdaten kommen aus dem Gruppenbestand des Abends. Nur heute
eindeutig vorhandene Mitglieds-UUIDs gehen in den Index ein. Pro UUID
entscheidet aus allen Antworten zu dieser Event-ID dieselbe Kombination
aus `MovieNightEffectiveResponses.project` und `prefers` wie bei
`MovieNightStore.effectiveResponse`. Erst nach dieser Auswahl zählen
`validity == .current` und `decision == .accepted`. Damit kann eine
aktuelle Absage oder offene Antwort eine Zusage ersetzen. Eine zeitlich
neuere Antwort zu einem alten Termin verdrängt keine gültige Antwort.

Der Antwortkontext muss zu Gruppe, Abend, Revision, kanonischem Beginn,
Mitglied, Entscheidung und Antwortzeit passen. Legacy-Antworten ohne
Kontext sind nur ohne Terminrevision zulässig. Namen ersetzen keine
UUID. Ausgeschiedene, offene, abgelehnte und erneut zu beantwortende
Einladungen zählen nicht. Vorschlag, Profilwahl, Pollstimme, Kalender
und Erinnerung belegen keine Zusage. Es gibt keine Anwesenheitserfassung.

### Bewertung, Aussage und Beispiel

PR01 löst Bewertung und Identität im vollständigen aktuellen Club auf.
Erst danach beschränkt `.subset` die Auswertung auf die gültigen Zusagen.
PR09 verwendet die lokale PR03-Rangfolge mit gleichem Gewicht je
belegtem Mitglied. Persönliche Ausblendungen, eigene Einzelnoten als
Gruppenurteil, Online-Quellen und die allgemeine Clubreihenfolge spielen
in der Teilmenge keine Rolle.

Die Anzeige nennt alle gültigen Zusagen und die Zahl der Profile mit
mindestens einer berechenbaren Merkmalsaffinität. Diese Abdeckung sagt
noch nichts über die Passung zu einem bestimmten Kandidaten. Ein
neutraler Wert oder ein Widerspruch kann die Datenlage trotz Abdeckung
offenlassen. Ein einzelnes Profil wird als einzelne Perspektive erklärt.
Gründe nennen nur belegte Merkmale früherer Filme oder den Widerspruch,
ohne Mitglieder, Noten oder Kommentare. Ohne Zusage, Profilbeleg oder
von null abweichenden Treffer bleibt die normale Reihenfolge erhalten.

Im Beispiel bewerten Jan und Mira Action mit 9 und Drama mit 1, Lea
umgekehrt. Noa hat keine Zahl. Die Vergleichsnote ist jeweils 5.
Die Abweichung 4 ergibt nach Dämpfung und Normierung `4 / (4 × 9) = 1/9`.
Im Club führt Actionfilm A mit `(1/9 + 1/9 − 1/9) / 3 × 3/4 × 1/2 = 1/72`.
Nur Lea und Noa sagen zu. Für den Abend führt Drama B mit
`1/9 × 1/2 = 1/18`. Die Anzeige nennt zwei Zusagen und eine auswertbare
Perspektive. Noa liefert keine Gegenstimme.

### Zulässige Zeilen und Wirkungsgrenze

Suche und `MovieSelectionFilterSession.includes` bestimmen zuerst die
Treffer. Genre, Laufzeit, Land, Dienst, Angebotstyp und `includeUnknown`
bleiben beim Filter. Eine Dienstpräferenz belegt kein Angebot. Nur die
vorhandenen Anbieterfakten und ihre aktuelle Frische gelten. Unbekannte
Treffer bleiben gekennzeichnet. Die normale Quelle und ihre Reihenfolge
bestimmen weiterhin das Metadatenbudget.

Im Poll dürfen nur eindeutige sichtbare, verfügbare `candidateRows`
ohne `sourceIssue` aus der aktuellen Quelle wandern. Ein Preset muss
eindeutig zur Gruppe gehören. Historische und nicht verfügbare Zeilen
behalten ihre Plätze und Warnungen. Ausgeblendete ausgewählte Zeilen
bleiben abwählbar. Im Editor ist `MovieNightEditMovieCatalog.choices`
maßgeblich. Eine Rangfolge ersetzt nur die zulässigen Plätze mit exakt
derselben ID-Menge. Gründe gelten nur für das aktuelle Ergebnis.

Antwort-, Bewertungs-, Ziel-, Quellen-, Such- und Filteränderungen sowie
Aktivierungswechsel entwerten alte Ergebnisse und Bedienelemente. Beim
Tippen gelten erneut die vorhandenen Auswahlprüfungen. Kein neuer Film
wird vorausgewählt, keine Auswahl umsortiert oder automatisch veröffentlicht.
Es bleiben 2 bis 20 Kandidaten in der Reihenfolge der Auswahl. Keine Wirkung
auf Stimmen, Sieger, Roulette, Abschluss oder Bewertungsübergabe. Spätere
Abnahme und Messungen sind von diesem Implementierungsstand getrennt.

[Nachweis und offene Prüfungen](../PR_NOTES/TMC_EMPFEHLUNGEN_PR10.md)

## PR09 · Aus eurem Backlog

### Bestand, Mitgliedschaft und Filter

„Nach Clubgeschmack“ ist eine freiwillige, flüchtige Wahl pro Fenster
im Backlog. Sie ist bei einer neuen Aktivierung aus. Das Ausschalten
stellt die gemerkte Standardsortierung mit den aktuellen Filtern wieder her.
Jede explizite Standardsortierung beendet die Wahl, auch die bereits
gemerkte. Die Gesehen-Liste besitzt weiterhin ihre eigene Sortierung.

Der Eingabestand umfasst beide publizierten Filmlisten und alle aktuellen
Mitglieder derselben Aktivierung. PR01 entscheidet über die gesicherten
Beiträge im vollständigen Gesehen-Bestand. Ein ausgewähltes Mitglied ist
keine Voraussetzung. Der Suchtext für „Gesehen“ schränkt das Profil
ebenso wenig ein wie „Meine Bewertung fehlt“ oder „Vorgeschlagen von“.
Letzteres grenzt wie bisher die vorgeschlagenen Filme ein.

Erst die gewöhnlichen Backlog-Treffer nach Suche und Filter kommen für
eine Wertung infrage. Die Identitätsprüfung berücksichtigt auch unsichtbare
Zeilen in beiden vollständigen Listen. Eine fremde Gruppe, eine mehrfach
vorkommende lokale Film-UUID oder ein Widerspruch zwischen den Kontexten
schließt eine Empfehlung aus. Eine ältere fehlende Filmgruppe darf nur
vom gültigen publizierten Bestand erben. Die sichtbaren Zeilen bleiben
erhalten. Identische Titel oder TMDb-IDs führen verschiedene lokale UUIDs
nicht zusammen. Persönliche Ausblendungen, externe Bestandsausschlüsse und
die Kartengrenze der Suche greifen hier nicht.

### Wert und vollständige Reihenfolge

Es gilt der lokale Zweig der Rangfolge 1 mit Gewicht 1. Merkmale stammen
aus dem jeweiligen Film nach PR01, auch ohne TMDb-ID. Innerhalb jedes
Mitglieds werden erst Treffer pro Rolle und dann die belegten Rollen
gemittelt. Bei `k` Mitgliedern mit Beleg und deren mittlerem normalisiertem
Wert `m` ist der Rangwert `m × k/(k+1)`. Bei positiven und negativen
Mitgliedswerten zugleich halbiert er sich. Der Wert geht nur in die
Ansicht ein. Er wird weder gespeichert noch als erwartete Filmnote gezeigt.

Primär gilt der endliche Rangwert absteigend. Keine verwertbare Zuordnung
hat den Sortierwert null, bleibt fachlich aber unbekannt. Zweiter Schlüssel
ist der Index nach der bisherigen Standardsortierung aufsteigend. Damit
stehen neutrale Filme vor negativen. Bei ausschließlich fehlenden oder
ausgeglichenen Signalen bleibt die ganze Reihenfolge mit einem Hinweis
erhalten. Bei leerem Bestand und bei null Treffern gelten die üblichen
Leerzustände.

Beispiel mit zwei Mitgliedern und den Noten 8 und 2 je Mitglied. Beide
haben den Mittelwert 5. Für ein Genre nur des ersten Films ergibt sich je
Mitglied `(8−5) × 1/4 ÷ 9 = 1/12`. Gemeinsam wird daraus `1/18`, für das
zweite Genre `−1/18`. Eine unbekannte Zeile liegt dazwischen. Bei den
Abweichungen +4 und −2 für ein gemeinsames Merkmal ergibt sich nach
Dämpfung und Normierung der Mittelwert `1/36`. Mit zwei Stimmen und
Widerspruch bleiben `1/108`.

### Erklärung und Grenzen

Die Ansicht nennt höchstens einen Grund. Widerspruch beim Treffer wird
als Uneinigkeit beschrieben. Sonst kann bei positivem Rangwert das
stärkste positive, unwidersprochene Merkmal erscheinen. Bei Gleichstand
gilt Regie vor Besetzung vor Genre vor Schlagwort, dann die kleinere ID.
„Mehrere Filme“ verlangt mindestens zwei verschiedene persönlich
überdurchschnittlich bewertete Belegfilme. Personennamen erfordern eine
eindeutige lokale Zuordnung. Genrebezeichnungen stammen aus dem Katalog.
Schlagwörter werden ohne unsichere Namenspaarung beschrieben. Es gibt
keine Annahmen über Inhalt oder Kriterien eines ungesehenen Films.

In „Details“ ist der Grund direkt lesbar, in Liste und Raster separat
über „Warum?“. Die Hauptaktion öffnet den Bestandsfilm. Beim Wechsel
des Stands werden alte Belege sofort gesperrt. Kein Nachladen, Transport,
Schreiben, automatisches Hinzufügen oder Umsortieren der Storelisten.
Die Filmabendwahl wird von diesem Schritt nicht geändert. Nachweise in
[PR_NOTES/TMC_EMPFEHLUNGEN_PR09.md](../PR_NOTES/TMC_EMPFEHLUNGEN_PR09.md).

## PR08 · Vorschläge ausblenden und wieder einblenden

Dieser Abschnitt setzt die in PR07 angekündigte Bedienung um. Speicher,
Zugriffsende und Löschgrenzen aus PR07 gelten weiter.

### Was das ausgewählte Mitglied verändert

„Für mich ausblenden“ gilt für eine positive TMDb-Film-ID im gewählten
Profil, in der aktuellen Gruppe und auf diesem Gerät. Die Aktion wirkt
in allen Fenstern desselben Profils. Sie ist keine Bewertung und liefert
kein negatives Geschmackssignal.

| Ansicht | Wirkung |
| --- | --- |
| Erste Reihe „Für euch empfohlen“ und „Für dich empfohlen“ | Vor der Auswahl in Standard und Abwechslung auslassen |
| „Mehr wie dieser Film“ im Sammlungs- und im Suchdetail | Beide Quellen recommendations und similar vor dem Limit filtern |
| Titelsuche, Scanner, manueller Aufruf, Filmreihe, übrige redaktionelle und Anbieterreihen | Unverändert sichtbar und bedienbar |
| Gesehen, Backlog, Filmwahl, Abstimmung und Roulette | Bisherige Bestands- und Zugriffsregeln |

Ein Mitglied kann einen ausgeblendeten Film gezielt suchen und aufnehmen.
Die Rücknahme löscht ausschließlich die persönliche Ausblendung. Ob der
Film wieder als Vorschlag erscheint, hängt weiter von Quelle, Gültigkeit,
Mitgliedschaft, Rang und verfügbarem Platz ab.

### Vom Bestand zur Anzeige

1. Ohne gewähltes Mitglied bleibt die allgemeine Clubansicht ohne Aktion
   nutzbar. Mit Profil wartet die persönliche Anzeige auf die erste
   bestätigte Liste. Bei einem Lesefehler steht lokales Neuladen bereit.
   Die übrigen Reihen und die direkte Suche bleiben nutzbar.
2. Der Verbraucher bildet aus dem vollständigen begrenzten Bestand die
   zulässigen Treffer. Der ID-Filter ergänzt Dubletten, Alias- und
   Mitgliedschaftsprüfung. Es folgen die unveränderte Formel aus PR03,
   Vielfalt und Limit. Die Detailansichten behalten ihre Reihenfolge und
   ihre eigene Mitgliedschaftsprüfung. Gemeinsame Schlüssel, Dateien und
   Anfragen enthalten keine Ausblendungen.
3. Änderungen setzen bei der vorhandenen Seite an. Bei zwölf Plätzen
   und dreizehn passenden Filmen rückt nach der ersten Ausblendung
   ein weiterer Film nach. Eine vollständig ausgeblendete Reihe ist
   lokal leer. Sie begründet weder einen negativen Cacheeintrag noch
   eine Similar-Abfrage. Bestehende Fristen, Fehler und Teilantworten
   bleiben maßgeblich.
4. Bei späteren Ereignissen und vor Veröffentlichung eines Ranglaufs
   gilt der aktuelle bestätigte Stand. Eine veraltete Antwort, ein
   Fehlerfallback und ein bereits laufender Ranglauf dürfen keinen
   ausgeschlossenen Treffer zurückbringen. Profilwechsel entwerten
   Freigaben auch bei sofortiger Rückkehr.

### Aktionen und Fehler

Der Menüauftrag prüft den aktuellen Host, die ursprüngliche Karte und
Quelle sowie Gruppen-, Profil- und Ansichtsaktivierung. Während des
Schreibens und nach einem Fehler gilt weiter der letzte bestätigte Stand
derselben Aktivierung. Eine Wiederholung prüft ihren Auftrag erneut.
Eine Gruppensperre darf nicht durch Wiederholen umgangen werden.

Pro Host ist die letzte bestätigte Ausblendung ohne Zeitlimit direkt
zurücknehmbar. Der sichtbare Knopf bleibt auch nach der letzten Karte
erreichbar. Er gehört zum auslösenden Fenster, zur ursprünglichen
Ansicht und zur konkreten Änderungs-ID. Eine neuere Ausblendung desselben
Films kann damit nicht aufgehoben werden. Nach einem Ansichtswechsel
oder Neustart bleibt die Offline-Liste in den Einstellungen erreichbar.

Die Einstellungssuche findet „Ausgeblendete Empfehlungen“ über allgemeine
Begriffe. Sie indiziert keine persönlichen Titel. Angezeigt werden lokaler
Titel und, je nach Anzeigeoption, das bekannte Jahr. Ohne Titel dient
„Film mit TMDb-ID“ samt Nummer als Ersatz. Einzelne Einträge lassen sich
wieder einblenden. Die letzte Rücknahme hinterlässt die gespeicherte
leere Liste. Cacheleeren bewahrt diese Datei. Es gibt keine Sammellöschung.

[Nachweis und offene Prüfungen](../PR_NOTES/TMC_EMPFEHLUNGEN_PR08.md)

## PR07 · Persönliche Ausblendungen sicher speichern

### Geltung und Besitz

Eine Ausblendung ist ausschließlich eine lokale Entscheidung des aktuell
ausgewählten Mitglieds in seiner Gruppe auf diesem Gerät. Sie hat kein
Stimmgewicht, verändert weder Bewertungen noch Geschmack und erreicht
weder CloudKit noch TMDb, Journal, Sync oder gemeinsame Caches.

`MovieFeedbackLifecycle` besitzt genau einen `MovieFeedbackStore` im
Live-Aufbau beziehungsweise in der isolierten Testsitzung. Der Besitzer
lädt asynchron für das aktuelle Profil. Karten benötigen keine Dateiarbeit.
Die spätere Bedienung in PR08 verwendet diesen Besitzer, einschließlich
seiner Rückmeldungen zu Fehlern. PR07 verändert keine Filter, Rangfolge,
Entdecken-Karte oder Detailreihe.

### Dauerhafte Identität und Inhalt

- Die Gruppe folgt `RatingDraftKey.canonicalGroupId` mit zusätzlicher
  Unicode-Normalisierung NFC. Leerraum am Rand entfällt. Leer bedeutet
  lokale Nutzung. UUIDs sind kleingeschrieben. Andere IDs behalten
  insbesondere Groß- und Kleinschreibung.
- Unter der Application-Support-Wurzel der App liegt
  `MovieFeedback/groups/<Gruppenschlüssel>/<Mitglieds-UUID>.json`.
  Lokal lautet der Schlüssel `local`, sonst `group-` mit dem
  SHA-256-Hexwert der kanonischen UTF-8-Kennung. Rohwerte werden nie zu
  Pfadsegmenten. Das trennt auch `nil` und die Gruppe „default“ von
  derselben historischen Löschwurzel `groups/default`.
- Dokumentversion 1 enthält `version`, `groupID` (lokal ausdrücklich
  `null`), `memberID` und `entries`. Bindung und Werte werden beim
  Lesen geprüft. Je positiver `movieID` gibt es genau eine aktive
  `changeID` als UUID. Die Liste ist nach Film-ID sortiert. Optional
  sind ein getrimmter Titel von höchstens 512 Zeichen und ein Jahr von
  1 bis 9999 für eine lokale Offline-Anzeige. Keine Mitgliedsnamen,
  Bewertungsdaten, vollständigen Treffer, Aktivierungen oder Historie.
- Ein fehlendes Dokument ist ein erfolgreicher Erstzustand mit
  `exists == false`. Nach der letzten Rücknahme bleibt ein bestätigtes
  Dokument mit leerem Array und `exists == true`. Unlesbare, defekte,
  neuere und falsch gebundene Dateien ergeben getrennte Fehler und
  bleiben bei einem Schreibversuch unverändert.

### Tätigkeit und Bestätigung

Die Gruppe von MovieStore und UserStore, `ratingWriteContext` und
`activeRefreshContext` müssen zusammenpassen. Die ausgewählte UUID
muss genau einmal im aktuellen Mitgliederbestand vorkommen. Die
Mitgliedsaktivierung und eine eigene Profilgeneration sind Teil des
Auftrags. Wechsel und Verlust der Eindeutigkeit sperren synchron auch
bei A → B → A. Eine Umbenennung derselben UUID bleibt zulässig.

`context` wird beim Auslösen erfasst. `load(context:)`, `entries`,
`hide(movieID:title:year:context:)`, `undo(_:context:)` und
`retry(context:)` teilen einen bestätigten Stand. Die Anzeige kann
`state.snapshot`, `state.phase`, `state.error` und `state.revision`
beobachten. Bis zur ersten Bestätigung ist der Snapshot unbekannt.
Bei einem Fehler bleibt die letzte Bestätigung derselben Aktivierung
verfügbar. Bei Profilverlust oder Sperre verschwindet sie sofort.

Der Besitzer prüft vor der Einreihung, vor der Ausführung und vor der
Veröffentlichung. Die Dateiqueue prüft den widerrufbaren Auftrag erneut
unmittelbar vor dem Ersatz. Sie liest die aktuelle Datei, gleicht ihren
Stand vor dem Schreiben nochmals ab und prüft das atomare Ergebnis
bytegenau. Ein Fehler nach dem Ersetzen kann damit als bereits
bestätigter Erfolg erkannt werden. Bei unklarem Ausgang bleibt der
Vorgang wiederholbar. Dieselbe Ausblendung behält ihre Änderungs-ID.
Eine neue Ausblendung nach der Rücknahme bekommt eine neue ID.
Überholte Rücknahmen entfernen sie nicht. Eine schon erfolgte
Rücknahme kann beim Wiederholen als bestätigt erkannt werden.

Beispiel mit Film 11. Zwei Fenster erhalten für das erste Ausblenden
dieselbe Änderung A. Nach erfolgreicher Rücknahme ist die Liste leer.
Beim erneuten Ausblenden entsteht B. Der noch offene Rücknahmeknopf zu A
erhält `staleUndo`. Der Film mit Änderung B bleibt gespeichert.

### Zugriffsende und Löschgrenzen

`MovieFeedback/control` liegt außerhalb des löschbaren Gruppenbestands.
Ein versionierter Kontrollvermerk pro betroffener Gruppe bindet die
Zustände an genau ihren Gruppenschlüssel. Er trägt keine Mitglieds-
oder Filmangaben. Fehler beim Lesen erlauben keinen Zugriff. Die
Ablage verwendet vollständigen Dateischutz und schließt die jeweiligen
Verzeichnisse von der Gerätesicherung aus.

| Zustand | Wirkung und Wiederaufnahme |
|---|---|
| Kein Vermerk | Zugriff nur mit aktuell bestätigtem Profil. |
| `prepared` | Vor dem bereits geprüften Verlassen oder Löschen die Schreiber sperren und die Sperre nachlesen. Ein abgelehnter Auftrag gibt sie frei. Nach einer Unterbrechung mit unklarem Ausgang bleiben die Daten erhalten. Eine erneute positive Prüfung des exakten Gruppen-Roots kann die Reservierung lösen. Eine ausdrückliche lokale Entfernung erfordert Bestätigung und Handoff. |
| `ended` | Zonenentfernung bestätigt, auch bei bereits fehlender Zone. Zugang gesperrt. Abbruch, ausstehender Refresh oder ein offener Editor geben keine Löschberechtigung. |
| `cleaning` | Erst der zugelassene lokale Übergang gibt die Entfernung frei. Der Auftrag ist vor der ersten Löschung dauerhaft nachlesbar. Fehler zeigen sich in der Gruppenverwaltung. Nur dieser Zustand wird beim Neustart automatisch abgearbeitet. |
| `removed` | Entfernung des genau zugehörigen Verzeichnisses überprüft. Es bleiben Version, Gruppenschlüssel und Sperrstatus. Späte Aufträge können keine neue Datei erzeugen. |

Ein Wechsel, fehlende Mitglieder, ein Offlinezustand und unvollständige
Discovery sind keine Löschsignale. Cacheleeren berührt die Ablage nicht.
Die Vermerke steuern ausschließlich die Ausblendungen. Sie erteilen keine
Rechte zum Löschen von Filmen, Entwürfen, Mitgliedern oder Cloud-Daten.

[Testzuordnung und offene Prüfungen](../PR_NOTES/TMC_EMPFEHLUNGEN_PR07.md)

## PR06 · „Für euch empfohlen“ und „Für dich empfohlen“

### Aktive Perspektive

Das Fenster beginnt mit dem Club. „Für dich“ bezeichnet ausschließlich
das bereits in der App gewählte Mitglied. Die Reihe wechselt weder das
Profil noch die Gruppe. Sie lädt keine persönlichen Profile auf Vorrat.
„Diesmal etwas anderes“ bleibt eine eigene Wahl und gilt in der jeweils
aktiven Perspektive. Ein normaler Tabwechsel erhält beide Entscheidungen.
Beim Zurückwechseln zur vorigen Perspektive kann deren horizontaler Anker
wiederverwendet werden. Beide Fenster entscheiden unabhängig.

Die UUID muss aktuell genau einmal in der freigegebenen Mitgliederliste
vorkommen. Es gelten derselbe Schreibkontext einschließlich seiner
Aktivierung, dieselbe aktive Gruppe der beiden Stores, die aktuelle
Benutzeraktivierung und die PR04-Freigabe des veröffentlichten Bestands.
Ein lokaler Betrieb ohne Gruppen-ID bleibt nur bei übereinstimmender
lokaler Aktivierung möglich. Namen wählen kein Profil aus. Eine
Umbenennung derselben UUID erhält die Perspektive. Die Eindeutigkeit
historischer Beiträge wird trotzdem unter allen Mitgliedern neu geprüft.

Bei tatsächlichem Profilwechsel, Verlust oder Wiederherstellung der
eindeutigen Mitgliedschaft oder Gruppenwechsel gilt sofort Club mit
Standardauswahl. Persönliche Anker und Belege entfallen. Auch eine
Rückkehr zur selben UUID vor der nächsten Anzeige oder zwischen zwei
Öffnungen des Suchblatts macht die vorige Auswahl nicht wieder gültig.
Alte Karten, Ankeränderungen und Detailaufträge dürfen nach einem
Wechsel keine neue Berechtigung aus derselben Film-ID ableiten.

### Persönliche Auswahlregel 1

1. Die Zuordnung und Auswahl des aktuellen Beitrags folgt PR01.
   Zuerst werden die Eigentümer im gesamten Club aufgelöst. Nur die
   Beiträge der ausgewählten UUID gelangen in die persönliche Eingabe.
   Alle eigenen numerischen Belege einschließlich niedriger Noten und
   Filme ohne TMDb-ID stehen der persönlichen Vergleichsnote zur Verfügung.
2. Als direkter Ausgangsfilm zählt eine eigene Zahl von **7 bis 10**
   einschließlich beider Grenzen. Vorrang hat das Fazit, sonst die
   vorhandene Umrechnung der vergebenen Kriterien. Ein neuer reiner Text
   kann eine ältere Zahl verdrängen. Weder Text noch fremde Noten,
   ungesicherte Entwürfe oder TMDb-Werte ergänzen die Auswahl.
3. Nur positive TMDb-IDs sind zulässig. Sortiert wird nach eigener Note
   absteigend. Bei Gleichstand folgen bekannte vor unbekannten Daten,
   neuere bekannte Daten vor älteren, kleinere TMDb-ID und zuletzt die
   lexikografisch kleinere lokale Film-UUID. `nil` bleibt unbekannt.
   Pro TMDb-ID zählt die beste zulässige Darstellung. Maximal drei
   verschiedene IDs gehen in der ermittelten Reihenfolge an den Loader.
   Die konservative PR03-Regel für mehrdeutige lokale Quellen bleibt
   bestehen. Die Clubauswahl aus kürzlichen und guten Filmen bleibt separat.
4. Für den persönlichen Rang gelten die bisherigen Formeln mit genau
   dieser einen Person. Ein einzelner starker Ausgangsfilm erlaubt einen
   belegten direkten Bezug wie *Vorgeschlagen zu „Nachtzug“*. Er begründet
   keine allgemeine Genrepräferenz. Die persönliche Ansicht übernimmt
   keine Mehrheits- oder Genreaussage des Clubs. Ohne verlässliche Herkunft
   bleibt die Aussage allgemein. Similar und mehrere Quellen folgen PR05.

Beispiel mit zwei gleich bewerteten Ausgangsfilmen 11 und 12, jeweils
9 Punkte. Film 11 hat ein bekanntes Datum, Film 12 keines. Zwei weitere
Filme ohne TMDb-ID erhalten 1 für Action und 9 für Drama. Die persönliche
Vergleichsnote ist 7. Der Plan lautet 11, 12. Zwei jeweils erstplatzierte
Treffer zu diesen Quellen erhalten denselben Quellenanteil. Im Beispiel
aus `MovieSearchPerspectiveExamples` kommt Drama auf 383/360 und Action
auf 371/360. Bei vertauschten lokalen Noten wechselt die Reihenfolge
ohne einen anderen öffentlichen Plan.

### Leere, gemeinsame Antworten und Datenschutz

Bei ausdrücklich gewählter persönlicher Sicht ohne gültiges Profil oder
ohne geeignete Quelle erklärt die Reihe den jeweiligen Grund. Die Wahl
„Für euch“ bleibt sichtbar. Eine solche Leere erzeugt keinen Abruf und
keinen negativen Cacheeintrag. Bestätigte Leere, Fehler und Teilerfolg
nach einer zulässigen Abfrage behalten ihre eigenen Zustände aus PR02.
Andere Reihen bleiben nutzbar.

Die erste Reihe behält `personalizedRecommendations` als technischen
Schlüssel. Nur die geordnete öffentliche ID-Folge unterscheidet ihre
Transportvarianten. Bei gleichen IDs und unveränderten Filtern wird
der gültige Vorrat lokal neu gewichtet. Fristen und manuelle Aktualisierung
bleiben wirksam. Bei anderen IDs nutzt die erste Reihe den vorhandenen
Cache- und Netzwerkweg. Perspektive, Profil-ID, Namen, Bewertungen,
lokale Titel, Begründungen und Abwechslung bleiben außerhalb öffentlicher
Anfragen, gemeinsamer Antworten und Cachedateien. Die sichtbare Erläuterung
benennt die Übermittlung der Film-IDs. Anbieterpräferenzen bleiben regionale
Einstellungen. Eine Rückmeldungsablage und das Ausblenden gehören nicht
zu diesem Schritt.

[Nachweise und offene Abnahme](../PR_NOTES/TMC_EMPFEHLUNGEN_PR06.md).

## PR05 · FIX02 · Bedienung bis zum Kartenende

Bei großer Bedienungshilfenschrift müssen Abwechslung, Detail, Grund,
Belege, Backlog und Menü nacheinander in der tatsächlich nutzbaren
Fläche erreichbar bleiben. Backlog und Menü dürfen sich dabei nicht
überdecken. Der sichtbare Teil eines hohen Ziels muss seinen Mittelpunkt
und mindestens 44 Punkte Höhe umfassen. Für das 44 Punkte hohe Menü
zählt die volle Höhe. Die Bedienbarkeit wird am gemessenen Element geprüft.

Eine führende Clubreihe bleibt bei Bedienungshilfenschrift einschließlich
ihrer Überschrift vermessen. Alle Folgeeinträge behalten ihre Reihenfolge
und ihre bisherigen Ladebedingungen. Profil, Rangfolge, Menüaktionen und
die Gültigkeit des aktiven Details bleiben unverändert.
[Nachweis und offene Abnahme](../PR_NOTES/TMC_EMPFEHLUNGEN_PR05_FIX02.md).

## PR05 · FIX01 · Eine ID je Detailöffnung

Die gewöhnliche Suche und „Mehr wie dieser Film“ verwenden pro Suchansicht
ein gemeinsames aktives Ziel. Maßgeblich ist der vom Sheet tatsächlich
gehaltene Auftrag. Er muss beim ersten Aufbau und bei jeder späteren Aktion
zur aktuellen Gruppen- und Profilaktivierung gehören. Nach Schließen,
Kontextwechsel oder Freigabe der Suchansicht verliert er seine Gültigkeit.
Auch die erneute Wahl desselben Films kann den alten Auftrag nicht reaktivieren.
Nur der gezielte Einstieg besitzt den einmaligen Scrollauftrag.

Die Testnavigation darf die schmale Clubkarte zum Prüfen selbst anfahren.
Den Sprung zum Detailabschnitt muss die App ohne Hilfe des Tests ausführen.
Rangwerte, Belegregeln, Auswahl und Cachefristen bleiben unverändert.
[Nachweis und offene Abnahme](../PR_NOTES/TMC_EMPFEHLUNGEN_PR05_FIX01.md).

## PR05 · Was die Karte sagen und auslösen darf

Die aktuelle Clubreihe trägt den Untertitel „Filmvorschläge von TMDb für
euren Club“. Der erste Ausgangsfilm steht für keinen anderen Treffer ein.
Nur die Karte der konkreten Clubreihe erhält den Grund. Dafür müssen die
Darstellung des Ergebnisses, die Film-ID, die Ursprünge des Reihenwerts,
die Rangbelege und der aktuelle Plan zusammenpassen. Die lokalen Titel
stammen aus genau diesem Plan und bleiben flüchtig.

| Beleg | Zulässige Aussage |
|---|---|
| Eine Recommendations-Quelle | *TMDb empfiehlt den Film zu „A“*. Die Auswahl des Ausgangsfilms allein sagt nichts über seine Beliebtheit im Club. |
| Zwei oder drei Quellen | *Vorgeschlagen zu „A“ und „B“* in Planreihenfolge. Weitere Angaben nennen die Originalplätze beider Seiten oder den dritten Ausgangsfilm. |
| Similar für den ersten geplanten Ausgangsfilm | *Ähnlich wie „A“*. |
| Ohne verlässliche Herkunft, auch bei unbekanntem oder doppeldeutigem Titel | „Ein Vorschlag von TMDb“. Keine zusätzlichen Behauptungen. |
| Andere Reihe | Kein Clubgrund und kein entsprechender Menüpunkt, auch bei identischer Film-ID. |

„Mehr dazu“ erscheint nur mit weiteren Belegen. Für eine Genreaussage
muss die Karte die bekannte Genre-ID enthalten und der Merkmalsbeitrag
positiv sein. Mindestens zwei Mitglieder müssen das Genre positiv stützen,
keines darf ein negatives Signal dazu liefern. Nur das stärkste geeignete
Genre wird genannt. Diese Anzeigeschwelle ändert keinen Rangwert. Nur
ein tatsächlicher Vorteil bei der Platzvergabe erlaubt den Hinweis auf
Abwechslung. Es gibt höchstens drei Zusatzhinweise. Mitgliedsnamen,
Einzelurteile, Prozentwerte und vermutete Eigenschaften bleiben außen vor.
Die öffentliche TMDb-Note bleibt eigenständig beschriftet.

### Abwechslung und Gültigkeit

`.standard` ist die Vorgabe. `.explore` verwendet dasselbe Profil, dieselben
Punktwerte und denselben vollständigen gefilterten Pool. Beide Auswahlen
greifen auf die Regeln aus PR03 zurück. Die Uhr und die Grenzen von PR02
gelten weiter. Ein Wechsel erhält eine weiterhin sichtbare Film-ID als
Anker, ersatzweise die bisherige Position oder den ersten Film. Ohne andere
ID-Folge erklärt die aktive Wahl die fehlende Alternative. Auch bei Leere
und Fehler bleibt der Schalter erreichbar. Ein erneuter Abruf erfordert
weiterhin den regulären Ladeweg. Der Schalter löst ihn nicht aus.

Die Wahl gehört zum Suchmodell des Fensters. Eine neue Gruppenaktivierung
beginnt wieder im Standardmodus, auch nach Rückkehr zur selben Gruppe.
Vor Aktionen müssen die aktuelle Darstellung und der Handlungskontext
weiterhin passen. Eine bereits übernommene Karte darf kein zweites Mal
wirken. Nur der veröffentlichte Bestand bestimmt, welche Karte nachrückt.

### Mehr wie dieser Film

Der Menüpunkt nutzt das bestehende Suchdetail und dessen bisherige
Empfehlungsanfrage. Einmalig zum tatsächlich geladenen Abschnitt springen.
Sind nur die Details verfügbar, das Ende der laufenden Aktualisierung
abwarten. Ohne passende Vorschläge gilt „Derzeit keine weiteren Vorschläge
verfügbar“. Spätere Änderungen rechtfertigen keinen weiteren Sprung.
Anderes Ziel, manuelle Navigation und Schließen entwerten den Auftrag.
Die Aktion erzeugt keinen neuen Bewertungsbeleg. Profilwahl und Ausblenden
bleiben spätere Schritte.

## PR04 · Produktive Clubreihe in beiden Suchansichten

Für „Für euch empfohlen“ gilt die Zielgruppe `.club` mit der Vorgabe
`.standard`. Die Reihenfolge kommt aus der nachstehenden Rangfolge 1.
PR05 ergänzt die bestehende Karte um die Darstellung der Gründe.

### Was eine Neuberechnung auslöst

| Abhängigkeit | Inhalt | Folge |
| --- | --- | --- |
| Öffentliche Quelle | Geordnete, tatsächlich angefragte TMDb-IDs gemäß PR02 | Bei einem Wechsel den alten Clubbestand verwerfen und genau diese Reihe mit dem neuen Plan anfordern. Bei den anderen fünf Reihen gelten weiter ihre jeweiligen öffentlichen Schlüssel. |
| Sammlung und Einstellungen | Gesehen- und Backlog-IDs, Titel/Jahr-Schlüssel, Region, Anbieter und Limit | Bisherige Bestandsprüfung erneuern. Ausgeschlossene Varianten zählen auch dann, wenn nur ihre erste Darstellung sichtbar wäre. Die Fristen des gemeinsamen Caches gelten weiter. |
| Lokale Auswertung | Schreibkontext samt Aktivierung, Benutzeraktivierung, aktuelle Mitglieder, aufgelöste Zahlen je Film und Mitglied, gewonnene Beitrags-ID, Fazit oder Kriterienwert, Sichtungsdaten, Merkmale und Zuordnung der lokalen Ausgangsfilme | Bei unveränderten Quellen und gültigem Bestand im Fenster neu rechnen. Lokale Titel gehören zum Verbraucher. Die öffentlichen Schlüssel und die anderen Reihen bleiben unberührt. |

Der Eingabestand stammt aus den publizierten Werten derselben Stores wie
die Suchaktionen. Die synchrone Entwertung erfolgt schon bei der
Ankündigung einer Änderung. Gelesen wird nach der Zuweisung. Bei
versetzten Aktivierungen, laufender Filmreparatur oder fehlgeschlagener
Wiederherstellung gibt es keine freigegebene Clubreihe. Eine gültige
leere Mitgliedschaft dagegen liefert keine persönliche Stimme. Dann
gelten die vorhandenen Regeln für öffentliche Quellen.

`updatedAt` entscheidet mit den Regeln aus PR01, welcher Beitrag zählt.
Ein neuer Text kann eine ältere Zahl verdrängen. Bleibt die wirksame
Zahl desselben Beitrags unverändert, führen Kommentartext und dessen
neuer Zeitstempel allein zu keiner weiteren Wertung. Bei Änderung der
Mitgliedschaft wird auch die Eindeutigkeit alter Namen erneut ermittelt.
Der Anzeigename des aktuell ausgewählten Profils bestimmt das Clubvotum
nicht. Auswahl und Aktivierung bleiben für Schreibaktionen erforderlich.

### Weg eines Treffers

1. Netzwerk, Datei, gültiger Ersatz und befristete Teilantwort erreichen
   `MovieDiscoveryStoredResponse.value(for:)`. Die Vorschau prüft den
   Bestand ohne Rangberechnung. Sie entscheidet beispielsweise darüber,
   ob ein alter vollständiger Treffer als Ersatz brauchbar ist.
2. Der private Reihenzustand im Fenster hält die öffentliche Antwort vor
   Filter und Limit. Derselbe Projektionsweg verwendet bei der Wertung die
   aktuellen Ausschlüsse, das einmal erstellte Clubprofil und den
   `MovieRecommendationRanker`. Die ersten zwölf Vorschaukarten sind
   kein Eingabefilter. Treffer dreizehn kann auf Platz eins gelangen.
3. Für eine unveränderte Antwort und gleiche wirksame Belege kann der
   letzte gültige Rang übernommen werden. Bei fehlender oder ungültiger
   Herkunft bleibt die zulässige Quellreihenfolge mit `.general` erhalten.
   Weder ein lokaler Ausgangsfilm noch ein persönlicher Grund wird ergänzt.
4. `MovieDiscoveryShelfValue` enthält in der Suche die sortierte Reihe,
   zugehörige Ursprünge, unveränderte Fristen und `rankedRecommendations`
   in derselben ID-Reihenfolge. Das Modell veröffentlicht sie zusammen.
   Die Gründe bleiben flüchtig und fensterbezogen. Weder Antwortdatei noch
   öffentlicher Auftrag noch Logging erhalten lokale Belege.

### Zeit und Wechsel

Die Cachefristen aus PR02 bleiben absolut. Lokales Umordnen verschiebt
keinen Zeitstempel. Ein frischer Bestand kann bis einschließlich
`freshUntil` ohne neuen Abruf verwendet werden. Danach folgt bei der
nächsten regulären Prüfung die Revalidierung. Währenddessen kann eine
passende alte Wertung bis einschließlich `usableUntil` sichtbar bleiben.
Der letzte gültige vollständige Treffer hat bei Fehlern Vorrang. Ein
Teilergebnis behält seinen Hinweis, die ursprünglichen 15 Minuten und die
Wiederholungsaktion. Auch nach Ablauf startet kein automatischer Fehlerloop.

Ein neues neutrales Ereignis liest bei Bedarf den jüngsten freigegebenen
Stand vor dem SwiftUI-Beobachter. Nur ein noch passender Plan kann die
Clubreihe bedienen. Alte Aufträge werden abgebrochen. Zusätzlich schützen
Aktivierungen, beide Generationen, Epoche, Versuch und Auftragskennung vor
späten Ergebnissen und verspätetem Aufräumen. Vor der Übernahme werden
Gültigkeit, Sichtbarkeit, Szene, Query, Fokus, Titelsuche, Suspend und
Abbruch erneut geprüft. Bei Rückkehr kann ein noch gültiger vollständiger
Bestand erneut ausgewertet werden. Nur ein tatsächlicher Kontextwechsel
setzt auch die bisherigen Navigations- und Scrollzustände zurück.

### Kontrollrechnung für denselben öffentlichen Plan

Jan bewertet 11 mit 9 und 12 mit 3. Noa gibt keine Zahl ab. Die persönliche
Mitte ist 6. Für 201 auf Position 1 von 11 mit Genre 28 ergibt sich
`1 + 1/12 + 1/80 = 263/240`. Nach dem lokalen Speichern einer 1 für 11
liegt die Mitte bei 2. Die Abweichung beträgt −1. Damit sind es
`1 − 1/36 − 1/240 = 697/720`. 202 von 12 mit Genre 18 rückt auf Platz
eins. Beide Belege zu 201 wechseln ihr Vorzeichen. 13 liefert eine leere
Seite. Die drei Quellen wurden jeweils genau einmal abgefragt.

## PR03 · Rangfolge 1

### Eingaben und Zulassung

Der Aufrufer wählt das PR01-Profil der gewünschten Zielgruppe und den
Modus. Liegt kein Profil vor, sind weiterhin die öffentlichen Quellen
verwendbar. Die Suche verwendet seit PR04 die folgenden Regeln.

1. Ausgangspunkt ist `MovieDiscoveryShelfValue.unfilteredResponse` aus
   `MovieDiscoveryStoredResponse.value(for:)`. Dazu zählen im Rohbudget
   auch die Treffer später abgefragter Ausgangsfilme, jeweils von Seite 1.
   Die sichtbaren Karten können bereits gekürzt sein. Beim Aufbau des
   `MovieRecommendationPool` wird der ganze Herkunftsnachweis gegen die
   aktuellen Plan-IDs geprüft. PR02 lässt pro Kandidat und unabhängiger
   Quelle nur die beste gültige Position zu. Reihenfolge bei Gleichstand
   ist das erste gültige Vorkommen nach Planindex und Seitenposition. Deren
   Kombination bezeichnet höchstens einen Film.
2. Der erste gültige Treffer bestimmt die Darstellung. PR03 ergänzt das
   öffentliche Antwortformat um optionale `titleVariants` für abweichende
   Titel/Jahr-Schlüssel derselben ID, auch innerhalb einer Seite.
   Nur gültige Kandidaten aus der Antwort kommen infrage. Die Anzahl ist
   auf 80 abzüglich der Kartenanzahl begrenzt. Die Varianten belegen weder
   eine Quelle noch ein Merkmal. Alte Dateien bleiben lesbar. Was bei
   früheren Abrufen verworfen wurde, bleibt bis zum nächsten Abruf unbekannt.
3. Gesehen, Backlog und die beiden lokalen Schlüsselmengen bilden einen
   Index. Ein Treffer wird als Ganzes ausgeschlossen, wenn seine ID oder
   einer seiner Schlüssel bekannt ist. Es gilt `MovieSearchMapper.key` mit
   kleingeschriebenem Titel und Jahr, bei fehlendem TMDb-Jahr `n/a`.
   Ein übergebener Ausgangsfilm zählt ebenfalls mit ID und Schlüssel. Bei
   alleiniger ID kann nur diese geprüft werden. Positive Ausblendungs-IDs
   gelten in der Empfehlungsreihe vor Auswahl und Limit. Standard ist die
   leere Menge. Für die fünf allgemeinen Reihen bleiben bisheriger Filter,
   erste Darstellung und Reihenfolge maßgeblich.
4. Bei fehlender oder widersprüchlicher Herkunft bleiben zulässige Treffer
   in Lieferreihenfolge mit `.general` und leerem Rang. Weder ein Genre
   noch ein gespeicherter Alt-Titel ersetzt den Herkunftsnachweis.
5. Für die Stärke einer Quelle muss ihre TMDb-ID genau einer eindeutigen
   Gesehen-UUID zugeordnet sein. Mehrfache Film-UUIDs und Überschneidungen
   mit Backlog sperren die Zuordnung. Bei einem expliziten Gruppenkonflikt
   im Plan entfällt das gesamte Profil einschließlich Genreabgleich. Auch
   ohne persönlichen Beleg bleibt die geprüfte TMDb-Beziehung erhalten.

### Punkte vor der Auswahl

Sei `m` die Zahl der Mitglieder mit einem Zahlenbeleg für das betreffende
Signal, `u` deren gleichgewichteter Mittelwert und `c` der Konfliktfaktor.
Bei mindestens einer positiven und einer negativen Stimme gilt `c = 1/2`,
sonst `c = 1`. Die verwendete Stärke lautet

`S = clamp(u, −1, 1) × m / (m + 1) × c`.

Ein einzelnes Urteil erhält damit halbes Gewicht. Gleichgerichtete weitere
Stimmen stärken den Befund. Fehlende Stimmen ändern nur die Abdeckung.
Bei `m = 0` fehlt das Signal, für den jeweiligen Summanden wird null
eingesetzt. Bei gemessener Neutralität gibt es ein Signal mit Wert null.
Auch bei exakter Aufhebung bleibt der Widerspruch erkennbar.

| Größe | Regel der Version 1 |
|---|---|
| Ausgangsfilm | Für jedes Mitglied die PR01-Abweichung von der persönlichen Vergleichsnote durch 9 teilen und auf [−1, 1] begrenzen. Bei explizitem Fazit ab 8 und nichtnegativer Abweichung vor dem Teilen mindestens einen Punkt ansetzen. So ist ein einzelnes hohes Fazit für genau diesen Film nutzbar. Eine negative Abweichung bleibt negativ. Text hat keine Zahl. |
| Quelle | `P = 10 / (9 + p) × (1 + 0,5 × S_Quelle)` für ursprüngliche Position `p` ab 1. Platz 1 hat das Grundgewicht 1. Der Offset mildert kleine Positionsunterschiede. Der persönliche Faktor bleibt zwischen 0,5 und 1,5. Similar behält den eigenen Endpunkt und dieselbe Positionsregel. |
| Merkmale | `MovieTasteResult.match` mittelt die bereits gedämpften PR01-Werte erst je Rolle, dann je Mitglied. Daraus wird einmal `S_Merkmale` gebildet. Bei TMDb nur tatsächlich gelieferte, positive, eindeutige Genre-IDs der Karte verwenden. Widersprüchliche Genrelisten bleiben unbekannt. |
| Externer Rang | `R = Summe(P) + 0,3 × S_Merkmale`. Höchstens drei Quellen und höchstens 0,3 Punkte absolut aus Merkmalen. Die zweite und dritte unabhängige Quelle liefern eigene Summanden. Der Mehrfachbeleg erklärt genau diese zusätzlichen Punkte. |
| Lokaler Rang | `R = S_Merkmale` aus eigenen Genres, Regie, Besetzung und Keywords nach PR01. Ohne Beleg bleibt der Rang leer. Für die stabile Sortierung zählt er wie null. Negative Passung liegt darunter. |

Die Kriterien, Personen, Genres und Keywords der Quelle beschreiben keinen
neuen TMDb-Treffer. Auch Streamingpräferenzen, TMDb-Punktzahl, Beliebtheit,
Datum, Listenlänge oder Suchverlauf geben keine Punkte. Die bekannten
Kriterien können weiterhin in die persönliche Note aus PR01 eingehen.

### Vielfalt, Limit und Belege

Nur der begrenzte externe Pool mit gültiger Herkunft durchläuft die
Platzvergabe. Für jeden freien Platz wird aus den verbliebenen Treffern
der größte Wert `R − a × Q − b × G` gewählt. Die Zähler beziehen sich
ausschließlich auf bereits vergebene Plätze dieser Auswertung.

- Für `k` bisherige Vorkommen gilt `h(k) = k / (k + 1)`. Für `Q` ist
  der kleinste Zähler unter den Ausgangsfilmen maßgeblich. Eine bisher
  ungenutzte Quelle genügt auch bei einem Mehrfachtreffer.
- `G` ist der Mittelwert von `h(k)` über die eindeutigen Genre-IDs der
  Karte, bei fehlenden Genres null. Jede Wahl zählt einmal je beteiligter
  Quelle und Genre-ID. Der Abzug bleibt begrenzt, auch bei langen Listen.
- Normal (`.standard`) verwendet `a = 0,06` und `b = 0,04`. „Diesmal
  etwas anderes“ (`.explore`) verwendet `a = 0,26` und `b = 0,18`.
  Der erste Platz bleibt unverändert. Später beträgt der gesamte Abzug
  weniger als 0,10 bzw. 0,44. Ein Gleichstand bevorzugt den höheren
  Grundrang, danach die validierte Eingangsreihenfolge. Der Rechner beendet
  die Platzvergabe am Requestlimit, gewöhnlich zwölf, oder bei leerem Pool.
- Lokale Hosts liefern ihre zulässigen Filme selbst. Jede `Movie.id`
  zählt einmal, bei Wiederholung gilt das erste Vorkommen. Verschiedene
  UUIDs bleiben selbst bei gleicher oder fehlender TMDb-ID eigenständig.
  Beide Modi behalten lokal den gleichen Wert und die Eingangsreihenfolge
  bei Gleichstand. Es gibt weder externe Platzvergabe noch Kartenlimit.

`MovieRecommendationReason` trennt `.source` mit Endpunkt, Position,
Signal und Punkten, `.multipleSources` mit IDs und zusätzlichen Summanden,
`.features` mit belegten Rollen und gemeinsamem Beitrag, `.diversity`
bei tatsächlicher Verdrängung und `.general` für allgemeine Karten.
Die Abwechslung weist die Differenzen der Abzüge gegenüber dem sonst
führenden Film aus. Die angegebenen Wiederholungen betreffen diesen
verdrängten Film. Aus fehlenden Genres darf kein neues Genre abgeleitet
werden. Ein lokaler Film ohne Passung hat keine Gründe. Für Karten nur
belegte positive Aussagen auswählen. Keine Mitglieds-IDs, Einzelurteile
oder Erklärtexte im Ergebnis. Die Rangpunkte sind keine Wahrscheinlichkeit.

### Feste Gegenproben

`MovieRecommendationFixture` verwendet die IDs 11, 12, 13 für A, B,
C und 201, 202, 203, 204 für X, Y, Z, W. A liefert X, Y, Z, Y.
B liefert Y, W und C liefert W. Alle Quellen seien gleich stark ohne
persönliche Gewichtung. Der zweite Y-Auftritt auf A zählt nicht erneut.

| Film | Ursprüngliche Positionen | Punkte |
|---|---|---:|
| X | A1 | 1 |
| Y | A2 und B1 | 10/11 + 1 = 21/11 |
| Z | A3 | 10/12 = 5/6 |
| W | B2 und C1 | 10/11 + 1 = 21/11 |

Mit Limit zwei liefert der bisherige Filter X, Y. Der Rechner wählt Y,
W. Ist Y unter einem zweiten Titel bekannt und W ausgeblendet, rücken
X und Z nach. Ein Treffer an A13 und B1 erreicht noch 16/11 Punkte.

Mit der Clubhistorie aus PR01 ergeben sich für Film 11 die Abweichungen
2, −1 und 3. Die vierte Person hat nur Text.
`S_Quelle = 4/27 × 3/4 × 1/2 = 1/18`. Action erhält aus `5/108`
die Stärke `5/288`. Ein Treffer
auf Platz 1 mit Genre 28 ergibt `37/36 + 1/192 = 595/576`. Die Gegenprobe
mit Film 12 und Genre 18 ergibt `35/36 − 1/192 = 557/576`.

Für drei Karten einer Quelle mit Genres 28, 28, 18 ist der Abstand
zwischen Platz 2 und 3 gleich `5/66`. Nach der ersten Karte kostet das
wiederholte Genre normal 0,02 und im zweiten Modus 0,09. Der Quellenabzug
ist gleich. Nur im zweiten Modus zieht die dritte Karte vor die zweite.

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
| Heutige Anzeige | Bestandsfilter und Kartenlimit gelten je Verbraucher. Der Reihenkopf beschreibt die gesamte Reihe. Teilergebnisse erhalten einen eigenen Hinweis und eine Wiederholungsaktion. |
| Spätere Quellenauswahl | Geeignete lokale Film-UUIDs des Profils auf tatsächlich verfügbare TMDb-IDs auflösen. Den öffentlichen Anfrageplan weiterverwenden. |
| Lokale Rangfolge | Die Suche verwendet seit PR04 den vollständigen öffentlichen Bestand, die Sammlung und das aktuelle Clubprofil mit dem PR03-Rechner. |
| Beleg je Karte | Seit PR05 läuft der Treffer samt reihenbezogenem Beleg über `MovieSearchIdleContentView`, `MovieSearchDiscoveryShelfView`, `MovieSearchDiscoveryCardView` und `MovieSearchRecommendationCardView`. |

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
[PR01](../PR_NOTES/TMC_EMPFEHLUNGEN_PR01.md),
[PR02](../PR_NOTES/TMC_EMPFEHLUNGEN_PR02.md),
[PR03](../PR_NOTES/TMC_EMPFEHLUNGEN_PR03.md),
[PR04](../PR_NOTES/TMC_EMPFEHLUNGEN_PR04.md) und
[PR05](../PR_NOTES/TMC_EMPFEHLUNGEN_PR05.md).
