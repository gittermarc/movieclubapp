# Export PR08 FIX01 · Datei am Ziel prüfen

**Der Praxischeck ist bei Auslieferung noch offen.** Mit dieser Anleitung lässt sich prüfen, was nach einem Tipp auf „In Dateien sichern“ direkt in der Vorschau tatsächlich in einem lokalen Ordner ankommt. Die automatisierten Tests verwenden ausschließlich einen isolierten lokalen Empfänger. Eine erfolgreiche Übergabe in der App allein belegt weder die Ablage noch die anschließende Lesbarkeit.

[Dateiformat v1 mit drei Beispielen](TMC_EXPORT_V1.md) · [Technische Abnahme](TMC_EXPORT_PR08_ABNAHME.md)

## 1. Sicheren Rahmen vorbereiten

- Ausschließlich separate iOS-Simulatoren mit erfundenen Daten verwenden. iPhone im Hochformat, iPad zunächst quer mit mindestens 900 pt Fensterbreite. Kein physisches Gerät, kein echtes Konto, keine produktive Gruppe und kein Cloud-Ziel.
- Den Praxischeck außerhalb von XCTest und UI-Automatisierung durchführen. Für den Systemdialog braucht es eine regulär gestartete App mit geeignetem synthetischem lokalem Bestand. Keine Testschalter ändern, keine Schutzprüfung umgehen und keine Live-Dienste für Tests freischalten. Fehlt diese Möglichkeit, die betroffenen Schritte als offen dokumentieren.
- Je Format einen leeren lokalen Zielordner vorsehen. Keine existierende Datei ersetzen. Weder AirDrop noch Nachrichten, Mail, Netzlaufwerke oder Online-Konverter verwenden. Sprache und Region unverändert lassen.
- Den bekannten Testbestand vorab auflisten. Sinnvoll sind beide Filmlisten, ein Film ohne Beitrag, mehrere Beiträge zum selben Film, eine reine Textbewertung und ein Backlog-Film mit schon vorhandenem verborgenem Beitrag. Die Sperre im Filmdetail bleibt bestehen. Für die Textprüfung Umlaute, ein Komma, ein Semikolon, gerade Anführungszeichen, einen Zeilenumbruch und einen harmlosen Textanfang wie `=Zugabe` vorsehen. Außerdem ein eindeutig gewähltes Profil und einen erfundenen Sichtungsort verwenden.

Die [Beispieldaten](TMC_EXPORT_V1.md) dienen als Rechenhilfe. Die App importiert diese Beispiele nicht. Für andere synthetische Bestände die erwarteten Filme, Beiträge, Textmarkierungen und Zeilen **vor** der Vorbereitung selbst bestimmen. Bei fehlenden Testfällen den Umfang der Prüfung entsprechend kennzeichnen.

## 2. Auswahl und Vorschau auf beiden Simulatoren

1. Im Tab **Einstellungen** den Abschnitt **Export → Sammlung exportieren** öffnen. Zurückgehen und dasselbe Ziel über die Einstellungssuche mit „CSV“ öffnen. Beide Wege müssen bei „Gesehen und Backlog“, „Nur Filme“, allen Zusatzfeldern aus und „JSON“ starten.
2. **Alle Clubbewertungen mit Namen und Kommentaren** wählen. Die beiden Zusatzfelder kontrollieren. „Sichtungsorte“ separat einschalten. Bis zur Entscheidung über die verborgenen Bewertungen darf „Datei vorbereiten“ keine Vorschau liefern.
3. **Einschließen** und eines der drei Formate wählen. **Datei vorbereiten** antippen. Vor der bewussten Übergabe darf sich kein Systemdialog öffnen.
4. Unter **Datei prüfen** Format, Bytezahl, Schemaversion 1, UTC-Zeit und Zeitzone der Sichtungen festhalten. Unter **Auswahl** Listen, Bewertungsumfang und Zusatzfelder kontrollieren. Unter **In der Datei** die Film- und Beitragszahlen mit den Sollwerten vergleichen. Bei CSV auch Datenzeilen und markierte Textzellen prüfen. Die Anzeige enthält keine Stichproben der Kommentare.
5. Unter **Vor der Übergabe** den konkreten Namensvorschlag, die Entscheidung zum Backlog und die Hinweise zu fremden Beiträgen und verbleibenden Kopien prüfen. Der Kurzname oben kann „Sammlung.json“ oder „Sammlung.csv“ lauten. Für die Übergabe ist der Vorschlag mit UTC-Zeit bis zur Sekunde maßgeblich, etwa `TMC-Sammlung-20260201-101530Z.csv`.

## 3. Abbruch, Popover und lokale Ablage

Für **JSON**, **CSV · Semikolon** und **CSV · Komma** jeweils einen eigenen Auftrag auf jedem Simulator durchführen. Die beiden CSV-Varianten haben dieselbe Endung. Die Zuordnung zum Trennzeichen im Prüfprotokoll festhalten.

1. **Teilen** antippen. Auch zwei rasche Aktivierungen dürfen nur eine Freigabe öffnen. Auf dem iPhone die Bedienbarkeit des Blatts prüfen. Auf dem iPad muss sich das Popover im selben Fenster an der Taste orientieren. Bei sichtbarer Taste drehen, das Fenster verengen und wieder verbreitern. Im breiten Fenster die Verankerung erneut prüfen. Kein zweiter Dialog, kein Sprung in ein anderes Fenster und keine blockierte Navigation nach dem Schließen.
2. Vor der Zielwahl abbrechen. Bei unveränderter Quelle muss dieselbe Vorschau mit unverändertem Zeitpunkt und gleicher Bytezahl wieder zur Verfügung stehen. Kein automatischer Neuversuch. Bei geänderter Gruppe, geändertem Profil oder zwischenzeitlich geänderten Daten darf die alte Datei nicht erneut angeboten werden.
3. Direkt unter der Vorschau **In Dateien sichern** wählen. Die Ordnerauswahl muss offen und bedienbar bleiben. Einmal abbrechen, die unveränderte Vorschau prüfen und die Taste erneut antippen. Den vorbereiteten Ordner unter **Auf meinem iPhone** oder **Auf meinem iPad** auswählen und lokal sichern. Fehlt das lokale Ziel, die Prüfung offenlassen. Nach gemeldetem Erfolg muss die App zur sicheren Startauswahl zurückkehren. Bei einer Fehlermeldung nur mit gültiger Vorschau bewusst erneut versuchen. Bei unklarer Rückmeldung zuerst den Ordner prüfen.
4. In der Dateien-App genau eine neue Datei suchen. Über Informationen oder eingeblendete Endungen den tatsächlichen Namen prüfen. Erwartet wird einmal `.json` für JSON oder einmal `.csv` für beide CSV-Varianten. Eine Namensänderung durch das Ziel gesondert notieren. Fehlende, doppelte oder falsche Endungen wie `.csv.txt` vor einer Korrektur dokumentieren.
5. Die Originaldatei lokal öffnen. Exakte Bytezahl mit der Vorschau vergleichen, bei gerundeter Anzeige die Größe der unveränderten lokalen Kopie auf dem Mac bestimmen. Nur eine verlustfrei aus dem Simulator übernommene Kopie verwenden. Keine Zwischenablage mit kopiertem Text. Ist ein exakter Vergleich nicht möglich, diesen Punkt offenlassen.
6. In der Datei die gewählten Listen und Freigaben, die Anzahl und Zuordnung der Beiträge, Texte und Daten prüfen. Ein abgeschlossener Auftrag darf keinen weiteren Versand auslösen. Spätere Änderungen in der App dürfen die abgelegte Kopie nicht verändern.

## 4. Inhalte prüfen und CSV als Text einlesen

An lokalen Arbeitskopien prüfen und das Original unverändert lassen. Keine Makros oder externen Inhalte aktivieren. Wenn mehrere Aufträge denselben Bestand abbilden, können sich die Vorbereitungszeiten unterscheiden.

**JSON.** Die Datei als UTF-8 lesen und mit einem lokalen JSON-Leser öffnen. Sie enthält ein Objekt mit `schemaVersion` 1. Die Auswahl unter `selection`, jedes Element in `films` und die zugehörigen `ratings` prüfen. `watchedDay` bezieht sich auf `timeZone`. Bei einer undatierten Sichtung müssen `watchedDate` und `watchedDay` beide `null` bleiben, auch wenn ein Änderungsdatum vorhanden ist. Auf den Unterschied zwischen `null`, `""`, `[]` und `0` achten.

**CSV.** Beide Varianten in **beiden** Tabellenprogrammen einzeln kontrollieren. Jeweils UTF-8, das ausdrücklich gewählte Trennzeichen und das gerade doppelte Anführungszeichen als Textbegrenzung verwenden. Keine automatische Trennung an Leerzeichen, keine Zusammenfassung aufeinanderfolgender Trennzeichen. Die genauen Bezeichnungen der Importeinstellungen hängen von der installierten Version ab.

| Programm | Vorgehen auf dem Mac |
| --- | --- |
| Numbers | Eine lokale CSV-Kopie öffnen und vor der Bearbeitung die Importeinstellungen für eine getrennte Textdatei anpassen. Nur Semikolon oder nur Komma markieren, UTF-8 und die Textbegrenzung prüfen. Falls angeboten, Spalten als Text übernehmen. Die importierten Werte unmittelbar mit der Originaldatei vergleichen. Eine erst nachträglich als Text formatierte Zelle kann bereits umgewandelt worden sein. |
| Excel | Über den Datenimport für Text/CSV einlesen. Zeichensatz UTF-8 und Trennzeichen in der Vorschau festlegen. Automatische Datentyperkennung abwählen. Im Textimport-Assistenten alle Spalten als Text festlegen oder in der Abfrage vor dem Laden die automatische Typänderung entfernen und alle Spalten auf Text setzen. |

Falls eine Version keinen unveränderten Textimport erlaubt, die Einschränkung je Programm protokollieren. Kritische Werte am Original und in JSON gegenprüfen. Keine Systemregion ändern und das Original nicht mit einem Tabellenprogramm überschreiben.

- 35 Spalten von `schemaVersion` bis `comment`, genau eine Kopfzeile und keine leere Zusatzspalte am Ende. Die UTF-8-Startmarkierung darf kein sichtbarer Teil des ersten Feldnamens sein.
- Filme als unterschiedliche `filmKey` zählen. Je `rating` genau ein Beitrag mit eigenem `ratingKey`. Je `movie` genau ein Film ohne ausgewählte Beiträge und leere Zellen ab `ratingKey`. Keine zusätzliche Filmzeile zu einem Film mit Beiträgen.
- Umlaute, Textjahr, UTC-Zeit, Namen mit Komma, Anführungszeichen und mehrzeilige Kommentare erhalten. Ein Zeilenumbruch im Kommentar bleibt innerhalb derselben Zelle. Der mit `=` beginnende Testtext muss mit `TMC_TEXT|` als Text erscheinen. Das Präfix in Tabellen stehen lassen. Die [Leseregeln](TMC_EXPORT_V1.md) erläutern leere Texte, doppelte Präfixe und Namenslisten.
- Eine lokale CSV-Kopie bei Bedarf mit einem CSV-Leser mit passendem Trennzeichen gegenprüfen. Die Anzahl physischer Textzeilen allein liefert keine Beitragszahl.

## 5. Eingeschränkte Auswahl und Bedienung

**Schutz der Auswahl.** Einen vollständigen Auftrag vorbereiten, dann „Auswahl ändern“ wählen. Die alte Datei darf nicht mehr verfügbar sein. Backlog-Bewertungen ausschließen und die neue Datei vergleichen. Bei genau einem Beitrag zu einem Backlog-Film bleibt die CSV-Zeilenzahl dieses Films gleich. Der Zeilentyp wechselt von `rating` zu `movie`. Bei „Nur Filme“ und ausgeschalteten Zusatzfeldern fehlen sämtliche Beiträge und Orte. Bei „Nur meine Bewertungen“ dürfen nur eindeutig eigene Beiträge ausgegeben werden. Namen und Kommentare einzeln abwählen und die tatsächlichen Inhalte prüfen. Zurückgehen und neu öffnen. Die sensible Auswahl darf nicht erhalten bleiben.

**VoiceOver und größte Schrift.** In einem dafür geeigneten Simulator die größte Bedienungshilfen-Schrift wählen. Beide Zugänge und die komplette Auswahl bis zum Dialog durchgehen. Mit VoiceOver Überschriften, Auswahlzustände „Ausgewählt“ und „Nicht ausgewählt“, Zusatzfelder „Ein“ und „Aus“, die gesperrte Vorbereitung und den Grund dafür prüfen. Beim Wechsel zur Vorschau auf den Fokus am Dateinamen achten. Hinweise, Anzahlen, „Auswahl ändern“, „In Dateien sichern“ und „Teilen“ müssen durch Scrollen vollständig erreichbar sein. Nach Abbruch oder Abschluss die Rückmeldung prüfen. Kein abgeschnittener Text und keine verdeckte Taste. Kann der Simulator keine tatsächliche VoiceOver-Ausgabe liefern, diese Prüfung offenlassen. Eine Prüfung der Beschriftungen allein belegt keine Sprachausgabe.

## 6. Ergebnis festhalten

| Simulator | Format | Lokale Datei, Endung und Bytezahl | Inhalt | Numbers | Excel |
| --- | --- | --- | --- | --- | --- |
| iPhone | JSON | offen | offen | entfällt | entfällt |
| iPhone | Semikolon | offen | offen | offen | offen |
| iPhone | Komma | offen | offen | offen | offen |
| iPad | JSON | offen | offen | entfällt | entfällt |
| iPad | Semikolon | offen | offen | offen | offen |
| iPad | Komma | offen | offen | offen | offen |

Je Versuch Simulator, System- und Programmversion, Auswahl, Soll- und Istzahlen, tatsächliche Endung, Bytezahl und etwaige Abweichungen notieren. Abbruch, erneute Freigabe, Einschränkung, Rückkehr, größte Schrift, VoiceOver und iPad-Popover gesondert beurteilen. Für Abweichungen reichen Schritt, betroffene Felder und Beobachtung ohne Personeninhalte. Nur die eigens angelegten Testkopien und Arbeitsdateien entfernen.

Dieser Praxischeck belegt weder die automatisierten Testläufe noch die Leistung großer Sammlungen. Messungen mit 1.000 und 5.000 Filmen und der Full-Lauf bleiben getrennt zurückgestellt.
