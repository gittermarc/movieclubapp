# Empfehlungen 10/11 · FIX01 · Veröffentlichen in der Filmabstimmung

## Auswertung vom 18.12.2026

Der Unit-Lauf mit `TMC-Deutsch` auf dem iPhone-17-Pro-Simulator mit
iOS 26.5 bestand alle 2.629 Tests. Die Ergebnisdatenbank enthält 3.190
erfolgreiche Einzelausführungen einschließlich der Parameterfälle.
Alle 26 neuen PR10-Methoden bestanden in 37 Ausführungen.

Die Umgebungsprüfung ist offen. Der Simulator meldete vor dem Lauf
Deutsch. Danach fehlte ein lesbarer Vergleichswert. Die 6.271 Meldungen
„Path not accessible“ betreffen Schreibversuche in 926 UUID-Testdomänen.
Darunter waren 3.094 Meldungen aus `completion-workflow`. Die Meldungen
belegen weder eine Sprachänderung noch die konkrete Ursache des
Zugriffsproblems. Speichern über Prozessgrenzen ist durch diesen Lauf
nicht zuverlässig nachgewiesen.

Der anschließende Lauf `filmabend` auf dem gleichen Simulator hatte
keine solchen Meldungen und eine unveränderte Sprachreihenfolge.
`testEditOrderReturnsTheChosenMovieIDToTheDraft` bestand.
`testPollOrderPreservesTheSelectedPreview` öffnete die Abstimmung.
Die Navigationsleiste und `movieNight.filmPoll.create` waren vorhanden.
Nach dem erfolglosen Zugriff auf den Button
`movieNight.filmPoll.create.publish` bei 22,96 Sekunden brach der Test
vor der Zielbestätigung ab. Die Prüfung von Rangfolge und Vorschau war
noch nicht erreicht. Fehler 72 beim Sammeln der Diagnose folgte später.

## Korrektur

`MovieNightFilmPollCreateView` setzt die Kennung der Scrollansicht jetzt
vor dem festen unteren Bereich und die Veröffentlichungskennung direkt am
Button vor seinen Layoutmodifikatoren. Das entspricht dem funktionierenden
Bearbeitungsformular. Die Kennungen und die Deaktivierung bis zur
erforderlichen Bestätigung bleiben gleich.

`MovieNightViewport` unterscheidet beim Abbruch jetzt eine fehlende
Fußaktion von einem fehlenden Formular. Falls der Button erneut fehlt,
stehen im Log unter `TMC-PR10-FIX01` drei Anzahlen. Die Suche nach Text
und die Prüfung auf eine geerbte Kennung dienen nur der Diagnose. Für den
Test bleibt der exakte Button erforderlich. Kein Ersatzklick und keine
verkürzte Prüfung. Beide Testmethoden und alle Zeitgrenzen sind unverändert.

Der gespeicherte Callback von `MovieNightRecommendationBinding` ist
ausdrücklich `@MainActor @Sendable` für die Übergabe an die Session.
Das adressiert die im Unit-Build gemeldete Konvertierungswarnung.
Rangfolge, Filter, Antworten, Auswahl, Schreibrechte und Speicherlogik
bleiben unverändert. Keine Änderung an Testplan, Sprache oder DataSafety.

## Noch auf dem Mac zu prüfen

Nach Installation auf PR10 einen frisch gestarteten dedizierten
iOS-Simulator verwenden. `Tools/TMCSimulator/TEST.command` mit `unit`
wiederholen. Null Fehler, null übersprungene Tests, null
CFPreferences-Zugriffsfehler und ein vollständiger unveränderter
Sprachvergleich sind erforderlich. Bei erneutem Umgebungsproblem
anhalten und die Protokolle prüfen. Keine Defaults ändern oder Daten löschen.

Dann `FILMABEND.command` aus **diesem FIX01-Paket** auf demselben
Simulator starten. Beide Fälle müssen bestehen. Im Poll sollen zuerst
„Am Kanal“, nach Umschalten „Helle Nacht“ und nach Ausschalten wieder
„Am Kanal“ vorne stehen. Die Vorschau behält „Helle Nacht“ vor „Am Kanal“.
Veröffentlichen bleibt bis zur Bestätigung gesperrt. Beim Bearbeiten
muss „Helle Nacht“ mit der gewählten UUID im speicherbaren Entwurf stehen.
Keine automatisierten Tests auf physischen Geräten oder mit Livezugriffen.
