# Filmabend im Club: begrenzter zeitlicher Fokus

## TMC-PLANUNG-PR 03/12

Festgelegt ist eine zusätzliche Darstellung von scheduled mit gültigem explizitem
terminbezogenem Fakt. Automatisch Geplant bleibt scheduled ohne solchen Fakt.
Die gemeinsame effektive Statusregel und unabhängigen Teilnehmerzahlen werden in
Home, Kalender und Details verwendet. Festlegung verändert keine Zeitgrenze,
Sichtung, Bewertung oder Abschlussphase. Antworten und Mitgliedswechsel ändern
einen gültigen Fakt nicht; Verschieben/Absage entwerten ihn ausdrücklich. Lesen
erzeugt keine Statuswrites. Details und Schema: MOVIE_NIGHT_PLANNING_CONTRACT.md.

## TMC-PLANUNG-PR 02/12

Der neue Editor im vorhandenen Detailhost darf auch begonnene, nicht abgeschlossene
Abende korrigieren. Der Vergangenheits-Hinweis bestätigt weder Durchführung noch
Sichtungsdatum. Die Fokusregel, Zeitbesitzer und wirksamen PR-01-Zählungen bleiben
unverändert. Eine Altantwort nach Verschiebung heißt in Details/Home/Kalender
ausdrücklich Erneut antworten. Termin-/Informationsaktivitäten werden aus einer
additiven optionalen Hülle gelesen, ohne zusätzliche Erinnerungen, Nachrichten
oder Refreshs. Zustände und Cloudfeld: MOVIE_NIGHT_PLANNING_CONTRACT.md.

## TMC-PLANUNG-PR 01/12

Die Fokusregel bleibt unverändert. Antwortgültigkeit, aktuelle Mitgliederzahlen
und automatische Einstimmigkeit folgen jetzt gemeinsam
`MOVIE_NIGHT_PLANNING_CONTRACT.md`. Neue/verschobene Termine besitzen explizite
UUID-Bezüge; alte Antworten auf frühere Termine bleiben gespeichert, zählen aber
offen. Film und Notiz entwerten keine Antwort. Homeinputs behalten beide neuen
Payloads. Automatische Planung ist eine reine Projektion wirksamer Antworten und
kein zusätzlicher Eventstatuswrite beim Antworten. Abschluss und Sichtungsdatum
bleiben ausschließlich beim vorhandenen ausdrücklichen Ablauf.

## Serienabschluss PR 8/8

Fokus, Kalenderarithmetik und Abwesenheit automatischer Bestätigung bleiben
unverändert. Die gemeinsam benutzte Ratingnavigation wartet nun ausdrücklich
auf den onDismiss des jeweiligen Sheetbesitzers und verwendet eine gemeinsame
Navigationsrevision für globale Aufträge und Speichern & weiter. Die unveränderten
Filmabend-/Transfer-/Recoveryregeln und die Integration stehen im Abschlussvertrag;
die neue bewusste Weiteraktion steht in RATING_CONTINUATION_CONTRACT.md.
SERIES_ACCEPTANCE.md trennt Quellprüfung und noch offene native Serienabnahme.

## PR 5/8: bewusster Abschluss im vorhandenen Detail

Die zeitliche Fokusregel unten bleibt unverändert. Jeder begonnene, nicht
abgesagte und noch nicht abgeschlossene Termin hat in seinen Details die Aktion
**Abend abschließen**. Für diese Detailaktion gilt kein Home-Fokusende: Alte
Termine sind über den Kalender ausdrücklich abschließbar. Zukünftige oder
abgesagte Termine und vorhandene, auch unlesbare Abschlussfelder geben keine
neue Abschlussabsicht frei. Zeitablauf allein schreibt weiterhin nichts.

Die Bestätigung bleibt inline im vorhandenen Detail-/Sheet-Host. Datumsvorschlag
ist der geplante Termin; Filmvorschlag ist die aktuelle Quelle derselben UUID.
Gesehen, Backlog oder ausdrücklich ohne Film sind die einzigen Auswahlen. Ohne
aktuelle Quelle gibt es eine Erklärung und eine erforderliche neue Wahl. Datum,
Ort und Wahl bleiben bis zur Bestätigung flüchtig. Der endgültige Formular-,
Retry-, Identitäts- und Ratingübergabevertrag steht ergänzend im Abschlussvertrag.

Nach bestätigtem lokalem Erfolg verlässt der Event den Home-Fokus nach derselben
Projektion, und der vorhandene nächste Termin übernimmt. Der nun gesehene Film
erscheint für Mitglieder ohne Beitrag in der unveränderten Für-dich-Projektion;
Textbeiträge bleiben Beiträge. Kein Tabwechsel und keine zweite Aufgabenliste.

Abgeschlossene Details zeigen Bestätigungszeit, tatsächlichen Film bzw. ohne
Film, Sichtungsdatum und optionalen Ort. Antwort-/Absage-/Wiederöffnen-/Löschaktionen
entfallen. Rating gibt es ausschließlich für eine aktuelle Gesehen-UUID nach
finalem Abschluss. Die bestehende zentrale Zeitprojektion erreicht Details als
lesender Wert; diese Oberfläche besitzt keinen Timer oder automatischen Refresh.

Verbindlich ab TMC-CLUB-ALLTAG-PR 2/8, ergänzt durch PR 3/8. Dieser Vertrag ersetzt die frühere reine
Upcoming-Regel für die hervorgehobene Club-Karte und deren Einmalzeitplanung.
`WATCHED_DATE_CONTRACT.md`, die bestehenden Rating-/Entwurfs-/Queueverträge sowie
Runtime-, Discovery-, Refresh- und Navigationsverträge gelten unverändert weiter.

## Ausdrückliche Produktregel

Ein erreichter Terminbeginn ist kein Nachweis einer Durchführung. Home speichert
keinen Abschluss, verschiebt keinen Film und setzt kein Sichtungsdatum. Die
gespeicherten Statuswerte bleiben Vorschlag (`open`), Geplant (`scheduled`) oder
Abgesagt (`cancelled`). Abgesagte Termine sind aus Fokus und offenen Antworten
ausgeschlossen. PR 3 ergänzt optionale Abschlussdaten nach `MOVIE_NIGHT_COMPLETION_CONTRACT.md`, ohne einen vierten Status-Raw-Value. Ein bestätigter Abschluss hat unabhängig vom Status die Phase Abgeschlossen. Vorhandene Abschlussfelder, auch gesperrte unbekannte/beschädigte Daten, sind zusätzlich aus Fokus, kommenden Antworten und Home-Aktionszulassung ausgeschlossen. PR 5 bindet den vollständigen PR-4-Ablauf wie oben beschrieben an die vorhandenen Details an.

Für einen passenden offenen/geplanten Termin gilt nach seinem Start:

`proposedStart <= now < max(lokales Ende des Starttages, proposedStart + 6 Stunden)`

Die obere Grenze ist **exklusiv**. Sechs Stunden sind verstrichene Zeit (21.600
Sekunden). Die Tagesgrenze stammt aus dem injizierten Kalender mit der injizierten
Zeitzone; es gibt keine pauschale 24-Stunden-Tagesrechnung. Ein Sommerzeit-Tag darf
23, ein Winterzeit-Tag 25 Stunden dauern. Ein Start um 23:30 bleibt mindestens bis
sechs echte Stunden später im Fokus. Ein Start mittags bleibt bis zum lokalen
Tagesende im Fokus. Es gibt keine unbegrenzte Erinnerung an unbearbeitete Termine.

## Auswahl und Projektion

`ClubHomeMovieNightFocus.project` ist eine reine Sendable-Wertprojektion aus
Terminwerten, Gruppen-ID, `now`, `Calendar` und `TimeZone`. Die explizite Zeitzone
überschreibt diejenige des übergebenen Kalenders. Bestehende kanonische Gruppen-IDs
werden verwendet; lokaler Kontext und die benannte Gruppe `default` bleiben getrennt.

1. Unter begonnenen Terminen innerhalb des obigen Fensters gewinnt der zuletzt
   begonnene. Bei gleicher Startzeit gewinnt die lexikografisch kleinere UUID.
2. Fehlt ein solcher Termin, gewinnt der nächste zukünftige Termin nach Startzeit
   aufsteigend und danach derselben UUID-Ordnung.
3. Andere Termine bleiben im unveränderten Kalender erreichbar. Nach Ablauf des
   Fensters erhält der nächste passende Termin die Karte. Leerer Bestand liefert
   weiterhin den vorhandenen Planungs-/Lade-/Fehlerzustand.

Der bestehende Snapshotname `nextMovieNight` bleibt als Schnittstelle erhalten;
er bezeichnet jetzt diesen Fokus. Die übrigen Karten, ihre Datenquellen und ihre
adaptive Komposition ändern sich nicht. Antworten, Zusagen und eigene Antwort
werden auch für den begonnenen Fokus mit denselben bisherigen Mitglieds- und
Identitätsregeln abgeleitet. Kein Terminwert wird dabei verändert.

## Offene Antworten bleiben unabhängig

Die Antwortliste und ihre Anzahl verwenden weiterhin **`proposedStart >= now`**,
aufsteigend nach Start/UUID. Gleichheit bleibt aus Kompatibilität enthalten; schon
unmittelbar nach dem Start zählt die Antwort nicht mehr zu den zukünftigen Aufgaben.
Fehlende und ausdrücklich offene eigene Antworten zählen, angenommene/abgelehnte
nicht. Das zusätzliche Fokusfenster erweitert diese Aufgabe nicht auf vergangene
Antworten. Ein alter begonnener Fokus darf also weiterhin seine eigene offene
Antwort anzeigen, ohne die Anzahl offener zukünftiger Antworten zu erhöhen.

## Zeitplanung und Lebenszyklus

Die nächste reine Projektionsgrenze ist das Minimum aus:

- nächstem zukünftigen passenden Start (er kann den Fokus ersetzen),
- exklusivem Fensterende des aktuell begonnenen Fokus,
- nächster lokaler Tagesgrenze (Datumskopie, Tageserkenntnis und Jahresdaten).

Es gibt keinen früheren 1-ms-Auslauf nach Terminbeginn und keinen Sekundentimer.
Genau eine bestehende abbrechbare Aufgabe im fensterbesessenen `ClubHomeModel`
wartet auf diese Grenze und erfasst danach die vorhandenen Stores neu. Sie prüft
Generation, ursprünglichen vollständigen `ClubHomeContext`, Gruppenaktivierung
einschließlich `activationID` und die persönliche Aktivierung vor ihrem Abschluss.
Detached Ergebnisse behalten ihre bisherigen Generation-/Cancellation-/Livegates.

Rückkehr in die App, Tageswechsel, Zeitzonenwechsel und signifikante Uhrzeitänderung
verwenden unverändert die vorhandenen Shell-Hooks mit `clubHomeModel.refresh()`.
Der nächste Input liest Kalender und Zeitzone frisch. Größen-, Schrift- und normale
Tabwechsel erzeugen keine neue Auswahl, Aufgabe oder Netzwerkarbeit aus der Karte.
Die appweite Domain-Refreshzuständigkeit bleibt beim vorhandenen Koordinator.

## Darstellung und Accessibility

Die mit demselben Input berechnete `ClubHomeMovieNightTiming` liefert die Tageslage
und ausschließlich die Aussage, ob der **vorgesehene** Beginn erreicht ist:

| Terminsituation | Kartenüberschrift / Zusatz |
|---|---|
| Start am lokalen heutigen Tag, davor oder danach | Heute |
| Zukünftiger Start an einem anderen Tag | Nächster Filmabend |
| Beginn an einem früheren Tag, Fenster noch gültig | Filmabend vom [vollständiges tatsächliches Startdatum] |
| Beginn erreicht | Der vorgesehene Beginn ist erreicht. Die Durchführung ist nicht bestätigt. |

Das vollständige Startdatum samt Uhrzeit, Vorschlag/Geplant, Zusagen und eigene
Antwort bleiben sichtbar. Die Hauptaktion erhält dieselbe Information in ihrer
kombinierten VoiceOver-Beschriftung; keine Aussage wie „wird gerade geschaut“.
Natürliche Texthöhen, DisplaySettings und bestehende Accessibilitylayouts bleiben
erhalten. Es gibt keine Countdownanzeige und keinen durch Darstellung ausgelösten
Schreibauftrag.

## Aktionen und ursprüngliche Rechte

Die Karte übergibt wie bisher Event-ID und den ursprünglichen `ClubHomeContext`.
Der vorhandene Shell-Checkpoint und das tatsächliche Sheet-Ende bleiben vorgeschaltet.
Erst danach wertet `ClubHomeActionResolver` den **frischen** `inputProvider` aus.
Zulässig sind der aktuell gewählte Fokusabend und die weiterhin kommenden Termine
der vorhandenen Antwortliste. Der Resolver verwendet dieselbe Fokusprojektion;
eine zweite Upcoming-Heuristik für begonnene Karten gibt es nicht.

Entfernte, fremde, abgesagte, abgelaufene oder inzwischen von einem neueren Beginn
abgelöste vergangene Ziele werden mit einer verständlichen Meldung abgewiesen.
Der vollständige ursprüngliche Gruppen-/Profil-/Mitgliederkontext und die persönliche
Aktivierung müssen noch passen. A → B → A reaktiviert weder Gruppen- noch Profilrechte.
Namen sind keine Identitäten. Ein zulässiges Ziel öffnet ausschließlich den bestehenden
Filmabenddetailhost; dessen Schreibregeln bleiben unverändert.

## Anschluss und CloudKit

PR 3 setzt den zusätzlichen gemeinsamen Ausschlussgrund um. Das zeitliche Fokusfenster, seine exakten Grenzen und die verbleibenden Antwortregeln bleiben gleich. Kalender und Details können die unabhängige Abschlussphase lesen; das Öffnen selbst bestätigt und datiert weiterhin nichts.

PR 2 benötigte keine CloudKit-Änderung. Ab PR 3 gilt das optionale String-Feld `MovieNightEvent.completionPayload`; Modell, Commit, Merge, Versionsprüfung und manuelle Schritte für Development/Production stehen verbindlich in `MOVIE_NIGHT_COMPLETION_CONTRACT.md`. Folge-PRs verwenden die bestätigte lokale Grenze und trennen sie weiterhin von Filmwrites und öffentlicher Präsentation.

## Abnahmegrenze

Gezielte Swift-Tests prüfen Start/Ende einschließlich Gleichheit, Mitternacht,
Sommer-/Winterzeit, Kalender-/Zeitzonenänderung, stabile Auswahl, leeren Bestand,
Antwortsemantik, live aufgelöste Aktionen und tatsächliche Profil-/Gruppenrundläufe.
Neue Storetests besitzen eigene `DataSafetyResources`, kontrollierte Uhren und
Einmal-Wartegates sowie lokale Abhängigkeiten. Die explizite DEBUG-Shell-Fixture
ergänzt nur für `night-*`-Szenarien eine kontrollierte Uhr, lokale Termine und
Präsentationskontrollen. Sie testet die tatsächliche Kartenaktion und bestehende
Shell; Live-Dienste und produktive Ressourcen bleiben ausgeschlossen.

Tatsächlich ausgeführte statische und Installerprüfungen stehen im Änderungspaket.
Ohne Swift/Xcode ersetzen sie keine Apple-Typprüfung: Debug/Release, betroffene und
vollständige Swift-/UI-Suite sowie Geräte-, VoiceOver- und Performanceabnahme bleiben
lokal offen. Es werden keine nicht ausgeführten Testerfolge oder Messgewinne behauptet.
