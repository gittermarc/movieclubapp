# TMC-FILMJAHR · PR 01/09 · Lokale Bilder und Gestaltung

21.12.2026 · iOS 26 · App und Scheme `filmfreaks`

Der bisherige Jahresrückblick bleibt sichtbar. Dieser Schritt liefert die lokale Bildversorgung für spätere Szenen. Er ändert weder die Jahreszahlen noch das bisherige Ticket, dessen Freigabe oder den Sammlungsexport. Der eingereichte Stand enthält Rückblick PR09 FIX01 und Export PR08 FIX01. Für beide bleiben die bisherigen Nachweise und offenen Praxisprüfungen maßgeblich.

## Vom geöffneten Jahr zu den Pixeln

1. `FilmfreaksLiveAppRoot` gibt der Shell den verzögert auflösenden `YearInReviewImageClient.production`. Erst `YearInReviewDestination.onAppear` reicht den Client über `YearInReviewOpening.start` an das Modell dieser Öffnung. Wiedererscheinen ersetzt weder Modell noch Client. Die isolierte Shell, die Messwurzel und der Standard für Vorschauen liefern lokal keinen Treffer. Das gilt auch beim direkten Start durch die v1-Messung.
2. `YearInReviewJob.compute` verwendet weiterhin `YearInReviewWork` und seinen optionalen Index. `publish` prüft Quelle, Kader und Tag. `YearInReviewPersonalJob` behält seine eigenen Prüfungen und Titelbeispiele. Index, Ergebnis und beide Berichte bekommen keine zusätzlichen Felder. Öffnen und Berichtswechsel führen keine Bildabfrage aus.
3. Der spätere Aufrufer erfasst `model.imageAccess` bei der gültigen Ansicht. Für jeden Platz wählt er lokale Film-UUID, Bildart, Punktgröße und Displaymaßstab. `YearInReviewImagePlan` enthält die aktuelle und optional die folgende Szene mit je einem optionalen Monat. `model.prepareImages(_:access:)` liefert bei gültiger Aktion eine Auftrags-ID, auch für eine leere Auswahl. Eine ungültige Aktion liefert `nil`. Die Ermittlung der Szenen und der sichtbare Auslöser folgen später.
4. Eine Szene hat höchstens sechs Eingabeplätze. Damit passen sowohl die fünf Poster des Vorspanns als auch drei Porträts samt drei Postern aus der [Studie](TMC_FILMJAHR_DESIGN/Gestaltung.md). Die Reihenfolge kommt vom Aufrufer. Nur die ersten sechs Plätze je Szene werden berücksichtigt. Verbotene Plätze bleiben leer. Die Abfrage auf dem Jahresindex selbst hat keine Sechsergrenze.
5. Die erste zugelassene Anfrage erfasst die noch unveränderten Listenreferenzen unter derselben Freigabe wie der Bericht. `YearInReviewSource.imageCatalog(for:)` gleicht die beiden Aktivierungen und die Revision ab. Die bestehende Beobachtung entwertet den Index bei jeder Kaderveröffentlichung. Der Actor übernimmt nur die Gesehen-Referenz und den flüchtigen Index. Bei Bedarf geht er einmal über die bereits indizierten lokalen IDs, überspringt undatierte Einträge und speichert nur Bildkandidaten. Der Cursor kann nach Abbruch weiterlaufen. Die Rohreferenz entfällt nach dem Durchgang, der Katalog beim Verlust des Index.
6. `YearInReviewImageQuery` prüft nur angeforderte IDs in der ausgewählten Jahresmenge. Persönlich gilt ausschließlich das nach bewusster Wahl bestätigte Mitglied und dessen Beitragsmenge. Bei Monatsbindung ist zusätzlich die Monatsmenge erforderlich. Beispiel aus der isolierten Historie vom 30.09.2026. A hat im März einen Text zu „Nebel“. Dieser Film fehlt in den persönlichen Spitzenbeispielen und ist trotzdem für A im März zulässig. B darf ihn persönlich nicht abrufen. Auch der Jahresvergleich erlaubt keine Bilder aus einem anderen Jahr.
7. `model.imageState(for:in:ticket:)` prüft den Platz der aktuellen oder folgenden Szene sowie die Gültigkeit erneut. `.empty` bedeutet hier kein zugelassener Platz, `.loading` steht für ausstehende Arbeit, `.unavailable` für einen zulässigen Platz ohne nutzbares Bild und `.ready` liefert die vorbereitete Bitmap. Kein altes Bild als Platzhalter halten. Bei einem Wechsel den aktuellen Zugriff neu lesen. `cancelImages(ticket:)` beendet nur den noch passenden Auftrag.

## Arbeit und Entwertung

Die Sitzungswarteschlange zählt je Öffnung höchstens zwei laufende Vorbereitungen. Eine abgebrochene Arbeit belegt ihren Platz bis zur tatsächlichen Rückkehr. Film-UUID, Bildart einschließlich Personen-ID und Zielpixel bilden den Schlüssel. Ein durchgehend zugelassener Platz kann von der nächsten in die aktuelle Szene wechseln. Ein zwischenzeitlich entfernter Verbraucher verliert seine ID. Neu ausgewählte Plätze können keine alten Rückgaben übernehmen. Ein Bildfehler beeinflusst keinen anderen Platz.

Die Aktions-ID wechselt auch bei kurzer Lesesperre ohne Kartenentwurf. Die Bildaufträge verwenden weder `YearInReviewModel.task` noch `clubGeneration` für ihren Ablauf. Der Beobachter entzieht in den synchronen Rückrufen zunächst Rechte, bevor ein späterer Auftrag neue Daten lesen darf. Die Kontrolle umfasst die ursprüngliche Modellgeneration dieser Öffnung, Leserecht, beide Aktivierungen, Filmrevision, Kader, Tag mit Zone, Jahr, Perspektive, Profilaktivierung und Betriebsmodus. Die Auswahl der Karte beendet den Szenenauftrag. Ein anderes Fenster, ein laufender regulärer Bildabruf und die Cacheinhalte bleiben unberührt.

## Lokale Quellen

- Bei Postern zuerst den geprüften lokalen Namen versuchen. Bei Bedarf nur `.movieDetails(movieID:)` mit `readRetainingBytes` lesen. Erforderlich sind positiver übereinstimmender Schlüssel und Payload, kein Negativtreffer, ein Erstellzeitpunkt bis jetzt und `fresh` oder `stale` gemäß bestehendem Vertrag. Für diese Prüfung gilt die Cache-Uhr. Der historische Jahresstichtag bestimmt die Filmzuordnung. Ungültige Bytes bleiben unangetastet.
- Für Poster die vorhandenen Breiten 92, 185, 342 und 500 verwenden. Für Szenenbilder den direkten Hintergrund und höchstens eine abweichende sichere Alternative über `bestBackdropURL` prüfen. Die Schlüssel sind 300, 780, 1280 und Original. Für Porträts müssen indizierte Besetzung und gespeicherter Cast dieselbe positive Personen-ID enthalten. Der Beleg enthält nur diese Personen-ID. Bei Postern und Hintergründen bleibt die Personenmenge leer. Die vorhandenen Personenpfade verwenden 92, 185 und 500. Keine Suche über Namen oder Titel.
- Die Zielgröße berücksichtigt für Poster und hochformatige Profilfotos 2:3, für Szenenbilder 16:9. Der vorhandene Pixelhelfer rundet auf seine Stufen und begrenzt jede Achse. Die Darstellung kann später den tatsächlichen Ausschnitt wählen.
- `ImageCacheStore.localPreparedImage` prüft den exakten Prepared-Schlüssel, vorhandene Rohdaten im RAM und die reguläre Hashdatei. Pro Kandidat gibt es nur eine gezielte Probe. Ein Treffer im Prepared-Speicher verwendet dessen übliche Zugriffsreihenfolge. Kein Verzeichnisaufbau, Nachladen, Beitritt zu Flights, Disk-Touch, Aufräumen, Schreiben oder Befüllen bei einem Fehltreffer. `ImagePreparationWorker` bereitet Rohdaten außerhalb des MainActors auf. Eine andere Cache-Epoche verwirft den laufenden Versuch einschließlich weiterer Varianten.

## Ressourcen

Die [Gestaltungsreferenz](TMC_FILMJAHR_DESIGN/Gestaltung.md), die vier Bilder unter [Referenz](TMC_FILMJAHR_DESIGN/Referenz) und der [Testbildbogen](TMC_FILMJAHR_DESIGN/Testmotive/Filme-und-Portraets.png) bleiben außerhalb aller Targets. Im App-Target liegen `FilmjahrKinosaal` mit 1774 × 887 Pixeln sowie fünf TTF-Dateien und vier OFL-Lizenzen in `YearInReview/Fonts`. Die synchronisierten Ordner sind den bestehenden App- und Testtargets zugeordnet. Die vorhandene Info.plist wird für Debug und Release verarbeitet und enthält jetzt `UIAppFonts`. Keine Änderung der gewählten App-Typografie.

| Familie | PostScript-Namen | Lizenz |
| --- | --- | --- |
| Bebas Neue | BebasNeue-Regular | OFL-bebas-neue.txt |
| DM Mono | DMMono-Regular | OFL-dm-mono.txt |
| DM Sans | DMSans-Regular, DMSans-Bold | OFL-dm-sans.txt |
| Playfair Display | PlayfairDisplay-Italic | OFL-playfair-display.txt |

## Prüfstand

| Ebene | Geprüft oder noch offen |
| --- | --- |
| Statisch | 16 Designoriginale bytegenau, Schriftmetadaten, Asset, Registrierung, Targetzuordnung, Swift-Grammatik mit Tree-sitter, unveränderte bisherige Tests und v1-Prüfsummen. Eine isolierte Messkopie ließ sich mit dem vorhandenen Werkzeug anlegen. |
| Lokale Werkzeugtests | Die bestehenden Python-Suiten für Simulator, Rückblick, Leistung und Empfehlungen liefen mit 48, 21, 14 und 15 erfolgreichen Tests. Sie verwenden unter anderem simulierte Xcode-Antworten. |
| Paket | Vorprüfung und Installation in einer Kopie einschließlich Sicherung, Wiederholung, Konflikten, Rücknahme und Dateivergleich. Simulierter Prüfstarter einschließlich Sprachprüfung, Fehlerausgabe, unvollständiger Auswahl und Ergebnis-ZIP. |
| Auf dem Mac offen | Debug-Kompilierung, Swift-Typprüfung und Warnungen, Ressourcen im gebauten App-Bundle, die ausgewählten Unit-Tests einschließlich realer ImageIO-Decodes und der Release-Build. Keine gemessenen Laufzeiten oder behaupteten nativen Erfolge. |

Die Auswahl in `PRUEFEN.command` umfasst die neuen Suiten und die zugeordneten Regressionen. Bei der Prüfung sind folgende Schwerpunkte maßgeblich.

| Neue Suiten | Nachweisziel |
| --- | --- |
| YearInReviewImageCatalogTests, YearInReviewImageQueryTests | Zulassung einschließlich Textfilm, Monat, fremder und doppelter UUIDs, frische Aktivierungen und ein unterbrechbarer Durchgang |
| YearInReviewImageSpecTests, YearInReviewImageClientTests, YearInReviewImageMetadataTests | Bildarten, Pixel, fehlende oder beschädigte Bytes, Detailfrische, Besetzung, zulässige Pfade und null Transport |
| LocalPreparedImageTests, LocalPreparedImageRaceTests | Prepared-, RAM- und Disk-Proben, keine Wartung, laufender regulärer Verbraucher, Löschung und Abbruch während der Aufbereitung |
| YearInReviewImageModelTests, YearInReviewImageDetailTests, YearInReviewImageQueueTests, YearInReviewImageRevocationTests | Echte Öffnung bis zur Bitmap, fehlende Storepublikationen, Indexwiederverwendung, zwei Slots, zwei Fenster, Rundläufe, Reparatur und kurze Unterbrechungen |
| YearInReviewDesignResourceTests | Isolierter App-Host, tatsächliche Assetgröße, gebündelte Lizenzen und PostScript-Namen in CGFont und UIFont |

## Reihenfolge auf dem Mac

Zuerst `INSTALLIEREN.command` im entpackten Paket starten und den Ordner mit `filmfreaks.xcodeproj` wählen. Dann `PRUEFEN.command` für denselben Ordner auf einem vorhandenen iPhone-Simulator ab iOS 26 mit Deutsch an erster Stelle ausführen. Die Sollauswahl steht in `UNIT_AUSWAHL.json`. Das Ergebnis-ZIP trennt Testbestand und Umgebungsbefunde. Danach den Release-Build prüfen. Die sichtbare Oberfläche bleibt in PR01 unverändert. Die visuelle Prüfung mit und ohne Motive auf iPhone und iPad folgt mit den ersten sichtbaren Szenen. Die bestehenden Praxisnachweise für Ticket und Export bleiben eigenständig.

## FIX01 · Testbuild und Prüfstarter · 21.12.2026

Der erste eingereichte Debug-Lauf endete mit Xcode-Code 65 vor der Testausführung. Im Metadatentest war die Konstante `future` im selben Block zweimal deklariert. Beide Zeitabstände von einer und 60 Sekunden bleiben in einer Schleife mit je eigener Bindung geprüft. Die reine Erweiterung von `YearInReviewImageSpec` ist explizit `nonisolated`. Das betrifft die drei gemeldeten MainActor-Warnungen beim Ermitteln der URL-Kandidaten. Die 27 übrigen Warnungen betreffen unveränderte Dateien.

Der Prüfstarter setzt bei leerem Ergebnis keinen Geräteeintrag oder Testplan mehr voraus. Bei einem Buildabbruch gibt er den Xcode-Status und gefilterte Swift-Fehler aus. Für einen vollständigen Lauf bleiben Geräte-, Plan-, Methoden- und Parameterprüfung erhalten. Die Auswahl ist unverändert. Im eingereichten Lauf blieb Deutsch zuerst und die Reihenfolge unverändert, ohne CFPreferences-Fehler.

Die lokale Kontrolle vergleicht die Swift-Deklarationen mit dem PR01-Paket. Die Werkzeugprüfung simuliert unter anderem den gemeldeten Abbruch mit leerem Ergebnis und Code 65. Der native Debug-Lauf mit FIX01 ist noch offen.
