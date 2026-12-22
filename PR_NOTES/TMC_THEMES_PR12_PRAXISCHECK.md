# TMC-Themes · Praxischeck für PR 12

[Abnahmematrix](TMC_THEMES_PR12_MATRIX.md) · [Drei Entwurfsseiten](TMC_THEMES_DESIGN/TMC-Themes.pdf) · [Flächen und Ausnahmen](TMC_THEMES_ABDECKUNG.md)

## Vergleich mit dem Entwurf

Der Ist-Stand beschreibt die geprüften Quellen. Alle Sichtbefunde am Gerät sind offen. Die drei Seiten geben Stil, Hierarchie und Farbrollen vor. Gerätekontur, Plakate, Beispieldaten, Werbeschrift und Seitenhintergrund bleiben außerhalb der App.

| Seite | Soll | Ist im Projekt und bewusste Abweichungen |
|---|---|---|
| 1 · Club | Bühne in Weinrot, Raute und Goldtaste mit dunkler Schrift. Alternativ Creme, schlanke Kobaltkontur, Stern mit Schweif, Datumsfläche und weiße Schrift auf Kobalt. | `ClubHomeNextMovieNightView` und `ClubHomeSurface` verwenden den echten Abend. Die Verzierung weicht dem Text. Die native Navigation hat einen Inline-Titel und eine Kontextzeile. Die Ansage folgt jetzt den sichtbaren Angaben. |
| 2 · Filme | Bordeauxkarten, Stern und Zahl gegenüber offenen Cremezeilen mit Ø und Trennlinien. Quelle, Status und Bearbeiten separat erkennen. | `ContentMovieRowView` und `ContentRatingValueView` verwenden die tatsächliche Quelle. Die rechte Aktion bleibt in der Detailansicht das kompakte Symbol mit zugänglicher Beschriftung aus PR 10. Das vermeidet senkrecht gedrängten Text aus der Illustration. |
| 3 · Darstellung | Pokal, Dunkel, Cozy, Cards, Serif, Rund, großes Raster und Stern. Auto, Hell, Normal, Plain, Rounded, Extra, normales Raster und Ø. | `AppearancePresetPickerRow` und `AppearancePreviewCard` zeigen die aktive Wahl und echte Beispielansichten. Tags, Haken und Beschriftung prüfen. Farbtabelle und Rechenwerte dienen der Spezifikation. |

## Aufnahme und Kontrolle

Je Gerätefamilie `Tests.xcresult` in Xcode öffnen. Unter `ThemeJourneyUITests/testBothCinemaPresetsAcrossAllTabsInOneSession` die Paare `TMC-THEMES-PR12-redCarpet-` und `TMC-THEMES-PR12-driveIn-` mit dem jeweiligen Suffix vergleichen. Beide Durchgänge nutzen dieselben lokalen Datensätze im selben Prozess. Aus der Serie müssen je Gerät 16 Aufnahmen vorliegen. Zusätzlich je ein Bild mit Suffix `Neustart` aus den beiden Relaunch-Tests prüfen. Die Aufnahmen bleiben lokal.

| Suffix | Was im Paar übereinstimmen muss | iPhone | iPad |
|---|---|---|---|
| Club | Vorschlag, 2:3-Poster, Termin, Zusage, Öffnen und Rückkehr | offen | offen |
| Gesehen | „Gemeinsam bewerteter Club-Film 1“, Quelle Kriterien, 6,7 von 10, eigenes Bearbeiten | offen | offen |
| Backlog | Ein lokaler Eintrag, erkennbarer Listenwechsel, passende Auswahl | offen | offen |
| Entdecken | „Kino“, ursprünglicher Treffer und unveränderte Suche nach Rückkehr | offen | offen |
| Details | „Lokaler Suchtreffer“, lesbarer Kopf, ungetönte Bildfläche, schließbares Blatt | offen | offen |
| Bewertung | Derselbe Film, editierbarer Kommentar, Schließen ohne Speichern | offen | offen |
| Statistik | Gesamtzeitraum, sieben Filme, identischer Durchschnitt und Maßstab | offen | offen |
| Darstellung | Gewählte Karte mit ihren drei Tags, Symbol und Auswahlmerkmal. Im Lauf auch Vorschautext prüfen | offen | offen |
| Neustart | Aktive Karte beim Öffnen sichtbar. Drive-In zusätzlich auf höchster Schriftstufe | offen | offen |

## Am Gerät

1. **Einstellungen.** Beide Kinostile wählen. Erscheinungsjahr ausschalten und neu starten. „Individuell“ muss die Flächen behalten. Jahr einschalten, exakte Wahl wiederfinden. Fazit einstellen und durch Blockbuster, Film Noir, Festival Cut und Neon Night wechseln. Der Maßstab bleibt erhalten. Reset stellt den Standard mit „Bewertung“ wieder her.
2. **VoiceOver.** Nur ein Ziel für den nächsten Abend. Überschrift, Status, Film mit Jahr oder offener Film, Termin, möglicher Zeithinweis und Festlegung, Zusagen, eigene Antwort und Öffnen in dieser Reihenfolge hören. Dekor überspringen. Film öffnen und Bewertung bearbeiten müssen getrennt erreichbar sein. Nach Zurück die Fokusposition und bei der sechsten Karte die Auswahlinformation prüfen.
3. **Zugang und Bildausfall.** Schrift bis zur größten Bedienungshilfenstufe erhöhen. Kontrast erhöhen, Transparenz und Bewegung reduzieren, einzeln und gemeinsam. Keine verdeckten Aktionen, kein Auswahlzoom, keine Information allein durch Farbe. Langen Text und defektes oder fehlendes Poster prüfen. Fotos, Verläufe, Systemmaterial, gedrückte und gesperrte Tasten sowie die Tastaturübergänge separat ansehen.
4. **iPad.** Breit → schmal → breit mit ausgewähltem Film, Suchbegriff und gescrollter Trefferliste. In zwei echten Fenstern einen lokalen Entwurf und eine vorbereitete Exportvorschau offen halten. Über eine weitere Darstellungsauswahl wechseln, sofern eine weitere Szene verfügbar ist. Sonst jeweils ein Ziel offen lassen und im anderen Fenster umstellen. Beide müssen reagieren. Gruppe, Profil, Eingabe, Position und erlaubte Ziele bleiben erhalten. Nur das Verlassen des zuständigen Exportziels verwirft dessen Vorschau. Keine Übergabe an einen externen Empfänger.

Pro Gerät Modell, Betriebssystem, Orientierung, Bedienungshilfen, Ergebnis, auffällige Aufnahme und Wiederholungsbedarf festhalten. Ein korrektes Label im Test ersetzt keine gesprochene Fokusprüfung. Bei einem abweichenden Befund den konkreten Fall mit derselben lokalen Ausgangslage wiederholen.
