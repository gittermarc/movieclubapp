# Filmjahr · PR 07/09 · Illustriertes Kinoticket und freigegebenes Siegercover

22.12.2026 · filmfreaks · iOS 26 · iPhone und iPad

## Welches Motiv entsteht?

Die Jahreskarte bleibt eine eigenständige PNG mit 1080 × 1350 Pixeln. Die Vorschau zeigt die dekodierte Datei, die der vorhandene Freigabeweg anschließend unverändert anbietet. Ein zweites Seitenverhältnis gehört zu PR08.

- Das Kinomotiv nutzt die feste Illustration FilmjahrKinosaal aus PR01. Die Filmzahl und ihre Bedeutung stehen auf der Leinwand über der New Yorker Skyline. Kopf, Jahreszahl und heller Abriss unterscheiden Club und persönliche Sicht durch Beschriftung sowie Apricot und Mint. Auch die Auswahl ohne Highlights ergibt eine vollständige Karte.
- Das Covermotiv setzt die große Zahl auf einen Strahlenhintergrund. Rechts steht ein leicht gedrehtes, gerahmtes Poster des ausgewählten Spitzenfilms. Der dazugehörige Titel gehört zum Abriss. Beide Motive setzen Texte, Bild und Schmuck beim Rendern neu zusammen.

## Was wird freigegeben?

Karteninhalt 1 und Textformat 1 bleiben erhalten. Motivfreigabe 1 und Ticketlayout 2 ergänzen den [Rückblickvertrag](../Contracts/YEAR_IN_REVIEW_CONTRACT.md). Die vier bisherigen Optionen ergeben je Perspektive 15 Kombinationen einschließlich der leeren Auswahl. Sieben davon enthalten den Titel. Nur für diese sieben kann eine zusätzliche Bildentscheidung getroffen werden. Die Auswahlgrenze bleibt bei drei Highlights.

YearInReviewCardFacts und YearInReviewCardProjector halten die UUID des eindeutigen zugelassenen Gewinners neben dem Editor. Der fünfteilige Karteninhalt und der Lesetext enthalten keine Bildreferenz. Die Zulassung sucht nie nach dem Titel. Bei zwei gleichnamigen Filmen mit unterschiedlichen Ergebnissen in Club und persönlicher Sicht zählt jeweils nur die tatsächliche Film-UUID der gewählten Perspektive.

**Offene Quellenfreigabe.** Für die Weitergabe fremder Filmplakate in einer automatisch erzeugten und teilbaren Karte ist in diesem Projekt keine Erlaubnis belegt. Das gilt auch für aus TMDb stammende Bilder im lokalen Cache. Die reguläre App bietet deshalb den Kinosaal mit oder ohne zulässigen Titel an. Der anfangs ausgeschaltete Schalter „Filmcover hinzufügen“ erscheint nach Titelwahl mit einem Hinweis auf die fehlende Freigabe und bleibt in diesem Fall gesperrt.

Eine künftige freigegebene Quelle muss das konkrete Motiv für diesen Verwendungszweck belegen und der injizierten YearInReviewCoverPolicy für die lokale Film-UUID und den exakten Posterpfad eine stabile Freigabe liefern. Sie muss die bisherige Freigabe vor jeder Änderung und jedem Entzug widerrufen. Für die isolierte Abnahme ist ausschließlich das selbst gezeichnete Plakat „Flut“ der synthetischen Filmnummer 13 zugelassen. Die übrigen lokalen Plakate bleiben gesperrt.

## Vom Editor zur Datei

1. Titel auswählen und das Bild bei vorhandener Freigabe separat einschalten. Das Öffnen und Ändern der Auswahl liest keine Poster. Die Vorschau beginnt erst mit der ausdrücklichen Aktion.
2. YearInReviewCoverRead prüft Jahr, Perspektive, gegebenenfalls Mitglied, lokale Film-UUID und Posterpfad am bestehenden Katalog. Angefragt wird eine lokale Darstellung für 480 × 720 Pixel über die Größenstufen aus PR01. Es gibt keinen Pfadwechsel über Metadaten und keinen Netzabruf. Abgebrochene Arbeiten zählen bis zum Ende zu den beiden verfügbaren Plätzen je Öffnung.
3. Der Renderer bekommt die freigegebenen Inhaltswerte, Version und gegebenenfalls das vorbereitete Bitmap. UIKit liefert für den Kinosaal am MainActor nur die vorhandene Bildreferenz. Der fensterübergreifende Rasterworker übernimmt Pixelverarbeitung, Core Text, Core Graphics, Kodierung und Rücklesen. Vor großen Allokationen prüft er den Abbruch. Die Messung fordert weiter genau eine Standardkarte im Format 4:5 an.
4. Die Karte durchläuft die bisherigen PNG-Prüfungen. Sie ist deckend, sRGB, 8 Bit je Kanal. Die Anzeige ist dekorativ. Im Editor gibt es eine vollständige zugängliche Lesefassung. Motiv, Auftrag, Bedienidentität, aktuelle Vorschau und Berechtigung bleiben bis zur Abholung derselben Bytes gebunden.
5. „Auswahl ändern“ verwirft die Vorschau. Die Titelabwahl löscht gleichzeitig die Bildwahl, auch bei einer Fehlerkorrektur. Wird das Bild entzogen oder fehlt es lokal, braucht es eine bewusste Korrektur oder einen zulässigen Neuversuch. „Kinosaal wählen“ erlaubt die Rückkehr zum ersten Motiv mit Titel. Erst eine neue Vorschau kann wieder geteilt werden. Ein zurückgekehrter Kontext oder identischer Text belebt keine frühere Aktion.

## Automatisierte Abnahme auf dem Mac

PRUEFEN.command verwendet die konkreten Listen des Pakets im Testplan TMC-Deutsch. Die folgenden Zahlen beschreiben die Auswahl für PR07. Es liegen noch keine nativen PR07-Ergebnisse vor.

| Reihenfolge | Geplanter Umfang |
| --- | --- |
| 1 · Unit auf dem iPhone | 151 Suiten, 605 Methoden, 705 Ausführungen |
| 2 · UI auf dem iPhone | 13 Suiten, 59 Tests, 44 lokale Aufnahmen |
| 3 · UI auf dem iPad | 13 Suiten, 59 Tests, 44 lokale Aufnahmen |
| 4 · Optionaler Einzeltest | Früherer AX5-Fall aus PR04-FIX01, bereits in 2 und 3 enthalten |

Die vorhandenen Prüfungen zu Inhalt, Datenschutz, Berechtigung, Editor, Vorschau, PNG, Übergabe und Kontextwechsel bleiben Teil der Auswahl. Die neuen Tests ergänzen folgende Nachweise.

- CoverAdmission, CoverLifetime und CoverShare prüfen fehlende und falsche Freigaben, Gleichstand, gleiche Titel verschiedener IDs, fehlende Pixel, Korrektur, Entzug bei aktivem Empfänger, späte Erfolge und Fehler sowie A → B → A. Die Zähler der isolierten Bildquelle unterscheiden Auswahl, Versuch und Abbruch.
- TicketLayout, TicketTitle und TicketArtwork prüfen unter anderem 1 und 5000 Filme, Vorjahr, Stichtag, tatsächliche Glyphen, Unterlängen, Ersatzschriften, RTL, Emoji, lange Werte, die fünf Layoutvarianten und die zweidimensionalen Grenzen. Die Abstände betragen seitlich 86 und oben 66 Pixel. Texte enden spätestens bei y = 1238. Die Mindestgröße beträgt 32 Pixel.
- TicketMatrix rendert und dekodiert 30 Kinokarten und 14 Coverkarten. Die Prüfung vergleicht Text, Lesereihenfolge und sichtbare Zeichen mit den erwarteten Zeilen. Sie ermittelt den Kontrast von mindestens 7:1 auf dem jeweiligen Hintergrund. Die Gegenproben entfernen den gesamten Text oder allein den Spitzenfilmtitel. Die bestehenden Metadaten- und Byteprüfungen bleiben wirksam.
- Neun Hostingmethoden planen zusammen 4.608 Layoutprüfungen bei 280, 320, 768 und 1024 Punkten Breite. Hinzugekommen sind fehlende und entzogene Bilder je Perspektive. Die vollständigen UI-Läufe schließen auch die fünf PR06-Fälle ein.

## Sichtprüfung mit lokalen Daten

YearInReviewTicketUITests verwendet die September-Testgruppe und je nach Fall die lokale Standardvariante oder die ausdrücklich aktivierte Testfreigabe. Die Aktionen laufen ohne echte Dienste und ohne Systemfreigabe. Die Aufnahmen liegen nach dem Lauf im lokalen Ordner Bilder und im Testbündel. Das gefilterte Ergebnis-ZIP enthält keine privaten Rohprotokolle oder Bilddateien.

| Aufnahme je Gerät | Was sichtbar sein soll |
| --- | --- |
| PR07-Kinosaal | Club mit fünf Filmen, Skyline und lesbarem Abriss trotz fehlender Quellenfreigabe |
| PR07-Freigabe | Persönlicher Titel und separat gewähltes Cover mit Hinweis vor dem ersten Bildzugriff |
| PR07-Siegercover | Vier Filme mit eigenem Beitrag, gerahmtes Flut-Plakat, passender Titel und mintfarbene Akzente |
| PR07-Grosse-Schrift | Neue Vorschau bei AX5 nach abgebrochenem Zugriff und verspäteter Rückgabe |
| PR07-Ohne-Highlights | Kinosaal ohne gewählte Zusatzangaben nach fehlendem lokalen Bild und ausdrücklicher Korrektur |

## Prüfstand und offene Praxis

Die statische Prüfung und die Simulationen des Paketwerkzeugs sind von den nativen Tests getrennt. Lokal wurden Projektvorgaben, Dateiauswahl, Swift-Syntax und die Python-Werkzeuge geprüft. Die Paketprüfung verwendet Projektkopien und simulierte Werkzeugantworten für Installation, Wiederholung, Konflikte, Prüfmodi und Ergebnisdateien. Sie ersetzt keinen Build.

Auf dem Mac sind Build, Warnungsvergleich, Unit und beide vollständigen UI-Läufe offen. In Ergebnis.json getrennt prüfen, ob der Testbaum vollständig bestanden ist und ob Warnungen oder Diagnosen die automatische Abnahme verhindern. Am Gerät zusätzlich Fokusfolge und einmalige Lesefassung mit VoiceOver, große Schrift, Bildausschnitte, schmale iPad-Fenster und die tatsächliche Systemübergabe einer freigegebenen Kinokarte prüfen. Der isolierte Übergabeempfänger deckt die externe Ziel-App nicht ab.

## Commit

    feat(filmjahr): Jahreskarte mit Kinosaal und getrennter Coverfreigabe gestalten
