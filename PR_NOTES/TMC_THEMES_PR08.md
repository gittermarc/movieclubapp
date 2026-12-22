# TMC-THEMES · PR 08/12 · Film- und Personendetails

Stand 22.12.2026 · filmfreaks · iOS 26

**Nachtrag [FIX01](TMC_THEMES_PR08_FIX01.md)** · Der erste native Unit-Lauf ergab 121 von 123 bestandenen Methoden. Die folgenden Prüfangaben beschreiben die ursprüngliche Lieferung. Für die Wiederholung gilt der Prüfstarter aus FIX01 mit 126 Methoden in 35 Suiten.

[Darstellung](../Contracts/APPEARANCE_CONTRACT.md) · [Qualität](../Contracts/QUALITY_CONTRACT.md) · [Isolation](../Contracts/RUNTIME_ISOLATION_CONTRACT.md) · [Empfehlungen](../Contracts/MOVIE_RECOMMENDATIONS_CONTRACT.md) · [Sichtungsdatum](../Contracts/WATCHED_DATE_CONTRACT.md) · [Gestaltungsreferenz](TMC_THEMES_DESIGN/TMC-Themes.pdf)

## Ausgangspunkt

Die 2.985 Projektdateien des Anhangs ohne Finder- und Archivmetadaten stimmen mit dem geprüften Stand nach PR 07 überein. Das unveränderte PDF beschreibt Club, Filme und Darstellung. Die Details führen die dort verwendeten Farben und Flächen fort. Es gibt keine gesonderte Detailseite im Entwurf.

## Film und Bild

Sammlung und Timeline führen in `MovieDetailView`, Suche und weiterführende Empfehlungen in `SearchResultDetailView`. Die beiden Hosts behalten ihre unterschiedlichen Aktionen und Reihenfolgen, die Prüfung des aktuellen Kontexts und das einmalige Scrollziel für Empfehlungen. `MovieDetailAppearance` liest die bestehende Instanz und das effektive Farbschema. `MovieDetailCanvas`, `MovieDetailBar` und `MovieDetailSurface` stellen die gemeinsamen Farben bereit. Die bisherigen Wrapper bleiben erhalten. Die Breiten- und Spaltenregeln in `MovieDetailContentLayout` bleiben wirksam.

- Red Carpet legt die Textfläche auf den weinroten Kopfbereich, die Inhalte auf Bordeauxkarten mit feiner Kontur und Fakten in eingelassene Flächen. Drive-In zeigt den Kopf auf Creme, trennt die Abschnitte im Plain-Stil mit Linien und verwendet helle Nebenflächen für die einzelnen Fakten. Der manuell gewählte Kartenstil bleibt maßgeblich.
- Der Text im Filmkopf erhält in den beiden Themes einen opaken Hintergrund. Das Foto bekommt keine Akzenttönung. Auf Standardflächen schützt eine neutrale schwarze Überlagerung mit 84 Prozent Deckung die weiße Schrift, bei erhöhtem Kontrast mit 91 Prozent, bei reduzierter Transparenz mit 100 Prozent. Auch der hellste Bildpunkt ist damit abgedeckt. Bei den neuen Themes bleibt das Bild hinter der eigenen Textfläche sichtbar.
- Handlung, Kurzinfos, Besetzung, zusätzliche Fakten, Schlüsselwörter, Trailer, Länderwahl, Anbieter und persönliche Angaben übernehmen die Rollen. Zugehörigkeit, Anbieterpriorität und Fehlermeldungen behalten ergänzende Symbole. Der Datumseditor speichert weiterhin ausschließlich auf Bestätigung. Das Öffnen eines undatierten Films lässt `watchedDate` leer.
- `MovieMembershipBadgeView` verwendet vollständige opake Paare für die vier Zustände. In der Filmreihe steht das Badge unter dem Poster und kann bei großer Schrift oder langen Übersetzungen wachsen. Suche, Empfehlung und beide Filmziele verwenden dieselbe Komponente. Detailziel und Listenaktion bleiben getrennt. Bei einem Film in beiden Listen bleibt die vollständige Statusbeschreibung erhalten.
- Der Einstieg zu Bewertungen und der gesperrte Backlog-Hinweis sind angepasst. Bewertungsformular und Leser folgen in PR 09. Safari, YouTube, Systemdialoge, Modelle und CloudKit bleiben unberührt.

## Personen

`TMDbPersonDetailSheet` und `SRTMDbPersonDetailSheet` behalten ihre eigenen Ladeaufgaben. `actorDetailSheet` liest die bestehende Statistikprojektion samt gefilterten Gruppenfilmen. Porträt, Name, Rolle, Fakten und Biografie teilen die Darstellung. Die Filmziele behalten die aufklappbare Biografie, die Statistik die vollständige Fassung. Der lokale Testclient ist auf Debug im Simulator mit aktiver Isolation beschränkt. Bildschlüssel, Fehlergrenzen, Fristen, Credits und Profilaktivierungen bleiben in ihren bisherigen Zuständigkeiten.

## Prüfstand

| Bereich | Ergebnis |
|---|---|
| Ausgeführt | 58 geänderte oder neue Swift-Dateien mit Tree-sitter syntaktisch geprüft, Imports aller drei Targets abgeglichen. In den geänderten produktiven Dateien blieben die 41 bisherigen Bedienkennungen, zehn Sheet-Anschlüsse, fünf Task-Modifier und sechs Messmarken erhalten. |
| Ausgeführt | Unabhängige sRGB-Rechnung für alle vier Farbschemata und 39.304 Kombinationen synthetischer Akzente. Das schwächste der 16 Badge-Entwurfspaare ergibt 6,89 zu 1. Für den aktuellen Film ergeben sich 13,49 zu 1 und 8,27 zu 1. Die Schrift im farbigen Filmkopf erreicht mindestens 6,69 zu 1. Über Weiß ergibt die neutrale Abdunklung in linearem Licht mindestens 5 zu 1 bzw. 7,5 zu 1. |
| Bestanden | 98 Python-Tests der vier Projektwerkzeuge. Vollständiger Abgleich der ausgewählten Swift-Methoden und Argumentvarianten. 28 simulierte Starterfälle einschließlich unvollständiger Ergebnisse, Sprachbeobachtung und Fehlerauswertung. |
| Bestanden | Projektprüfung, Installation auf Wegwerfkopien, Sicherungsabgleich, Wiederholung, Konflikte vor und nach Installation, unsichere Pfade, Symlinks und Rücknahme bei simuliertem Schreibfehler. |
| Fehlgeschlagen | Keine der hier ausführbaren Abschlussprüfungen. |
| Offen | Nativer Build, Swift-Typprüfung und Warnungen, Unit- und Hosttests, beide UI-Läufe, VoiceOver und Sichtprüfung. Diese Umgebung enthält weder Xcode noch Apple-SDK. |

### Warnungen

Der letzte native PR-07-Lauf bestand 168/168 Methoden. Alle 86 bekannten Swift-Warnstellen aus PR 07 und PR 06 sind weiterhin im Quellstand zuordenbar. In den bearbeiteten Dateien liegen zwei bekannte Stellen in `MovieRecommendationCardView.swift` und `MovieSearchCardActionsView.swift`. Neue Swift-Warnungen bleiben bis zum nativen Lauf offen. Der Starter trennt bekannte, verschobene und bislang unbelegte Stellen. Der Prüfhinweis kann auch bei bekannten Stellen innerhalb des Pakets erscheinen.

## Native Reihenfolge

1. `PRUEFEN.command` mit Wahl 1 starten. 35 Suiten umfassen 123 Methoden und mit Varianten 147 Ausführungen. `MovieDetailThemeTests` prüft Textuntergründe, Kartenstil und große Schrift. `MovieMembershipThemeTests` prüft Symbole, die wirklichen Farbpaare, manuelle Akzente sowie schmale und lange Beschriftungen.
2. Im selben Lauf montieren `MovieDetailThemeHostingTests` beide produktiven Filmziele mit lokalen Daten, einem funktionierenden Backdrop und dem Fehlerfall ohne Backdrop. Beim Wechsel und Zurückwechseln werden Metadaten- und Anbieteraufträge, Bildstarts, angenommene Bildschlüssel, Filmrevision, Journal und unbekanntes Datum verglichen. `PersonDetailThemeTests` prüft beide Filmsheets, Abrufzahlen, fehlende und defekte Porträts und große Schrift. Die bestehenden Tests für Hero-Layout, Metadaten, Empfehlungen, Personenfrische, Statistik, Bildaufträge und Datumsbearbeitung laufen mit.
3. Später Wahl 2 auf einem iPhone und Wahl 3 auf einem iPad im Vollbild ausführen. Je 18 Methoden aus sechs Klassen prüfen die Filmhierarchien, adaptive Darstellung, Datumsbearbeitung, die lokale Statistikperson und beide Themes. Alle Auswahlen nutzen die tatsächlichen Kennungen und die vorhandene isolierte Testumgebung.

Die vier neuen UI-Fälle öffnen denselben lokalen Film „Filmgeschichten“ in Sammlung und Suche. Sie wechseln die Darstellung bei geöffnetem Film, öffnen Personen, prüfen den lokalen Anbieter, brechen die Datumsauswahl ab und öffnen eine weitere Empfehlung. Bei vollständigem Durchlauf bleiben je Gerät 16 Aufnahmen in `Tests.xcresult`. Die Namen beginnen mit `TMC-Themes-PR08-redCarpet-` bzw. `TMC-Themes-PR08-driveIn-`. Es folgen `Collection-` oder `Search-` mit `Mit-Backdrop`, `Ohne-Bild` oder `Person`. Zusätzlich gibt es je Theme `Reihe-320` und `Empfehlung-320`.

Für die Sichtprüfung zusätzlich Hintergrundbilder und Porträts, verschwundene oder fehlgeschlagene Bilder, native Leisten, Anbieterlogos, den Kalender, Rückkehr aus Safari und YouTube sowie den Statistikweg prüfen. Aufnahmen und native Ergebnisse entstehen erst auf dem Mac.

## Commit

`feat(details): unify themed movie metadata, membership badges and person sheets`
