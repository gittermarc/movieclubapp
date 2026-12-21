# Film ab! · Rückblick öffnen, blättern und zurückkehren

PR 02/09 · 21.12.2026 · iOS 26 · App und Scheme `filmfreaks`

## Bedienung

Club und Statistik führen weiterhin zum Bericht „Unser Jahr“. Wer „Mein Jahr“ auswählt, sieht ausschließlich die Filme mit einem eigenen Beitrag. Unter der jeweiligen Filmzahl stehen „Film ab!“ und „Alle Zahlen“. Die erste Taste öffnet den Durchlauf. Die zweite setzt die Filmzahl an den Anfang des sichtbaren Ausschnitts der vollständigen Auswertung. Auch aus einer Szene bleibt diese Auswertung erreichbar. Die bisherige direkte Taste „Karte zusammenstellen“ bleibt erhalten.

| Kapitel | Unser Jahr | Mein Jahr |
| --- | --- | --- |
| Vorspann | Jahr, Filmzahl im Club und Stichtag | Jahr, Filme mit eigenem Beitrag und Stichtag |
| In Zahlen | Beiträge einschließlich Texten | Filme mit eigener Note |
| Jahreskarte | Clubkarte im bisherigen Editor | Persönliche Karte im bisherigen Editor |

Bei null Beiträgen beziehungsweise null eigenen Zahlen entfällt das zweite Kapitel. Die leere Jahresauswertung zeigt weiter die bisherige Hilfe und Jahreswahl. Der Club bleibt ohne Profil lesbar. Eine Person kann erst nach Auswahl eines gültigen Profils zu ihrer eigenen Auswertung wechseln. Beim Wechsel in der Story startet die neue Perspektive nach der Freigabe mit dem Vorspann.

Die Gestaltung verwendet die [Schriften und Farben von PR01](TMC_FILMJAHR_DESIGN/Gestaltung.md). Die Eröffnung besteht in PR02 aus Typografie und Lichtstrahlen. Die Kennzahl steht auf einem Filmstreifen. Die Illustration des Kinosaals im Abschluss ist eine Dekoration. Der Editor erzeugt weiter das bestehende Ticket. Die Postermontage beginnt in PR03.

## Anschluss an die vorhandene App

1. `ClubHomeProgressView`, `ClubHomeActionResolver` und `YearInReviewClubHandoff` behalten den geprüften Einstieg über den Übergabekoordinator. Die Statistik nutzt weiter `StatsView+Presentation`. `AppShellView+Destinations` bindet das gleiche Fenster und den gleichen Freigabeweg. Ein zusätzlicher Eintrag in `statsPath` würde die Öffnung schließen.
2. `YearInReviewScreen` wechselt intern zwischen Bericht, Durchlauf und Editor. Es gibt keine zusätzliche Shell-Präsentation. Jahr, Perspektive, Stichtag und Profil kommen aus dem bisherigen Modell. Die bestehende Berichtsliste behält ihre IDs. Die Einstiegstasten stehen hinter den von der v1-Messung benötigten Werten. „Alle Zahlen“ scrollt im Rückblick selbst. Die App-weite Statistik erhält keinen Scrollauftrag.
3. `YearInReviewStoryFacts` verwendet die ausgewählte Periode. Beim Profil prüft die Projektion zusätzlich Mitglied, Aktivierung, Zeitraum, Jahr und Revision. `YearInReviewStoryCursor` kennt die fachliche Szene, den Kapitelzustand, die aktuelle Bedienkennung und gegebenenfalls den lokalen Sprung zur Filmzahl. Die Daten bleiben im Modell. Es gibt keine Neuberechnung der Filme bei einer Wischgeste.
4. Eine neue Seite widerruft ihre Vorgängeraktionen. Der Editor behält eigene IDs. Nach `leaveCardTarget()` darf die bisherige Szene nur unter einer neuen Berechtigung zurückkehren. Die direkte Kartenaktion im Bericht kehrt zum Bericht zurück. Ein zwischenzeitlich verlorenes Leserecht verwirft die Szene auch dann, wenn der Inhalt später wieder gleich ist. Wiederholte Leseprüfungen im Fehlerzustand lassen die aktuelle Taste „Erneut versuchen“ funktionsfähig.
5. Tabwechsel und Shell-Präsentationen verdecken das Ziel unabhängig vom Hintergrund des Fensters. Die Öffnung kennt diese Verdeckung bereits vor dem ersten Start des Modells. Verdeckte Bildaufträge werden beendet. Nur eine unverändert gültige Szene kann in den Vordergrund zurückkehren. Die Freigabe einer bereits präsentierten Aktivität bleibt bei der bisherigen Sitzung. Gruppenwechsel, Reparatur, Profilentzug und ein neuer lokaler Tag verwerfen die alte Position.
6. Das Kapitelmenü öffnet sich in schmalen Fenstern im selben Scrollbereich. Ab 720 pt stehen die Kapitel neben der Bühne, bei Bedienungshilfengrößen darunter. Nur der nicht interaktive Szeneninhalt nimmt horizontale Wischgesten mit Abstand zum Systemrand an. Die sichtbaren Tasten bleiben bedienbar. Escape führt aus der Kapitelwahl zur Szene, aus der Szene zum Bericht und im Editor über den bestehenden Rückweg. Der normale Systemrückweg verlässt das Statistikziel.

## Sollauswahl auf dem Mac

| Reihenfolge | Modus von `PRUEFEN.command` | Umfang |
| --- | --- | --- |
| 1 | `1` · Unit auf dem iPhone | 96 Suiten, 384 Methoden, 441 Ausführungen |
| 2 | `2` · UI auf dem iPhone | 8 Suiten, 24 Methoden |
| 3 | `3` · UI auf dem iPad | 8 Suiten, 24 Methoden |

Die fünf neuen Story-Suiten prüfen 15 Methoden mit 16 Ausführungen. Dazu kommen zwei neue Hostingmethoden mit je vier Breiten. In den fünf Hostingmethoden entstehen 31 Zustände bei 280, 320, 768 und 1024 pt. Jeweils 16 Kombinationen aus Large und Accessibility 5, heller und dunkler Darstellung, Kontrast und Bewegungsreduktion ergeben 1.984 geplante Darstellungen. Die Prüfungen erfassen die vollständige Rollenmenge, doppelte Bedienelemente, Überschneidungen, Mindestgrößen und tatsächliches Scrollen. Bei Large müssen Jahreswahl, vorhandenes Profil und Filmzahl der kurzen Referenzdaten vor dem Scrollen sichtbar sein.

Beide UI-Auswahlen enthalten die 20 bestehenden Methoden des Rückblicks und vier neue Tests. `YearInReviewStoryUITests` prüft die beiden Einstiege, die ID und Tiefe der Öffnung, Wischen, Tasten, Kartenrückkehr, Tabwechsel, Rotation, Fensterbreite, Hintergrund, Profilentzug, Lesesperre und leere Jahre. Die isolierte September-Historie liefert fünf Clubfilme mit zehn Beiträgen, vier persönliche Filme und drei eigene Noten. Auch der reine Text zu „Nebel“ zählt. Kein Test öffnet die systemweite Freigabe.

## Visuelle und praktische Prüfung

Nach der Installation die drei Modi getrennt auf deutschen Simulatoren ab iOS 26 ausführen. Die Ergebnisdateien heißen `TMC-Filmjahr-PR02-unit-Ergebnis.zip`, `TMC-Filmjahr-PR02-iphone-Ergebnis.zip` und `TMC-Filmjahr-PR02-ipad-Ergebnis.zip`. Die UI-Läufe erzeugen pro Gerät neun lokale Aufnahmen unter `Bilder` und im Xcode-Ergebnis. Die Rohdaten bleiben auf dem Mac.

- Club-Einstieg, Club-Vorspann, Club-Hoehepunkt, Club-Kapitel und Club-Karte zeigen den Durchlauf ohne Filmposter. Titel, Jahreszahl und Filmstreifen müssen lesbar bleiben. Die Kapitelspalte auf dem iPad darf die Bühne nicht überlagern.
- Persoenlich-Vorspann, Persoenlich-Schmal und Persoenlich-Querformat zeigen den Wechsel zum mintfarbenen Durchlauf und den Erhalt der Position. Leeres-Jahr darf keine Start- oder Kartentaste zeigen.
- In echtem iPad-Split-View die Trennlinie bei offener Kapitelwahl verschieben. Mit VoiceOver Überschrift, Position und Escape je Ebene prüfen. Den Systemrand zum Zurückgehen, die Mitte zum Blättern und vertikale Gesten zum Scrollen nutzen. Bei reduzierter Bewegung muss der Wechsel unmittelbar erfolgen.
- In zwei echten Fenstern unterschiedliche Jahre wählen, nur in einem Fenster die Karte öffnen und im anderen den Tab wechseln. Die andere Auswahl muss erhalten bleiben. Beim Rückweg aus der Statistik die alten Filter, den Scrollstand und gegebenenfalls einen Bewertungsentwurf prüfen.

## Nachweise und Grenzen

Statisch geprüft sind die Swift-Grammatik der Änderungen, lokale Deklarationen, vorhandene Kennungen, Testauswahl, Ressourcen und die sechs Prüfsummen der v1-Messung. Das vorhandene Werkzeug konnte die isolierte Messkopie herstellen. Die Python-Tests für Simulator, Rückblick, Empfehlungen und Leistung liefen mit 48, 21, 15 und 14 bestandenen Tests.

Die Paketprüfung installiert in einer Kopie, prüft die Sicherung, Wiederholung, Konflikte und Rücknahme nach abgebrochenem Schreiben. Simulierte Xcode-Antworten prüfen alle drei Modi, leere und unvollständige Ergebnisse, Diagnosen, Sprachbeobachtung und den lokalen Bilderexport. Diese Prüfungen liefern keine nativen Swift-Ergebnisse.

Offen bleiben die Xcode-Typprüfung, Debug- und Release-Build, die Simulatorläufe, die Sichtprüfung und die oben genannten Praxisfälle. Die vorhandenen Messwerte, die native Ticketfreigabe und der Sammlungsexport behalten ihre eigenen Nachweise. Der Bericht aus PR01 FIX01 ist in [SERIES_ACCEPTANCE](../SERIES_ACCEPTANCE.md) gesondert dokumentiert.
