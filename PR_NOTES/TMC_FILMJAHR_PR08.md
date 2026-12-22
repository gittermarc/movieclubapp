# Filmjahr · PR 08/09 · Hochformat, Vorschau und Teilen im richtigen Fenster

22.12.2026 · filmfreaks · iOS 26 · iPhone und iPad

## Bedienung

1. Im Rückblick eine neue Karte öffnen. Die Auswahl beginnt bei „Karte · 4:5“. Vor der Vorschau kann „Story · 9:16“ gewählt werden. Die kleinen Rahmen zeigen das Verhältnis. Das Häkchen und der VoiceOver-Auswahlstatus kennzeichnen die Wahl auch ohne Farbe.
2. Highlights und bei zulässigem Titel gegebenenfalls das freigegebene Cover wählen. Der Formatwechsel verändert weder Text noch Auswahlgrenze oder Einwilligung. Das Kinomotiv funktioniert mit null bis drei Highlights. Für fremde Filmplakate ist weiterhin keine Weitergabeerlaubnis im Projekt belegt. Nur die isolierte Variante schaltet das eigene Flut-Plakat frei.
3. „Vorschau erstellen“ erzeugt die eine gewünschte Datei. Die Vorschau zeigt Format und Motiv, die maßstäbliche Grafik und eine einzige vollständige Lesefassung. Längere Seiten lassen sich scrollen. Die Bildbreite ist auf 540 Punkte begrenzt. Eine Drehung oder ein Wechsel der Fenstergröße verändert ausschließlich die Darstellung.
4. „Auswahl ändern“ verwirft die Vorschau und erhält die gültige Auswahl. Eine andere Geometrie, auch während der Erstellung, beendet den bisherigen Auftrag sofort. Ein erneuter Versuch erfordert eine neue Aktion. Beim Verlassen des Editors verfällt die Auswahl.
5. „Karte teilen“ bietet genau die vorher geprüfte PNG über die vorhandene iOS-Freigabe an. Das Ziel bestimmt die Person im Systemdialog. Die App bestätigt weder eine Veröffentlichung noch eine erfolgte Zielablage.

## Gestaltung und Grenzen

Die Bildsprache folgt der [Designstudie](TMC_FILMJAHR_DESIGN/Gestaltung.md). Die neue Komposition entsteht direkt aus Text, Motiv und gewählten Angaben. Die bisherige 4:5-Karte wird weder als Vorstufe gezeichnet noch als Vorlage zugeschnitten.

| Eigenschaft | Karte | Story |
| --- | --- | --- |
| Ziel in Pixeln | 1080 × 1350 | 1080 × 1920 |
| Sicherer Textbereich ab linker oberer Ecke | x 86 bis 994, y 66 bis 1238 | x 86 bis 994, y 240 bis 1660 |
| Beginn der Bühne im größten Layout | y 300 | y 502 |
| Höhe für Kinosaal oder Cover im größten Layout | 540 | 612 oder 660 |
| Abriss im größten Layout | y 872 | y 1182 |
| Arbeitsfläche, vier Byte je Pixel | 5.832.000 Byte | 8.294.400 Byte |
| Obergrenze für die PNG | 7.290.000 Byte | 10.368.000 Byte |

Die Story trägt oben eine Filmrolle und unten einen perforierten Filmstreifen. Die äußeren Zonen mit 240 beziehungsweise 260 Pixeln Höhe sind eine interne Reserve für Bedienelemente anderer Apps. Eine universelle Zusicherung für die Oberfläche jedes Empfängers ist damit nicht verbunden. Die Zahl und ihre Bedeutung liegen auf der freien Leinwand. Die Kinoillustration wird um die Mitte bei unverändertem Verhältnis 2:1 gerahmt. Im zweiten Motiv steht die Zahl neben dem größeren gedrehten Rahmen. Auch dessen gedrehte Außenkanten bleiben im sicheren Story-Bereich.

Fünf Anordnungen ermöglichen einen höheren Abriss oder breitere Textzeilen. Core Text misst die tatsächlichen Zeichen und Ersatzschriften. Die Grenzen für mindestens 32 Pixel Schriftgröße, Kontrast von mindestens 7:1, höchstens zwölf Zeilen und 4096 UTF-16-Einheiten je Wert bleiben bestehen. Reicht der Platz nicht aus, bleiben der vollständige Text und die bewusste Korrektur verfügbar.

## Technische Entscheidungen

- YearInReviewCardGeometry enthält nur die zwei festen Geometrien. Die Werte hängen am aktuellen Entwurf, Auftrag, geprüften Ergebnis und Freigabeticket. Die Inhaltsfelder und YearInReviewPreviewVersion.format für die Textrevision bleiben unverändert. Die bisherige Layoutrevision 2 behält die 4:5-Komposition. Die zusätzliche Geometrie unterscheidet den Hochformatauftrag.
- YearInReviewPreviewOrder prüft den Auftrag einschließlich Geometrie, Inhalt, Version, Motivrevision und Bedienidentität. Bei einem Formatwechsel sperrt der bestehende Reset synchron die Freigabe und verwirft die laufende Arbeit. Ein verspäteter Erfolg oder Fehler bleibt auch nach 4:5 → 9:16 → 4:5 ungültig.
- YearInReviewRasterWorker verarbeitet beide Formate auf demselben seriellen Actor. Vor großen Allokationen prüft er Abbruch und Vorgaben. Die Größenbegrenzung kommt vom Auftrag. Die Prüfung umfasst IHDR, die Positivliste für PNG-Blöcke, die Bildinformationen vor der Dekodierung und die endgültigen Pixelmaße. Die Vorschau hält die bereinigten Originalbytes und genau deren dekodiertes Bild.
- YearInReviewShareTicket prüft zusätzlich die gewählte Geometrie und die Bildmaße bis zum späteren Abruf. YearInReviewShareRoute.owns, der Quellbutton und die Reservierung des AppRatingHandoffCoordinator bleiben an dieselbe Statistiköffnung gebunden. Auf dem iPad verwendet WindowActivitySheet die Quellansicht mit dem bestehenden dynamischen Bezug auf deren Grenzen. Es wird kein anderes Fenster gesucht.
- Die Freigabe enthält eine Repräsentation public.png mit einem neutralen Namen wie Filmjahr-2026.png. Keine zweite Kodierung, URL, Nachricht, direkte Veröffentlichung oder temporäre Übergabedatei. Ein gemeldetes Ergebnis beendet Datenabrufe. Die Reservierung endet erst mit dem tatsächlichen Dialogende. Ein Abbruch lässt die gültige Vorschau bestehen. Fehler erlauben einen bewussten neuen Versuch. Ein Widerruf kann bereits abgerufene Kopien nicht zurückholen.
- YearReviewMeasurementCard behält den bisherigen Nachweis für genau eine Standardkarte mit 1080 × 1350 Pixeln, unveränderter Lesefassung und identischem Vorschauobjekt am Freigabeticket. Der Messadapter weist einen spekulativen Story- oder Coverauftrag zurück. Messdaten, Projektdatei, Scheme und Testplan bleiben unverändert.

## Prüfungen und Ergebnisstand

Der Prüfstarter nutzt die konkret ermittelten Suiten und Methoden im deutschen Testplan. Der allgemeine UI-Standardlauf der Projektwerkzeuge bleibt unverändert. Die Zahlen in der Tabelle sind Sollwerte für den Mac.

| Menü | Auswahl |
| --- | --- |
| 1 · Unit, iPhone | 153 Suiten, 625 Methoden, 728 Ausführungen |
| 2 · UI, iPhone | 13 Suiten, 63 Tests, 52 lokale Aufnahmen |
| 3 · UI, iPad | 13 Suiten, 63 Tests, 52 lokale Aufnahmen |
| 4 · Optional, iPhone | Früherer AX5-Einzeltest für „Film ab!“, bereits in 2 und 3 enthalten |

Die Matrix umfasst je Perspektive und Geometrie 15 Kinokarten und sieben ausdrücklich zugelassene Coverkarten. Insgesamt sind es 88 Varianten. Die Pixelprüfungen kontrollieren das konkrete Format, die motivtypischen Bildbereiche, die vollständigen Zeichen und den Kontrast. Gegenproben betreffen vertauschte Formate, eine falsche Breite, ein quadratisches Bild, Metadaten, Übergröße, fehlenden Text, überlange Titel und leere Daten. Die Layoutprüfungen umfassen auch 1 und 5000 Filme und ein abgeschlossenes Vorjahr.

PreviewRace prüft verspätete Ergebnisse und Fehler, abgebrochene lokale Bildabfragen und alte Bedienelemente. ShareItem, ShareSession, ShareGeometry, ShareStore, ShareWindow, ShareHandoff und die Unterbrechungstests prüfen die exakten Bytes, eine zurückgehaltene Datenabholung nach Gruppen- oder Profilwechsel, Mehrfachtipps, zwei unabhängige Fenster, eine abgelöste Taste und den Unterschied zwischen Ergebnis und Ende. Die Jahreswechselprüfung übergibt die jeweilige Karte in beiden Formaten an den lokalen Empfänger.

Die neun parametrisierten Hostingmethoden planen 5.632 Prüfungen bei 280, 320, 768 und 1024 Punkten Breite. Die Vorschaugruppe wird als Container erfasst. Bild, Formatangabe, vollständige Lesefassung und Aktionen müssen darin einzeln erreichbar bleiben. Die UI-Fälle für Preview, Share, Journey und Ticket prüfen auch die Wiederöffnung, AX5, 320 Punkte Breite, Drehung und eine einzige Vorschau ohne zusätzlichen Bildabruf.

### Lokale Aufnahmen

Die isolierten UI-Fälle verwenden die synthetische September-Historie, das eigene Testmotiv und den lokalen PNG-Empfänger. Die neuen Aufnahmen tragen das Präfix PR08-. Sie bleiben im lokalen Ordner Bilder und in Tests.xcresult. Das gefilterte Ergebnis-ZIP enthält die Prüfwerte und die Auswahl.

| Aufnahme | Kontrolle |
| --- | --- |
| Formatwahl | Eindeutige Auswahl und erreichbare Tasten bei größter Schrift |
| Story-Kinosaal und Abriss-Kinosaal | Filmrolle, Filmzahl, Skyline und lesbare Angaben auf dem hellen Abriss |
| Story-Siegercover und Abriss-Siegercover | Gerahmtes Flut-Plakat, zugehöriger Titel und persönliche Highlights |
| Story-Schmal | Maßstäbliche Darstellung bei 320 Punkten Breite |
| Karte-Nach-Wechsel | Rückkehr zu 4:5 nach einer eigenen, erneut angeforderten Vorschau |
| Story-AX5 | Vorschau bei maximaler Schrift mit scrollbarer Lesefassung |

### Nachweisgrenzen

Statisch geprüft wurden der Abgleich mit dem integrierten PR07-Stand, Swift-Syntax, Testauswahl, Geometrie und Paketinhalt. Die vier vorhandenen Python-Werkzeugsuiten bestanden hier 98 Tests. Die Prüfung des Installers verwendet eine Projektkopie. Simulierte Xcode-Antworten prüfen die vier Startmodi und Fehlerfälle einschließlich unvollständiger Ergebnisse, Warnungen, Sprache und Bilderexport. Diese Simulationen liefern keine nativen Testergebnisse.

Die tatsächlichen PR08-Builds, Swift-Warnungen, Core-Text- und PNG-Prüfungen sowie die beiden UI-Läufe stehen offen. Zum Vergleich meldete der native PR07-Unit-Lauf 71 Swift-Warnungen und keine in der damaligen Lieferung. Für PR08 sind testsPassed, accepted und deliveryWarnings separat auszuwerten.

## Praxischeck

1. Auf iPhone und iPad beide Formate in beiden Perspektiven mit VoiceOver durchgehen. Auswahlstatus, einmalige Lesefassung, Titelkorrektur, große Schrift und vollständigen Abriss prüfen.
2. Auf dem iPad zwei Fenster öffnen. In einem 4:5, im anderen 9:16 wählen. Den echten Teilen-Dialog an der sichtbaren Taste öffnen, Gerät drehen und Fensterbreite ändern. Verankerung und Zuordnung zum richtigen Fenster kontrollieren.
3. Abbrechen und denselben gültigen Stand erneut anbieten. Nach „Auswahl ändern“ muss erst eine neue Vorschau erstellt werden. Nur mit geeigneten Testdaten eine selbst gewählte lokale Ablage prüfen. Bildgröße, Dateityp und gewählten Inhalt am Ziel kontrollieren.
4. Die isolierten Tests bestätigen keine tatsächliche Ablage, Auslieferung an eine fremde App oder Erlaubnis zur Weitergabe fremder Cover.

## Commit

    feat(filmjahr): Hochformat ergänzen und geprüfte PNG im Ursprungsfenster teilen
