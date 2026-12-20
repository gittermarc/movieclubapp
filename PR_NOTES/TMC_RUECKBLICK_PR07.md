# TMC-RUECKBLICK-PR 07/09 · Die Jahreskarte gestalten und als PNG prüfen

19.12.2026 · Roadmappunkt 8 · `filmfreaks`

## Produktionsweg

„Unser Jahr“ und „Mein Jahr“ verwenden den PR06-Editor im bestehenden
Statistikziel. Vor der Erzeugung sind Monat und Genre wie bisher nur bei
eindeutigem Beleg aktiv. Titel und Durchschnitt bleiben je Auftrag
ausdrückliche Einzelentscheidungen. Die Prüfung aller 15 möglichen
Teilmengen pro Perspektive bleibt erhalten. Der freigegebene Datentyp,
die Kennzahlen und die Zugangsregeln von PR01 bis PR06 sind unverändert.

1. `YearInReviewDestination` ruft am Besitzer der Statistiköffnung
   `previewControls(cardID:)` ab. Auftrag und Bedienstand begrenzen die
   Aktionen. `YearInReviewCardSession` verwirft beim Schließen und bei
   jeder fachlichen Entwertung auch die Vorschau. Die echte Änderung
   eines Highlights setzt allein die Vorschau zurück.
2. `YearInReviewPreviewSession` hält einen Task, den laufenden Auftrag
   und dessen Zustand. `YearInReviewPreviewState` unterscheidet Auswahl,
   Berechnung, Fehler und bereitstehendes Ergebnis. Vor Übernahme prüft
   der Besitzer auch nach einem Fehler noch einmal den PR06-Lesezugang.
   Ein verspäteter Abbruchknopf kann keine neuere Vorschau verwerfen.
3. `YearInReviewPreviewRenderer` erhält ausschließlich
   `YearInReviewCardContent` und die eingefrorene
   `YearInReviewPreviewVersion`. Die lokale Implementierung verwendet
   den seriellen `YearInReviewRasterWorker`. Maximal eine synchrone
   Zeichen- oder Dekodierarbeit läuft zur Zeit. Abbruchprüfungen liegen
   vor dem Speicheraufbau, zwischen Satzvarianten und Zeilen sowie
   beiderseits der synchronen Bildoperationen. Laufende Systemaufrufe
   können zu Ende laufen. Der Besitzer nimmt überholte Ergebnisse nicht an.
4. `YearInReviewTicketType` erzeugt Core-Text-Zeilen. Die Platzierung
   berücksichtigt Glyphenpfade, Bildgrenzen und beim Umbruch zusätzlich
   die typografischen Maße einschließlich Ersatzschriften.
   `YearInReviewTicketLayout` verteilt Kopf und Filmzahl,
   `YearInReviewTicketDetails` ordnet die gewählten Zeilen untereinander an.
   Die Zeilen für lange Titel entstehen ohne Trennzeichen einzufügen.
   Die zusammengefügten Teilstücke müssen den ursprünglichen UTF-8-Bytes
   entsprechen. `YearInReviewTicketDrawing` zeichnet dieselben Zeilen.
5. ImageIO kodiert das neue sRGB-Bitmap im Speicher. Ein zweiter Schritt
   prüft die PNG und dekodiert sie vollständig. `YearInReviewPreview`
   behält den Datenwert, das unveränderliche `PreparedImageBitmap` und
   den Text. Der Zwischenbitmap des Renderers wird nicht dauerhaft gehalten.
   `YearInReviewPreviewView` verwendet das zugehörige CGImage mit festem
   Seitenverhältnis. Die vollständige einmalige Textfassung im Editor
   dient zum Lesen und für VoiceOver. Der Prüfmodus verbirgt die übrigen
   Kandidaten und zeigt „Auswahl ändern“ sowie die Rückkehr zum Rückblick.

## Gestaltung und Grenzen

Die Karte hat dunkelblauen Grund (#101D31), cremefarbene Schrift (#FFF1D2)
und eine zweite Druckfarbe in Apricot (#FFB267) für den Club oder Mint
(#81E5D6) für das Profil. Die Perspektive steht ausgeschrieben im Kopf.
Avenir Next trägt die Filmzahl und die Details, Georgia Bold die Jahreszeile.
Kontur, Seitenkerben, Lichtstrahlen, Sterne, Abrisslinie und Filmperforation
entstehen als Pfade. Ohne Highlights wächst die Zahl und die untere Partie
bekommt einen eigenen Abschluss. Mit Highlights wird der verbleibende Platz
gleichmäßig zwischen den belegten Blöcken verteilt. Für Werte stehen
50, 44, 38, 34 und 32 Pixel Schriftgröße zur Wahl. Die Bildgrenze von
4096 UTF-16-Einheiten schützt auch vor extremen Kombinationen aus
Grundzeichen und Akzenten. Es entsteht immer die vollständige Karte
oder eine verständliche Korrekturmöglichkeit.

Die Bedienoberfläche übernimmt `StatsDashboardCard`, `DisplaySettings`
und den Kontrastzugang des Bewertungsbereichs. Wie bei `StatsMetricGrid`
zählt die angebotene Breite. Die Vorschau bleibt einspaltig. Die Grafik
nutzt weder anpassbare Kartenhintergründe noch Material aus
`MovieRatingCardStyle`. Das Debug-Beispiel `PerformancePoster` schreibt
JPEG-Dateien für Messungen. Der produktive PNG-Weg hat keine Abhängigkeit
zu diesem Testcode, zum Bildercache oder zu Cloud-Einladungen.

## Nachweise im Quellstand

| Suite | Methoden | Nachweis |
| --- | ---: | --- |
| `YearInReviewTicketLayoutTests` | 2 | Alle 30 Auswahlen, Vorjahr, 1 und 5000 Filme, Textgrenzen, Abstände, Basislinien und Lesereihenfolge |
| `YearInReviewTicketTitleTests` | 2 | Umlaute, Akzente, Bindestrich, Trennpunkt, Emoji, verschiedene Schriften und Schreibrichtungen, langes Wort, zu langer Titel, explizite Abwahl |
| `YearInReviewPreviewPNGTests` | 3 | Club und Profil jeweils mit null, zwei und drei Highlights, neu dekodierte PNGs, leere Negativkontrolle |
| `YearInReviewPreviewLifecycleTests` | 3 | Mehrfachtipp, identische gehaltene Bytes und Bildreferenz, ungültige PNG, Neuversuch, Titelproblem und Freigabe des Ergebnisses |
| `YearInReviewPreviewRaceTests` | 4 | Alte Aktionen, Auswahl A → B → A, Abbruch, verspätete Fehler und Erfolge, Format- und Layoutwechsel |
| `YearInReviewPreviewStoreTests` | 4 | Echte isolierte Stores, Profil, Aktivierung, Titelkorrektur, Kader und Lesefehler ohne Veröffentlichung |
| `YearInReviewPreviewWindowTests` | 2 | Unabhängige Öffnungen, Entfernen des Ziels, Tabwechsel und Mitternacht |
| `YearInReviewPreviewHostingTests` | 2 | Fertige Ansicht beider Perspektiven sowie Abbruch, Titelkorrektur und Neuversuch bei maximaler Schrift und erhöhtem Kontrast |
| `YearInReviewPreviewUITests` | 2 je Gerät | Maximalschrift, Clubvorschau mit und ohne Titel, persönliche Note, einmalige Textfassung, Korrektur, Rückkehr und keine Freigabe |

`YearInReviewPNGProbe` untersucht Signatur, Einzelbild, Farbmodell,
Bitbreite, Kanalbelegung und die zulässigen technischen PNG-Blöcke.
`YearInReviewInkProbe` prüft die dekodierten Pixel stichprobenartig auf
Deckkraft, Farbflächen, Kontrast, die belegten Zeilen und Veränderungen
bei verschiedenen Auswahlen. Keine Prüfsumme über unabhängig neu erzeugte
Raster. Der Bytevergleich im Lebenszyklustest gilt nur für die eine
erzeugte und anschließend weiterverwendete PNG.

Der vorhandene `YearInReviewCardLayoutTests`-Host erhält zusätzlich
die inaktive Vorschau-Steuerung. Alle Assertions und Zeitlimits bleiben
erhalten. `StatsPresentationLayoutTests` und
`RecommendationLayoutScrollTests` gehören zur 276er-Auswahl.
Die Testdaten sind lokal. Der verzögerbare Renderer wartet an einem
kontrollierten Testtor. Kein Zugriff auf produktive Ressourcen und kein
Start einer echten Freigabe.

## Manuelle Sichtkontrolle und nächste Schritte

Im isolierten Simulator am Mac sind Club und Profil A nach dem Stichtag
30. September 2026 zu kontrollieren. Die Vorschau muss 5 bzw. 4 Filme
zeigen. Standard sind März und Thriller mit jeweils drei Filmen. Nach
Abwahl des Genres und Wahl beider Zusatzwerte müssen „Flut“ und 8,625
aus acht Noten bzw. 7,667 aus drei eigenen Noten sichtbar sein. Die
Grundversion hat in beiden Perspektiven keine leeren Felder. Bei
Rotation und großer Schrift bleibt die PNG gleich. Text und Bedienung
wachsen, VoiceOver liest die Inhalte einmal. Vollständige Schritte stehen
in der Mac-Anleitung.

Offen bleiben Apple-Build mit Warnungsvergleich, Unit einschließlich
echter Rasterung und Hosting, iPhone-UI, iPad-UI sowie die manuelle
Sicht- und VoiceOver-Prüfung. PR08 muss vor jeder beabsichtigten Übergabe
erneut den aktuellen Besitzer und das konkrete Ergebnis prüfen. Es gibt
noch keinen Exportweg, keine Dateiablage und keine Systemfreigabe.

## FIX01 · Einheitlicher CoreGraphics-Import im Unit-Target · 20.12.2026

Die drei ersten PR07-Läufe scheiterten beim Kompilieren von
`filmfreaksTests`. Die Testbäume waren leer. Auch die Auswahl für
iPhone und iPad baut dieses Testtarget mit. Der Xcode-Status 65 und die
fehlenden UI-Kennungen folgten aus demselben Buildfehler. Es liegt kein
Ergebnis über die Ausführung der PNG- oder UI-Tests vor.

Wie die drei vorhandenen Tests für Bildgrößen, Bildanfragen und Filmroulette
verwenden nun auch die sieben betroffenen Dateien `internal import CoreGraphics`.
Alle zehn Importe dieses Moduls im Unit-Target haben damit dieselbe
Sichtbarkeit. Betroffen sind die beiden Hilfen für Raster und PNG sowie
die Hosting-, Lebenszyklus-, PNG-, Ticketlayout- und Titelsuiten der
Vorschau. Die Änderung bleibt im Testtarget. App, UI-Testquellen, Scheme,
Testplan, Sprachmodus, Build-Einstellungen, Assertions und Timeouts bleiben
unverändert.

Nach Installation nur die Beilagen von FIX01 verwenden. Der UI-Starter
prüft die aktualisierten Dateiwerte und dieselben Testkennungen. Neu
nachzuweisen sind der Debug-Build, 2.840 Unit-Methoden mit 276 gezielten
Kennungen, 24 UI-Fälle auf dem iPhone und 18 auf dem iPad sowie die
oben beschriebenen manuellen Sicht- und Bedienprüfungen.

## FIX02 · PNG-Ausgabe, zugänglicher Vorschauinhalt und Karteneinstieg · 20.12.2026

### Befund nach FIX01

Das Importproblem ist behoben. Der Unit-Baum belegt 2.835 von 2.840
bestandenen Methoden, darunter 271 von 276 gezielten Kennungen. Alle
fünf Fehler werfen `.metadata` in der unabhängigen PNG-Prüfung. Auch
die leere Kontrollgrafik scheitert vor dem Dekodieren. Welcher Zusatzblock
vorlag, ist aus dem Fehlercode nicht erkennbar. Daraus lässt sich keine
Aussage über den Inhalt oder die Vertraulichkeit dieses Blocks ableiten.

Auf dem iPhone bestanden 21 von 24 und auf dem iPad 16 von 18 Fällen.
Die beiden Vorschauabläufe erreichten je Gerät die Textprüfung. Der
anschließende Test auf irgendein Bild innerhalb der gesamten Scrollansicht
schlug jeweils fehl. Das gefundene Element und eine doppelte Sprachausgabe
sind nicht belegt. Auf dem iPhone blieb außerdem „Karte zusammenstellen“
bei maximaler Schrift über alle 40 Gesten auf y = 2304. Beim späteren
Club- und Profileinstieg gelang das Scrollen erst nach vielen Versuchen.

### Änderungen

- `YearInReviewCardPNG` übernimmt ausschließlich das lokal von ImageIO
  angelegte Raster. Nach Prüfung des RGB-Kopfs behält es die komprimierten
  Zeilen mitsamt ihren Blockprüfsummen bei. Es verwirft Zusatzblöcke und
  setzt genau die sRGB-Kennzeichnung des bereits in sRGB erstellten Bitmaps.
  Unbekannte kritische Blöcke, Transparenz, Animation und unvollständige
  Strukturen sind unzulässig. Vor jeder Dekodierung prüft der
  `YearInReviewRasterWorker` die endgültige Struktur auch bei injizierten
  Renderern. Erst danach wird dieselbe PNG vollständig dekodiert.
- Die unabhängige `YearInReviewPNGProbe` verlangt genau diese engere
  Blockauswahl. Auch das einfarbige Gegenbeispiel erhält eine gültige
  Bildstruktur. Alle Prüfungen für Farbe, Deckkraft, Zeilen, Kontrast
  und Bildinhalt bleiben erhalten. Zwei weitere Methoden in
  `YearInReviewPreviewPNGTests` prüfen einen gültigen Textblock, die
  Abweisung vor der Anzeige, die unveränderten Bilddaten derselben
  Kodierung, abgeschnittene Daten, eine falsche Länge und Animation.
- `YearInReviewPreviewView` zeichnet mit SwiftUI Canvas ausschließlich
  das bereits dekodierte CGImage. Die Grafik bleibt dekorativ. Die
  eigene Accessibility-Gruppe der fertigen Seite enthält Überschrift,
  Korrektur, vollständigen Text und Rückkehr. Die UI-Tests verifizieren
  die Gruppe und prüfen sie am Anfang und beim Kartentext auf Bildknoten.
  Im gesamten Scrollbereich müssen sowohl Textkennung als auch
  vollständige Beschriftung jeweils genau einmal vorkommen.
- Beide Kartensuiten erreichen den Einstieg über `visibleCardEntry`
  und den vorhandenen Messhelfer `revealForMeasurement`. Der zieht am
  Innenrand und verlangt die vollständig sichtbare, antippbare Schaltfläche.
  Das Budget von 40 Gesten bleibt bestehen. Keine neue Wiederholung und
  keine Änderung an den globalen Scrollhelfern oder Timeouts.

Die neue Auswahl umfasst 278 Unit-Kennungen bei insgesamt 2.842 erwarteten
Methoden. iPhone und iPad bleiben bei 24 und 18 Fällen. Die Mac-Abnahme
mit erneuter Sicht- und VoiceOver-Prüfung ist offen. Die Beilagen von FIX02
ersetzen die früheren Startskripte für diese Läufe.

## FIX03 · Filmzahl bei der Rückkehr zur Clubansicht · 20.12.2026

### Auswertung von FIX02

Im Unit-Log bestanden 2.841 Swift-Testing-Methoden und der gehostete
DataSafety-XCTest. Alle 278 gezielten Kennungen sind einzeln belegt,
darunter die fünf zuvor gescheiterten Prüfungen und beide neuen
PNG-Prüfungen. Der gesonderte Unit-Testbaum lag nicht vor.

Beide UI-Testbäume enthalten alle vorgesehenen Kennungen genau einmal.
Die Vorschau für Club und Profil bestand auf beiden Geräten. Das iPad
bestand alle 18 Fälle. Der einzige Fehler unter 24 iPhone-Fällen lag in
`YearInReviewCardUITests/testLargestTextKeepsChoicesAndReturnReachable`.
Bei maximaler Schrift erreichte der Test den Karteneditor, kontrollierte
Auswahl und Text und kehrte zu „Unser Jahr“ mit der Jahreswahl 2026
zurück. Die anschließende Kontrolle der Filmzahl scheiterte. Die obere
Kante des Texts lag unverändert bei y = 877, der sichtbare Bereich
endete bei y = 791. Keine der 24 Gesten verschob das Ziel. Welche
Komponente die Gesten verarbeitet hat, geht aus dem Log nicht hervor.
Der Neustart des Testrunners und Fehler 72 bei der Diagnosesammlung
sind Begleitbefunde. Ein App-Absturz ist nicht belegt.

### Umfang und Nachweis

`YearInReviewUITests.swift` verwendet in `checkVisible` für die
Clubfilmzahl unterhalb der sichtbaren Fläche die bereits beim Einstieg
erfolgreiche langsame Randgeste aus `revealForMeasurement`. Die Fläche
ergibt sich aus Fenster, Scrollansicht, Kopf und Tab-Leiste. Alle anderen
Zeilen, eine bereits sichtbare Filmzahl und die Suche nach oben behalten
den bisherigen Weg. Die Prüfung nach einer möglichen Neuladung verwendet
dieselbe Entscheidung. Die Zahl der Versuche bleibt je Aufruf auf 24
begrenzt. Der Text „5 Filme“, die Erreichbarkeit, die Jahreswahl, die
Abwesenheit persönlicher Zeilen und die Pfadtiefe bleiben Pflicht.
Die App und die gemeinsamen Scrollhilfen sind unverändert.

Der Modus `rueckkehr` von `PRUEFEN.command` prüft auf einem isolierten
iPhone-Simulator genau diesen Fall. Sein Ergebnis ist gesondert als
1/1 auszuweisen. Die Modi `iphone` und `ipad` behalten alle 24 bzw.
18 Kennungen. Kein automatischer Wiederholungsversuch. Für FIX03 sind
Kompilierung des UI-Targets und nativer Nachweis der Rückkehr offen.
