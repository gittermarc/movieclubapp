# TMC-THEMES-PR 10/12 · Statistik, Timeline, Ziele und Filmjahr

22.12.2026 · App, Target und Scheme `filmfreaks` · Grundlage ist der beigefügte Projektstand nach [PR 09](TMC_THEMES_PR09.md). Der Quellvergleich mit dem geprüften Vorgänger ergab identische Swift-Dateien. Die drei Referenzseiten in der [Entwurfsdatei](TMC_THEMES_DESIGN/TMC-Themes.pdf) und die sechs Presets bleiben erhalten.

## Produktive Anschlüsse

- **Statistik.** `StatsView` bindet die Darstellung für Tab und `StatsSheetView` ein. `StatsTheme` liest die vorhandene Darstellung und die wirksame Umgebung. Dashboard, Kennzahlen, Filter, Monate, Ranglisten, Genres, Beteiligung und Detailauswahl verwenden dieselben Flächen wie die gemeinsamen Berichtskarten. Die Ortsauswahl zeigt ein Häkchen allein beim aktiven Eintrag. Rangziffern können mit der Schrift wachsen. Die Personendetails aus PR 08 bleiben der Einstieg für Darsteller.
- **Kennzahlen.** Balken zeigen Filmzahlen, Linie und Punkte zeigen vorhandene Mittelwerte. Ein Monat mit reinen Textbeiträgen hat keinen Zahlenwert. Filme ohne Sichtungsdatum bleiben aus Zeitreihen ausgeschlossen. Die Farbtöne für Abstände und Empfehlungen bleiben unterscheidbar. Die neuen Flächen mischen sie in linearem sRGB mit dem tatsächlichen Hintergrund. Die Schrift für eine Abweichung richtet sich nach dieser deckenden Füllung. Vorzeichen, Quelle, Einheit und Klartext bleiben erhalten.
- **Ziele.** Jahresauswahl, Fortschritt, eigene Ziele, Poster, Status, Detailansicht und Eingaben inklusive Personen- und Stichwortsuche folgen der Palette. Bei großer Schrift werden die Angaben untereinander angeordnet. Nur ein ausdrücklich gesetztes und erreichtes Ziel erhält in den neuen Themes den zusätzlichen Haken mit Text. Die Berechnung, Speicherung und Gruppenbindung bleiben unverändert.
- **Timeline.** Der vorhandene Bildschirm mit fixierten Monatsköpfen bedient auch den Sheet-Einstieg. Weiß bleibt über der dunklen Posterbasis. Die separate Informationsfläche verwendet die opake Kartenfarbe oder bei `standard` weiterhin `secondarySystemBackground`. Messung und sichtbare Information verwenden dieselbe Komponente mit identischer Typografie. Bildanforderungen, Layoutschwellen, Stern, gesprochener Text, reduzierte Bewegung und das Navigationsziel bleiben erhalten.
- **Filmjahr.** Jahresübersicht, Perspektive, Editor, Bildformat, Status und Vorschauaktionen erhalten die App-Farben. Die Story behält ihre Szenen und Schriften. Der Ticketrenderer und das Zeichnen des fertigen Bilds bleiben unverändert. Dies gilt auch für lokale Bildquellen, Bildrechte, Freigabe und die Formate 1080 × 1350 und 1080 × 1920 Pixel.
- **Zusätzliche Korrektur in Filme.** In „Details“ konnte die lange Beschriftung der Bewertungsaktion am rechten Rand umbrechen. „Details“ und „Liste kompakt“ teilen jetzt das skalierende Symbol `star.bubble` in einem 44 × 44 pt großen Ziel. Es bleibt vom Filmlink getrennt. Bei sehr wenig Platz darf die Aktion weiterhin unter den Film rücken. VoiceOver nennt „Jetzt bewerten“ oder „Bewertung bearbeiten“ und den Filmtitel. Wischaktion, Postermenü und Entwurfseinstieg bleiben erhalten.

`statsRefreshInputs`, Timeline-Snapshot, Jahresindex, Berichte, Filter und Bildschlüssel enthalten keine neue Darstellungsabhängigkeit. Ein reiner Farbwechsel löst keine neue fachliche Anfrage aus. Fachmodelle, CloudKit, Produktivdaten, Xcode-Projekt, Scheme, Testplan und Messwerkzeuge sind unverändert. Die Testoption `-shell-ui-stats-theme` greift ausschließlich bei den isolierten Statistik- oder Filmjahr-Szenen im Debug-Simulator. Die lokale Testübergabe erteilt keine neue Bildfreigabe.

## Neue Testfälle

| Suite | Geprüfte Erwartung im nativen Lauf |
|---|---|
| StatsThemeTests | Tatsächliche Berechnungsanzahl beim Flächenwechsel, Gegenprobe mit anderer Bewertungsquelle, Profil und datierte Filme, Kontrastpaare, Monate mit und ohne Wert, 280 und 320 pt mit größter Schrift, Bewertungsziel aller sechs Presets. |
| TimelineThemeTests | Deckende Informationsfläche, weiße Posterbeschriftung, lange Metadaten und native Höhenmessung, gleicher Zeitraum und genau eine Berechnung bis zum echten Filterwechsel. |
| GoalsThemeTests | Fortschritt und Zielerreichung, schmale Jahres- und eigene Ziele, offene Suche ohne erneuten Aufruf. |
| YearInReviewThemeTests | Dasselbe geöffnete Club- und persönliche Jahr, unveränderte Story-Position und Berichtszähler. Pro Format ein lokales Rendering mit identischem Motiv, Bildobjekt, PNG, Text und Freigabe beim Wechsel. |
| StatsThemeUITests | Vergleich bei gleichem Profil und Filter, Zahl der lokalen Personenabrufe, echte Zeitraumänderung, Ziele, Timeline und Film mit Rückkehr. |
| YearInReviewAcceptanceUITests | Clubjahr mit Red Carpet und persönliches Jahr mit Drive-In bis zur Story, dem jeweiligen Kartenformat, lokaler Übergabe ohne Cover und Rückkehr. |
| RatingDirectEntryUITests und MovieLibraryThemeUITests | Bewertung schreiben oder bearbeiten, Maße, Beschriftung und getrennte Ziele, gleicher Inhalt nach Ansichtswechsel. |

Die UI-Tests legen die Vergleichsaufnahmen mit dem Präfix `TMC-THEMES-PR10-` im lokalen `Tests.xcresult` ab. Statistik, Ziele und Timeline erhalten jeweils ein Bild pro Theme. Für das Filmjahr kommen Clubkarte und persönliches Storyformat hinzu.

## Prüfstand

**Hier ausgeführt und bestanden**

- 84 neue oder geänderte Swift-Dateien mit dem Swift-Grammatikparser und auf einheitliche Import-Sichtbarkeit geprüft. Die 103 bestehenden Accessibility-Kennungen der betroffenen produktiven Dateien sowie die Aufgaben, Wechselbeobachter, Sheets und Sperrbedingungen sind im Quellvergleich erhalten.
- Unabhängige sRGB-Rechnung über 64 Farbpaare aus den vier hellen und dunklen Varianten. Kleinster Kontrast 6,12 zu 1. Haupttext auf den gemischten Statistikflächen erreicht innerhalb des sRGB-Farbraums rechnerisch mindestens 7,10 zu 1.
- 98 Python-Tests der vier Projektwerkzeuge. Separater Abgleich der Swift-Testdeklarationen und Varianten. 29 simulierte Fälle des Prüfstarters mit den aktuellen Quellen, darunter Gerätewahl, fehlende Tests, falsche Ziele, Fehler und Auswertung der Ergebnisdateien. Warnvergleich anhand der früheren Unit-Ergebnisse aus PR 09, PR 07 und PR 05 geprüft.
- Installation auf Wegwerfkopien, Sicherungen, Dateiinhalte, Wiederholung, Konflikte vor und nach der Installation, Pfadschutz, Paketbeschädigung und Rücknahme nach einem simulierten Schreibfehler kontrolliert.

**Fehlgeschlagen**

Keine verbleibenden Fehler in den hier ausführbaren Prüfungen. Die negativen Tests mussten die jeweils absichtlich erzeugten Fehler erkennen.

**Warnungen**

Keine neuen Warnungen in den lokalen Abschlussprüfungen. Der Timeline-Testhost nutzt das bestehende Testfenster mit bestätigtem Erscheinen aus PR 08 FIX01. Damit entfällt im Code der frühere Aufruf `UIWindow(frame:)`. 94 der 95 bisherigen Swift-Warnstellen aus PR 09 lassen sich unveränderten Quellzeilen zuordnen. Das ist ein Quellvergleich. Neue Swift-, UIKit- und Laufzeitmeldungen bleiben bis zum Mac-Lauf offen.

**Auf dem Mac offen**

1. `PRUEFEN.command` aus dem entpackten Lieferordner öffnen. Wahl 1 führt Unit und Hosting mit 223 Methoden aus 53 Suiten aus. Mit Varianten sind 288 Ausführungen vorgesehen.
2. Später Wahl 2 für 18 UI-Tests auf dem iPhone und Wahl 3 für 19 auf dem iPad im Vollbild. Der zusätzliche iPad-Fall prüft die Jahresauswahl beim Wechsel der Spaltenbreite. Ein bereits deutsch eingestellter Simulator ist für die deutschen UI-Beschriftungen sinnvoll. Die Sprachreihenfolge bleibt unangetastet.
3. Pro Lauf das Ergebnis-ZIP prüfen. Zusätzlich Kontraste im realen Diagramm, Fotos, Material, große Schrift, VoiceOver und den Übergang vom Poster zur opaken Information sichten. Bei „Filme“ beide Listentypen sowie Schreiben und Bearbeiten vergleichen.

Ohne Apple-SDK und Xcode gibt es hier keine native Build-, Test- oder Sichtfreigabe.

[Gestaltung](../Contracts/APPEARANCE_CONTRACT.md) · [Qualität](../Contracts/QUALITY_CONTRACT.md) · [Isolation](../Contracts/RUNTIME_ISOLATION_CONTRACT.md) · [Filmjahr](../Contracts/YEAR_IN_REVIEW_CONTRACT.md) · [Sichtungsdatum](../Contracts/WATCHED_DATE_CONTRACT.md) · [Export](../Contracts/COLLECTION_EXPORT_CONTRACT.md)

## Commit

`feat(stats): theme dashboards and timeline while preserving Filmjahr artwork`
