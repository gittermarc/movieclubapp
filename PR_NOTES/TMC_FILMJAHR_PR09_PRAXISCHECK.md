# Filmjahr 09 · Praxischeck auf Geräten

Stand 22.12.2026 · Basis PR08 FIX01 plus PR09. **Alle Punkte sind offen.** Ein erfolgreiches Skript ersetzt keine Sichtkontrolle. [Prüfplan](TMC_FILMJAHR_PR09_ABNAHME.md) und [Messgrenzen](TMC_FILMJAHR_PR09.md) gehören zum selben Stand.

## Vorbereitung und Protokoll

1. Für jede Runde Build oder Commit, Datum, Modell, System, Fensterbreite, Lage, Schrift und aktivierte Bedienungshilfen notieren. Nur eigens angelegte, entbehrliche Testbestände verwenden. Keine private Bibliothek öffnen oder produktive Gruppen für den Versuch wechseln.
2. Für den Bildvergleich die vollständigen UI-Läufe aus Menü 2 und 3 verwenden. Die 54 erwarteten benannten Anlagen je Lauf liegen lokal unter Bilder bzw. im jeweiligen Tests.xcresult. Bei fehlenden Anlagen zuerst Testbaum und lokalen Export prüfen. Ein Folgelauf ersetzt die Bildserie nicht.
3. Für native Übergabe, Sprache und Haptik die normale App auf Testhardware mit einem eigenen Testbestand nutzen. Die automatisierten Tests verwenden ausschließlich lokale Empfänger. Fremde Siegercover bleiben gesperrt. Keine echten Poster, Personennamen, Systemdialoge, Gerätekennungen, Rohlogs oder Speicherabbilder versenden.

| Nachweis | Gerät und Modus | Ist | Befund, Fix und Wiederholung |
| --- | --- | --- | --- |
| A und B, alle Bildgruppen | Kleines iPhone, hoch und quer | Offen | Datum, Build und betroffene Szene eintragen |
| Kapitelindex, Drehung, Split View | iPad breit und schmal | Offen | Breite, Lage, erster fehlerhafter Schritt |
| Fenster 1 und 2 | iPad mit zwei echten Fenstern | Offen | Öffnung und Aktion je Fenster festhalten |
| VoiceOver, Gesten und Haptik | iPhone und iPad | Offen | Angesagten Inhalt und Fokusziel festhalten |
| Offline, Profile, Gruppen, Neustart | Lokaler Testbestand, eigene private und geteilte Testgruppe getrennt | Offen | Aktivierung und erwartete Sperre vergleichen |
| Karte und Sammlungsexport | Lokales Dateiziel auf beiden Gerätefamilien | Offen | Dateityp, Größe, Vergleich und Rückkehr |
| Geschwindigkeit und Speicher | Reale Hardware mit Instruments | Offen | Messgrenzen, Spitzenlast und Wiederöffnung |

## Sichtvergleich

Die Bilder unter [Referenz](TMC_FILMJAHR_DESIGN/Gestaltung.md) sind die gestalterische Vorgabe. TMC-Filmjahr-Vorschau.png und Szenen.jpg zeigen die Bühne. Karte-Kinosaal.png und Karte-Siegercover.png zeigen die beiden Kartenmotive. Die Illustrationen haben Beispieldaten. Die aktuellen Auswertungen und belegbaren Kapitel sind verbindlich.

| Lokale Bildgruppe | Anzahl je Gerät | Beobachtung und Soll |
| --- | ---: | --- |
| PR02 | 9 | Tiefblau, Creme, Apricot im Club, Mint persönlich. Segmentleiste in sicherer Fläche, Kapitel und Zurück erreichbar. Leeres Jahr ohne leere Story. |
| PR03 | 8 | Aufrechte Mitte im Posterfächer, Titel trotz Überlagerung verständlich. Violetter Kalender, perforierter Streifen, gerade Monatswahl. Ohne-Bilder mit echten Titeln, keine automatische Anfrage. |
| PR04 | 8 | Rote Frage mit drei eindeutigen Antworten. Treffer und Fehlversuch lösen beide zu Hafen auf. Filmwelt, geteilte Spitze, goldene Auszeichnung und Ohne-Cover prüfen. |
| PR05 | 8 | Zahlen und Bezugsgruppe getrennt lesbar. Erinnerung, Vergleich, Zwilling, Gleichstand, Kriterien, Preis und Ohne-Cover. |
| PR06 | 6 | Petrol und feine Mint-Kontur. Liv, Jonas und Ada wechseln gemeinsam mit Name, Rolle und zugehörigen Filmen. Monogramm und echte Belege bei Ohne-Bilder, kein erfundenes Gesicht. |
| PR07 | 5 | Leinwand und Filmzahl, Ticketabriss, Kinosaal ohne Highlights, Testcover nur nach Zustimmung, Bedienung bei großer Schrift. |
| PR08 | 8 | Beide Motive in 9:16, sichere Textränder, vollständiger Abriss, Formatwechsel zurück zu 4:5 und sehr schmale Ansicht. |
| PR08-FIX01 | 2 | Mai und September im selben Rahmen vergleichen. Auch Februar, Oktober und Dezember durchblättern. Keine wechselnde Außenkante oder seitlich abgeschnittene Bedienelemente. |

## Auf dem kleinen iPhone und iPad

- [ ] **A** Im Club öffnen. Stichtag 30.09.2026 und fünf Filme prüfen. Film ab, März mit Hafen, Flut und Nebel, danach August mit Licht. Falsch tippen, zum Finale, wiederholen und Hafen korrekt tippen. Thriller, Flut mit drei Neunen, Standardkarte 4:5 mit Kinosaal. Abbrechen, zurück zu Alle Zahlen. Jahr 2025 mit vier Filmen, beide Lagen und Tabwechsel. Ein Rückweg in dieselbe Statistik.
- [ ] **B** Statistik mit Ort Ohne Angabe und 30 Tagen, dann ausdrücklich Mein Jahr. Vier Filme mit Beitrag. Hafen mit 6 gegen Ø 9 aus zwei anderen Noten, Zwilling B mit drei gemeinsamen Filmen. Liv zeigt Brücke, Flut, Nebel. Jonas zeigt Brücke, Hafen, Flut. Ada zeigt Hafen, Nebel. Rasch wechseln. Flut mit 9, Story 9:16. Nur im isolierten Simulator Titel und Testcover freigeben. Titel abwählen, Cover muss verschwinden. Erneut wählen und Freigabe prüfen. Bei Rückkehr müssen beide Statistikfilter erhalten bleiben.
- [ ] **Platz und Bedienung** Hoch und quer, large und AX5, hell und dunkel, Kontrast erhöht und Bewegung reduziert jeweils ein- und ausschalten. In 280 und 320 pt sowie bei 768 und 1.024 pt die Hostingbefunde mit den Oberflächen vergleichen. Am iPad reale Fenstergrenzen bis zum schmalen Split View verschieben. Weder Titel und Sonderzeichen noch Schaltflächen verdeckt, jedes Ziel mindestens 44 × 44 pt. Auf Fotografien und Verläufen zusätzlich die schlechteste Textstelle prüfen. Normaler Text mindestens 4,5 zu 1, großer Text mindestens 3 zu 1. Status zusätzlich in Text oder Form erkennbar.
- [ ] **VoiceOver** Perspektive und Kapitelposition, Überschrift, Titel, Filmzahl, Rolle, gewählte Person, Auflösung und vollständige Lesefassung in verständlicher Reihenfolge. Poster und Schmuckbilder ohne Doppelansage. Kapitelmenü, Auswahl, Antwort, Editor, Vorschau, Widerruf und Rückkehr mit nachvollziehbarem Fokus. Escape jeweils nur eine Ebene. Bedienung ohne horizontale Wischgeste möglich.
- [ ] **Gesten** Ein Wischen bewirkt genau einen Kapitelwechsel. Randgeste navigiert zurück, vertikales Scrollen und Monats- oder Personenauswahl blättern nicht weiter. Schnelles Doppeltippen erzeugt nur eine Vorschau und ein Blatt. Keine automatische Bewegung. Bei reduzierter Bewegung statische Alternative. Tatsächliche Haptik am Gerät beobachten, keine doppelte Rückmeldung und keine Information ausschließlich durch Vibration.
- [ ] **Abbruch** Während Bildabruf, Tipp, Rendern und erstem Lesen nacheinander unterbrechen. Hintergrund und Rückkehr, Wechsel von Jahr, Gruppe und Profil samt A → B → A, gleichnamigem Mitglied, Umbenennung und Profilverlust. Ein altes Ergebnis oder ein alter Fehler darf nicht erscheinen. Lokalen Lesefehler, Reparatur und Uhrwechsel über die isolierten Fälle in der Matrix prüfen. Keine echte Datenbeschädigung und keine Änderung der Systemuhr erforderlich.
- [ ] **Fenster** In einem Fenster die Clubkarte, im anderen eine persönliche Story halten. Drehen und Breite verändern. Nur das adressierte Fenster schließen. Bei gemeinsamer Profiländerung müssen beide betroffenen persönlichen Freigaben erlöschen. Mit bereits offener anderer Präsentation wiederholen. Keine doppelte Präsentation oder falscher Anker.
- [ ] **Offline und Neustart** Einmal lokal, danach mit eigens vorgesehenen privaten und geteilten Gruppen prüfen. Fehlender Zugriff darf keine früheren Inhalte zeigen. Ohne Netz und mit fehlenden Bildern lesbar bleiben. Bei Rückkehr und Neustart dieselben gespeicherten Beiträge, Sichtungsdaten und unveränderten Entwurf kontrollieren. Fehlende externe Voraussetzungen einzeln als offen markieren.
- [ ] **Native Übergabe** Beide Formate auf Testhardware zuerst abbrechen, anschließend lokal in Dateien sichern. Popover am iPad nach Drehung prüfen. Genau ein PNG mit 1080 × 1350 oder 1080 × 1920, gleiche Inhalte wie Lesefassung, kein Zwilling, Vergleich oder Personenfoto. Für die Byteprüfung an einem lokalen Debug-Haltepunkt die bereits erzeugten PNG-Daten der gültigen Vorschau sichern und mit der unveränderten lokalen Zieldatei per cmp vergleichen. Keine neue Rasterung als Referenz. Nur für diese synthetischen Testdateien, anschließend entfernen. Eine empfangende App mit Umkodierung getrennt einordnen.
- [ ] **Sammlung** In eigenem Ablauf JSON und beide CSV-Varianten über „In Dateien sichern“ auswählen. Blatt bleibt bis zur Entscheidung offen. Abbruch und zweiter Versuch funktionieren, keine PNG-Beimischung. Nur die ausdrücklich ausgewählten Exportfelder und ihre regulären Bewertungen prüfen.
- [ ] **Instruments** Auf echter Hardware Start, große Testsammlung, wiederholte Szenenwechsel, Schließen und erneutes Öffnen beider Kartenformate mit Time Profiler, Hangs und Allocations prüfen. Baseline, Spitze, verbleibende große Bitmaps und Wiederholungen getrennt festhalten. Speichergraph auf verbleibende Eigentümer prüfen. Ergebnisse getrennt von den Simulatorzeiten protokollieren.

Bei einer Abweichung betroffenen Schritt, Soll, Ist, Reproduktion, Korrektur und erneuten Nachweis eintragen. Einen offenen Punkt nur nach eigener Beobachtung schließen.
