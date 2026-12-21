# Filmjahr 03/09 · Postervorspann und Filmkalender

Stand 21.12.2026 · Basis PR01 einschließlich FIX01 und PR02 · Target und Scheme `filmfreaks`

## Was sich beim Öffnen ändert

Unter der Filmzahl liegt ein kompakter Fächer. Die bisherigen Aktionen für Jahreswahl, Perspektive, Jahreskarte und „Alle Zahlen“ bleiben direkt erreichbar. „Film ab!“ zeigt den großen Vorspann einmal. Nach dem Weiterblättern folgt der Filmkalender. Die dritte Szene führt zum bisherigen Karteneditor. Der Vorspann erhält bei einem Film eine Premiere mit Lorbeer, bei zwei bis fünf Filmen einen entsprechend großen Fächer. Die Montage im Bericht bleibt statisch. Zurückblättern, Fensterwechsel und Bildtreffer lösen keine erneute Auffächerung aus. Ein bewusster Neustart darf sie wiederholen. Bei reduzierter Bewegung steht das Motiv sofort.

Der Club nennt Filme und zugeordnete Beiträge. Die persönliche Ansicht nennt Filme mit eigenem Beitrag und Filme mit eigener Note. Keine dieser Zahlen belegt die Teilnahme an einem Abend. Die Uhr und die gemeinsame Jahresgrenze stammen aus der ursprünglichen Öffnung. Abgeschlossene Jahre zeigen „Ganzes Jahr“ und die Jahreszahl.

## Auswahl aus den vorhandenen Daten

Die bestehenden Hintergrundaufträge erzeugen mit dem Bericht eine abbrechbare Darstellung des ausgewählten Zeitraums. Dafür verwendet YearInReviewFilmCalendar die vollständige Jahresmenge und die Monatsmengen aus dem Index. Bei einem Profil kommt der Schnitt mit dessen Beiträgen hinzu. Die Titelbeispiele der Spitzenwerte, das Vergleichsfenster und vorhandene Bilder haben keinen Einfluss. YearInReviewCalendar prüft Jahr und Monat und liest den Tag aus dem tatsächlichen Sichtungsdatum. Bei gleichem Tag dient die Film-UUID der stabilen Anzeige. Namen dürfen gleich sein.

1. Belegte Monate aufsteigend durchlaufen. Pro Runde erhält jeder noch verfügbare Monat höchstens einen Platz, bis fünf Plätze oder sämtliche Filme vergeben sind.
2. Bei weniger Plätzen als verfügbaren Monaten beide Ränder und gleichmäßig verteilte Zwischenpositionen nehmen. Auf den nächsten Index runden, bei halben Schritten aufwärts. Einen einzelnen Platz erhält die frühere der beiden mittleren Positionen. Bei zwölf belegten Monaten ergibt das Januar, April, Juli, September und Dezember.
3. Gibt es weniger als fünf belegte Monate, beginnt die nächste Runde nur mit Monaten, die weitere Filme haben. Innerhalb jedes Monats dieselbe Verteilungsregel auf die nach Tag und UUID sortierten Filme anwenden. Ein Film belegt nie zwei Plätze. Die Anzeige folgt anschließend den Kalenderdaten.

Die Monatsführung kommt aus dem Bericht. Die Häufigkeit des ersten Beispiels bestimmt, welche weiteren Monate zur bereits berechneten Spitze gehören. Ihre Anzahl muss mit der ausgewiesenen Gesamtzahl übereinstimmen. Der früheste Führende öffnet den Kalender. Alle gleichauf liegenden Monate tragen die geteilte Spitze. Andere Monate heißen „Filmmonat“. Nur belegte Monate sind auswählbar. Bei einem einzigen entfällt die Umschaltung. Je Seite sind bis zu drei Titel mit lokalem Tag erreichbar, auch bei sehr großen Sammlungen. Tasten wechseln Monat und Seite. Der horizontale Wischbereich bleibt der Szenenwechsel. „Alle Zahlen“ unterscheidet in beiden Perspektiven Monate ohne Filme und noch nicht begonnene Monate.

## Bilder und Gültigkeit

- Erst die sichtbare Ansicht meldet die benötigten Film-IDs und die tatsächliche Pixelgröße an. Ein Wechsel innerhalb des Kalenders ersetzt die Seitenkennung unabhängig von der Kapitelkennung. Vor Anzeige und Tipp werden Ansicht, Freigabe und aktuelles Ticket erneut geprüft. Eine verspätete Abmeldung kann keine neu montierte Ansicht beenden.
- Die PR01-Sitzung bearbeitet maximal zwei Aufträge gleichzeitig. Stornierte Arbeit behält ihren Platz bis zur Rückkehr. Es gibt keine Vorbereitung der nächsten Szene. Die leere Quelle der Messung v1 startet auch keinen Katalogaufbau.
- Lokal fehlende Plakate erhalten Titelmotive. Bei sehr langen Titeln kann der Tag das kleine Motiv beschriften. Im Kalender und in der zugänglichen Beschreibung bleibt der ganze Titel verfügbar. Der optionale Hinweis und die Taste folgen der Szenennavigation. Bilder belegen feste Flächen.
- Nur ein Tipp auf „Fehlende Bilder laden“ darf bis zu fünf unterschiedliche öffentliche Posterpfade auf der aktuellen Seite abrufen. Zuvor wird auf TMDB hingewiesen. Für identische Pfade genügt die größte benötigte Größe. Keine Suche, Detailanforderung, Statistikberechnung oder Filmänderung. Der Liveadapter prüft die Laufzeitfreigabe und nutzt die vorhandene Bildpipeline. Der normale Bildcache kann erfolgreich geladene Motive behalten.
- Fehlende Verbindung, Abbruch und defekte Bilder lassen den Rückblick nutzbar. Ein neuer Versuch benötigt einen neuen Tipp. Bei beschädigten Bytes im gemeinsamen Cache kann dieselbe Größenvariante erneut scheitern, bis der Cacheeintrag ersetzt wird. Der Rückblick löscht keine Cacheeinträge. Bei Szenen-, Größen-, Monats-, Profil- oder Kontextwechsel darf die alte Freigabe keine neue Anforderung auslösen.

Die Geometry-Probe übergibt einen auf den MainActor beschränkten Empfänger. Sein Callback behält bei der Erzeugung die Anforderungen `@MainActor` und `@Sendable`. So entfällt die in PR02 gemeldete implizite Funktionskonversion in YearInReviewHostingProbe.swift. Die Warnungsprüfung gehört zum neuen Xcode-Lauf.

## Prüfdaten am 30. September 2026

| Auswahl | Erwartung |
| --- | --- |
| Club 2026 | 5 Filme, 10 Beiträge von 3 Mitgliedern. Brücke am 17. Januar, Hafen am 2. März, Flut am 9. März, Nebel am 20. März und Licht am 3. August. |
| Profil A 2026 | 4 Filme mit Beitrag, 3 eigene Noten. Nebel zählt über Text, Licht entfällt. Nur Januar und März sind auswählbar. |
| März 2026 | Stärkster Monat beider Perspektiven mit drei Filmen. Beim Wechsel zu Januar entfällt die Spitzenkennzeichnung. |
| Ganzes Jahr 2025 | 4 Filme in 4 gleichauf liegenden Monaten einschließlich Eis am 31. Dezember. Der Vergleich bis einschließlich 30. September 2025 umfasst 3 Filme. |

YearInReviewHistory und YearInReviewFixtureParityTests bleiben unverändert. Im isolierten AppShell-Test entstehen neun fiktive Motive im Speicher. Die UI-Tests kontrollieren beide Perspektiven, Sprechreihenfolge, Jahreswechsel, Gleichstand und den Zähler des Testadapters vor und nach einem bewussten Tipp. Die Unit-Auswahl enthält außerdem leere und kleine Jahre, große Monatsmengen, gleiche Titel und Tage, Zeitzonengrenzen, Schnellwechsel, ausstehende Rückgaben, Abrufgrenzen, Abbruch und ungültige Altaktionen. Die Hostingprüfung plant 41 Zustände in vier Breiten und 16 Kombinationen aus Schrift und Bedienungshilfen. Das ergibt 2.624 Layoutprüfungen einschließlich AX5.

## Lokal geprüft und auf dem Mac offen

Statisch geprüft wurden die geänderten Swift-Quellen mit einem Syntaxparser, die Zuordnung der Testmethoden, die geschützten Projektdateien und die isolierte Kopie für die Messung v1. Die Python-Tests der Werkzeuge liefen erfolgreich durch, davon 48 für den Simulator, 21 für Rückblicke, 15 für Empfehlungen und 14 für Leistung. Der Pakettest arbeitet mit einem entpackten ZIP, Projektkopien und simulierten Xcode-Antworten. Er prüft Installation, Sicherung, Wiederholung, Konflikte, Rücknahme, Testauswahl und Ergebnisauswertung. Daraus folgen keine nativen Testergebnisse oder neuen Laufzeitmessungen.

**Auf dem Mac ausführen.** ZIP außerhalb des Projekts entpacken, INSTALLIEREN.command starten und den Ordner mit filmfreaks.xcodeproj wählen. Für jeden Lauf PRUEFEN.command neu öffnen. Deutsch muss im jeweiligen Simulator ab iOS 26 bereits die erste Sprache sein. Die Prüfung verändert die Sprachreihenfolge nicht.

| Reihenfolge | Modus | Sollauswahl |
| --- | --- | --- |
| 1 | Unit auf iPhone | 119 Suiten, 464 Methoden, 535 Ausführungen |
| 2 | UI auf iPhone | 9 Suiten, 28 Methoden, 17 Aufnahmen |
| 3 | UI auf iPad, separat nachholbar | 9 Suiten, 28 Methoden, 17 Aufnahmen |

Bei Fehler zuerst das entsprechende Ergebnis-ZIP auswerten. Im Bericht auf vollständigen Testbaum und `swiftWarningsInDelivery` achten. Die Bilder bleiben pro Gerät unter `Bilder` und in `Tests.xcresult`. Neun Aufnahmen mit PR02 im Namen zeigen die weitergeführten Wege im neuen Stand. Acht PR03-Aufnahmen ergänzen Club-Einstieg, Club-Vorspann, März, August, persönlichen Vorspann, persönlichen März, Ersatzmotive und Dezember des Vorjahrs.

**Praxisprüfung offen.** Auf iPhone und iPad die Aufnahmen ansehen, mit VoiceOver und reduzierter Bewegung durchblättern, bei AX5 und schmalem Split View alle Monate, Seiten und Titel erreichen. Im normalen App-Betrieb mit eigenen Daten den Offlinefall, einen ausdrücklich erlaubten Abruf, schnelle Wechsel und die Rückkehr aus dem Hintergrund prüfen. Die Messpunkte v1 für Jahr, Profil und Filmzahl müssen sichtbar bleiben. Die vorhandenen Messdaten werden durch diese Lieferung nicht erneuert. Es liegt kein nativer PR03-Build und kein PR03-Simulatorergebnis vor.
