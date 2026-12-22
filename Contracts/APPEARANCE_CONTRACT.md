# The Movie Club · Darstellung

Stand 22.12.2026 · TMC-THEMES · PR 12/12

[Entwürfe](../PR_NOTES/TMC_THEMES_DESIGN/TMC-Themes.pdf) · [PR 01](../PR_NOTES/TMC_THEMES_PR01.md) · [PR 02](../PR_NOTES/TMC_THEMES_PR02.md) · [PR 03](../PR_NOTES/TMC_THEMES_PR03.md) · [Qualitätsregeln](QUALITY_CONTRACT.md) · [Testisolation](RUNTIME_ISOLATION_CONTRACT.md) · [Refresh](APP_REFRESH_CONTRACT.md) · [Filmjahr](YEAR_IN_REVIEW_CONTRACT.md)

## Aktueller Umfang

PR 01 stellt dem App-Target Farbwerte, Kontrastberechnung und eine lesende SwiftUI-Anbindung zur Verfügung. Seit PR 02 sind Speicherung, die drei Wurzeln und die gefüllten Primäraktionen angebunden. PR 03 macht alle sechs Presets mit lokaler Vorschau und die beiden zusätzlichen Akzente auswählbar.

[PR 04](../PR_NOTES/TMC_THEMES_PR04.md) gestaltet den Club und die gemeinsamen Navigationsflächen. [PR 05](../PR_NOTES/TMC_THEMES_PR05.md) bindet beide Sammlungen und alle drei Filmansichten an. [PR 06](../PR_NOTES/TMC_THEMES_PR06.md) führt die Darstellung durch Planung, Abstimmungen und Filmabenddetails bis zum Abschluss.

| PR | Aufgabe | Stand |
|---|---|---|
| 01 | Paletten, Kontrastpaare, alternative Schemata, Tests und Vertrag | 21/21 Unit und Hosting bestanden, UI vertagt |
| 02 | Speicherung, App- und Testwurzeln, gemeinsame Aktionen | 32/32 Unit und Hosting bestanden, UI vertagt |
| 03 | Presetauswahl, Akzentwahl und Live-Vorschau | 43/43 nach FIX01 bestanden, UI vertagt, FIX02 in PR 04 |
| 04 | Club und gemeinsame Navigation | 74/74 Unit und Hosting bestanden, UI vertagt |
| 05 | Filme, Backlog, Kompaktliste und Cover-Grid | 111/111 Unit und Hosting bestanden, UI vertagt |
| 06 | Filmabend, Planung, Kalender, Roulette und Abstimmungen | 121/121 Unit und Hosting bestanden, UI vertagt |
| 07 | [Entdecken, Suche und Empfehlungen](../PR_NOTES/TMC_THEMES_PR07.md) | 168/168 Unit und Hosting bestanden, UI vertagt |
| 08 | [Film-, Metadaten- und Personendetails](../PR_NOTES/TMC_THEMES_PR08.md) | 126/126 Unit und Hosting nach [FIX01](../PR_NOTES/TMC_THEMES_PR08_FIX01.md) bestanden, UI vertagt |
| 09 | [Bewertungen, Entwürfe und Rezensionen](../PR_NOTES/TMC_THEMES_PR09.md) | 214/214 Unit und Hosting bestanden, UI vertagt |
| 10 | [Statistik, Timeline, Ziele und Filmjahr-Bedienung](../PR_NOTES/TMC_THEMES_PR10.md) | 223/223 Unit und Hosting bestanden, UI vertagt |
| 11 | [Einstellungen, Gruppen, Export und Nebenflächen](../PR_NOTES/TMC_THEMES_PR11.md) | Unit 331/331, UI und Sichtkontrolle offen |
| 12 | [Zusammenspiel aller sechs Presets](../PR_NOTES/TMC_THEMES_PR12.md) | Prüfstrecken umgesetzt, native Abnahme offen |

## Farbrollen und wirksames Schema

Die stabilen Rohwerte von `AppearanceSurfaceStyle` sind `standard`, `redCarpet` und `driveIn`. Der Stil ist unabhängig von der exakten Erkennung einer Kombination durch `currentPreset`. Die erste und dritte Farbspalte entsprechen den freigegebenen Modi. Die Zwischentöne der eingelassenen Flächen und die beiden alternativen Schemata sind Ergänzungen für die Darstellung. Alle tabellierten Werte sind opake sRGB-Werte.

| Rolle | Red Carpet dunkel | Bordeaux hell | Drive-In hell | Kobalt dunkel |
|---|---|---|---|---|
| Grundfläche | #1B0B14 | #FFF4EC | #FFF3D6 | #091632 |
| Karte oder Nebenfläche | #4B1629 | #FFFCF7 | #FFFCF3 | #102450 |
| Eingelassene Fläche | #351321 | #F4DFD7 | #F8E9C9 | #132B57 |
| Kopfbereich | #591125 | #F9E4DF | #FFF3D6 | #142F62 |
| Text | #FFF2DC | #391120 | #112456 | #FFF3D6 |
| Metadaten | #E4C0BA | #724051 | #485575 | #C4D5FF |
| Akzent und Primärfüllung | #FFD383 | #861D42 | #153FC4 | #A4C1FF |
| Schrift auf Primärfüllung | #1B0B14 | #FFFFFF | #FFFFFF | #091632 |
| Weiche Akzentfläche | #63303A | #F5DCCD | #E2E9FF | #1B3568 |
| Datumsfläche | #63303A | #F7E5D7 | #FFDFB4 | #243864 |
| Zierlinie | #925A46 | #BF8B74 | #ADBAD9 | #526996 |
| Dekor | #FFD383 | #95602C | #C43921 | #FF826C |

`AppearanceSwatches` enthält die Werte ohne SwiftUI-Abhängigkeit. `DisplaySettings.appearancePalette` liefert die typisierten Rollen. In einer SwiftUI-Ansicht liest `AppearancePaletteReader` als DynamicProperty die tatsächliche Umgebung und nutzt `MovieDetailAccessibility` samt lokalem Override. Übergebe die vorhandenen DisplaySettings. Lege keine zusätzliche Instanz an. Die Auswahl des Schemas beruht auf dem wirksamen `EnvironmentValues.colorScheme`, auch im Sheet oder bei lokaler Vorschau. Die Auflösung ist eine reine Leseoperation.

Für `standard` bleiben die semantischen Systemfarben, der bisherige Tint und die bestehenden Helfer aus DisplaySettings+TintStyles maßgeblich. Eine fehlende `primaryAction` steht für die bisherige native Tastenbehandlung. Bei Material bleibt der bisherige Aufrufer für Materialtyp und deckende Alternative zuständig. `cardSurface` gibt bei reduzierter Transparenz diese Alternative aus. Abweichende bisherige Systemflächen behalten ihre jeweilige Rolle. Für die neuen Paletten ist die Karte opak.

## Bedienung und Kontrast

- `primaryAction` und `selection` halten Füllung und Beschriftung jeweils zusammen. Red Carpet zeigt die Auswahl auf der weichen Akzentfläche mit Akzentschrift und einer funktionalen Kennzeichnung. Drive-In nutzt das Primärpaar. Die feine Zierlinie und das Ornament dürfen ausschließlich schmücken. Weder Zustände noch Bediengrenzen dürfen allein daran erkennbar sein.
- Die funktionale Kontur verwendet auf den vorgesehenen Grundflächen den Akzent, bei höherem Kontrast die Textfarbe. Die Trennlinie verwendet die Metadatenfarbe mit 82 Prozent Deckkraft, bei reduzierter Transparenz oder höherem Kontrast vollständig deckend. Die Primärfüllung hat eine eigene lesbare Schrift. Aktive Texte müssen mindestens 4,5 zu 1 erreichen, relevante Grenzen und Erkennungsmerkmale mindestens 3 zu 1. Diese Werte betreffen die vorgesehenen Kombinationen der neuen Paletten.
- Der Primärkontrast beträgt rund 13,49 zu 1 für dunkle Schrift auf Champagner und 8,27 zu 1 für Weiß auf Kobalt. Weiß auf Champagner erreicht nur etwa 1,41 zu 1. Text auf den übrigen Flächen verwendet die Rollen Text, Metadaten oder Akzent. Die Tests lösen die SwiftUI-Farben im jeweiligen Schema auf. Bei einer transparenten Linie wird die ungünstigere Mischung in linearem und kodiertem sRGB über der jeweiligen opaken Fläche gewertet.
- `AppearanceAccentSource.design` liefert die definierte Variante. Bei `currentSetting` wird der individuelle Tint aufgelöst. Die Berechnung begrenzt die Komponenten auf sRGB und mischt bei Bedarf in linearem Licht in Richtung Weiß oder Schwarz. Maßgeblich ist die ungünstigste Helligkeit aus Grundfläche, Karte, eingelassener Fläche, Kopfbereich, Datum, weicher Akzentfläche und Primärbeschriftung. Ziel mit Reserve sind 4,65 zu 1, bei erhöhtem Kontrast 7 zu 1 für diese manuelle Akzentberechnung. Die abgeleitete Füllung ist deckend. Die gespeicherte Wahl bleibt unverändert.
- Ab PR 02 wird der Flächenstil eigenständig in der vorhandenen Darstellung gespeichert. Bei geänderter Systemdarstellung bleibt er erhalten. Rückkehr zum ursprünglichen Schema stellt die Originalwerte wieder her. Ein manuell gewählter Akzent verwendet die angepasste Variante. Ein anderer Jahresschalter, die Schriftwahl oder ein geändertes Layout dürfen die Flächen nicht abschalten. Ein früheres Preset oder Reset setzt den Stil wieder auf standard.
- Auswahl zusätzlich durch Haken, Text oder eindeutige Form und zugänglichen Wert kennzeichnen. Status, Erfolg, Warnung, Fehler und Wertung behalten ihre fachliche Bedeutung. Tomatenrot ist Dekor. Die App respektiert große Schrift, VoiceOver und die vorhandenen Mindestgrößen der Ziele. Dekor weicht vor Text, empfängt keine Taps und wird von VoiceOver ignoriert. Keine Übergangsanimation oder Bewegung bei deaktivierter Bewegung. Systemmaterial nur gemäß der jeweiligen Fachregel.

## Speicherung und Präsentation ab PR 02

- `DisplaySettings_SurfaceStyle` ist ein einzelner Textwert in `choices` von `display-settings-v1.json`. Ausstehende Bearbeitungen haben Vorrang vor gespeicherten Werten. Fehlt der Schlüssel, gilt ein vorhandener gültiger Defaults-Wert, sonst `standard`. Unbekannte oder falsch typisierte Archivwerte ergeben `standard` und bleiben bei fremden Änderungen erhalten. Start und erneutes Lesen schreiben keine Werkseinstellungen. Kein zusätzlich gespeicherter Presetname.
- Das vorhandene Archiv führt vor dem Commit die aktuellen Werte zusammen. Erst nach erfolgreichem Schreiben und Rücklesen werden die bearbeiteten Werte in Defaults gespiegelt. Bei Fehlern bleiben die Wahl und der bisherige Fehler- und Retry-Weg erhalten. Reine Defaults- und transiente Instanzen nutzen ihre bisherigen Grenzen.
- Die vier alten Profile und der Reset setzen `standard` innerhalb des vorhandenen Batchs. Eine individuelle Abweichung kann `currentPreset` auf nil setzen, während der Flächenstil erhalten bleibt. Ein Presetwechsel erhält den Bewertungsmaßstab und die unabhängigen Einstellungen. Der ausdrückliche Reset stellt weiterhin die Werkseinstellungen her.
- `movieClubAppearance` verwendet das konkrete DisplaySettings-Objekt am Live-Root, an beiden isolierten UI-Wurzeln und in ContentRouting. Die Präferenz geht über `preferredColorScheme` an die Präsentation. Die Palette verwendet das wirksame Schema. Schrift und Tint werden an derselben Grenze gesetzt. Ein lokaler Wechsel von Schema oder Accessibility führt beim Lesen zur erneuten Auflösung. Eigenständige Hosts können `reader.palette(for: displaySettings)` mit der vorhandenen beobachteten Instanz verwenden.
- `currentSetting` verwendet auf der zugehörigen Fläche mit `champagne` bzw. `cobalt` die exakten Designpaare in beiden Kontraststufen. Für andere Kombinationen auf diesen Flächen gilt die manuelle Anpassung. Auf `standard` bekommen die neuen Akzente das zum wirksamen Schema passende Paar einschließlich der Beschriftung, ältere Akzente bleiben systemgeführt. `design` steht auch für die eigenständige Darstellung einer Auswahlkarte zur Verfügung. Der exakte Presetvergleich steuert keine Farben.
- `appearancePrimaryAction` und `appearanceSecondaryAction` werden direkt an einzelnen Aktionen verwendet. Systemstil, explizite frühere Tints und Rollen bleiben auf Standardflächen erhalten. Bei neuen Flächen teilen sich Label und Fortschrittsanzeige eine geprüfte Schriftfarbe. Drücken verstärkt den Innenrand. Gesperrte Aktionen verwenden eingelassene Fläche, Metadatenfarbe und beim gemeinsamen Tastenstil einen gestrichelten Rand. Die native Swipe-Aktion erhält eine auf weißes Systemlabel geprüfte Farbe. Kontextmenüs und destruktive Rollen bleiben systemgeführt.
- Die Farbauflösung hat keinen Zugriff auf Refresh, Live-Dienste oder neue Speicherorte. Eine geänderte Farbe kann die vorhandene Beobachtung wecken. Gleiche fachliche Eingaben dürfen keine neue Aktivitätsprojektion auslösen. Startfreigabe, Splash, Navigation, lokale Testdaten und Accessibility-Overrides bleiben an ihren bisherigen Besitzern.

## Profile ab PR 03

| Einstellung | Red Carpet | Drive-In |
|---|---|---|
| Untertitel | Samtrot und Gold zur Premiere | Sommerabend im Autokino |
| Schema und Farbe | Dunkel, Champagner | Hell, Kobalt |
| Schrift, Dichte, Ecken | Serif, Cozy, Rund | Rounded, Normal, Extra |
| Liste, Raster | Cards, groß | Plain, normal |
| Listenbewertung | Stern und Zahl | Ø und Zahl |

Beide setzen Jahr, Datum, Bewertung, TMDb-Ersatzwert und Kompaktposter auf sichtbar. Ort und Vorschlagender sind zunächst ausgeblendet. Die bisherigen Schalter bleiben bedienbar. Maßstab des Durchschnitts, Aktivitätszugang und persönlich gewählte Listenansicht bleiben unabhängig. Die vier alten Presets bleiben in Reihenfolge und Wirkung erhalten.

### Auswahl und Vorschau

- Die stabilen Kennungen `redCarpet` und `driveIn` folgen auf `neonNight`. Jede Karte liest ihr eigenes Profil. Nur ihr Inhalt bekommt das lokale Schema, die Systemoption folgt der Umgebung. Die drei Tags nennen Schema, Dichte und Listenstil. Der innere Rand und der Haken verwenden die Kartenfarben, der äußere Rand die Umgebung.
- Die horizontale Auswahl zeigt beim Öffnen die aktive Karte und lässt sich frei verschieben. Namen und Untertitel dürfen umbrechen. Bei Platzmangel stehen die Tags untereinander. Ziele messen mindestens 44 pt. VoiceOver erhält Bezeichnung, Tags und Auswahlzustand. Reduzierte Bewegung deaktiviert Zoom und beide Auswahlanimationen.
- Individuell gilt bei einer Abweichung vom vollständigen Profil. Beim Zurückstellen des letzten Unterschieds wird das Profil wieder erkannt. Die lokale Filmvorschau zeigt die gewählte Listenform und die Bewertungsquelle einschließlich des optionalen TMDb-Ersatzwertes. Die Vorschau liest keine echten Filme oder Bilder.

## Club und gemeinsame Navigation ab PR 04

- Die native Inline-Navigation, die anpassbare Tab- und Seitenleiste und eine einzige Kontextzeile bleiben erhalten. Kopf und Tabfläche beziehen lokale Farben aus der Umgebung. Der rote Punkt nutzt ausschließlich vorhandenen Abstand in der Gruppenauswahl. Eigenständige Präsentationen wie das Filmjahr behalten ihre Leisten.
- Red Carpet nutzt opake Bordeauxkarten und eine feine Zierlinie. Bei Drive-In bleibt die Grundfläche im Plain-Profil auch zwischen den Abschnitten sichtbar. Die Kontur um den nächsten Abend und die Datumsfläche heben ihn hervor. Eine manuelle Kartenwahl bleibt wirksam. Höherer Kontrast oder reduzierte Transparenz schalten die Aufhellungen aus.
- Der echte Titel hat Vorrang vor Raute oder Stern. Die Motive haben keine Bedien- oder Statusfunktion. Das Ziel `shell.club.next-night` verbindet die Angaben zum Abend mit der vorhandenen Öffnen-Aktion. Der 2:3-Posterplatz und die vier Dashboard-Slots erhalten ihre Identität.
- Ein reiner Stilwechsel belässt Gruppe, Mitglied, Tab, Pfad, Auswahl, laufende Aufgaben und Aktualisierungsgrenzen beim bisherigen Besitzer. Der Darstellungswechsel startet keine Fachaktion. Die Vergleiche verwenden ausschließlich lokale Testdaten.

## Filmsammlung ab PR 05

- Die Auswahl von „Gesehen“ oder „Backlog“, beide Suchtexte, Sortierungen, Filter und Scrollpositionen bleiben in der Sammlung. `ContentView_ViewStyle` wählt getrennt Details, Kompaktliste oder Cover-Grid. Der Kartenstil bestimmt die Fläche um den Filmlink. Die Rasterdichte bestimmt die adaptive Mindestbreite.
- Red Carpet zeigt eine opake Karte mit einer einzigen feinen Zierkontur und einen Stern mit Zahl. Drive-In zeigt im Plain-Profil offene Zeilen auf Creme mit Trennlinien und Ø vor der Zahl. Höherer Kontrast verstärkt die Konturen. Die Split-Auswahl nutzt zusätzlich Haken und VoiceOver-Merkmal. Das native Wischziel berücksichtigt seine weiße Systemschrift.
- Die persönliche Beitragsanzeige, die eigentliche Zahl mit Quelle und der Bewertungseinstieg bleiben getrennt. Kriterien, Fazit, Kriterien-Fallback, TMDb und fehlende Zahlen folgen `ContentRatingValuePresentation`. Ein unbekanntes Datum liefert kein Anzeige- oder Sortierdatum. Individuelle Schalter und Badge-Stile bleiben wirksam.
- Die Filme behalten ihre IDs, die Poster ihre tatsächlichen Zielgrößen und die Backlog-Gründe ihre bestehende fachliche Gültigkeit. Ein reiner Farbwechsel ändert keine Eingabesignatur. Bewertungsmodus, TMDb-Sichtbarkeit und veränderte Filmdaten bleiben wirksame Eingaben.

## Filmabende ab PR 06

- Der [Terminvergleich](MOVIE_NIGHT_POLL_CONTRACT.md#terminvergleich-ab-abstimmungen-pr-05) verwendet dieselben Kalendertage und Zeittexte wie die Antwortkarten. Pro Option gibt es eine Auswahltaste mit Haken und eine getrennte Klappzeile für Namen. Rang und Gleichstand bleiben als Text sichtbar. Die eingeblendete Prüftaste und die anschließende Bestätigung verwenden die primäre Aktion. Bei AX5 stehen längere Inhalte untereinander. Alle sechs Presets behalten die Identität der Auswahl, Fokus und Position. Nur eine geänderte Terminwahl gibt Auswahlfeedback.

- [Terminantworten](MOVIE_NIGHT_POLL_CONTRACT.md#terminantworten-ab-abstimmungen-pr-04) verwenden die Planungsseite, Karten und eingelassene Namensflächen, `movieNightChoiceButton` und die primäre Speicheraktion. Alle sechs Presets erhalten die drei direkten Tasten, Text und Haken. Red Carpet und Drive-In sind die visuellen Referenzen. Bei engem Platz stehen die Tasten untereinander. Ein Wechsel der Darstellung oder des Themes ersetzt weder das Antwortmodell noch die Options-IDs. Die Auswahlrückmeldung ist auf echte Eingabeänderungen begrenzt.

- [Einladung und Terminvorschau](MOVIE_NIGHT_POLL_CONTRACT.md#einladung-und-vorschau-ab-abstimmungen-pr-03) verwenden die Planungsseite und deren Karten, eingelassene Flächen, native Felder, Wahlbuttons und primäre Aktionen. Der beschriftete Stift, die Akzentkontur bei Fokus und die Textrollen folgen dem aktiven Preset. Alle sechs Presets erhalten die Identität des Editors und des Kalenders. Red Carpet und Drive-In dienen als Referenzen für schmale und variable Breiten.

- Die [Kalenderauswahl](MOVIE_NIGHT_POLL_CONTRACT.md#kalenderauswahl-ab-abstimmungen-pr-02) verwendet die Planungsflächen und die bestehenden Kalenderfarben. Die gemeinsame Zeit, Einzelzeiten, Haken, Anzahl und der heutige Tag bleiben auch ohne Farberkennung erkennbar. Red Carpet und Drive-In sind die Referenzen. Bei jedem der sechs Presets bleiben Monat, Auswahl, offene Zeitwahl, Textfokus und Scrollposition erhalten.
- Für [Terminabstimmungen](MOVIE_NIGHT_POLL_CONTRACT.md#terminzeiten-ab-abstimmungen-pr-01) gelten dieselben sechs Presets. Die Wahl bei einer Zeitumstellung verwendet die eingelassene Fläche und die Auswahlbuttons der Planung. Haken, Zeitversatz und ausgewählter Zustand bleiben ohne Farberkennung verständlich. Ein Wechsel des Presets erhält Fokus, Position, Eingaben und Vorkommen.

- Beide Detailhosts und die Planungsseiten verwenden dieselben opaken Rollen für Karte, Einlass, Leiste und Auswahl. Auf Standardflächen bleiben Systemmaterialien und der deckende Zweig für Plain oder reduzierte Transparenz wirksam. Höherer Kontrast verstärkt die Konturen. Filme, Buttons und Eingabefelder behalten ihre Identität.
- „Heute“ ist im gestalteten Raster unterstrichen und in der Agenda ausgeschrieben. Die Tagesauswahl hat eine eigene Kontur oder einen Haken. Ereignismarker behalten Kontrast zur jeweils sichtbaren Füllung. Teilnahme und erneuter Antwortbedarf verwenden eigene Wörter und Symbole. Abgelehnte, fehlende und gesperrte Werte bleiben unterscheidbar.
- Die feste Gewinneranzeige und die bewegungsarme Bühne lesen dieselbe Auslosung. Roulette-Auswahlen bleiben [Filmfilter](MOVIE_NIGHT_SELECTION_FILTER_CONTRACT.md). Eine geänderte Darstellung löst weder [Terminänderungen](MOVIE_NIGHT_PLANNING_CONTRACT.md) noch [Stimmen oder eine Übernahme](MOVIE_NIGHT_POLL_CONTRACT.md) aus.
- [Fokusfristen](MOVIE_NIGHT_LIFECYCLE_CONTRACT.md) und [persönliche Planung](MOVIE_NIGHT_PERSONAL_PLANNING_CONTRACT.md) bleiben unabhängig von Farben. Native Kalendereditoren und Berechtigungsdialoge bleiben beim System. Der [Abschluss](MOVIE_NIGHT_COMPLETION_CONTRACT.md) behält seine Vorgangs-ID. Nur die ausdrückliche Bewertungsaktion startet die bestehende [Übergabe](RATING_CONTINUATION_CONTRACT.md).

## Entdecken und Suche ab PR 07

- Tab und modale Filmsuche teilen die lokale Auflösung für Bühne, native Leiste, fixierten Suchkopf, Karten und Toast. Cards verwendet eine opake Karte mit Zierkante, Plain die durchgehende Bühne mit Trennlinie. Bei erhöhtem Kontrast oder reduzierter Transparenz bleiben die Flächen deckend und der Verlauf entfällt. Reduzierte Bewegung unterbindet das Pulsieren der Platzhalter.
- Club und persönliche Perspektive kennzeichnen die Auswahl mit Symbol und VoiceOver-Merkmal. Ein fehlgeschlagener Erstabruf bietet die Wiederholung der passenden Suche, ein fehlgeschlagener Folgeabruf lässt die Treffer stehen. Kamerabild, Poster und Logos behalten ihre Farben. Detailziele und gemeinsame Zugehörigkeitsbadges folgen in PR 08.
- Eine Darstellungsmeldung mit unveränderten `MovieSearchDiscoveryPreferences` löst keinen neuen Regalauftrag aus. Region und Anbietermenge werden beim Lesen normalisiert. Manuelles Aktualisieren, Wiederaufnahme, Profilwechsel und echte Filteränderungen behalten ihre bisherigen Wege. Für Schlüssel, Ranking, Gültigkeitsfristen und Ausblenden gelten die [Empfehlungsregeln](MOVIE_RECOMMENDATIONS_CONTRACT.md).

## Film- und Personendetails ab PR 08

- Sammlung und Suche verwenden dieselbe Bühne, Leistenfarbe, Typografie und Flächenregel. Cards setzt Abschnitte auf opake Karten. Plain trennt Abschnitte auf der Bühne durch Linien. Kontrast und reduzierte Transparenz ergeben eine einfarbige Bühne. Bei erhöhtem Kontrast erhalten Flächen kräftige Konturen.
- In Red Carpet und Drive-In liegt der Filmtext auf einer deckenden Kopffläche. Standard schützt Weiß über Bildern mit einem neutralen schwarzen Schleier. Poster, Hintergrundbild, Porträt, Trailer und Anbieterlogo behalten ihre Farbinformation. Ein fehlendes oder defektes Bild darf den Titel nicht verdrängen.
- Die Bildansicht im Filmkopf bleibt in jeder Ladephase montiert. Das Vordergrundposter (w500), sein Ersatz im Hintergrund (w342) und das Hintergrundbild (w1280) sind unabhängige Bildschlüssel. Ein echter Wechsel vom Ersatzbild zum Hintergrundbild darf einen neuen Auftrag starten. Ein reiner Farbwechsel mit gleichem Schlüssel darf das auch nach einem Bildfehler nicht.
- `MovieMembershipBadgeView` kennzeichnet den aktuellen, gesehenen, vorgemerkten oder fehlenden Film durch Text und Symbol. Der aktuelle Film verwendet das vollständige Primärpaar. Die Kennzeichnung kann unter dem Poster wachsen. Der Status in der Suche behält seine bestehenden Aktionsgrenzen.
- Farbwechsel ändern weder Ladeaufträge und Bildschlüssel noch das [Sichtungsdatum](WATCHED_DATE_CONTRACT.md). Die Personenansichten teilen Darstellung und Platzhalter. Die Filmsheets behalten getrennte Aufgaben. Die Statistik behält ihr Modell und die Filmzuordnung der Gruppe. Safari, YouTube und die Bedienung der Bewertungsformulare bleiben eigenständig.

## Bewertungen ab PR 09

- Die gewählte Fläche folgt dem wirksamen Schema im Editor, bei Konflikten, im Gruppenbereich und in der Rezension. Die Ausnahme für opake Karten und eingelassene Flächen steht im [Qualitätsvertrag](QUALITY_CONTRACT.md). Gruppenverwaltung und Timeline übernehmen sie nur bei expliziter Übergabe.
- Die zehn Fazitfarben und die sieben Kriterien mit je drei Stufen bleiben fachlich festgelegt. Zahlen auf Farbflächen erhalten kontrastierende Schrift. Abgewählte Kriterien sind hohl, gesetzte gefüllt. Fehlende Werte werden als solche angesagt. Textbeiträge ergeben keine Zahl. Die Badge-Auswahl der Filmliste steuert keine Skala.
- Die Speicherleiste bleibt außerhalb der scrollenden Eingabe über der Tastatur. Fortsetzen und normales Speichern bleiben getrennte Aktionen. Profil, Eingabe, Save-Token, Entwurf und Ziel der Übergabe gehören zur bestehenden Sitzung. Ein Themewechsel löst keine Abgabe oder Sicherung aus.

## Statistik, Timeline, Ziele und Filmjahr ab PR 10

- Die Palette steuert Flächen, Schrift und Bedienung. Zeitraum, Ort, Mitglied und Bewertungsquelle bleiben fachliche Eingaben. Ein Monat ohne numerischen Beitrag behält seine Filmzahl und erhält keinen Mittelwert. Differenzen, Einheiten, Quellen und die Kennzeichnung erreichter Ziele bleiben lesbar.
- Die Timeline behält die weiße Schrift auf der dunklen Posterbasis. Die separate Fläche folgt der eng begrenzten Ausnahme im [Qualitätsvertrag](QUALITY_CONTRACT.md). Messung und sichtbarer Text verwenden denselben Schriftentwurf, dieselben Abstände und den eigenen Timeline-Stern.
- Bericht, Formatwahl, Editor und Bedienelemente der Vorschau verwenden die App-Palette. [Story, Ticketgrafik und beide PNG-Formate](YEAR_IN_REVIEW_CONTRACT.md) bleiben eigenständig. Ein Wechsel ändert weder Bildrechte noch Freigaben, Bildquellen, Renderauftrag oder Exportdaten.
- In „Filme“ verwenden „Details“ und „Liste kompakt“ in allen sechs Presets das Symbol `star.bubble` mit einem Ziel von 44 × 44 pt. VoiceOver benennt Aktion und Film. Filmlink, direkter Bewertungseinstieg und Wischaktion bleiben getrennt.

## Einstellungen, Gruppen und Export

Einstellungstab und Kompatibilitäts-Sheet erben die aktive Instanz. Ein allein gehostetes Einstellungsfenster darf die Darstellung lokal aus dem übergebenen Objekt auflösen. Listen und Formulare trennen Scrollgrund, Zeilenfläche und Trennlinie. Die sechs Presetkarten und die Live-Vorschau behalten ihre eigene Darstellung. Ein Farbwechsel lässt Cachemessung, Suchtext und Navigationspfad bestehen.

Die aktive Gruppe behält ihre lesbare Karte. Status, Verfügbarkeit und Auswahl sind zusätzlich durch Texte oder Symbole erkennbar. Rechte folgen der [Gruppenprüfung](GROUP_DISCOVERY_CONTRACT.md). Fotos bleiben original. Der [Export](COLLECTION_EXPORT_CONTRACT.md) behält seinen eigenen Einstieg ohne Gruppenheader, Aktionen ab 48 pt, Bestätigung und Dokumentlebensdauer. Die Palette endet vor Systemdialog, Übergabe und Dateidaten.

[Abdeckung und begründete Ausnahmen](../PR_NOTES/TMC_THEMES_ABDECKUNG.md) bilden die Grundlage für die spätere Sichtprüfung.

## Zusammenspiel und Abnahme

Die Ansage von `shell.club.next-night` folgt der sichtbaren Reihenfolge einschließlich eines offenen Filmvorschlags und einer möglichen Festlegung vor den Zusagen. Das kombinierte Ziel bleibt genau einmal erreichbar. Rein dekorative Motive erhalten keinen Fokus.

Ein Stilwechsel lässt gültige Auswahl, Entwurf, Suche, Positionen, Profil, Gruppe, Exportvorschau und offene Ziele bestehen. Dieselben Einstellungen dürfen mehrere Fenster versorgen. Navigations- und Exportbesitz bleiben je Fenster getrennt. Ein fachlich erforderlicher Widerruf bleibt wirksam.

Die [Matrix](../PR_NOTES/TMC_THEMES_PR12_MATRIX.md) trennt Sollauswahl und reale Ergebnisse. Die [Sicht- und Bedienprüfung](../PR_NOTES/TMC_THEMES_PR12_PRAXISCHECK.md) ergänzt die Kontrastmessung an aufgelösten Farben. Für die Abnahme sind offene, fehlende, übersprungene und wiederholte Prüfungen sowie neue Warnungen einzeln zu klären.

## Grenzen der drei Referenzseiten

1. **Club.** Der nächste Filmabend erhält bei Red Carpet eine weinrote Bühne, feine goldene Raute und dunkle Schrift auf Gold. Bei Drive-In liegt der Filmabend auf Creme mit kobaltblauer Kontur, Datumsfläche und kleinem Stern mit Schweif. Der Kopfbereich darf in der regulären Darstellung dezent aufhellen. Der native Inline-Titel, die Kontextleiste und Tab- und Split-Navigation bleiben erhalten.
2. **Filme.** Bordeauxkarten gegenüber einer offenen Liste auf Creme. Bewertung und echte Quelle bleiben unter den Filmdaten, der eigene Status und die Bewertungsaktion getrennt. Filmbilder behalten ihre Farben.
3. **Darstellung.** Die Auswahlkarten zeigen den jeweils eigenen Stil, die tatsächlichen Tags, den Untertitel und ein erkennbares Symbol. Die Farbtabellen und Kontrastwerte sind Spezifikation. Keine zusätzliche Diagnoseseite in der App.

PDF, Werbeschriftzüge, Plakate, Beispieldaten, Geräteumrisse und äußere Seitenhintergründe bleiben außerhalb der App-Targets. Bilder, Skalen, Statusfarben, Systemdialoge, eigenständige Filmjahr-Szenen, Ticketgrafik und Exportinhalte bleiben unberührt. Keine neuen Netzwerk-, Bild-, Refresh- oder Speicheraufträge durch Palettenauflösung. Für Verläufe, Fotos, reale Materialien und Interaktionszustände bleibt die Sichtprüfung zusätzlich erforderlich.
