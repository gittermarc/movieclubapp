# Gemeinsame Termin- und Filmabstimmungen – TMC-PLANUNG-PR 04–12/12

## Terminvergleich ab Abstimmungen PR 05

1. „Termin festlegen“ steht nur dem aktuellen erstellenden Mitglied für eine lesbare offene Frage mit Schreibrecht zur Verfügung. Ein vorhandener Auftrag hat einen eigenen Fortsetzungsweg. Die Antwortansicht behält ihre eigene chronologische Darstellung.
2. „Weiter bearbeiten“ erhält die Eingabe. „Änderungen verwerfen“ verwirft ausschließlich den gezeigten Entwurf nach erneuter Prüfung des Ziels. „Speichern und weiter“ wartet auf die Bestätigung oder belegte lokale Annahme derselben Revision ohne Restentwurf, Speicherwiederholung oder Konflikt. Die eigene gespeicherte Stimme muss dazu passen. Andernfalls bleibt die Antwortansicht offen. Der lokale Sync-Status bleibt sichtbar. Ein fehlender verbindlicher Schreibweg sperrt das Festlegen.
3. Der Wechsel prüft die ursprüngliche Aktivierung erneut und liest mit frischer Berechtigung. Unter „Welcher Abend passt?“ gibt es eine Karte je Option mit Rang, gespeichertem Stand und aufklappbaren Namen. Zuerst zählt „Passt“, dann „Vielleicht“. UTC-Minute und ID stabilisieren nur die Reihenfolge. Gleiche Werte behalten denselben Rang samt „Gleichstand“. Nur ein alleiniger erster Platz trägt „Passt am besten“. Anfangs ist keine Option gewählt. Jeder künftige Termin ist unabhängig vom Rang wählbar. Vergangene bleiben sichtbar und gesperrt.
4. „Termin prüfen“ bereitet die Auswahl vor. Die Vorschau zeigt Datum, genaue Uhrzeit, übernommene Notiz, zukünftige Filmwahl und getrennte Teilnahme. „Abbrechen“ schreibt nichts. Nur „Diesen Termin festlegen“ sendet die konkret geprüfte Operation. Ein alter Bestätigungstipp kann keine neuere Auswahl senden.
5. Änderungen der Frage, Stimmen oder Mitglieder machen die offene Prüfung ungültig. Auch geänderte Einzelstimmen bei gleichen Summen werden geprüft. Bei erneuter Zulassung muss die Startzeit noch in der Zukunft liegen. Erneut abrufen, prüfen und ausdrücklich bestätigen. Bei ungültiger Sitzung oder verweigertem Schreibzugang ist die Frage nach Klärung neu zu öffnen. Ein unverändert angezeigter alter Stand allein genügt nie. Für noch nicht gelesene entfernte Antworten gibt es keine globale Transaktionsgarantie.
6. Ein angenommener Claim bindet den ursprünglichen Plan samt `resultEventID` und eingefrorener Auswertung. Eine später eintreffende Stimme oder das Erreichen der Startzeit hebt ihn nicht auf. Bei unsicherer Speicherung, Doppeltipp oder Wiederaufnahme darf kein zweiter Abend entstehen. Nur ein noch ungebundener Auftrag kann nach der bestehenden eindeutigen Prüfung aufgegeben werden. Für den gewählten Abend gelten die bisherigen Notizregeln. Es gibt anfangs weder Film noch Zusagen.

[Prüfung und Abgrenzung](../PR_NOTES/TMC_ABSTIMMUNGEN_PR05.md)

## Terminantworten ab Abstimmungen PR 04

1. Im offenen Detail folgen auf den Titel „Wann kannst du?“ und der Hinweis zur späteren separaten Zusage. Eine Karte pro `option.id` zeigt den Kalendertag mit Jahr, Wochentag und Uhrzeit nach [PR 01](#terminzeiten-ab-abstimmungen-pr-01). Karten bleiben nach UTC-Minute sortiert. Beide Vorkommen einer wiederholten Ortszeit behalten getrennte IDs und sichtbare Zeitversätze.
2. „Passt“, „Vielleicht“ und „Passt nicht“ sind direkte Tasten. Die gewählte Antwort trägt einen Haken und die Auswahlsemantik. „Zurücksetzen“ öffnet genau diese Option. Nur tatsächlich geänderte Nutzereingaben lösen Auswahlfeedback aus. Eine Teilantwort bleibt gültig. Auch ein leerer Antwortsatz ersetzt nach ausdrücklichem Speichern eine zuvor gespeicherte Auswahl.
3. Der Fortschritt zählt ausschließlich Termine nach dem Zeitpunkt der injizierten Uhr. Vergangene Optionen bleiben markiert und bei offener Frage nach den bisherigen Schreibregeln einzeln änderbar. Ab zwei offenen künftigen Terminen ergänzt „Alle offenen Termine passen“ nur diese Optionen im Entwurf. „Rückgängig“ öffnet nur die gerade ergänzten IDs. Eine neue Einzeländerung, ein eigener Konflikt, Speichern, Verwerfen oder eine ungültige Sitzung entzieht dieser Aktion ihre Wirkung.
4. Die Klappzeile zeigt gespeichertes Ja, Vielleicht, Nein und Offen. Namen, eigene gespeicherte Wahl, Gleichstände und Zählungen stammen aus derselben Auswertung. Gleichnamige erhalten eine unterscheidbare Bezeichnung in UUID-Reihenfolge. Nicht auswertbare oder widersprüchliche Stimmen zählen offen und sind so gekennzeichnet. Die Zahl früherer Mitglieder mit Stimmen steht getrennt. Geänderte Stimmen anderer Personen aktualisieren die Anzeige bei gleichbleibender Kartenidentität. Eigene Entwurfsänderungen sind bis zur bestätigten lokalen Annahme aus allen Zählern ausgeschlossen.
5. Breite reguläre Fenster können statt der Karten eine horizontal lesbare Tabelle des gespeicherten Stands zeigen. Schmale Fenster und Accessibility-Größen verwenden die Karten. Ein Darstellungswechsel erhält Sitzung, aufgedeckte Namen und Entwurf. Der getrennte Terminvergleich verwendet ab PR 05 auf allen Breiten direkt wählbare Karten in Rangfolge. Die festgehaltene Ergebnisauswertung bleibt unverändert.
6. „Antworten speichern“ übernimmt die gesamte eigene Auswahl ausdrücklich. Entwurf, laufender Vorgang, lokaler Erfolg mit offenem Sync, Bestätigung, Lesemodus, unklare Speicherung und nötiger Abgleich sind unterscheidbar. Bei geänderten eigenen Stimmen stehen der gespeicherte Stand und die Eingabe nebeneinander oder untereinander. `reviewLatest` übernimmt die aktuelle lesbare Ausgangslage unter Erhalt der Eingabe. Ein erneutes Speichern ist eine eigene Entscheidung. Bei unklarer Speicherung prüft „Speicherung prüfen“ denselben Auftrag. Es entstehen weder eine Zusage noch eine Benachrichtigung.

## Einladung und Vorschau ab Abstimmungen PR 03

1. Neue Terminfragen verwenden den Monat der ausgewählten Ortsdaten in der Planungszone. Bei gleichem Monat und Jahr lautet der Vorschlag beispielsweise „Filmabend im Januar“. Ohne Termin oder über Monats- bzw. Jahresgrenzen hinweg lautet er „Nächster Filmabend“. Eine neue Filmfrage heißt ohne Ziel „Filmwahl“ und mit Ziel beispielsweise „Filmwahl am 9. Januar“. Der Tag stammt aus dem angezeigten Zielabend.
2. Nur unberührte Vorschläge folgen der Auswahl. Eine Notiz allein lässt den Titel automatisch. Ein manuell eingegebener Titel bleibt auch bei gleichem Wortlaut eigenständig. „Vorschlag verwenden“ stellt die Automatik ausschließlich bei Neuanlage wieder her. Ein unveränderter Vorschlag erzeugt keine Verwerfrückfrage. Gespeichert wird der aufgelöste Titel im bestehenden Feld.
3. Der Stift öffnet „Deine Einladung“. „Notiz hinzufügen“ blendet den optionalen Bereich ein. Abbrechen verwirft nur diese Kopie. „Übernehmen“ aktualisiert den lokalen Entwurf. Die Vorschau und der Auftrag verwenden denselben Text einschließlich Leerzeichen und Zeilenumbrüchen. Es gelten die bisherigen Grenzen von 80 und 1.000 Swift-Zeichen. Die Zähler erscheinen ab 68 bzw. 850 Zeichen. Eine geleerte oder nur aus Leerraum bestehende Überschrift bleibt ungültig.
4. Bei bestehenden Fragen ist ausschließlich der gespeicherte Text Ausgangspunkt. Das Formular erfindet keinen Vorschlag. Das ursprüngliche Mitglied, die unveränderte Aktivierung, der aktuelle Schreibzugang, eine lesbare offene Frage und das bisherige Erstellerrecht bleiben erforderlich. Ein neuer Stand verlangt die bewusste Prüfung der Ausgangslage. Der separate bestätigte Abbruch der Abstimmung übernimmt keine ungespeicherten Texte.
5. „Termine prüfen (n)“ öffnet eine eigene Vorschau im aktuellen Fenster. „Termine ändern“ erhält Monat, Position, Options-IDs, gemeinsame Startzeit, Einzelzeiten, Vorkommen und Einladung. Es gibt keinen Schreibzugriff bei Vorschau oder Textübernahme. Erst „Abstimmung veröffentlichen“ prüft den Auftrag mit aktueller Uhr und Zulassung. Die Optionen bleiben danach fest. Eine eigene Filmvorschau folgt in Abstimmungen PR 07.
6. Bei bestätigter oder lokal angenommener Speicherung ist die zurückgegebene UUID die Operations-ID. Der Übergang verwendet die reservierte **Poll-ID** im ursprünglichen Gruppenkontext und den passenden lokalen Beleg. Genau eine übereinstimmende, lesbare Frage öffnet sich einmal im bisherigen Host. Der Ersteller hat noch keine Stimme abgegeben. Die Synchronisierung der Veröffentlichung steht getrennt bei der Frage. Bei fehlender oder mehrdeutiger Projektion bleibt der Rückweg zur Übersicht ohne weitere Veröffentlichung offen. Bei Fehler, Konflikt oder Kontextwechsel erfolgt kein automatischer Wechsel. Nach unklarem Speicherfehler wird derselbe Auftrag geprüft.

[Bedienung, Tests und Abgrenzung](../PR_NOTES/TMC_ABSTIMMUNGEN_PR03.md)

## Kalenderauswahl ab Abstimmungen PR 02

1. Die Erstellung beginnt mit „Wann habt ihr Zeit?“ im Planungsmonat der injizierten Uhr. Es ist kein Termin ausgewählt. Die Woche beginnt montags. Raster und Tagesliste enthalten den ganzen Monat. Die Liste ersetzt das Raster bei zu schmaler Breite oder großer Schrift. Heute, frühere Tage, Auswahl und mehrere Uhrzeiten sind unterscheidbar. Vergangene Tage sind gesperrt. Für heute zählt, ob die jeweilige Minute noch bevorsteht.
2. Ein Tipp auf einen freien Tag legt einen Vorschlag mit neuer UUID an. Ein einzelner Eintrag kann durch erneutes Tippen entfallen. Bei mehreren Uhrzeiten führt der Tipp zur gezielten Bearbeitung in „Deine Termine“. Die Liste zählt alle Vorschläge bis zwölf, bleibt beim Monatswechsel erhalten und folgt der UTC-Minute. Blättern und ein leerer unveränderter Entwurf erzeugen keine Verwerfrückfrage.
3. Die gemeinsame Startzeit beginnt bei 20:00 Uhr. 19:00, 19:30 und 20:00 sind direkt wählbar. „Andere“ öffnet die minutengenaue Zeitwahl. Gemeinsame Änderungen betreffen nur gebundene Termine und neue Tage. „Uhrzeit ändern“ behält die UUID und macht den Termin auch bei gleichem Zahlenwert unabhängig. „Weitere Uhrzeit hinzufügen“ ergänzt eine eigene Einzelzeit mit neuer UUID. „Gemeinsame Zeit übernehmen“ bestätigt im gemeinsamen Editor die neue Startzeit und bindet im Einzelzeiteditor die betreffende Ausnahme an die aktuelle Startzeit zurück. Pro Tag kann höchstens ein Termin gebunden sein. Abbrechen verwirft ausschließlich die vorläufige Zeitwahl.
4. Eine neue Uhrzeit löscht die vorläufigen Entscheidungen für wiederholte Stunden. Jede mehrdeutige Tageszeit erfordert eine eigene Wahl. Ist die gemeinsame Startzeit heute bereits verstrichen, bleibt der Tag für eine andere Zeit erreichbar. Zeitlücken, fehlende Entscheidungen, abgelaufene Zeiten, Duplikate und ein dreizehnter Vorschlag ändern keinen Eintrag. Der Hinweis nennt den betroffenen Tag. Eine gescheiterte gemeinsame Änderung behält auch die bisherige Startzeit bei.
5. Die Zeitwahl bleibt bis zur ausdrücklichen Entscheidung im aktuellen Fenster geschützt. Nach Kontextwechsel bleiben Eingaben der ursprünglichen Aktivierung zugeordnet. Die gemeinsame Zeit und ihre Bindungen, der angezeigte Monat sowie die offene Zeitwahl sind reine Entwurfsdaten. Sie ändern weder gespeicherte Inhalte noch Kalenderkopien oder Erinnerungen.

[Entwurf und Referenzansichten](../PR_NOTES/TMC_ABSTIMMUNGEN_DESIGN/TMC-Abstimmungen.pdf) · [Prüfung der Kalenderauswahl](../PR_NOTES/TMC_ABSTIMMUNGEN_PR02.md)

## Terminzeiten ab Abstimmungen PR 01

Diese Regeln gelten für neue und bereits veröffentlichte Terminabstimmungen, einschließlich ihrer Ergebnisansicht.

1. Die produktive Voreinstellung für neue Umfragen ist `Europe/Berlin`. Eine explizit injizierte Zone bleibt für den gesamten Entwurf fest. Die Zone allein erzeugt keine Änderung. Veröffentlichte Inhalte behalten `planningTimeZoneID`, Options-IDs und `utcMinute`.
2. Jahr, Monat, Tag, Stunde und Minute durchlaufen die gregorianische Prüfung mit Rückvergleich. Die Suche verwendet `.strict` sowie `.first` und `.last`. Ein ungültiger Tag oder eine Zeitlücke verlangt Korrektur. Bei einer Rückstellung werden die beiden möglichen Zeitpunkte mit tatsächlichem UTC-Versatz gezeigt. Änderungen an Datum, Uhrzeit oder Planungszone löschen die zugehörige Wahl, Änderungen an Titel oder Darstellung erhalten sie. Zwei verschiedene UTC-Minuten derselben Ortszeit sind zulässig.
3. Beim Veröffentlichen prüfen Formular und Annahme dieselben Grenzen von zwei bis zwölf unterschiedlichen künftigen Minuten. Gleichheit mit der Uhr genügt nicht. Nach Zugangsprüfung und vorausgehendem Schreibvorgang wird die injizierte Uhr unmittelbar vor der Übergabe an die Speicherung erneut gelesen. Ein identischer bereits geschriebener Beleg bestätigt den ursprünglichen Auftrag auch nach Ablauf. Ohne Beleg sperrt ein verstrichener Termin die Anlage und der Entwurf bleibt korrigierbar.
4. Vorschau, eigene und gespeicherte Antworten, Karten, Matrix, Auswahl, Bestätigung und festgehaltene Auswertung verwenden die tatsächliche Planungszone. Das Datum enthält deutschen Wochentag und vierstelliges Jahr, die Uhrzeit Stunden und Minuten im 24-Stunden-Format. VoiceOver erhält den vollständigen Wochentag. Nur bei abweichender Ortszeit folgt „Bei dir“ mit eigenem Datum. Wiederholte Stunden werden in jeder betroffenen Anzeige über ihren Zeitversatz unterschieden.
5. Die gebundene Wahl bezieht sich auf den unveränderlichen Originalpoll im Plan. Bei einem isoliert bekannten Zeitpunkt ohne belegbare Herkunft ist allein eine als Gerätezeit bezeichnete Anzeige zulässig. Eine beschädigte oder unbekannte Nutzlast bleibt geschützt. Es gibt keine automatische Reparatur oder Zuweisung der Berliner Zone an alte Daten.

Die [Prüfungen](../PR_NOTES/TMC_ABSTIMMUNGEN_PR01.md) ergänzen die nachstehenden Regeln für Berechtigungen, lokale Annahme, Wiederholung, Synchronisierung und Ergebnisübernahme.

## PR 12/12 – Streamingfilter nur vor ausdrücklicher Kandidatenwahl

Die PR-10-Quellpicker neuer Filmabstimmungen verwenden nun die gemeinsame
Streamingsemantik mit Genre und maximaler Laufzeit. Persönliche Anbieter werden
nur ausdrücklich in eine lokale Sitzung kopiert. Sie sind keine bestätigten
Abos oder Rechte der Gruppe. Ein Filterwechsel löscht keine bewusst gewählte,
inzwischen ausgeblendete UUID; die Oberfläche erhält deren transparente Prüfung.
Die vorhandene Vorschau und PR-07/08-Veröffentlichungsannahme bleiben zuständig.

Eine veröffentlichte Filmabstimmung bleibt eine feste Menge ihrer ursprünglichen
Optionen. Weder Anbieter-/Regionspräferenzen eines späteren Betrachters noch
lokale Filter verändern Optionen, Favoriten, Ergebnis oder den gebundenen
PR-09-Siegerpool. Der Gleichstandsroulettepfad verwendet weiterhin genau diesen
Pool. Andere Mitglieder brauchen weder dieselben Anbieter noch dieselben lokalen
Filter. Ein Katalogeintrag oder veraltetes Angebot ist kein aktueller Filmbeweis.

Providerfilter speichern keine Poll-/Ballotfelder und geben selbst keinen
Commitnachweis. Bestehende Snapshotversion 5, Payloadversionen, bedingte Claims,
Read-back-/Journal-/ACKgrenzen, Originalaktivierungen und Recovery bleiben
unverändert. Keine neuen Felder, Recordtypen, Queryindizes, Parents oder Rechte
in PR 12. MovieNightPoll und MovieNightPollBallot brauchen weiterhin ihre
vorhandenen String-/Date-Felder und je groupId Queryable in Development und
Production. Private/Shared behalten Gruppenroute und Group-Root-Parent;
bekannte UUID-Gruppen ohne Route weichen nicht in Public aus.

Die Serie ist im Quellstand vollständig. Tatsächlich ausgeführte Checks stehen
im Lieferpaket VALIDATION.md; native vollständige Regression und Geräte-/
Mehrgeräteabnahme sind davon getrennt. Der abschließende Weg einschließlich
Terminantwort nach Verschiebung, genau einem Ergebnisabend, Presetkopie/Favoriten/
Gleichstand, gefiltertem Pool und unverändertem Abschluss-/Ratinghandoff steht in
SERIES_ACCEPTANCE.md und PR_NOTES/TMC_PLANUNG_PR12.md. Ältere Clients verstehen
neue Planungsinhalte nicht zuverlässig; alle aktiv planenden Geräte aktualisieren.

## PR-09-Testnachtrag 01 – exakte historische ACKs und Mitgliederwechsel

Ein tatsächlich gelesener, exakt identischer Eintrag in filmApplications belegt
die damalige Annahme auch dann, wenn die Historie inzwischen neuere Einträge
enthält. Der Cloudadapter gibt dabei ausschließlich den aktuellen vollständigen
Poll zurück, ohne Save, Kürzung der Historie oder neue Geltung der alten Baseline.
Eine gleiche authorizationID mit anderem Inhalt und ein nicht gespeicherter
Auftrag gegen eine alte Baseline bleiben Konflikte. Die lokale Receiptgrenze
prüft weiterhin selbst den passenden ausstehenden Auftrag; ein lesender
Cloudbeleg ist kein ACK für andere oder neuere lokale Arbeit.

Unbestätigte Spinoberflächen beobachten den aktuellen Mitglieds-ID-Satz direkt.
Jede tatsächliche Änderung beendet die Animation und entwertet die Eingabegeneration
synchron, auch bei unmittelbarer Rückkehr zum ursprünglichen Satz. Ein bereits
gebundener Ergebnisplan wird nicht neu ausgewertet. Reine Umordnung oder
Umbenennung ohne Mitgliedschaftsänderung verändert den Pool nicht.

Die isolierte Cloudfixture darf ausdrücklich bereits vorhandene unbekannte
Abschlussfelder injizieren. Das ist kein produktiver Writer und lockert keine
Versionen oder Quarantäne. Die Tests verlangen gesperrte Übernahme, unveränderte
Schreibzähler und bytegleichen Erhalt des Felds. Formate und Schema bleiben gleich.

## PR 09/12 – verbindliche Filmübernahme, Meilenstein C

Die aktuelle Filmoberfläche ergänzt die bisherigen PR-07/08-Regeln um eine
ausdrückliche Ergebnisübernahme. Historische Aussagen zu noch offener
Gewinnerwahl beschreiben die jeweiligen Vorgänger.

### Siegerpool und bewusste Bestätigung

Nur der aktuelle Vorschlagende des vorhandenen Zielabends mit ausgewähltem
aktuellem Mitglied und tatsächlicher bestehender Schreibzulassung entscheidet.
Es zählen gültige aktuelle Favoriten aktueller Mitglieder für noch zulässige
Originaloptionen. Eine eindeutige Führung wird als Vorschlag angezeigt.
Bei Gleichstand mit mindestens einer gültigen Stimme sind ausschließlich die
führenden zulässigen Optionen wählbar; Auswahl und Unter Gleichstand losen sind
ausdrückliche Methoden. Ohne gültige Stimmen gibt es keinen Abstimmungssieger;
ein ausdrücklich gewählter Losentscheid verwendet alle zulässigen Optionen.
Ohne zulässige Option ist die Übernahme gesperrt. Ein unterlegener Kandidat
wird nicht über diesen Ablauf zum Abstimmungssieger.

MovieRouletteSpinEngine und bestehende Präsentationsbausteine führen den Spin
aus. Spinende verändert keine Domain. Erst Diesen Film festlegen bestätigt den
Film, Zielabend, bisherigen Filmbezug, Stimmenstand und die Methode. Neu losen
vor Bestätigung ist möglich. Poll-/Inputrevision und Originalaktivierung
begrenzen den Pool; neue Stimmen oder verschwundene Kandidaten machen eine
alte unbestätigte Entscheidung ungültig. Klassisches Roulette und Presets
behalten ihre vorhandenen Abläufe und gespeicherten Inhalte.

### Ein Plan, dieselben bestätigten Phasen

Der vorhandene MovieNightPollFinalizationPlan ergänzt Schema 2 für Film mit
filmDecision Schema 1: selectedMovie, method, vollständige evaluation,
eligibleMovieRefs und eventBaseline. operationID, Originalpoll, Options-ID,
Actor, Mitglieder, Ballots/Ballotrevisionen, Zeitpunkt und bestehende Ziel-ID
werden einmal gebunden. Schema 1 für Datumpläne bleibt unverändert lesbar.
Snapshotwrites bleiben Version 5; bekannte alte Snapshots/Journals werden ohne
Lesemigrationswrite übernommen. Unbekannte Versionen, Zusatzschlüssel oder
beschädigte neue Pläne autorisieren keinen Write und bleiben verlustfrei erhalten.

Die PR-06-Phasen intent → claimed → eventCommitted → resolved gelten auch für
Film. Exakter lokaler Snapshotwrite/Read-back und Recoverybeleg sind die Grenze
lokaler Annahme. Ein Cloudclaim benötigt tatsächlichen aktuellen Poll-/Ballotread
und einen bedingten Save der gelesenen Recordversion; Offline wird kein fertiger
Cloudabschluss behauptet. Der Claim friert Ergebnis/Methode/Auswertung ein.
Spätere Stimmen schreiben diesen Snapshot nicht um. Verlorene ACKs werden über
exaktes Lesen derselben Operation bestätigt, niemals durch erneutes Losen.

In Cloudgruppen bedeutet claimed/cloudPending zunächst nur beanspruchtes
Ergebnis mit ausstehender Zustellung. Der lokale Abend und sein Operationsnachweis
werden dabei nicht verändert. Erst ein tatsächlicher gerouteter Cloud-Eventread
mit dem nach bedingtem Save erhaltenen Operationsnachweis bestätigt Eventcommit.
confirmFilmFinalizationTarget übernimmt diesen belegten Stand atomar mit
Read-back; anschließend werden Aktivität über das bestehende haltbare Journal,
finales Ergebnis und passender ACK bestätigt. Ein Zielkonflikt darf keinen
lokalen Nachweis einer tatsächlich nicht ausgeführten Cloudanwendung erzeugen.

Vor Claim werden zulässige Originalkandidaten anhand aktuell gerouteter
Movie-Records gelesen; für den gewählten Film werden UUID, Gruppenbezug,
isBacklog und unbekanntes Sichtungsdatum geprüft. Vor Eventpatch folgen neuer
Ziel-/Filmread und frische Zulassung. Der Patch auf der tatsächlichen
Eventrecordversion verändert ausschließlich suggestedMovie, updatedAt und
zugehöriges planningPayload. Teilnahmeantworten und gültige manuelle
Festlegung bleiben erhalten. Eine unberührte neue Notiz bleibt nach PR-01-Regel
erhalten; ein alter vollständiger Eventersatz ist nicht zulässig.

Filmrevision und erhaltene filmSelectionOperations im Event-Planning Schema 2
belegen den ursprünglichen Commit auch nach späteren Planungsaufträgen und
manuellem Filmwechsel. Ein vorhandener identischer Operationsnachweis wird nur
bestätigt; er löst keinen erneuten Eventwrite aus. Ein einzelner letzter
Operationstoken wäre für diese Wiederaufnahme nicht ausreichend.

### Konflikt, ausdrückliche Wiederzulassung und Historie

Term-/Filmrevision einschließlich A → B → A, anderes Filmziel, Cancel,
Completion/Quarantäne, angenommene Abschlussarbeit, Quellenverlust und
Kontextwechsel sperren alte Anwendungen. Ein angenommener Pollclaim bleibt
bei anschließendem Zielkonflikt mit seinem Ergebnis und Noch nicht dem
Filmabend zugeordnet lesbar erhalten. Keine andere Event-ID, Filmkopie,
Rekonstruktion eines gelöschten Ziels oder neue Auslosung folgt daraus.

Nach Prüfung kann derselbe aktuelle Vorschlagende die Anwendung ausdrücklich
erneut zulassen. filmApplications im bestehenden Pollstatus hält eine neue
schemaVersion 1, authorizationID, frische eventBaseline, actorID und authorizedAt fest. Dieser
bedingte zusätzliche Pollsave ändert weder Ergebnisfilm noch Methode oder
Zielidentität. Jede weitere Änderung konkurriert erneut gegen diese Baseline.
Vor diesem Cloudsave bestätigt pendingFilmApplication im vorhandenen lokalen
Finalization-Receipt genau dieselbe Autorisierung mit Write/Read-back.
Verlorener ACK oder Neustart liest/prüft exakt diesen Auftrag, ohne eine neue
Baseline oder Autorisierungs-ID zu erfinden. Das äußere Receipt bleibt Schema 1;
das neue optionale bekannte Feld wird strikt validiert, unbekannte Inhalte
werden nicht als leere ausstehende Arbeit behandelt.
Bereits abgeschlossene, abgesagte, fehlende oder schon nachweislich angewandte
Ziele lassen sich damit nicht überschreiben. Später manuell geänderter Film
wird als aktueller Abendfilm vom historischen Abstimmungsergebnis unterschieden.

Vorhandener Store, Persistenceactor, Dirty-Eventslot und Cloudkoordinator bleiben
Besitzer; keine zweite Gewinneroutbox, Refreshkaskade oder Pollingschleife.
Alte ACKs entfernen keine neueren Tokens. Recovery startet im vorhandenen
erfolgreichen Domainrefresh unter frischer aktueller Authority. Originale volle
activationID, Profil-/Quellenleases und Account-/Routinggenerationen gelten nach
Awaits erneut; A → B → A erneuert keine alte Schreib- oder Navigationserlaubnis.
Ergebnislinks verwenden Ratingcheckpoint und tatsächliches Host-onDismiss.

### CloudKit und aktuelle Abnahme

Keine neuen primitiven Felder, Recordtypen, Queryindizes, Parents oder Rechte.
Der vorhandene MovieNightPoll.payload-String trägt Filmplan und Wiederzulassung;
MovieNightEvent.planningPayload-String trägt Filmrevision und Commitnachweise.
MovieNightPoll/MovieNightPollBallot mit groupId Queryable und bestehende
Eventfelder müssen in Development/Production vorhanden sein. Private/Shared
nutzen bestätigte Gruppenroute und Group-Root-Parent. UUID-Gruppen ohne Route
erhalten niemals Public-Fallback. Getrennte Poll-/Eventrecords sind keine globale
Transaktion und ersetzen keine tatsächlichen CloudKit-Schreibberechtigungen.

Alle aktiv planenden Geräte aktualisieren. Ältere Apps verstehen neue Pläne und
Planningfelder nicht zuverlässig; Quellrollback ist keine Datenrückmigration.
Hier wurde kein Schema bereitgestellt oder Recht geändert. Konkrete manuelle
Schritte und Abnahme: PR_NOTES/TMC_PLANUNG_PR09.md, Lieferpaket CLOUDKIT.md und
VALIDATION.md. Native Swift-/Xcode-/Simulatorprüfung bleibt hier offen.

## PR 08/12 – produktive Filmabstimmung

Stand 26.10.2026: Filmabstimmung ist über die gemeinsame Liste, den Zielabend
und gespeicherte Roulette-Auswahlen bedienbar. Der nachfolgende historische
PR-07-Anschlussplan ist damit für die Oberfläche erfüllt. Verbindliche
Gewinnerübernahme und Losentscheid bleiben ausdrücklich PR 09.

### Einstiege und flüchtige Eingaben

- Abstimmungen im vorhandenen Planungshub enthält Alle, Termine, Filme und
  Nur lesbar als native Artfilter. Beide Arten teilen die bisherigen Lade-,
  Discovery-, Datei-, Sync- und Fehlerzustände. Bekannte Film-Polls werden
  ausdrücklich aufgelöst; unbekannte Daten bleiben geschützt sichtbar.
- Zielabenddetails zeigen zugehörige offene und historische Film-Polls allen
  Mitgliedern. Der aktuelle Vorschlagende kann ohne bereits offene Filmfrage
  Film abstimmen beginnen. Der Erstellungsablauf bietet vorhandene offene
  Fragen an; ein weiterer Poll entsteht ausschließlich durch Veröffentlichung.
- Auswahlen im Roulette bietet Für Filmabend abstimmen. Ohne Ziel-ID wird ein
  zulässiger eigener aktueller Abend ausdrücklich gewählt. Ohne solchen Abend
  führt Filmabend vorschlagen zum bestehenden Vorschlagsformular; es gibt
  keinen impliziten Date.now-Termin und keinen neuen Abend beim Pollabschluss.
- Routen führen IDs, vollständigen ursprünglichen MovieRatingWriteContext und
  ursprüngliche Präsentations-/Profilaktivierung. Werte werden nach Übergaben
  erneut gelesen; eine frische Aktionsauthority erneuert keine alte Sitzung.
  A → B → A und Quelle entfernen/wiederherstellen beleben keine alte Aktion.
- Backlog oder gespeicherte Auswahl sind Kandidatenquellen. Veraltete Referenzen
  bleiben mit Grund sichtbar. Suche und eine vorbereitete reine sichtbare
  Teilmengenprojektion verändern weder Quelle noch Kandidatenidentitäten.
  Zwei bis zwanzig unterschiedliche Movie-UUIDs, vollständige Titel/Jahre und
  aktuelle Zielinformationen werden vor Veröffentlichung ausdrücklich bestätigt.
  Änderungen am Ziel entwerten die Bestätigung und laufende alte Zulassung.
- Der Titel folgt dem Zielabend oder dem eigenen Text gemäß den
  [Einladungsregeln](#einladung-und-vorschau-ab-abstimmungen-pr-03). Die Notiz
  ist optional. Die Textgrenzen gelten ohne Kürzung. Die Bestätigung lautet
  Diese Auswahl wird für die Abstimmung festgehalten. Deine gespeicherte Auswahl
  bleibt bestehen. Der erzeugte Command bleibt über IO-Retry identisch.

### Antworten, Historie und Übergaben

Die Oberfläche verwendet ausschließlich PR-07-Auswertung und Commands.
Mehrere Favoriten sind erlaubt; Favoriten speichern ersetzt den ganzen eigenen
Satz. Keine Favoriten setzt bewusst submitted mit leerer Menge; Rücknahme setzt
withdrawn und zählt wieder offen. Öffnen oder bloßes Entwählen ohne Speichern
ist keine Antwort. Eigene fremde Gerätestände verlangen ausdrückliche Prüfung
der aktuellen Baseline; Eingaben bleiben erhalten, keine automatische Union.

Posterzeilen zeigen volle Titel/Jahre, Stimmen und Favoriten. Historisch nicht
mehr zulässige Optionen bleiben mit Grund und bisherigen Stimmen sichtbar;
neue Auswahl ist gesperrt, ein alter eigener Favorit bleibt entfernbar.
Ergebnis und Mitgliedsansicht benennen führende verfügbare Filme, Gleichstand,
geantwortete/offene Mitglieder und aktuelle eigene gespeicherte Antwort.
Der Stimmenstand legt keinen Gewinner fest. Keine PR-09-Platzhalteraktion.

Ersteller bearbeiten Titel/Notiz oder brechen ausdrücklich ab. Kandidaten sind
nach Veröffentlichung unveränderlich. Cancel/Completion/Entfernen des Zielabends
sperren neue Stimmen, ohne Polls, Ballots oder Sichtungsdaten zu verändern.
Informationsänderung am Abend verändert keine Favoriten. Read-only-Ziel- und
Filmverknüpfungen lösen aktuelle IDs auf und prüfen ihre ursprüngliche Sitzung
nach dem Ratingcheckpoint erneut. Kalender- und Preset-Sheets reichen einen
solchen Link erst aus ihrem tatsächlichen onDismiss an die Shell weiter.

Ungespeicherte Eingaben und unbestätigte Speicheraufträge verwenden den
vorhandenen Poll-Schließschutz/Fensterhandoff; laufende Writes sperren Schließen.
Konflikt, fehlende Berechtigung, ungültiger Kontext und IO-Fehler bleiben
unterscheidbar. Bestätigte Annahme und Pendingdarstellung folgen denselben
haltbaren Receipts und ACKs; keine zweite Outbox, Refreshkaskade oder Viewschleife.

### Schema, Abnahme und Grenze

Snapshot bleibt 5 (liest 1 bis 5), Poll-/Ballot-/Filminhalt Schema 1 und
Dirty-Journal bleiben unverändert. completionPayload, unbekannte Daten und
Originalreferenzen werden erhalten. Keine neue CloudKit-Spalte, Recordart,
Queryindex-, Parent-, Routing- oder Rechteänderung. Die unten dokumentierten
MovieNightPoll/MovieNightPollBallot-Felder samt groupId Queryable und vorhandene
Eventfelder müssen in Development und Production bestehen. Private/Shared
bleiben am Group-Root; UUID-Gruppen ohne bestätigte Route erhalten kein Public.
Alle aktiv planenden Geräte aktualisieren; Quellrollback migriert keine Appdaten.

Neue isolierte FilmPollUI-Tests ergänzen echte Datei-/Read-back-/Receipt-/Restart-
Grenzen, leere Antworten/Rücknahme, parallele Mitglieder, eigenes Geräte-CAS,
Lifecycle-, Quellen-, Profil-/Gruppenrundläufe und geschützte Navigation.
Der bisherige date-only-Test verwendet ausdrücklich den Terminfilter; seine
alte Erwartung wird nicht auf die neue gemeinsame Liste übertragen.
Keine Assertions abgeschwächt oder Timeouts erhöht. Native Swift-/Xcode-/
Simulatorausführung bleibt hier offen. Checks und manueller Weg:
PR_NOTES/TMC_PLANUNG_PR08.md und VALIDATION.md im Lieferpaket.

## TMC-PLANUNG-PR 07/12 – zweite typisierte Abstimmungsart

Filmabstimmungen sind im bestehenden Poll-/Ballot-Unterbau implementiert.
Dieser PR ergänzt keine Filmabstimmungsoberfläche und übernimmt keinen Film.
Die Terminoberfläche und die ausdrückliche PR-06-Terminübernahme bleiben
Datumabläufe. Bekannte gültige Film-Polls erscheinen dort noch nicht als
Terminfragen; unbekannte oder beschädigte Daten bleiben als geschützter
Lesestand erkennbar. Die folgenden Filmregeln ergänzen deren unveränderte Verträge;
ältere Umfangs- und Versionsaussagen unten beschreiben den jeweiligen Vorgänger.

### Ziel, Kandidaten und feste Veröffentlichung

Ein Film-Poll gehört über eventID zu genau einem bereits vorhandenen Event der
gleichen Originalgruppe. resultEventID ist bei dieser Variante dieselbe bereits
existierende Event-ID; sie reserviert oder erzeugt keinen weiteren Abend.
Erstellen darf ausschließlich das ausgewählte aktuelle vorschlagende Mitglied
mit der bestehenden tatsächlich bestätigten Cloud-Schreibzulassung. Ein fehlender,
abgesagter, abgeschlossener oder quarantänisierter Abend und ein widersprechender
angenommener Abschlussworkflow sperren neue Erstellung und Stimmen. Alle aktuellen
Mitglieder dürfen unabhängig von ihrer Teilnahmeantwort eigene Favoriten angeben.
Weder Teilnahme noch Bewertung wird daraus abgeleitet.

Die konkrete veröffentlichte Menge enthält zwei bis zwanzig Optionen mit stabiler
Options-UUID und MovieNightMovieRef auf jeweils eine bestehende Movie.id.
MovieNightFilmPollCandidates projiziert ausschließlich die aktuellen vorhandenen
MovieStore-Bestände und die gemeinsame Gruppen-/Legacyregel aus
MovieRouletteBacklogIndex. UUID-Duplikate werden vor dem Aufbau dedupliziert;
Titel, Jahr und TMDb-ID ersetzen keine Movie-Identität. Ein bloßer historischer
Ref macht einen entfernten oder gruppenfremden Film nicht zulässig. Es gibt weder
einen zweiten Backlog noch Film-/Presetwrites oder TMDb-Aufrufe.

Ein vorhandenes MovieRoulettePreset ist nur eine Eingabequelle. Optionen und
optionale Quellenmetadaten presetID/name werden bei Veröffentlichung vollständig
kopiert. Umbenennen, Bearbeiten, Löschen des Presets oder spätere lokale Filter
ändern weder Optionen noch ursprüngliche Filmreferenzen. Date-/Notizänderungen
am Event ändern keine Filmfavoriten. originalSuggestedMovie hält den ursprünglichen
Filmbezug einschließlich nil für die spätere bewusste Zielkonfliktprüfung fest.

MovieNightFilmPollCreationRequest hält einen einmal erzeugten vollständigen
Command samt IDs und Zeitpunkt für Doppeltaps und IO-Retry. Ein identischer
wiederholter Auftrag wird über den bestehenden Annahmebeleg bestätigt. Die
Leseschnittstelle liefert vorhandene offene Film-Polls zum Abend zurück. Das ist
keine globale Einzigartigkeitsgarantie: unabhängig erzeugte konkurrierende Polls
dürfen nebeneinander existieren; PR 09 muss sie beim tatsächlichen Eventcommit
explizit gegeneinander und gegen den ursprünglichen Filmbezug absichern.

### Typisierte Favoriten und reine Auswertung

Der gemeinsame Umschlag bleibt Schema 1. Date-Inhalt/-Ballot behalten kind=date
und ihre unveränderten Passt/Vielleicht/Nein-Entscheidungen. Der neue Filminhalt
verwendet Schema 1, kind=film, contentRevision, eventID,
originalSuggestedMovie, options und optionale source. Eine Filmoption enthält
id und movieRef; source enthält presetID/name. Filmfavoriten verwenden einen
gesonderten Inhalt Schema 1 mit kind=film, contentRevision,
favoriteOptionIDs und state. Typen werden vor Validierung getrennt aufgelöst.
Eine unbekannte Variante, Version, zusätzliche unbekannte Felder oder beschädigter
Inhalt ist niemals eine leere Terminabstimmung. Opaque Originaldaten bleiben
verlustfrei gespeichert und deren Mutationen gesperrt.

| Eigener Film-Ballot | Fachliche Bedeutung |
|---|---|
| Kein Ballot | Noch nicht geantwortet |
| state=submitted, leere favoriteOptionIDs | Ausdrücklich geantwortet: Keine Favoriten |
| state=submitted, eine oder mehrere IDs | Zustimmungsmenge; pro Originaloption höchstens eine Stimme dieses Mitglieds |
| state=withdrawn, leere favoriteOptionIDs | Vollständig zurückgenommen; bleibt revisionierter Replaybeleg und zählt wieder offen |

Beliebig viele der höchstens zwanzig Originaloptionen dürfen Favorit sein.
Es gibt keine Drei-Favoriten-Grenze, Sterne, Punkte oder gemischte Datumsantworten.
Speichern ersetzt ausschließlich die ganze eigene Menge gegen deren exakte
Baseline. Fremde Mitglieder haben unabhängige Records. Eigene andere Geräte
erhalten einen nachvollziehbaren Konflikt statt Union/LWW oder automatischem Rebase.
Ein alter Ballot oder ACK kann die revisionierte Rücknahme nicht wiederbeleben.

MovieNightFilmPollEvaluation wertet gültige Originaloptionen und aktuelle
Mitgliedschaft aus. Ausgetretene zählen nicht; neue Mitglieder sind offen.
Die Projektion nennt Stimmen je Option, geantwortete/offene/zurückgenommene
Mitglieder, eigene Favoriten, verwendete Ballotrevisionen und alle gleichauf
führenden aktuell wählbaren Kandidaten. Ordnung ist Stimmen absteigend, dann
ursprüngliche Optionsposition, dann stabile UUID. Sie entscheidet keinen Gewinner.
Unlesbare oder mehrdeutige eigene Stände werden nicht als gültige neue Antwort
erraten. Entfernte, fremde oder inzwischen gesehene Kandidaten behalten ihre
Originalreferenz, Stimmen und historische Position. Ihre aktuelle Verfügbarkeit
wird ausdrücklich projiziert; sie fehlen im wählbaren Siegerpool. Keine Stimme
wird gelöscht oder auf einen Ersatzfilm übertragen.

### Gleiche bestätigte Grenzen und konservative Cloudrennen

MovieNightStore, Persistenceactor, Snapshot, Dirty-Journal, zentraler Domainread,
Backfill und Cloudkoordinator bleiben die einzigen bestehenden Besitzer.
Die unterscheidbaren PollOutcome-Ergebnisse und exakter lokaler Write/Read-back
mit Recoverybeleg gelten auch für Film-Polls. Keine zweite Queue oder Refreshkaskade.
Originale volle activationID, aktuelle Person, Quellenleases und vorhandene
Request-/Account-/Routinggenerationen gelten vor und nach relevanten Awaits.
A→B→A belebt keinen Auftrag. Ein angenommener Auftrag bleibt in seiner Gruppe
haltbar; sein entwerteter Verbraucher erhält dadurch keine Veröffentlichungsrechte.

Der Event-Lifecycle wird vor neuer Annahme und vor ausstehender Cloudzustellung
erneut geprüft. Cancel/Completion sperren neue Stimmen ohne Historienlöschung
oder automatische Pollstatuswrites beim Lesen. Ein bereits tatsächlich
gespeicherter identischer Cloud-Ballot darf nach verlorenem ACK bestätigt werden.
Diese Bestätigung ist am direkten Transportendpunkt ein reiner Read. Die
konservativere Livezulassung kann bei bereits lokal terminalem Event oder
angenommenem Abschluss auch diesen ausstehenden Receipt vorerst blockiert lassen.
Sein Pending-/Historienbeleg bleibt erhalten; daraus entsteht kein neuer Write
und keine Umdeutung als fehlende Stimme oder erfolgreicher Leerstand.
Poll, Ballot und Event sind getrennte Records: eine Änderung unmittelbar während
des letzten Ballotsaves kann einen historischen Ballot hinterlassen. Es wird keine
atomare Cross-Record-Transaktion oder serverseitige Mitglieds-/Erstellerrolle
behauptet. Dieser PR mutiert keinen Eventfilm und benötigt daher keinen Gewinnerclaim.

Snapshot 5, bestehende Pollreceipts und Dirty-Journal-Strukturen bleiben in ihrer
äußeren Version unverändert; ihre bereits opaken Payloads tragen die neue
typisierte Variante. Snapshotdecoder lesen weiterhin 1 bis 5 ohne Lesemigration.
completionPayload und unbekannte/beschädigte Inhalte bleiben geschützt.
Quellrollback ist keine Datenrückmigration. Alle aktiv planenden Geräte
aktualisieren: PR-04–06-Clients kennen kind=film nicht und dürfen sie nur als
unlesbar erhalten; sehr alte Vollsnapshot-Writer bieten keine Verlustgarantie.

### CloudKit-Voraussetzungen und Anschlüsse PR 08/09

PR 07 ergänzt keine CloudKit-Felder, Recordtypen, Queryindizes, Parents oder
Rechte. MovieNightPoll und MovieNightPollBallot mit ihren vorhandenen
payload-Stringspalten tragen beide Varianten. Die unten dokumentierten primitiven
String-/Date-Felder und jeweils groupId Queryable bleiben Voraussetzung.
Private/Shared verwenden unverändert bestätigte Gruppenroute, Zone und
Group-Root-Parent; Parent ist weder ein Kandidat noch der Zielabend. Bekannte
UUID-Gruppen ohne Route bleiben gesperrt und weichen niemals auf Public aus.

Manuell in Development beide bestehenden Polltypen, Feldtypen und Queryindizes
sowie vorhandene Eventfelder und bestehenden Termin-Sync prüfen. Filmfavoriten,
leere Antwort, Rücknahme, Offline-Neustart, Zweigerätekonflikt und Event-Cancel/
Completion werden in PR 07 durch isolierte Tests geprüft. Ein Live-Filmtest mit
aktualisierten Geräten benötigt einen ausdrücklich gestarteten Testharness/API-
Aufruf; es gibt noch keinen Benutzerklickpfad. Dieser folgt erst mit PR 08.
Für PR 07 gibt es keine
zusätzliche Schemaänderung nach Production bereitzustellen. Dieselben bestehenden
Voraussetzungen dort kontrollieren und passenden Production-/TestFlight-Build
prüfen. Hier wurde kein Schema bereitgestellt und kein Cloudrecht geändert.

PR 08 baut erst die Filmabstimmungsoberfläche über diesen Commands, Ergebnissen
und reinen Projektionen. Sie muss gespeicherte leere Antworten und Rücknahmen
verständlich zeigen, vorhandene offene Polls erneut anbieten und die bestehenden
Rating-/Checkpoint-/Sheet-/Mehrfenstergrenzen benutzen. PR 09 implementiert erst
die ausdrückliche verbindliche Filmwahl: aktuelles vorschlagendes Mitglied,
erneute Backlog-/Gruppenzulässigkeit, vollständige Originalaktivierung,
originalSuggestedMovie-Zielkonflikt und konkurrierende Polls am tatsächlichen
Eventcommit prüfen. Die reine Rangordnung darf niemals automatisch gewinnen.
Beide Folge-PRs werden mit dem dann aktuellen Projekt beauftragt.

Neue isolierte Tests unter MovieNights/FilmPolls ergänzen beide Typroundtrips,
unbekannte Inhalte/Legacybestände, Favoritenzustände, Persistenz-/Queuegrenzen,
Kandidaten-/Presetmomentaufnahme und Lifecyclekonkurrenz. Bestehende
Termin-, Übernahme-, Revisions- und Abschlussregressionen bleiben erhalten.
Ausgeführte Checks und noch offene native Prüfungen stehen in SERIES_ACCEPTANCE.md
und VALIDATION.md im Lieferpaket. Ohne Apple-Toolchain wird kein nativer Erfolg
oder gemessener Performancegewinn behauptet.

## PR-05-Nachtrag vom 26.10.2026 – Fehlendes Cloudschema

Der Gerätebefund Did not find record type: MovieNightPollBallot belegt einen
fehlenden Antworttyp in der Umgebung des laufenden Builds. Auch wenn ein Poll
schon gespeichert werden kann, sind beide Typen samt Queryindizes erforderlich.
Das Schema wird weiterhin ausschließlich manuell nach der Tabelle unten
eingerichtet. Keine automatische Probeabstimmung/-stimme, Public-Ersatzroute,
Tokenlöschung oder fiktiver Leerstand behebt diesen Zustand.

Die Liste bündelt denselben Cloudfehler zu einem erklärten Hinweis und zeigt
keine rohen CKError-Dumps. Eigenständige lokale/quarantänisierte Datenfehler
bleiben getrennt. Ein einzelner bestätigter Upload ist keine Bestätigung des
gesamten Abrufs. Home beobachtet den Pollread separat und benennt das fehlende
Schema. Nach dessen Einrichtung muss derselbe zentrale Refresh erfolgreich
abschließen; erst dann werden Fehler, Backfillmarker und Token regulär geklärt.
Weitere gleichzeitig vorhandene Fehler bleiben sichtbar. Formatversionen und
CloudKit-Schemaanforderungen entsprechen unverändert PR 04.

## PR 05 – Produktive Oberfläche und konkrete Zustände

PR 05 ergänzt ausschließlich die Bedienung der folgenden PR-04-Domain. Im
Planungshub stehen Kalender, Roulette und Abstimmungen. Die vorhandene Clubroute
kann Abstimmungen ausdrücklich öffnen. Kein sechster Tab, weiterer Stack,
Live-Store, Viewpoller, Ergebnisabend oder künstlicher Homefokus wird eingeführt.
Der Listenhost liest vorhandene Storewerte; nur Erneut laden fordert denselben
zentralen Refresh an. Keine Repositoryaufrufe aus Zellen oder onAppear.

| Oberfläche/Zustand | Verhalten |
|---|---|
| Keine Gruppe | Auswahlhinweis; keine leere bestätigte Cloudliste und keine automatische Auswahl |
| Keine aktuelle Person | Umfragen lesen; Profilauswahl für eigene Antworten/Erstellung |
| Laden / lokale Datei nicht lesbar | Eigener Lade-/Fehlerzustand, keine erfundene leere Sammlung |
| Gruppe fehlt / Rechte entzogen | Bestätigten Discoverybefund benennen, erhaltene lokale Daten lesbar |
| Vorübergehender Cloudfehler / ungeprüfter Read | Gespeicherten Stand und Abrufproblem erklären; kein gelesener leerer Erfolg |
| Leere gültig gelesene Sammlung | Offene und vergangene Bereiche mit passenden Leerhinweisen |
| Offen / vergangene Optionen | Aktuelle eigene Antworten bearbeitbar, einzelne Optionen dürfen offen bleiben; vergangene Zeitpunkte bleiben sichtbar markiert |
| Abgebrochen / später aufgelöst / unbekannt | Lesbare Metadaten und unterstützte Inhalte erhalten; keine aktive Abstimm-/Erstelleraktion |
| Eigene Antwort verändert | Explizite Aktion Antworten speichern; unverändert keine Operation |
| Lokal angenommen / Sync ausstehend | Dauerhafte Annahme ausdrücklich benennen; Cloudfehler löscht die Antwort nicht |
| Cloudfehler nach Annahme | Lokalen Erfolg und fehlgeschlagene Synchronisierung gleichzeitig anzeigen |
| Bestätigter ACK | Beobachtbarer Annahmebeleg aktualisiert die Pendingdarstellung ohne weiteren Read |
| Speicher-/Read-backfehler | Eingabe und exakten Command behalten; Speicherung prüfen verwendet dieselbe Operations-ID |
| Fremder eigener Ballot / Informationskonflikt | Lokale Eingabe unverändert halten; aktuellen gespeicherten Stand zeigen, Baseline nur ausdrücklich prüfen; keine Union und kein automatisches Rebase |
| Kontextwechsel / bestätigter Rechteverlust | Ursprüngliche Sitzung für neue Mutationen sperren; zurückkehrendes A erneuert sie nicht |

Die [Kalenderauswahl](#kalenderauswahl-ab-abstimmungen-pr-02) beginnt ohne Vorschlag und ohne Abfrage der Zeitzone. Neue Termine gelten in deutscher Ortszeit (`Europe/Berlin`). Der Entwurf erlaubt null bis zwölf Vorschläge. Zum Veröffentlichen sind zwei bis zwölf verschiedene künftige UTC-Minuten erforderlich. Der aufgelöste Titel mit 1–80 und die optionale Notiz mit bis zu 1.000 Zeichen werden nach der [Vorschau](#einladung-und-vorschau-ab-abstimmungen-pr-03) vollständig übernommen. Für Zeitprüfung, Anzeige, Zeitumstellung und erneute Prüfung bei der Annahme gelten die [Terminzeiten ab Abstimmungen PR 01](#terminzeiten-ab-abstimmungen-pr-01).

Eigene Ballots behalten originale Poll-/Ballotbaseline und Aktivierung. Die
[Antwortkarten](#terminantworten-ab-abstimmungen-pr-04) bieten pro Option drei
direkte Antworttasten und bei einer Wahl „Zurücksetzen“ mit mindestens 44 Punkten.
Die gesamte eigene Menge wird ausdrücklich gespeichert, keine fremde Person
beschrieben. Ein neuer Command erhält eigene Authority, ersetzt aber niemals
die originale Sitzungszulassung. Ein exakter Read-back-Retry bleibt derselbe
Auftrag. Nach Annahme stammt die neue eigene Baseline aus genau dessen Receipt;
ein schon neuerer Snapshot verlangt wiederum Prüfung. Erneutes Öffnen verändert
keine Abstimmung und speichert keine unveränderte Antwort automatisch.

Vergleich verwendet aktuelle UserStore-Mitglieder und Namen sowie die bestehende
reine Auswertung. Entfernte Personen bleiben Historie, erzeugen keine weiteren
Teilnehmer. Neue Mitglieder sind offen. Jede Karte nennt alle vier Zählungen
und zeigt auf Wunsch Namen, gespeicherte Antworten und Gleichstände. Eine
breite reguläre Ansicht kann zur Matrix wechseln. Auf dem iPhone, in schmalen
Spalten und bei Accessibilitygrößen bleibt der Vergleich in den Karten.
Eine Terminpräferenz ist ausdrücklich noch keine Zusage zum Filmabend.

Erstellerinformationen bleiben von unveränderlichen Optionen getrennt. Titel/
Notiz sind bearbeitbar, Abbruch benötigt eine ausdrückliche Bestätigung. Andere
Personen erhalten nur die eigene Antwortbearbeitung, solange die Umfrage offen
ist. Unbekannte äußere/innere Daten bleiben schreibgesperrt und unverändert.

Die Inlineeditoren hängen am vorhandenen Rating-/Fensterhandoff, speichern dabei
jedoch keinen Ratingentwurf. Globale Ziel-/Tab-/Bereichs-/Kontextwechsel warten
auf ausdrückliches Verwerfen und tatsächliches Entfernen. Weiter bearbeiten
verwirft den wartenden Navigationsauftrag. Lokales Schließen und interaktives
Schließen sind ebenfalls geschützt, während Speicherung wird nicht geschlossen.
Handoffregistrierungen ersetzen keinen aktiven Ratinghost; beim Wechsel zwischen
Pollteilflächen wird dessen tatsächliche Freigabe abgewartet. Aufgeschobene
Registrierungen bereits entfernter Teilflächen verfallen. Neue Zielaufrufe
prüfen nach dem Ratingcheckpoint erneut ihren vollständigen Originalkontext.

Snapshot bleibt Version 4, Poll-/Ballotschema bleibt 1. Published-Receiptmetadaten
sind nur eine Beobachtbarkeitsänderung. PR 05 ergänzt keine CloudKit-Felder,
Recordtypen, Queryindizes oder ACLs. Die PR-04-Schritte unten bleiben Voraussetzung;
es wurde weder Development-/Production-Schema noch Berechtigung geändert.
Ergebnisübernahme bleibt ein separater Auftrag in PR 06, ohne Platzhalteraktion.

Neue isolierte Model-/Projektions-/Datei-/Handofftests und offener nativer
Abnahmeweg stehen in SERIES_ACCEPTANCE.md; tatsächlich ausgeführte Checks im
Lieferpaket in VALIDATION.md. Historische PR-04-Umfangsaussagen darunter beschreiben
deren ursprünglichen Abschluss vor Einführung dieser Oberfläche.

## Umfang und Besitzer

PR 04 implementiert Modelle, reine Regeln, bestätigte Storeaktionen, lokale
Persistenz, Dirty-Journal, bedingten Cloudtransport und den zentralen Domainread.
Es gibt noch keine Abstimmungsoberfläche und keine Übernahme eines Ergebnisses.
Eine Umfrage ist kein MovieNightEvent. Ihre einmal reservierte resultEventID
erzeugt weder Home- noch Kalendertermin oder Aktivität. PR 5 baut die Bedienung;
PR 6 übernimmt ausschließlich eine ausdrücklich bestätigte Auswahl.

Der bestehende MovieNightStore besitzt pollsByGroup und pollBallotsByGroup.
Spezialisierte Dateien unter MovieNights/Polls enthalten Regeln und Adapter.
Der bisherige Persistenceactor, dessen Taskkette, derselbe Cloudkoordinator und
dieselbe Dirty-Journaldatei bleiben zuständig. Kein weiterer Live-PollStore,
Refreshbesitzer, Timer oder Viewpoller wird eingeführt. Fünf Tabs und sämtliche
Rating-, Draft-, Sheet-, Checkpoint-, Push- und Mehrfensterverträge gelten weiter.
Planen und Abstimmen ändern keine Filme, Sichtungen, Ratings oder Entwurfsdateien.
Der ausdrückliche Abschlussablauf bleibt allein für deren Übernahme zuständig.

## Produktregeln und reine Auswertung

Ein Poll hat Schema 1, stabile UUID, Originalgruppe, creatorID, Titel, optionale
Notiz, createdAt/updatedAt, Inhalts- und Statuspayload, Mutationsrevision und
reservierte Ergebnis-Event-UUID. Identitäten, Ersteller, Anlagezeit, Ergebnis-ID
und Optionspayload ändern sich nach Veröffentlichung nicht. Ergebnis-IDs dürfen
innerhalb derselben Gruppe weder von einem anderen Poll reserviert noch von
einem bestehenden Event verwendet werden. Andere Gruppen sind unabhängig.

MovieNightPollLimits benennt Titelgrenze 80, Notizgrenze 1000 sowie 2 bis 12
Optionen. Swift-Zeichen werden gezählt; Grenzen kürzen keinen Text. Leere bzw.
nur aus Leerraum bestehende Titel sind ungültig. Date-Inhalt Schema 1 benennt
den Typ date, contentRevision und planningTimeZoneID. Jede Option besitzt eigene
UUID und utcMinute, eine ganze Unixminute in UTC; start ist genau dieser
Zeitpunkt. Veröffentlichung verlangt verschiedene IDs und Zeitpunkte in der
Zukunft sowie eine gültige IANA-Zeitzone. Die synchrone Annahme prüft jede
neue Veröffentlichung mit der unmittelbar vor dem Aufruf erfassten Uhrzeit. Tests können eine feste Uhr injizieren.
Nicht minutengenaue Date-Eingaben werden abgewiesen, nicht gerundet. Die Zeitzone
beschreibt die ursprüngliche Planung, nicht eine lokale 24-Stunden-Rechnung.
Auch zwei gleich angezeigte Uhrzeiten beim Winterzeitwechsel bleiben durch
ihre verschiedenen UTC-Zeitpunkte unterscheidbar. Abgelaufene Optionen bleiben.

Statuspayload Schema 1 kennt open und terminal cancelled. Der aktuelle Ersteller
darf Titel/Notiz ändern oder ausdrücklich abbrechen; andere Optionsmengen
verlangen einen neuen Poll. Informationsänderungen entwerten keine gültige
Stimme und keine noch zur unveränderlichen Optionsmenge passende Ballotbaseline.
Keine Wiederöffnung und kein nutzerseitiges Hard-Delete in diesem PR.

Ein Ballot ist der vollständige eigene Antwortsatz für genau Gruppe/Poll/Mitglied.
Sein gemeinsamer Umschlag besitzt Schema, Mutationsrevision und updatedAt;
Date-Ballotpayload Schema 1 trägt contentRevision und eine Liste eindeutiger
optionID/decision-Paare. Entscheidungen: yes (Passt), maybe (Vielleicht), no
(Passt nicht). Fehlende Optionen bleiben offen. Nur die aktuell ausgewählte
tatsächliche Person darf ihren eigenen gesamten Satz ersetzen. Rücknahme ist ein
neuer Ballot mit leerem Antwortsatz und eigener Revision, auch wenn lokal zuvor
kein Ballot bekannt war. Er wird nicht gelöscht. Dadurch kann ein älterer
nil-Baseline-Upload keine ausdrücklich zurückgenommene Antwort wiederherstellen.

Die reine MovieNightDatePollEvaluation zählt nur aktuelle Mitglieder, passende
Originalgruppen/Polls und gültige unveränderliche Inhaltsrevisionen. Ungültige
oder mehrdeutige Ballotkopien, fremde Optionen und unbekannte Daten werden nicht
zu gültigen Stimmen vereinigt. Ausgetretene Mitglieder bleiben Historie, neue
Mitglieder sind offen. Ergebnis je Option: Ja/Vielleicht/Nein/Offen, eigene
Entscheidung und Rang. Ordnung: Ja absteigend, Vielleicht absteigend, UTC-Termin
aufsteigend, UUID aufsteigend. Gleiche Ja-/Vielleichtzahlen behalten denselben
Wettbewerbsrang und isTied, auch wenn Termin/UUID die Anzeige deterministisch
ordnen. usedBallotRevisions dokumentiert genau die verwendeten Mitgliedsrevisionen.
Keine automatische Terminwahl, Teilnahmezusage oder Filmbewertung.

## Unbekannte Daten und Versionen

Poll-/Ballot-Umschläge bewahren zusätzliche unbekannte Felder. Inhalts- und
Statuspayloads bewahren ihren ursprünglichen String bzw. JSON-Wert; unbekannte
Typen, Schemas, Statuswerte, Zusatzschlüssel und beschädigte Payloads sind lesbar
aufbewahrte, gesperrte Zustände. Sie werden weder zu date/open noch zu leeren
Stimmen umgedeutet. Ein späterer Filmtyp ergänzt getrennte typspezifische Inhalte,
Validierung und Auswertung; der kleine gemeinsame Umschlag benötigt kein
universelles Formularframework. Filmabstimmungen sind nicht vorgezogen.

Lokaler Snapshot hat nun tatsächlich Schema 4 und einen Decoder-Guard 1 bis 4.
Die früheren Versionen 1 bis 3 bleiben lesbar, fehlende Pollfelder sind Legacy.
Vorhandenes null, unbekannte äußere Snapshotversion oder unlesbare Metadaten sind
keine erfolgreich gelesenen leeren Sammlungen. Lesen schreibt keine Migration.
Alle bestätigten Writes verwenden Version 4, auch Abschluss-/Planning-/ACKpfade.
Neue Felder: pollsByGroup, pollBallotsByGroup, pollRecords, pollBackfillVersions,
pollIssues, pollCloudOpaqueRecords, pollRemovedKeys und pollBallotRemovedKeys.

Fehlerhafte einzelne Poll-/Ballot-/Receiptzeilen bleiben als Roh-JSON an ihrer
ursprünglichen Sammlungsgrenze erhalten. Lesbare Nachbarn gehen nicht verloren.
Erkennbare betroffene Identitäten sperren nur das betreffende Ziel; bei fehlender
Identität gilt die notwendige konservative Sperre. Nicht decodierbare Cloudrecords
werden mit sicherem CKRecord-Archiv separat erhalten. Bestätigte Tombstones sind
monoton und gruppengebunden, auch für opaque Records mit fehlerhaften Namen.
completionPayload und bestehende Abschluss-Recoverymarker bleiben unabhängig
bytegleich geschützt. Ältere lokale Snapshotwrites können neue Receipts,
Rücknahmen, Abbrüche oder Löschbelege nicht entfernen. Downgrade auf einen Client
mit Snapshotguard 1 bis 3 ist keine unterstützte lokale Migration.

## Aktion, Commit, Wiederaufnahme und Konflikt

MovieNightPollCommand erfasst stabile Operations-ID und vollständige originale
Fachbaseline. MovieNightPollCanonical verwendet denselben Unixsekunden-Codec an
Store-, Disk- und Cloudgrenzen; feinste Date-Epochendifferenzen werden nicht durch
globale Vergleichstoleranzen verborgen. Ein identischer Retry liest denselben
Bestätigungsbeleg; neue Eingaben brauchen eine neue Operation/Baseline.

MovieNightStore.performPoll verwendet die vorhandene MovieNightPlanningAuthority:
vollständiger MovieRatingWriteContext mit activationID, ausgewähltes aktuelles
Mitglied, Usergruppenaktivierung, Night-Aktivierung und aktuelle Discovery-/Account-
und Routingzulassung. Nach relevanten Awaits wird erneut geprüft. Quellenleases
entwerten auch Entfernen/Wiedereinsetzen oder Änderung der ursprünglichen eigenen
Ballotbaseline; reine Pollinformationen entwerten Stimmen nicht. A → B → A
belebt keine Rechte. Rollen sind keine CloudKit-ACL. Keine automatische Auswahl
von Gruppe/Profil und keine Offlinezulassung über einen ungeklärten Account.

Read, Baselinevergleich, Patch, Receipt in derselben Datei, atomarer Write und
exakter Byte-Read-back laufen in einem Actor-Turn unter dem ursprünglichen
Permit. pollRecords Schema 1 enthält Command, Actor-/Aktivierungs-Auditdaten,
angenommenen Poll oder Ballot, cloudPending und optional sourceRemoved. Nur ein
passender gruppen- und operationsgebundener ACK ändert cloudPending. Historische
Receipts bleiben zur Idempotenz erhalten. Sie sind Recoverymarker und keine
zweite Transportoutbox. Bei Dirty-Journalfehler bleibt die bereits bestätigte
lokale Annahme gesichert und ergänzt dieselbe Queue bei Load/Domainrefresh.

| Ergebnis | Nachweis |
|---|---|
| unchanged | Geprüfte unveränderte Informationen/Antworten, kein neuer Write |
| acceptedPendingSync(id) | Exakter bestätigter lokaler Commit mit Recoverybeleg; Cloud noch ausstehend |
| confirmed(id) | Bestätigte lokale Annahme ohne Cloudwriter oder bereits quittierter identischer Auftrag |
| conflict(message) | Veraltete/entfernte/gesperrte Quelle, ungültiger Inhalt oder konkurrierende eigene Baseline |
| permissionDenied | Fehlendes fachliches oder tatsächlich bestätigtes Schreibrecht |
| invalidContext | Ursprüngliche Aktivierung/Zulassung ist entwertet |
| storageFailure(message) | Keine an dieser IO-Grenze bestätigte lokale Annahme; denselben Auftrag erneut prüfen |

Ein Read-back-Fehler kann bereits geschriebene Bytes hinterlassen. Ein Retry
verwendet deshalb dieselbe ID statt eine zweite Mutation zu erzeugen. Void-Flush,
Taskende und best-effort Save sind keine Commitnachweise. Nach Kontextverlust
bereits linearisiert angenommene Arbeit bleibt unter ihrer Originalgruppe
haltbar, ohne alte Veröffentlichungsrechte zu beleben.

## Dieselbe Outbox und Cloudkonkurrenz

Das bestehende Dirty-Journal ergänzt poll und pollBallot sowie pollRecords.
Ein Queueeintrag enthält die geordnete Kette genau eines Records. Zwei Mitglieder
haben verschiedene Recordnamen und überschreiben sich nicht. Dieselbe Person
auf zwei Geräten vergleicht dagegen exakt ihre ganze bisherige Ballotbaseline.
Keine Vereinigung, kein LWW nach Gerätezeit und kein automatisches Rebase.
Rücknahmen und Abbruch sind neue Revisionen. Alte Uploads werden durch fachliche
Baseline und ifServerRecordUnchanged begrenzt. Ein exakt schon angewandter Präfix
kann nach verlorenem ACK bestätigt werden. Ein alter ACK entfernt keinen neueren
Queuetoken und keinen Beleg in einer anderen Gruppe mit gleicher Operations-UUID.

Vor Versand wird derselbe aktuell ausgewählte ursprüngliche Actor mit frischer
Authority zugelassen; gespeicherte Aktivierungen sind nach Neustart nur Audit.
Neue Quellentombstones entwerten auch in-flight Writes/ACKs. Fachkonflikte bleiben
pending; automatische Transportversuche sind je externem Auslöser auf drei
begrenzt. Keine dauernde Schema-Probe- oder Wiederholungsschleife.

Poll und Ballot sind getrennte Records. Ein Abbruch unmittelbar während des
letzten Ballotsaves kann einen historischen Ballot hinterlassen, öffnet aber
keinen Poll und erzeugt keinen Termin. Eine noch nicht versandte lokale Stimme
kann nach schon synchronisiertem Abbruch als erklärter Konflikt pending bleiben;
sie verschwindet nicht. Ein exakt bereits gespeicherter Ballot lässt sich auch
nach Abbruch bestätigen. Es gibt keine behauptete atomare Cross-Record-Transaktion
oder serverseitige Mitglieds-/Erstellerrolle über diese Fachprüfungen hinaus.

## Zentraler Read, Backfill und Tokenbestätigung

Zone bleibt im Namespace movieNights. Alte Clients konsumieren dort unbekannte
Typen ohne sie zu speichern. Deshalb liest ein neuer Client vor seinem normalen
Delta einmal beide neuen Typen vollständig mit groupId-Query und allen Seiten.
Ein versionierter Marker ist an Gruppe, Database-Scope, Zone, Owner und einen
persistierten lokalen Accountnamespace gebunden. Die bestehende Accountinvalidierung
wechselt diesen Namespace; normale Gruppenwechsel starten keinen neuen Backfill.
Keine globale Token-/Datenlöschung. Token-Recovery verwendet weiterhin den
vorhandenen zielzonengebundenen einmaligen Wiederholungsweg.

Backfill wird vor dem Delta angefordert; die vollständige Basis und das danach
gelesene Delta werden vor der Übernahme zusammengeführt. Delta-Cancel und Deletes
haben Vorrang. Vollständige Abwesenheit wird nur über eine vollständig gelesene
Basis abgeglichen, ohne pending Erstanlagen zu löschen. Ein fehlender Recordtyp,
fehlender Index, eine fehlgeschlagene Seite oder ein Record-Match-Fehler ist kein
leerer Erfolg. Individuell quarantänisierte Inhalte bleiben neben Nachbarn erhalten.
Legacy/Public-Full-Snapshots enthalten denselben getrennten Pollreadstatus.

Erst der bestätigte gemeinsame Snapshotcommit markiert Backfillversion 1.
MovieNightChanges.commitToken bestätigt den neuen Zonentoken erst danach und
nach erneuter Originalkontext-/Routingprüfung. Persistenzfehler, Teilread,
Accountwechsel oder A → B → A bestätigen weder Marker noch Token; nächste
zentrale Anforderung kann denselben Read sicher wiederholen. Der vorhandene
Domainread bleibt der einzige Besitzer. eventCloudReadByGroup und
pollCloudReadByGroup halten die tatsächlichen getrennten Readresultate fest:
Termine bleiben bei Poll-Capabilityfehler lesbar, die gesamte benötigte Domain
meldet trotzdem keinen falschen Erfolg. Alte explizit injizierte lokale Reader
ohne Pollcapability bleiben kompatibel; der Live-CloudKit-Reader hat immer die
neue Capability und darf fehlendes Schema nie als Erfolg behandeln.

## CloudKit-Schema und manuelle Schritte

| Neuer Recordtyp | Feld | CloudKit-Typ / Zweck |
|---|---|---|
| MovieNightPoll | groupId | String, Queryable-Index für vollständigen gruppengebundenen Read |
| MovieNightPoll | pollId, creatorId, revision | String, kanonische lowercase UUIDs zur Identitätsprüfung |
| MovieNightPoll | createdAt, updatedAt | Date, primitive Metadaten |
| MovieNightPoll | payload | String, vollständiger Pollumschlag Schema 1 mit unverändertem verschachteltem Inhalts-/Statuspayload |
| MovieNightPollBallot | groupId | String, Queryable-Index für vollständigen gruppengebundenen Read |
| MovieNightPollBallot | pollId, memberId, revision | String, kanonische lowercase UUIDs zur Identitätsprüfung |
| MovieNightPollBallot | updatedAt | Date, Metadaten |
| MovieNightPollBallot | payload | String, vollständiger Ballotumschlag Schema 1 mit eigenem Antwortsatz |

Weitere Query-/Sort-Indizes sind für diesen PR nicht nötig. Primitive Identitäten
müssen zum vollständigen Payload und Recordnamen passen. Namen: mnp1.<base64url-
Originalgruppe>.<pollUUID> und mnb1.<base64url-Originalgruppe>.<pollUUID>.<memberUUID>.
Komponenten sind kanonisch und kollisionssicher; gleiche UUIDs anderer Gruppen
bleiben getrennt. Bestehende Event-/Response-/Presetnamen ändern sich nicht.
Private/Shared verwenden unverändert Zone und Group-Root-Parent; Public nur den
bisherigen echten Nicht-UUID-Legacyweg. Niemals Parent auf den reservierten,
noch nicht existierenden Ergebnisabend. Bekannte UUID-Gruppe ohne Route bleibt
gesperrt und weicht nicht auf Public aus.

1. Im bestehenden Container in Development genau die beiden Typen und obigen
   Felder anlegen, jeweils groupId Queryable indizieren. Vorhandene Typen/Felder,
   Zugriffseinstellungen und Containerrechte unverändert lassen. Keine Probe-Writes
   zur automatischen Schemaerzeugung ausführen.
2. Mit isolierten Testgruppen beide Typen in Private und Shared/readWrite prüfen:
   zwei Mitglieder, eigenes Zweigeräterennen, Offline/Neustart, Rücknahme/Abbruch,
   Paging, alter movieNights-Token und Capability-/Indexfehler. Public-Legacy nur
   testen, wenn tatsächlich eine solche bestehende Gruppe genutzt wird.
3. Genau diese getesteten Schemaänderungen nach Production bereitstellen;
   Feldtypen und beide Queryable-Indizes dort kontrollieren. Keine Daten löschen,
   keine Gruppenroot-/Share-/ACLänderung ausführen.
4. Passenden Production-/TestFlight-Build mit einer Testgruppe prüfen. Alte Clients
   zeigen keine Polls und können neue Recordtypen im gemeinsamen Token übergehen;
   neuer Client schließt diese Lücke durch den beschriebenen Backfill.

Hier wurde kein Schema bereitgestellt und keine Cloudberechtigung geändert.

## Isolierte Abnahme und Anschluss

Neue Tests unter filmfreaksTests/MovieNights/Polls benutzen DataSafetyResources,
kontrollierte Gates/Uhren, echte lokale Datei-/Read-backgrenzen und injizierte
Record-/Domaintransporte ohne Live-CloudKit oder TMDb. Bestehende Tests und
Projekt-/Scheme-/Signing-/Entitlement-/Deployment-/Sprach-/Concurrencydateien
bleiben unverändert. Tatsächlich ausgeführte Checks und offene native Prüfungen
stehen in VALIDATION.md des Lieferpakets und SERIES_ACCEPTANCE.md.

Manuell in Xcode: Debug/Release bauen, Polltests und gesamte bisherige Suite
ausführen. Mit isoliertem Testhost eine Umfrage anlegen, zwei eigene Ballots über
verschiedene Mitglieder speichern, einen Satz zurücknehmen und neu starten.
Mit zwei Geräten desselben Profils konkurrierende Baselines prüfen; ein Konflikt
darf keinen vereinigten Satz ergeben. Abbruch plus verspäteten Upload, fehlendes
Development-Schema/Index und Upgrade mit fortgeschrittenem Token prüfen.
Home/Kalender, unbekannte Sichtung, Bewertung und Entwurf müssen unverändert sein.
PR 04 ergänzt keine sichtbare Oberfläche; Geräte-/Accessibilityabnahme der neuen
Bedienung folgt mit PR 5. PR 5 verwendet dieselben Commands/Authorities/Resultate,
PR 6 dieselbe stabile Ergebnis-ID mit einem dann ausdrücklich bestätigten Commit.
# TMC-PLANUNG-PR 06/12 – Ergebnis ausdrücklich übernehmen

## Verbindlicher aktueller Umfang

Meilenstein B ist im Quellstand implementiert: gemeinsam Termine beantworten,
vergleichen und genau eine ausdrücklich gewählte Option als festgelegten Abend
übernehmen. Native Build-/Test-/Geräteabnahme bleibt offen. Historische Aussagen
zu noch fehlender Oberfläche oder Ergebnisübernahme beschreiben PR 04/05.

Nur das aktuell ausgewählte erstellende Mitglied mit aktuellem tatsächlichem
Schreibzugang darf entscheiden. Die letzte angezeigte Auswertung nennt Ränge,
Gleichstände und offene Antworten; auch eine nicht führende Option ist wählbar.
Vergangene Optionen werden erklärt und gesperrt, niemals zeitlich verschoben.
Die Vorschau nennt den genauen Zeitpunkt und erklärt die Folge. „Es entsteht ein festgelegter Filmabend.
Die Mitglieder antworten für diesen Abend erneut.“ Alle Teilnahmeantworten,
einschließlich des Erstellers, bleiben offen. Kein Ballot wird zur Zusage.

Der Abend verwendet ausschließlich resultEventID und den PR-03-Festlegungsfakt
mit dem bestehenden scheduled-Wert. Kein Film wird gewählt. Ohne Notiz enthält
`event.note` genau den Titel. Bei vorhandener Notiz folgen zwei Zeilenumbrüche
und die ursprüngliche Notiz. So bleiben nil und eine ausdrücklich leere Notiz
im Plan unterscheidbar.
Operations-/Terminrevision, Urheber, Erstellungs-/Festlegungszeit und das komplette
Event sind einmal im Plan fixiert. Retry erzeugt keine neuen Fachidentitäten.
Sichtung, Abschlussdaten, Rating und Entwürfe werden nicht geschrieben.

## Zustandsmaschine und bestätigte Grenzen

| Phase | Haltbarer Nachweis und erlaubter nächster Schritt |
|---|---|
| intent | Vollständiger Plan im bestehenden Snapshot, atomarer Write und exakter Read-back vor dem ersten Claim. Noch keine verbindliche Cloudwahl. |
| claimed | Exakt beanspruchter Poll mit vollständigem Plan; Cloudgruppen benötigen tatsächlichen Serverread und bedingten Save auf dessen Version. Lokale injizierte Stores vergleichen an derselben serialisierten Actorgrenze. |
| eventCommitted | Reserviertes Event lokal neu angelegt oder exakt bestätigt, ohne Responses; derselbe Eventslot im bestehenden Dirty-Journal übernimmt die Cloudzustellung. |
| resolved | Eventzustellung und finaler Pollstand tatsächlich bestätigt; lokaler finaler Snapshot/Read-back und exakter operationsgebundener ACK vor dem Entfernen des Queuetokens. |
| intent + isRetired | Ausschließlich ausdrücklich verworfene, noch nicht beanspruchte Absicht. Audit bleibt erhalten; die alte Operation darf keinen neuen Claim beginnen. Eine neue Auswahl braucht erneute bewusste Prüfung. |
| pausiert | Konflikt, beschädigte Daten, Rechte-/Kontextverlust oder nicht belegbare Zielabwesenheit. Keine Rekonstruktion und keine automatische Neuwahl. |

MovieNightPollFinalizationPlan Schema 1 enthält Originalpoll, ausgewählte Option,
Actor, feste Zeit, aktuelle Mitglieds-IDs, Ballots, verwendete Ballotrevisionen,
vollständige Rang-/Zählauswertung und exaktes Ergebnis-Event. claimed/resolved
liegen im bestehenden statusPayload. Späte Stimmen verändern diesen Snapshot
nicht; die Oberfläche beschriftet den laufenden Stimmenbestand getrennt.
Ein verlorenes Claim-ACK wird ausschließlich durch erneutes Lesen genau dieses
Plans bestätigt. Eine andere Auswahl/Operation ist ein Konflikt, kein LWW.

Vor dem ersten fehlenden Eventcreate bindet ein weiterer bedingter Pollsave eine
deliveryAttemptID. Nur der diese Sperrmarke selbst bestätigende laufende Aufruf
darf das bisher fehlende Event neu schreiben. Eine vorhandene Ziel-ID wird nur
bei exaktem ursprünglichem Event bestätigt. Fremde, bearbeitete, abgesagte oder
abgeschlossene Ziele werden nicht überschrieben. Fehlt das Ziel nach einer
früheren Zustellungsmarke, ist „nie geschrieben“ gegenüber „später gelöscht“ nicht
belegbar: sichtbare Pause statt Wiederanlage. Das betrifft auch einen Absturz
unmittelbar nach der Marke und vor dem Eventwrite. Zwei Records/Queuesteps bilden
keine globale Transaktion; dieser konservative Fall benötigt manuelle Prüfung.

Nach Eventcommit oder finalem Pollcommit kann der nächste berechtigte aktuelle
Kontext denselben Auftrag aus dem Serverpoll fortsetzen, auch ohne ursprüngliche
lokale Datei. Vor lokaler Recovery-Veröffentlichung wird das tatsächliche
Cloudziel erneut geprüft. Bekannte lokale Zielabwesenheit wird targetRemoved;
alte Snapshots oder alte ACKs dürfen diese Sperre nicht zurücknehmen. Spätere
manuelle Eventänderungen bleiben erhalten, altes Replay pausiert.

Unbeanspruchte Auswahlen können nach ausdrücklicher Bestätigung verworfen werden.
In Cloudgruppen muss ein frischer tatsächlicher Pollread zuerst open ohne Claim
belegen; Offline-/ACK-Ungewissheit erlaubt kein Verwerfen. Lokaler IO vergleicht
nochmals Phase, Quelle und fehlendes Ziel. Eine inzwischen konkurrierende
Cloudwahl verhindert jeden späteren anderen Claim weiterhin per CAS. Retirierte
Auditzeilen verschwinden nicht aus alten oder neuen Snapshots.

Ein tatsächlich gelesener bereits bindender Servergewinner ist stärker als eine
lokale unbeanspruchte/retirierte Absicht: Die Actorgrenze kann unter frischer
Authority den exakten vorhandenen Claim übernehmen und eine unterlegene reine
Absicht als Audit retirieren. Auch ein verspätet gelesener Claim der exakt zuvor
retirierten Operation darf als vorhandener Serverfakt fortgesetzt werden; eine
retirierte Operation mit weiterhin offenem Poll darf niemals neu claimen.

## Besitzer, Zulassung und Recovery

MovieNightStore koordiniert über seinen vorhandenen Persistenceactor und seine
Taskkette. pollFinalizations sind Annahme-/Recoverybelege im selben Snapshot,
keine weitere Outbox. finalizationPlan am bestehenden Event-Journaleintrag hält
ihn vom gewöhnlichen Upsert fern. Derselbe Flush liefert beanspruchte Ergebnisse
vor möglichen konfliktbehafteten späten Ballots; Quellen-ACKs können den exakt
im Claim gebundenen Vorgänger bestätigen, ohne die Umfrage wieder zu öffnen.

Originale volle activationID, ausgewähltes Mitglied, Profilaktivierung,
Discovery-/Account-/Routingzulassung und monotone Poll-/Zielquellenleases gelten
über sämtliche Awaits bis zur lokalen Veröffentlichung und zum ACK. A→B→A
belebt nichts. Zielbearbeitung bleibt bis zur tatsächlichen Entfernung des
Übernahme-Queuetokens gesperrt. Versuche je äußerem Auslöser sind begrenzt;
fachliche Konflikte pausieren sofort. Kein Timer oder zweiter Refreshbesitzer.
Automatische Wiederaufnahme startet ausschließlich nach erfolgreichem bestehendem
Domainrefresh im passenden aktuellen Kontext. Kein Gruppen-/Profilwechsel.

Der Ergebnislink verwendet die vorhandene Fensterhandoffgrenze. Erst nach
Bewertungscheckpoint und tatsächlichem Hostende wird das aktuelle reservierte
Ziel geöffnet. Auch ein während der Übernahme neu geöffneter Ratingeditor wird
geschützt. Ein entwerteter Consumer erhält keinen späten Erfolg oder Zielwechsel.

## Datenentwicklung und CloudKit

Snapshotwrites erzeugen Version 5, Decoder lesen 1 bis 5. Version 5 verlangt das
explizite Feld pollFinalizations; alte Snapshots ohne dieses Feld bleiben lesbar.
Unbekannte/beschädigte Receiptversionen oder verschachtelte Planfelder sperren
den strikten gesamten Snapshotread ohne Write; die Originaldatei bleibt erhalten.
Poll-/Ballot-Rohdatenquarantäne und completionPayload bleiben verlustfrei.
Neue Pollstatuswerte claimed/resolved ergänzen Schema 1; unbekannte Status-/
Zusatzdaten bleiben bei Altclients schreibgesperrt. Alle aktiv planenden Geräte
müssen aktualisiert werden. Ein lokaler Downgrade von Snapshot 5 ist nicht
unterstützt; der Quellcode-Rollback ist keine Datenmigration.

PR 06 benötigt keine neuen CloudKit-Felder, Recordtypen, Indizes, Parents oder
Rechte. Der vollständige Plan und die Zustellungsmarke stehen in der bestehenden
MovieNightPoll.payload-Spalte (String, Umschlag mit statusPayload). Das Ergebnis
nutzt die vorhandenen Eventfelder einschließlich planningPayload/schedulingPayload
als String. Beide PR-04-Polltypen mit groupId Queryable und die PR-01–03-Eventfelder
müssen in der tatsächlich verwendeten Development-/Production-Umgebung bestehen.
Private/Shared behalten Gruppenroute und Group-Root-Parent; bekannte UUID-Gruppen
ohne Route erhalten keinen Public-Fallback. Kein Schema/Recht wurde geändert.

Manuell: vorhandenes Development-Schema/Feldtypen/Indizes kontrollieren, zwei
berechtigte Geräte in isolierter privater/geteilter Testgruppe aktualisieren,
unten beschriebene Rennen prüfen und erst danach dieselbe vorhandene Struktur
in Production kontrollieren. Für PR 06 gibt es keine zusätzliche bereitzustellende
Schemaänderung und keine neue serverseitige Erstellerrolle.

## Abnahme

Isolierte neue Tests decken Fachregeln, echte Actor-/Datei-/Read-backgrenzen,
Phasen/Neustart, zwei Auswahlclaims, verlorene ACKs, Zustellungsfence, verspätete
Stimmen, alte Queuetokens, unveränderte Ratings/Sichtungen, Kontextumlauf,
unbekannte Daten und das tatsächliche Rating-/Hosthandoff ab. Sie verwenden
DataSafetyResources und lokale Dienste. Ausgeführte Checks: VALIDATION.md im
Lieferpaket; keine native Ausführung wird behauptet.

Geräteabnahme: Umfrage mit Gleichstand/offenen Antworten erstellen; bewusst
nicht führende Option wählen; Bestätigung prüfen; alle Responses offen, explizite
Festlegung trotz Absage, genau ein Event mit reservierter ID in Kalender/Home.
Zwei Geräte wählen verschiedene Optionen; genau ein Claim gewinnt. Doppeltap,
Offline/Retry, Neustart an jeder Phase, verlorene Claim-/Event-/Final-ACKs,
pending Eventsave, späten Ballot, entfernte/abgesagte Quelle, fremde Ziel-ID,
später bearbeitetes/gelöschtes/abgeschlossenes Ziel und A→B→A prüfen. Ein offener
Ratingeditor muss beim Ergebnislink erst tatsächlich gesichert/geschlossen sein.
Schmales iPhone, Split View, Accessibilityschrift, VoiceOver, Hell/Dunkel und
Reduce Motion mitprüfen. Native Unit-/UI-Suite sowie Debug/Release bleiben offen.

