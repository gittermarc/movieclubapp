# Filmjahr 04/09 · Clubrätsel, Filmgenres und Spitzenfilm

Stand 21.12.2026 · Basis PR01 bis PR03 einschließlich aller Fixes · Target und Scheme `filmfreaks`

## Der Weg durch „Unser Jahr“

Bei ausreichend Daten folgen auf den Vorspann und den Filmkalender drei neue Kapitel. „Geteilte Meinungen“ beginnt mit einer Frage oder direkt mit dem Ergebnis. „Unsere Filmwelt“ zeigt die häufigsten Genres. Die Auszeichnung gilt dem bestbewerteten Film oder mehreren gleichauf liegenden Filmen. Die Jahreskarte schließt den Durchlauf ab. Die Leiste und die Kapitelübersicht zählen nur die tatsächlich verfügbaren Szenen. „Mein Jahr“ bleibt bei der bisherigen Folge.

„Auflösen“ zeigt das Ergebnis ohne eigenen Tipp. Mit „Überspringen“ bleibt die Frage beim Zurückblättern offen. Wer auf ein Poster tippt, sieht auch bei einem falschen Tipp die richtige Antwort. Das Ergebnis bleibt beim Blättern im selben Durchlauf erhalten. „Noch einmal“ beginnt vorn, entfernt die Auflösung und verschiebt die Lösung um einen Platz. „Alle Zahlen“ führt zur ausführlichen Auswertung. Der Karteneditor wird weiterhin über `openCard(generation:)` geöffnet.

## Welche Daten die Szenen verwenden

YearInReviewJob erzeugt die Szenenbelege im selben abbrechbaren Hintergrundauftrag wie den ausgewählten Clubbericht. Grundlage sind dessen unveränderte Ranglisten, der zugehörige Index und die geordneten Monatszeilen des Kalenders. Der Rechner und die Bereinigung der Beiträge bleiben unverändert. Die Projektion übernimmt die Anzahl aller Führenden und höchstens drei gleichwertige Beispiele je Kategorie. Sie prüft deren Belege gegen das Original. Kapitelwechsel, Auflösung und eintreffende Bilder benötigen keinen neuen Bericht.

| Film am 30. September 2026 | Individuelle Zahlen | Filmwertung | Rolle im Durchlauf |
| --- | --- | --- | --- |
| Brücke | 8 und 10 | 8 aus einem Fazit | Als Alternative vergleichbar. Eine gewertete Stimme reicht für den Preis nicht aus. |
| Hafen | 6, 8 und 10 | 8 aus drei Fazits | Größte Populationsstreuung mit rund 1,633. |
| Flut | 9, 9 und 9 | 9 aus drei Fazits | Streuung null, gültige Alternative und eindeutiger Spitzenfilm. |
| Nebel | Keine Zahl nach dem jüngsten Text | Keine | Gehört zur Thriller-Collage. |
| Licht | Keine | Keine | Zählt zur Jahresmenge. |

Thriller ist bei drei der fünf Filme vermerkt. Vier Filme haben ein bekanntes Genre. Ein Film kann zu mehreren Genres gehören. Die Collage verwendet belegte IDs aus dem Genre-Katalog und die bereits gezählten Häufigkeiten. Sie zeigt zuerst mindestens ein Motiv je sichtbarem Führenden und ergänzt weitere in Kalenderfolge. Eine Genregruppe enthält höchstens drei Beispielfilme. Alle Gruppen zusammen erfordern höchstens fünf unterschiedliche Poster. Die Genre-Abdeckung zählt jeden Film nur einmal.

Die Auszeichnung nennt den tatsächlich verwendeten Nenner und die Art der Stimmen. Bei mindestens einem Fazit zählen ausschließlich die Fazits dieses Films, sonst die individuellen Kriterienwerte. Der Satz „Drei Stimmen. Dreimal die 9.“ setzt drei verwendete Neunen voraus. 8, 9 und 10 ergeben ebenfalls den Mittelwert 9 und erhalten diesen Zusatz nicht. Die volle Genauigkeit und die bisherige Toleranz von 0,000000001 bestimmen Gleichstände. Gerundet wird erst für die Anzeige.

## Rätsel und Bildzugriff

1. Nur ein eindeutiger Spitzenbeleg der positiven Streuung kann die Lösung sein. Ohne positive Streuung entfällt das Kapitel. Bei geteilter Spitze oder zu wenigen unterscheidbaren Alternativen erscheinen die belegten Ergebnisse ohne Frage.
2. Zwei weitere Filme desselben Jahres brauchen je mindestens zwei individuelle Zahlen. Die Suche vergleicht normalisierte Titel und vorübergehend bekannte Posterpfade und positive TMDB-Kennungen. Sie kann ein späteres gültiges Paar wählen, wenn die ersten Kandidaten miteinander kollidieren. Die Schlüssel bleiben innerhalb der Auswahl. Die Antwortposition wird einmal je Öffnung gewählt. Im isolierten Testhost beginnt sie reproduzierbar in der Mitte.
3. Vor dem Tipp erhält die Frage drei Filmtitel und gleichwertige Motive. Der visuelle und der gesprochene Text enthalten keine Auflösung. Der Modellbesitzer prüft die Wahl gegen die angezeigten Filme, die aktuelle Öffnung, die gültige Quelle und die Kennungen von Kapitel und Seite. Eine angenommene Antwort ersetzt beide Kennungen. Das Gerät darf dann einmal haptisch reagieren. Die Aktion speichert weder den gewählten Film noch Punkte.
4. Bei bis zu sechs individuellen Zahlen sind diese aufsteigend ohne Namen oder Zuordnung sichtbar. Darüber bleiben Anzahl und Streuung. Beim Preis und bei der Filmwelt stehen die jeweils zugehörigen Angaben. Die Karte übernimmt davon nichts automatisch. Monat und Genre beginnen bei eindeutiger Führung eingeschaltet, Titel und Durchschnitt bleiben bis zur eigenen Wahl aus.
5. Die vorhandene Bildquelle bereitet nur den sichtbaren Ausschnitt vor. Die Frage vergleicht höchstens drei dekodierte Ausschnitte in sRGB mit 24 × 36 Pixeln außerhalb des MainActors. Ein durchschnittlicher Abstand von höchstens zwei Stufen pro Farbkanal gilt als optisch gleich. Bei zu ähnlichen Bildern bleiben alle drei Titelkarten stehen. Diese begrenzte Prüfung schließt nicht jede denkbare optische Ähnlichkeit aus. Sie löst keine zusätzliche Bildanforderung aus.
6. Nur der bewusste Tipp auf „Fehlende Bilder laden“ darf nach dem TMDB-Hinweis die fehlenden Poster der aktuellen Seite abrufen. Die zwei Arbeitsplätze der vorhandenen Sitzung gelten auch für den Bildvergleich. Alte Antworten, Bildrückgaben und Fehler verlieren bei Austausch der Quelle ihre Gültigkeit. Ein Wechsel zu identischen Daten reaktiviert sie nicht.

## Gestaltung und Bedienung

Die Frage verwendet dunkle Rottöne, die Genre-Collage Petrol und die Auszeichnung warmes Licht mit goldenem Lorbeer. Beim Einzelpreis füllt das Poster die obere Bühne. Der Verlauf hält Text und Bedienung lesbar. Bei großer Schrift, mehr Kontrast, reduzierter Transparenz oder schmaler Bühne erhält das Motiv eine eigene Fläche. Die Frage stapelt lange Titel und große Schrift. Bewegungsreduktion, VoiceOver und die Kapitelbedienung auf dem iPad nutzen die bestehenden Umgebungswerte. Die Designvorlagen bleiben außerhalb der App.

## Prüfstand

| Ebene | Nachweis |
| --- | --- |
| Statisch | Geänderte Swift-Dateien mit Syntaxparser und Prüfung lokaler Deklarationen. Abgleich der Testmethoden, Motive, Schriften, Projektdateien und Messvorgaben. |
| Unabhängige Kontrollrechnung | 69.683 Kombinationen der Alternativenwahl gegen eine vollständige Paarprüfung, darunter gemeinsame Schlüssel, gleichlautende Titel und Ersatzpaare. Diese Kontrolle ersetzt keinen Swift-Lauf. |
| Projektwerkzeuge | 48 Simulator-, 21 Rückblick-, 15 Empfehlungs- und 14 Leistungstests in Python bestanden. Die sechs festgeschriebenen Dateien der Messung v1 und die isolierte Arbeitskopie wurden geprüft. |
| Installation und Prüfstarter | Paketprüfung in einer Kopie einschließlich Vorprüfung, Sicherung, Wiederholung, Konflikten und Rücknahme. Simulierte Xcode-Antworten prüfen Testauswahl, Sprache, Warnungen, Fehlerwege, Bildexport und Ergebnis-ZIPs. |
| Nativ | Für PR04 liegen aus dieser Umgebung keine Xcode-, Simulator-, Geräte- oder neuen Messwerte vor. Die vorliegenden Ergebnisse von PR03 sind in der Serienabnahme getrennt vermerkt. |

Die Szenentests ergänzen die vorhandenen ClubScore-, ClubRanking- und ClubGenre-Tests. Sie prüfen unter anderem reine Kriterienwerte, gerundete Gleichheit, fünf Führende, komplett identische Noten, Textbeiträge, unbekannte Genres, überlappende Zuordnungen und Bildkonflikte. Modelltests fahren die Navigation einschließlich wiederholter Taps, Rückkehr aus dem Editor sowie verspäteter Ergebnisse und Fehler durch. Die Hostingprüfung sieht 52 Zustände in vier Breiten und 16 Kombinationen aus Schriftgröße, Farbschema, Kontrast und Bewegung vor. Die 3.328 Layoutprüfungen liegen innerhalb der 28 parametrisierten Hosting-Ausführungen.

## Abnahme auf dem Mac

Das Paket außerhalb des Projekts entpacken. Mit INSTALLIEREN.command den Ordner mit filmfreaks.xcodeproj auswählen. Für jeden Lauf PRUEFEN.command neu öffnen und denselben Ordner wählen. Deutsch muss bereits die erste Sprache des jeweiligen Simulators ab iOS 26 sein. Der Prüfstarter liest die Sprachreihenfolge und verändert sie nicht.

| Reihenfolge | Modus | Geplante Auswahl |
| --- | --- | --- |
| 1 | Unit auf iPhone | 133 Suiten, 534 Methoden, 614 Ausführungen |
| 2 | UI auf iPhone | 10 Suiten, 40 Methoden, 25 benannte Aufnahmen |
| 3 | UI auf iPad, separat nachholbar | 10 Suiten, 40 Methoden, 25 benannte Aufnahmen |

Die 12 neuen UI-Methoden durchlaufen die echte Navigation im isolierten App-Host. Ein Test aktualisiert die Daten, während die Bildquelle das Ergebnis noch zurückhält. Die acht zusätzlichen Aufnahmen zeigen Frage, Treffer, Fehlversuch, Filmwelt, Auszeichnung, fehlende Cover, geteilte Spitze und große Schrift. Alle 25 Bilder je Gerät bleiben in `Bilder` und in `Tests.xcresult`. Unter `~/TMC-Simulatortests` liegt je Lauf ein eigenes gefiltertes Ergebnis-ZIP.

**Praxisprüfung offen.** Die Aufnahmen auf beiden Geräten auf Umbrüche, Lesbarkeit und gleichwertige Darstellung prüfen. Mit VoiceOver dürfen vor dem Tipp weder die Lösung noch Einzelnoten hörbar sein. Bei AX5 und schmalem Split View müssen alle Antworttasten und Ergebnisse erreichbar bleiben. Auf echter Hardware nach Antwort, Zurückblättern und erneutem Bildaufbau auf höchstens einen kurzen Impuls achten. Ohne Netz müssen Navigation, Auflösung und Kartenstandardwerte erhalten bleiben. Die visuelle Abnahme, der native Build und die Geräteprüfung stehen noch aus.
