# ARCHITECTURE_NOTES.md

## Abstimmungen · PR 05/13 · 22.12.2026

`MovieNightPollDecisionRequest` bindet die Übergangsentscheidung einmalig an den konkreten Antworteditor, Frage, Ausgangsstimme und Eingabe. Bei Annahme müssen Auftrag, Beleg und eigene Projektion übereinstimmen. Das Detail hält das neu autorisierte Festlegungsmodell im selben Fenster. Nur der sichtbare Zweig registriert seinen Schutz.

`MovieNightPollFinalizationRead` friert die angezeigte Vergleichsgrundlage im Speicher ein. `MovieNightPollReviewedVotes` vergleicht pro Mitglied den Inhalt der gelesenen Stimmen. Reihenfolge und identische Mehrfachlieferungen sind unerheblich. Ein Stimmtausch bei identischen Summen und Revisionen ist relevant. Änderungen entziehen einer offenen Bestätigung ihre Wirkung. Ein erneuter Abruf läuft über `AppRefreshAction`. Der konkrete Sendetipp gilt ausschließlich der geprüften Operations-ID.

Store, Schreibzulassung und lokale Übernahme prüfen eine offene Datumsentscheidung bis zur Bindung. Ein schon belegter identischer Claim bleibt maßgeblich. Ergebnis-ID, Auswertung, Wiederanlauf, zulässige Rücknahme, Datenformate und CloudKit-Schema bleiben erhalten. [Details](Contracts/MOVIE_NIGHT_POLL_CONTRACT.md#terminvergleich-ab-abstimmungen-pr-05)

## Abstimmungen · PR 04/13 · 22.12.2026

- `MovieNightPollBallotModel` bleibt pro geöffnetem Detail an den ursprünglichen Poll, das Profil und die Aktivierung gebunden. `set` vergleicht den neuen Antwortsatz vor jeder Veröffentlichung an die View. Die Sammelwahl merkt sich nur selbst ergänzte Options-IDs. Rückgängig wirkt im selben gültigen Entwurf. Die injizierte Uhr entscheidet bei der Bedienung erneut, welche Termine noch bevorstehen.
- `MovieNightPollBallotSnapshot` enthält den aktuellen Poll, dessen gespeicherte Stimmzettel und die aktuelle Mitgliederliste. Der Zwischenspeicher im Modell ist flüchtig. `MovieNightDatePollEvaluation.projectWithDecisions` liefert Zähler, Ränge und die zulässigen Mitgliederentscheidungen in einem Durchgang. Im serialisierten Ergebnis bleibt allein die bisherige Auswertung. Karten greifen per Options-ID zu. Neue Stimmen ändern die Rangfolge unabhängig von der UTC-Reihenfolge der Karten.
- `MovieNightPollAnswerStatus` liest die beobachteten Annahmebelege. Der Publikationsbeleg bleibt separat. Eine ausstehende Bestätigung kann sich ohne neuen Speichervorgang ändern. Beim Wiederholen bleibt der vollständige Auftrag einschließlich Operations-ID bestehen. Nach Rückkehr aus `performPoll` müssen Kontext, Berechtigung und Beleg zur Eingabe passen. Abweichende eigene Stände erfordern `reviewLatest`.
- Die Sitzung bleibt beim Wechsel von Karten zu Tabelle, Theme und Fensterbreite erhalten. `MovieNightPollAnswerScroll` gleicht Höhenänderungen am zuletzt bearbeiteten sichtbaren Termin oder an der sichtbaren Zeile nahe der Mitte aus. Die Messung erfolgt in Inhaltskoordinaten. Der Seitenanfang und der Tabellenwechsel lösen keinen Sprung aus. [Antwortregeln](Contracts/MOVIE_NIGHT_POLL_CONTRACT.md#terminantworten-ab-abstimmungen-pr-04) und [Fensterschutz](Contracts/RATING_CONTINUATION_CONTRACT.md#terminantworten-und-fensterwechsel) gelten auch für den Weg zu Information und Festlegung.

## Abstimmungen · PR 03/13 · 22.12.2026

- `MovieNightPollInvitationInput` trennt `nil` als automatische Titelwahl vom absichtlich bearbeiteten Titel. `effective` löst die Eingabe für Anzeige, Domainprüfung und Auftrag auf. Die ursprüngliche optionale Notiz einer vorhandenen Frage bleibt bei unveränderter Eingabe einschließlich einer expliziten leeren Zeichenkette erhalten.
- `MovieNightPollInvitationSection` und `MovieNightPollInvitationEditor` gehören zu den drei vorhandenen Formularen. Die Sheet-Kopie wird lokal geprüft und nur auf ausdrückliche Übernahme in das jeweilige Modell geschrieben. Eine neue Filmwahl verwendet den gregorianischen Kalendertag in derselben Zone wie die Anzeige des Zielabends. Dessen separate Prüfung und Kandidatenbestätigung bleiben erhalten.
- Die Terminvorschau liest denselben Entwurf und dieselben IDs wie der Kalender. Dessen ScrollView bleibt montiert und ist während der Prüfung für Berührung und VoiceOver ausgeblendet. Die Terminauswahl bleibt bis zur ausdrücklichen Rückkehr gesperrt. Die bestehende erneute Zeitprüfung bei der lokalen Veröffentlichung bleibt maßgeblich.
- `MovieNightPollCreateModel.takePublishedPoll()` prüft nach erfolgreichem Auftrag dessen Beleg, Ersteller, Aktivierung, Gruppe, reservierte Ergebnis-ID und eindeutige Projektion zur `pollID`. `MovieNightPollListView` tauscht nur die noch zugehörige Inline-Präsentation aus. Verspätetes Schließen kann das neue Detail nicht entfernen. Der anfängliche Fragewert hält eine laufende Bearbeitung bei Quellenverlust sichtbar. Nur die aktuelle, eindeutig lesbare Frage erlaubt weitere Änderungen.
- [Prüfbericht](PR_NOTES/TMC_ABSTIMMUNGEN_PR03.md) und [Fensterübergaben](Contracts/RATING_CONTINUATION_CONTRACT.md#einladungen-und-fensterwechsel) beschreiben die Abgrenzung. Die Änderungen benötigen weder zusätzliche Stores oder Refreshs noch neue Speicherfelder.

## Abstimmungen · PR 02/13 · 22.12.2026

- Die Originalzulassung, die injizierte Uhr und der flüchtige Entwurf gehören zum bisherigen `MovieNightPollCreateModel` je Fenster. Der heutige Tag wird in der Planungszone bestimmt. `MovieNightPollMonth` nutzt `MonthGridBuilder` mit einem neutralen gregorianischen Kalender ab Montag. Das Raster und die vollständige Tagesliste lesen dieselben Slots. Der bestehende Filmabendkalender mit Einfachauswahl und gefilterter Agenda bleibt eigenständig.
- `MovieNightPollDay` und `MovieNightPollStartTime` speichern Ortskomponenten. Native Auswahlen liefern Stunde und Minute direkt. `MovieNightPollLocalTime` prüft die Komponenten und bestimmt die zulässigen Zeitpunkte pro Ortsminute. Nur geprüfte Werte gehen mit ihrer Options-ID und dem tatsächlichen UTC-Zeitpunkt in `MovieNightPollOptionDraft` ein.
- `MovieNightPollCreateDraft.apply` baut die Änderung zunächst auf einer Kopie auf. Für jede betroffene Zeile bleibt die bestehende UUID erhalten. Die gemeinsame Zeit betrifft nur gebundene Termine. Der Entwurf übernimmt Zeit und sortierte Liste zusammen, wenn auch die Duplikatprüfung erfolgreich ist. Ablaufende andere Termine bleiben einzeln korrigierbar. Der Speicherauftrag enthält nur die bestehenden Domainwerte.
- `MovieNightPollTimeSession` trennt vorläufige Minuten und Vorkommen pro Tag vom Entwurf. Die Zeitwahl blockiert das Verlassen im bestehenden Fenster-Handoff bis zur Übernahme oder zum ausdrücklichen Abbruch. Die Ursprungszulassung wird vor jeder Mutation geprüft. Kalenderposition und Korrekturhinweis allein machen den Entwurf nicht schutzbedürftig.
- Die Modelluhr aus `MovieNightPollListView.pollNow` gilt auch nach der Zugangsprüfung und dem vorherigen Speichervorgang. `performPoll` prüft beim Erstellen zunächst den Originalauftrag und liest die Uhr direkt vor dem Aufruf von `commitPoll` erneut. Dessen synchroner Abschnitt erkennt zuerst einen identischen Speicherbeleg. Bei fehlendem Beleg prüft er die Zukunft aller Optionen mit dem frischen Zeitpunkt. Der Aufrufer kann weiterhin eine feste Testzeit übergeben.
- `MovieNightPollTimes` bereitet Beschriftungen je Option für alle Mitglieder vor. Maßgeblich sind Options-ID, UTC-Minute und die unveränderte Zone aus dem Inhalt. Für eine gebundene Wahl liefert `plan.baseline` den Ursprung. Standardwerte neuer Entwürfe gelangen nie in den Leseweg. Zeitangaben und VoiceOver verwenden `MovieNightPollTimeLabel` mit der Gerätezone aus der SwiftUI-Umgebung.
- Die [fachlichen Zeitregeln](Contracts/MOVIE_NIGHT_POLL_CONTRACT.md#terminzeiten-ab-abstimmungen-pr-01) lassen die bestehenden Zuständigkeiten für Speicherung, Gruppenaktivierung, Fensterwechsel, Kalender und Erinnerungen unverändert.

## Darstellung · PR 12/12 · 22.12.2026

Die Ansage für das kombinierte Club-Ziel entsteht in `ClubHomeNightText.actionLabel` aus demselben Snapshot wie der sichtbare Inhalt. [PR 12](PR_NOTES/TMC_THEMES_PR12.md) prüft den gemeinsamen `DisplaySettings`-Besitz über zwei Hosts. Pfade, Bewertungsauftrag und Export bleiben fenstergebunden. Beobachter für aufgelöste Palette und Bewertungsrevision sind auf die isolierte UI-Testszene begrenzt.

## Darstellung · PR 11/12 · 22.12.2026

`SettingsAppearanceBoundary` nutzt die vorhandene Darstellung. Listen lesen Grundfläche und Zeilen getrennt. Der Cachezustand bleibt an die geöffnete Seite gebunden. Gruppenprüfung, Profilwechsel und Exportgeneration haben weiterhin ihre bisherigen Besitzer. `CollectionExportSurface` wirkt innerhalb der app-eigenen Lesespalte. Der native Speicherdialog bleibt außen angebunden. [Gestaltungsgrenzen](PR_NOTES/TMC_THEMES_ABDECKUNG.md) · [PR 11](PR_NOTES/TMC_THEMES_PR11.md)

## Darstellung · PR 10/12 · 22.12.2026

`StatsTheme` liest die wirksame Palette an den gemeinsam genutzten Statistik- und Jahreskarten. Zeitfilter, Statistikberechnung und Jahresindex behalten ihre Eingaben. Die Timeline misst und zeigt dieselbe Informationsansicht. Die beiden Filmjahr-Seiten für Bericht und Editor begrenzen die App-Gestaltung auf ihre Bedienung. Der Renderer erhält weiterhin nur die bisherigen Kartendaten. [Technische Grenzen und Prüfungen](PR_NOTES/TMC_THEMES_PR10.md)

## Darstellung · PR 09/12 · 22.12.2026

Die Bewertungspräsentation löst die vorhandene Darstellung am Sheet über `MovieDetailAppearance` auf. `MovieRatingCardStyle` erhält die Palette explizit. `MovieRatingScoreStyle` trennt die Füllung der Fazitskala vom Kontrast von Ziffer und Regler. Änderungen an der Darstellung gehören in keinen Sitzungs-, Speicher- oder Navigationsschlüssel. Der Testschalter im isolierten Simulator beobachtet dieselbe Sitzung und zählt Schreibversuche an den lokalen Dateigrenzen. [PR 09](PR_NOTES/TMC_THEMES_PR09.md)

## Darstellung · PR 08/12 · 22.12.2026

`MovieDetailAppearance` bindet die vorhandenen DisplaySettings an die effektive Umgebung. Die beiden Filmziele behalten ihre Lade-, Kontext- und Präsentationsgrenzen. `MovieMembershipBadgeView` verwendet opake Farbpaare. `PersonDetailContent` stellt Daten aus den beiden Filmsheets und dem Statistikmodell dar, ohne einen gemeinsamen Lader anzulegen. [Vertrag](Contracts/APPEARANCE_CONTRACT.md) · [PR 08](PR_NOTES/TMC_THEMES_PR08.md)

## Darstellung · PR 07/12 · 22.12.2026

`MovieSearchAppearance` löst die vorhandene Darstellung in der gemeinsamen `MovieSearchView` für Tab und Sheet auf. `MovieSearchPreferenceObservation` vergleicht normalisierte Region und Anbietermenge pro Suchansicht. Die übrigen Auslöser des gebundenen Laders und `MovieSearchReadKey` bleiben unverändert. [Vertrag](Contracts/APPEARANCE_CONTRACT.md) · [PR 07](PR_NOTES/TMC_THEMES_PR07.md)

## Darstellung · PR 06/12 · 22.12.2026

`MovieNightPage` gibt die effektive Palette an Seiten, Listen und Formulare weiter. `MovieNightTheme` liest sie für Zeilen und Auswahlzustände. `MovieNightSurface` behält die drei Rollen für Karte, Einlass und Leiste. Es gibt keinen neuen Store und keinen Stil in den Schlüsseln für Kalender, Auslosung oder Übergabe. [Vertrag](Contracts/APPEARANCE_CONTRACT.md) · [PR 06](PR_NOTES/TMC_THEMES_PR06.md)

## Darstellung · PR 05/12 · 22.12.2026

`MovieLibraryView` bleibt der gemeinsame Sammlungshost in `AppMoviesSplitView` und `ContentView`. `ContentLibraryTheme` liest Palette, Metriken und die sichtbare, bereits auf ihre Aktivierung geprüfte Detail-ID. `ContentMovieSurface` zeichnet genau eine Filmfläche. `ContentMovieMetadata` und `ContentRatingValuePresentation.forLibrary` teilen die Anzeigeangaben mit VoiceOver. Die bestehenden Such-, Bild- und Projektionsschlüssel bleiben unverändert. [Vertrag](Contracts/APPEARANCE_CONTRACT.md) · [PR 05](PR_NOTES/TMC_THEMES_PR05.md)

## Darstellung · PR 04/12 · 22.12.2026

`AppShellBarBackground` setzt lokale Leistenpräferenzen innerhalb der bestehenden Navigation. `ClubHomeTheme` liest die wirksame Palette und die lokalen Accessibility-Werte. `ClubHomeNightText` bildet sichtbare und gesprochene Angaben aus demselben Snapshot. Farben sind weder Task-Schlüssel noch Eingaben für die Club-Projektion. [Gestaltungsvertrag](Contracts/APPEARANCE_CONTRACT.md) · [PR 04](PR_NOTES/TMC_THEMES_PR04.md)

## Darstellung · PR 03/12 · 22.12.2026

`AppearancePresetCard` liest das jeweilige Profil und begrenzt Schema und Schrift auf sein Label. `AppearancePreviewCard` beobachtet die vorhandenen DisplaySettings und übergibt die Palette bei besonderen Flächen direkt an `RatingBadgeView`. `AppearanceAccent` bezieht die dynamischen Farbtöne aus den vier vorhandenen sRGB-Tabellen. Presetvergleich und Scrollposition dienen nur der Auswahl. [Gestaltungsvertrag](Contracts/APPEARANCE_CONTRACT.md) · [PR 03](PR_NOTES/TMC_THEMES_PR03.md)

## Darstellung · PR 02/12 · 22.12.2026

`DisplaySettings.surfaceStyle` verwendet den vorhandenen v1-Schreibweg. `movieClubAppearance` beobachtet das vorhandene Objekt, setzt die Präferenz des Fensters und löst die Palette aus dem wirksamen Schema auf. `AppearancePaletteReader` berücksichtigt lokale Overrides. Hervorgehobene Aktionen verwenden den gemeinsamen Stil am einzelnen Control. Die Identität der Shell bleibt erhalten. Details im [Gestaltungsvertrag](Contracts/APPEARANCE_CONTRACT.md).

## Darstellung · PR 01/12 · 22.12.2026

Unter `filmfreaks/Settings/DisplaySettings/Appearance` trennt `AppearanceSwatches` die sRGB-Werte von SwiftUI. `AppearancePaletteReader` liest effektives Schema und vorhandene Accessibility-Overrides. `DisplaySettings.appearancePalette` nutzt die übergebene Instanz ohne Schreibzugriff. Für die Kombination von Stil und Akzent gilt der [Gestaltungsvertrag](Contracts/APPEARANCE_CONTRACT.md).

## Filmjahr · PR 09/09 · Abnahmewege · 22.12.2026

YearInReviewAcceptanceRun führt beide Perspektiven durch dieselbe produktive Öffnung je Test. YearInReviewJourneyState vergleicht dabei den isolierten Zustand einschließlich eines zuvor tatsächlich gesicherten Bewertungsentwurfs. YearInReviewExportBoundaryTests teilt sich die Teststores mit dem Sammlungsexport und prüft den Widerruf eines Postermotivs während zweier Abholungen. Weder der Export noch die Anwendungsnavigation erhalten einen weiteren Übergabeweg.

Der gesonderte Bildlauf verwendet eine eigene lokale Testquelle im vorhandenen ImageCacheStore. Nur DEBUG im Simulator mit TMC_FILMJAHR_VISUAL kompiliert den Beobachter in YearInReviewPosterBinding, die zusätzliche Montage im Testfenster und die Messmethoden. Die bestehenden Arbeitsgrenzen gelten auch hier. Die v1-Messung mit PerformanceCollection, temporärer Vorlage und gepinnten Eingängen bleibt getrennt. [Messpunkte und Auswertung](PR_NOTES/TMC_FILMJAHR_PR09.md)

## Filmjahr · PR 08 FIX01 · Breite des Filmkalenders · 22.12.2026

YearInReviewStorySize.artWidth bestimmt die Kalenderbreite einschließlich der Aufteilung mit Kapitelindex. Der Filmstreifen übernimmt sie über YearInReviewPosterLayout.width, die Bedienung direkt aus der Szenengröße. YearInReviewCalendarTitle fasst Monatsname und Akzentpunkt in einem skalierbaren Text mit fester Zeilenfläche zusammen. Die Probe storyMonthName erfasst den Text innerhalb der gemeinsamen Szene ohne zusätzliche Ansage. Im isolierten Testfenster teilen sich die bestehende Layoutmatrix und der Monatsvergleich die Umgebung und den Lebenszyklus des Controllers.

Der Seitenverhältnistest vergleicht die typisierten Werte außerhalb des Testmakros und prüft zusätzlich die ganzzahligen Pixelverhältnisse. Keine Änderung an Auftragsgeometrie, Renderer oder Freigabe. [Details](PR_NOTES/TMC_FILMJAHR_PR08_FIX01.md)

## Filmjahr · PR 08/09 · Geometrie des Kartenauftrags · 22.12.2026

YearInReviewCardGeometry begrenzt die Ausgabe auf 1080 × 1350 oder 1080 × 1920. Sie gehört an den flüchtigen Entwurf in YearInReviewCardSession, den konkreten YearInReviewPreviewOrder, das dekodierte Ergebnis und YearInReviewShareTicket. Die fünf Inhaltsfelder, Textformat 1, Ticketlayout 2 für die bisherige Karte und die Motivfreigabe bleiben erhalten. Die Fensterbreite steuert ausschließlich die maßstäbliche Anzeige.

Eine geänderte Auswahl entwertet über resetPreview die Bedienidentität, den lokalen Bildleser, den Renderauftrag und die Übergabe. Die PNG-Prüfung liest keine Größenentscheidung aus einem fremden Header. Sie vergleicht ihn mit dem Auftrag. Derselbe serielle Rasterworker zeichnet und dekodiert ausschließlich das angeforderte Format. Die Messung schützt weiterhin den einen Standardrender.

Der bestehende Freigabeweg bindet den Button, die Statistiköffnung und den Handoff des Fensters. Der Anbieter liefert die geprüften Bytes erst bei gültigem Abruf. Rückgabe und Dialogende bleiben getrennt. Es gibt keinen zusätzlichen Exportweg und keine dauerhafte Formatpräferenz. [Details und Nachweise](PR_NOTES/TMC_FILMJAHR_PR08.md)

## Filmjahr · PR 07/09 · Kartenmotiv je Öffnung · 22.12.2026

YearInReviewCardProjector liefert der laufenden Öffnung neben dem Editor die lokale UUID des zulässigen Spitzenfilms. YearInReviewCardContent bleibt auf seine fünf Felder beschränkt. YearInReviewCoverPolicy wird an der vorhandenen Öffnung injiziert. Sie ordnet die UUID einer widerrufbaren, an genau einen Posterpfad gebundenen Freigabe zu. Die Standardumgebung erteilt keine Bildrechte. Erst nach Titelwahl kann YearInReviewCoverSelection eine ausdrückliche Bildwahl halten.

YearInReviewPreviewOrder bindet Auftrag, Bedienstand, Motivrevision, Inhalt und Version. Für das zweite Motiv holt YearInReviewCoverRead über den bestehenden Bildkatalog und die Warteschlange dieser Öffnung nur die geprüften lokalen Pixel. YearInReviewPreviewRenderer erhält ausschließlich Karteninhalt, Version und gegebenenfalls das vorbereitete Bitmap. Der gemeinsame Rasterworker zeichnet das Ticket mit Core Text und Core Graphics, kodiert die bereinigte PNG und dekodiert genau diese Bytes. Textformat 1 bleibt bestehen, Ticketlayout 2 ersetzt Layout 1.

YearInReviewShareTicket prüft zusätzlich die noch gültige Motivwahl bis zur Datenabholung. Ein Widerruf entwertet laufende Arbeit, Vorschau und Provider synchron. Die Bedienung bietet eine ausdrückliche Korrektur an. Es gibt keine automatische Ersatzkarte. Der Messlauf erwartet weiterhin genau eine Standardkarte in 4:5. [Entscheidungen und Tests](PR_NOTES/TMC_FILMJAHR_PR07.md)

## Filmjahr · PR 06/09 · Personen und ihre Filme · 22.12.2026

YearInReviewPersonalJob erzeugt YearInReviewCredits im selben abbrechbaren Hintergrundauftrag wie Bericht und Kalender. YearInReviewCreditEvidence prüft die Beispiele der beiden mostFrequent-Ergebnisse an den eigenen Filmen. Die bereits sortierten Kalendereinträge werden gegen die persönliche Jahresmenge und den Index geprüft. Je Rolle und Film genügen maximal drei gezielte Schlüsselzugriffe. Der Hauptthread erhält mit YearInReviewCreditPage einen Ausschnitt für die gewählte Rolle, Person und Plakatseite. Die vollständigen Belege bleiben beim Ergebnis der Öffnung.

YearInReviewStoryCursor verwaltet die Auswahl. YearInReviewPosterBinding verbindet die Belegfilme und bis zu drei quadratische Porträts der Rolle mit der bisherigen Bildbühne. YearInReviewImageSession begrenzt lokale Leser, Plakate und Personenabrufe gemeinsam. Ein Personenauftrag kann innerhalb seines Platzes zunächst den Pfad ermitteln und dann das Foto laden. Nur der Live-Adapter kennt den Dienst. Die lokale Leseschicht, die Berichte und der Kartenprojektor bleiben von diesem Dienst unabhängig.

[Lebensdauer und Prüfungen](PR_NOTES/TMC_FILMJAHR_PR06.md)

## Filmjahr · PR 05/09 · Persönliche Szenen je Öffnung · 22.12.2026

YearInReviewPersonalJob bereitet nach dem Perspektivwechsel den persönlichen Bericht, den bisherigen Vergleich, den Filmkalender und die Szenen in einem abbrechbaren Hintergrundauftrag vor. YearInReviewPersonalResult bindet diese Werte an die Profilaktivierung. YearInReviewPersonalScenes prüft die Belege gegen den Index, die eigene Jahresmenge und den zugehörigen Kalendertag. Die Sichten erhalten höchstens drei Beispiele je Rang. Sie berechnen keine Rangliste.

YearInReviewModel gibt die persönliche Projektion nur zusammen mit der passenden Öffnung, Generation, Profilaktivierung, Gruppe, Revision und Berichtsperiode frei. Während der Berechnung gibt es keinen persönlichen Durchlauf. Ein Wechsel der Profilwahl verwirft die persönliche Projektion und erhält das gültige Clubjahr. Die vorhandene Beobachtung löst Namen erneut aus dem aktuellen Verzeichnis auf.

YearInReviewStoryCursor führt pro Durchlauf genau eine flüchtige Antwortrunde. Die Frage enthält kein gekennzeichnetes Lösungsfeld. Film und Tasten reichen für die Darstellung. Kapitel und Bildauswahl haben getrennte kurzlebige Kennungen. Nach der ersten Auflösung sind die bisherigen Aktionen ungültig. Poster laufen über die vorhandene Bindung, die Darstellung über die gemeinsame Bühne aus PR04. Der Filmzwilling braucht keine Bildquelle. Die Kartenfreigabe bleibt eigenständig.

[Technische Entscheidungen und Nachweise](PR_NOTES/TMC_FILMJAHR_PR05.md)

## Filmjahr · PR 04/09 · Belege und Bedienung der Club-Szenen · 21.12.2026

YearInReviewJob erzeugt im bestehenden Hintergrundauftrag aus dem ausgewählten Bericht, dessen Index und dem Filmkalender die begrenzten YearInReviewClubScenes. Die bisherigen Leader bestimmen alle Spitzen, Stimmenbasen und Gleichstände. Nur für die Auswahl unterscheidbarer Rätselalternativen vergleicht der Auftrag vorübergehend bekannte Motivschlüssel der Originalquelle. Die Schlüssel gelangen weder in den Jahresindex noch in die Ansicht.

YearInReviewStoryCursor hält die Lösungsposition und das Ergebnis der laufenden Runde im Speicher. Eine gültige Antwort ersetzt die Kennungen von Kapitel und Bildauftrag. Der Model-Zugriff übergibt der ungelösten Frage nur die Kandidaten. Der gemeinsame Bildauftrag prüft bei Bedarf höchstens drei sichtbare Posterausschnitte auf Verwechslung. Die bisherigen Karten-, Vorschau- und Freigabewege bleiben eigenständig. [Regeln](Contracts/YEAR_IN_REVIEW_CONTRACT.md) · [Tests und Grenzen](PR_NOTES/TMC_FILMJAHR_PR04.md).

## Filmjahr · PR 03/09 · Filmkalender und Bildanzeige · 21.12.2026

Die vorhandenen Club- und Profilaufträge erstellen neben dem Bericht einen YearInReviewFilmCalendar aus der geprüften Jahresauswahl. Der Hintergrundauftrag ordnet die lokalen Tage und legt die Montage fest. Der YearInReviewModel gibt nur die passende Projektion frei. YearInReviewReel begrenzt die Übergabe an die Ansicht auf fünf oder drei Filme. Die Seitenkennung wechselt auch innerhalb eines Kapitels. So bleiben die vertikale Ansicht und die Berichtsberechnung bei Monatswechsel erhalten.

YearInReviewPosterBinding verbindet genau die sichtbare Ansicht mit der bestehenden YearInReviewImageSession. Die Instanzkennung schützt eine neu montierte Ansicht vor verspätetem Abmelden der vorherigen. Der sichtbare Ausschnitt, die Zielgröße und das aktuelle Ticket bestimmen, welche fertigen Pixel erscheinen dürfen. Ein eigener Einmalaufruf gestattet das Nachladen über den injizierten Bildclient. Die leere Quelle startet keine Bildarbeit. [Vertrag](Contracts/YEAR_IN_REVIEW_CONTRACT.md) · [Nachweise](PR_NOTES/TMC_FILMJAHR_PR03.md).

## Filmjahr · PR 02/09 · Interne Szenennavigation · 21.12.2026

Der Clubauftrag über YearInReviewClubHandoff und der Statistikeinstieg enden unverändert in einem einzigen Statistikziel. YearInReviewOpening hält die Verdeckung des Ziels auch vor dem ersten Erscheinen fest. Der zugehörige YearInReviewModel besitzt den flüchtigen YearInReviewStoryCursor. YearInReviewScreen montiert entweder Bericht, Story mit optionalen Kapiteln oder den bestehenden Editor. Der Statistikpfad und die Navigation anderer Fenster bleiben unberührt.

YearInReviewStoryFacts liest ausschließlich skalare Berichtswerte der gewählten Periode. Die aktuelle Seite wird bei Anzeige und Aktion neu geprüft. Ein Positionswechsel ersetzt die Kennung der Bedienelemente und beendet die bisherige Bildarbeit. Nur die Szenen-ID darf die neue Generation nach leaveCardTarget überdauern. Eine kurze Lesesperre zieht die Bedienberechtigung zurück, ohne den gemeinsamen Bericht neu zu berechnen. Die Rückkehr aus dem Hintergrund prüft die Uhr der ursprünglichen Öffnung. [Regeln](Contracts/YEAR_IN_REVIEW_CONTRACT.md) · [Prüfwege](PR_NOTES/TMC_FILMJAHR_PR02.md).

## Filmjahr · PR 01/09 · Lokale Szenenbilder pro Öffnung · 21.12.2026

Die bestehende Destination reicht bei der ersten Öffnung einen injizierten Bildclient an das Modell weiter. Der Standard liefert lokal keine Bilder. Nur die Livewurzel bindet die verzögerte Produktionsauflösung. Die Berechnung über `YearInReviewWork`, Job, Index und Berichte einschließlich persönlicher Beispiele bleibt unverändert.

`imageAccess` prüft das aktuelle Jahr und Profil. Erst `prepareImages` bindet bei zulässigem Bedarf einen `YearInReviewImageCatalog` an die aktuelle Veröffentlichung. Dieser Actor reduziert die bereits indizierten Film-UUIDs in einer fortsetzbaren Passage. Die Sitzungswarteschlange behält maximal zwei laufende Arbeiten, auch bei Ablösung. Separate Bedien- und Verbraucherkennungen sowie die erneute Kontrolle im Anzeigezugriff schützen vor verspäteten Ergebnissen. Die vorhandenen synchronen Beobachter entwerten Bilder auch ohne Karte. Der Katalog folgt der Lebensdauer des wiederverwendbaren Index.

`ImageCacheStore` prüft über die vorhandenen Schlüssel gezielt lokale Einträge. Nur der bestehende Worker bereitet die Bitmap auf. Die typisierte Detailprobe behält auch beschädigte Bytes. Keine Weitergabe an Ticket, Freigabe oder Export. [Regeln](Contracts/YEAR_IN_REVIEW_CONTRACT.md) · [Datenweg und Testzuordnung](PR_NOTES/TMC_FILMJAHR_PR01.md).

## Sammlung exportieren · PR08 FIX01 · 21.12.2026

Beide Tasten der Kontrolle haben einen eigenen Fensteranker und dieselbe `CollectionExportShareSession`. Für „In Dateien sichern“ bindet die Ansicht ein `CollectionExportSavePanel` außerhalb des wechselnden Seiteninhalts. Genau ein typisierter SwiftUI-Exporter ist aktiv. Die `DataRepresentation` des `CollectionExportSaveDocument` ruft erst auf Anforderung die bestätigten Bytes ab. Der Adapter speichert weder die Ergebnis-URL noch eine Arbeitsdatei. Das Betriebssystem verwaltet die Ablage.

Für „Teilen“ bleibt der einzelne `NSItemProvider` zuständig. `WindowActivitySheet` überlässt die normale Schließung UIKit und beobachtet den Präsentationscontainer nach dem Aufruf von `present`. Expliziter Entzug kann das eigene Blatt weiter schließen. Die technische Änderung gilt auch für das Teilen der Jahreskarte. Die fachlichen Berechtigungen bleiben getrennt.

Die [Serienabnahme](SERIES_ACCEPTANCE.md) trennt die vorliegenden PR08-Ergebnisse vom neuen Prüfstand.

## Sammlung exportieren · PR08/08 · 21.12.2026

Die Übersicht und die Suche verwenden denselben typisierten Link im Einstellungen-Tab. `CollectionExportWindow` besitzt die Öffnung pro `AppShellState`. Die gemeinsamen Domain-Stores liefern die aktuelle Veröffentlichung. `CollectionExportPreparation` prüft die ursprüngliche Bindung vor der Validierung und nach Validierung, Projektion und Kodierung. Vorschau und Datei bleiben ein Paar. `CollectionExportShareSession` kontrolliert auch beim tatsächlichen Abruf die montierte Präsentation. Export und Rückblick registrieren getrennte Typen, Empfänger und Versuche.

Die Abnahmetests trennen lokale Mutationen und Neustarts von beobachteten Leseintervallen. Nur im Debug-Simulator gibt `MovieCloudSyncCoordinator.pendingTokensForTesting` gruppenbezogene Tokens aus der Warteschlange zurück. Damit erfordert das Prüfen des Speicherstands keinen Journal-Reload. Die beiden neuen isolierten AppShell-Szenarien prüfen den erneuten CSV-Auftrag und die Zielgruppe nach Wechsel. Produktionslogik, Persistenzformate, Refresh und Synchronisierung bleiben unverändert.

[Anschlüsse und Entscheidungen](PR_NOTES/TMC_EXPORT_PR08.md) · [Abnahme](PR_NOTES/TMC_EXPORT_PR08_ABNAHME.md) · [Vertrag](Contracts/COLLECTION_EXPORT_CONTRACT.md)

## Sammlung exportieren · PR07/08 · 21.12.2026

- Die bestehende `CollectionExportDestination` bindet die Route an die tatsächliche Shell und ihren `AppRatingHandoffCoordinator`. Nur der Pfad `[.collectionExport]` im aktiven Einstellungstab erzeugt die Berechtigung. Auch eine vorübergehende Shell-Meldung beendet die bisherige Öffnung. Jeder `CollectionExportOpening` gehört eine eigene `CollectionExportShareSession`.
- `CollectionExportShareTicket` hält die Öffnung schwach und vergleicht Generation, Identität des vorbereiteten Paars und Laufzeit. `shareVersion` verknüpft diesen Vergleich mit dem vorhandenen PR01-/PR05-Zugriff, der tatsächlichen Auswahl, dem Format und Schema v1. Erst der letzte Tipp bestätigt die Generation. Beim Abruf liest `CollectionExportShareItem` über das aktive Blatt die vorhandenen Bytes. Der Provider hält keine eigene Datei.
- Reservierung und Entfernung laufen über den unveränderten Bewertungskoordinator. Eine Meldung über Erfolg, Abbruch oder Fehler sperrt weitere Abrufe. Nur die bestätigte Entfernung gibt ein montiertes Blatt frei. Bei umgekehrter Reihenfolge bleibt für die verspätete Meldung allein der schwache Bezug zum letzten Versuch. Eine neue Aktion verdrängt ihn.
- `WindowActivitySource`, `WindowActivityAnchor<Route>` und `WindowActivitySheet` teilen die UIKit-Technik für Sichtbarkeit, Popover und tatsächliches Dialogende. Die jeweilige Route, das Datenobjekt, die Sitzung und die fachliche Zulassung bleiben getrennt. Die Statistikberechtigung bleibt auf die bisherige PNG-Karte beschränkt.
- Der Standardwert des Presenters ist leer. Nur `FilmfreaksLiveAppRoot` bietet die zulässige Systemfactory an. Nur die isolierte Shell mit ausdrücklichem DEBUG-Simulator-Szenario liefert den lokalen Exportempfänger. Er prüft die registrierte Darstellung gegen eine eigene synthetische Referenz. [Zustandswechsel und Nachweise](PR_NOTES/TMC_EXPORT_PR07.md)

## Sammlung exportieren · PR06/08 · 21.12.2026

- `AppShellView.settingsStack` übergibt denselben `SettingsHost` an die Liste und das typisierte Ziel. Nur der Fensterhost hat die Bindung an `AppShellState` und die Abhängigkeiten für die Vorbereitung. Der unabhängige Weg aus `ContentRouting` über `SettingsSheetView` verwendet `compatibility`. Dessen lokaler Suchraum schließt den Export aus.
- `CollectionExportDestination` verwendet die Movie-, User- und Group-Stores der Shell. Das vorhandene Fensterobjekt akzeptiert nur den einzelnen Pfadeintrag `collectionExport`, den aktiven Tab und denselben Schreibkontext ohne Präsentation oder ausstehenden Navigationsauftrag. Der Export zeigt selbst den geschützten Gruppennamen. Das allgemeine Kontextband mit Profil, Aktivität und Bestandszahl entfällt nur auf dieser Seite. Das Shell-Menü bleibt erreichbar.
- `CollectionExportWindow` verfolgt auch `pendingIntent`. Der erste Zielverlust schließt die Öffnung synchron und erneuert die Kennung für die nächste Montage. Eine schnelle Rückkehr vor der nächsten Darstellung erhält dadurch eine neue Öffnung. Ein alter Aufruf kann sie weder öffnen noch schließen. Der Fensterabbau schließt den Auftrag ebenfalls.
- `CollectionExportSession` prüft die Eindeutigkeit der ausgewählten Mitglieds-ID beim Verbindungsaufbau. `CollectionExportForm` bearbeitet eine Momentaufnahme der Wahl ausschließlich über die bestehenden PR02-Methoden. `CollectionExportOpening.choose` akzeptiert zur angezeigten Generation passende Bedienaktionen. `prepare` ist weiterhin der einzige Weg zu Uhr, Quelle und Schreiber.
- `CollectionExportReviewView` erhält die vorbereiteten Prüfangaben und die Korrekturaktion. Keine eigenen Zählungen, Kopien der Datei oder Bestätigung. PR07 muss den Zugriff beim Abruf erneut prüfen. [Anschlüsse und Abnahme](PR_NOTES/TMC_EXPORT_PR06.md)

## Sammlung exportieren · PR05/08 · 20.12.2026

- Jedes `AppShellState` besitzt bei Bedarf ein `CollectionExportWindow`. Der Besitzer beobachtet den vorhandenen Einstellungsweg, den aktiven Tab, den Kontext und die Präsentation. Er verändert die Navigation nicht. Das Fenster hält höchstens eine `CollectionExportOpening`. Die Gegenrichtung ist schwach.
- `CollectionExportSession` bindet beide ursprünglichen Aktivierungen und den PR01-Gültigkeitsnachweis. `CollectionExportObservation` entwertet bei Store-Signalen synchron. Für eingehende Discovery-Ergebnisse gilt dieselbe Zugriffsentscheidung wie bei der Erfassung. Ein echter lokaler Bestand hat keine Discovery-Abhängigkeit.
- `CollectionExportOpening` verwaltet Wahl, Zustand, Generation und Bestätigung auf dem MainActor. `CollectionExportQueue` hält einen laufenden und höchstens einen nachrückenden ausdrücklichen Auftrag. Abbruch erreicht die abgetrennte Arbeit. Ein nachträglicher Erfolg oder Fehler braucht weiterhin die ursprüngliche Generation.
- `CollectionExportPreparation` prüft die Quelle, projiziert einmal und übergibt dem injizierten Schreiber nur Dokument, Format und Bytebudget. Die Prüfungen der Berechtigung wechseln auf den MainActor. Listenarbeit, Datumsformatierung, Schreiben und Zählung bleiben außerhalb. Beide CSV-Durchläufe zählen die tatsächlich vorangestellten Textmarkierungen.
- Am Ende hält `CollectionExportPrepared` eine unveränderliche Datei und die schmale Vorschau. Die Anzeige erhält keine Dateidaten. Erst die bestätigte Generation darf dieselben Bytes abrufen. Eine spätere Systemübergabe muss diese Prüfung beim Abruf wiederholen. Keine neue Domäneninstanz, Persistenz, Hintergrundaktualisierung oder automatische Weitergabe.

[Zustandswechsel, Tests und Folgearbeit](PR_NOTES/TMC_EXPORT_PR05.md)

## Sammlung exportieren · PR04/08 · 20.12.2026

- `CollectionExportCSV.encode(_:separator:byteLimit:)` übernimmt wie JSON ausschließlich `CollectionExportProjection.document`. Der Aufrufer wählt `.semicolon` oder `.comma`. Der Einstieg läuft über `@concurrent`. Es gibt keinen neuen Storezugriff, Besitzabgleich oder Auswahlfilter.
- `CollectionExportV1` bündelt die bisherigen PR03-Prüfungen für Schema, Umfang, Film, Bewertung und Zeitform. Die JSON-Feldfolge und die bisherigen Fehlerbedingungen bleiben bestehen. Für JSON-Arrays innerhalb einer CSV-Zelle kann die bestehende Textkodierung zusätzlich die technischen Anführungszeichen verdoppeln.
- `CollectionExportCSVColumn` definiert die feste Reihenfolge aller 35 Spalten und bildet jedes Feld typisiert ab. Ein Durchlauf über diese Spalten schreibt die Kopfzeile oder die Daten einer einzelnen Position. Ein fehlender Beitrag erzeugt leere Bewertungsfelder. Eine tatsächlich vorhandene leere Altzeile behält ihren Schlüssel.
- `CollectionExportCSVText` prüft Unicode-Skalare, ohne den Originaltext zu verändern. `CollectionExportCSVValues` trennt Text, Zeit, Zahl, Wahrheitswert und JSON-Namensliste. Der Schreiber zählt BOM, Markierungen, doppelte Quotes, wiederholte Felder und CRLF mit. Er verwendet den zweistufigen `CollectionExportBytes`-Schreiber und das unveränderliche Ergebnis `CollectionExportFile` aus PR03. Zusätzliche Kopien kompletter Zeilen oder Listen entstehen dabei nicht.
- Die unabhängige Rückleseseite liegt ausschließlich in den Simulator-Tests. PR05 bindet Datei, Trennzeichen und unveränderte Projektion an einen beobachteten Auftrag im Ursprungsfenster. Leere Filmeingaben dürfen in der späteren Bedienung keine Datei anbieten. Die Backlog-Sperre im Filmdetail bleibt unverändert.

[CSV-Vertrag](Contracts/COLLECTION_EXPORT_CONTRACT.md#csv-v1) · [PR04](PR_NOTES/TMC_EXPORT_PR04.md)

## Sammlung exportieren · PR03/08 · 20.12.2026

- `CollectionExportJSON.encode(_:byteLimit:)` übernimmt ausschließlich das unveränderliche `projection.document` aus PR02. Der Einstieg läuft über `@concurrent`. Der Encoder liest die Auswahl, die bereits formatierten Zeiten und die geordneten Arrays. Er wählt keine Beiträge neu aus. Die internen Zähler und die Zugriffsprüfung bleiben beim Aufrufer.
- `CollectionExportJSON` schreibt Wurzel und Auswahl. `CollectionExportJSONFilm` legt Film-, Bewertungs- und Kriterienfelder fest. `CollectionExportJSONValues` überträgt skalare Werte und Zeichenlisten direkt als UTF-8. Feste Feldreihenfolge und explizites `null` vermeiden Abhängigkeiten von Codable, Cacheformat, Enum-Anzeigenamen und Dictionary-Reihenfolge.
- `CollectionExportBytes.build` ermittelt die kodierte Länge vor der Dateireservierung. Der zweite Durchlauf verwendet dieselbe Eingabe, die gezählte Länge als Grenze und einen 4.096-Byte-Puffer. Beide Durchläufe prüfen Budget und Abbruch. Erst nach Abschluss und Längenvergleich entsteht eine unveränderliche `CollectionExportFile` mit Format, Daten, Bytezahl, Endung und neutralem Namensvorschlag. Die gemeinsame Grenze steht PR04 zur Verfügung.
- `CollectionExportFileError` meldet ausschließlich `cancelled`, `byteLimitExceeded` oder `encodingFailed`. Die Ausgabe enthält keine technische Fehlermeldung. Weder ein Dateipfad noch ein zweiter Store oder ein Hintergrundauftrag wird erzeugt.
- PR05 muss die Gültigkeit der ursprünglichen Quelle auch nach dem asynchronen Schreiben prüfen und Unterbrechungen durchgehend beobachten. Eine fertige Datei bestätigt keine Zugriffsrechte. PR06 und PR07 übernehmen Bedienung und Übergabe im Ursprungsfenster.

[JSON-Vertrag](Contracts/COLLECTION_EXPORT_CONTRACT.md#json-v1) · [PR03 und Testzuordnung](PR_NOTES/TMC_EXPORT_PR03.md)

## Sammlung exportieren · PR02/08 · 20.12.2026

- Einziger Eingang für die Projektion ist das von `CollectionExportSource.validated()` gelieferte `CollectionExportInventory` mit der flüchtigen Auswahl und den festgehaltenen Zeitangaben. `CollectionExportProjector.project(_:options:time:)` läuft über `@concurrent`, prüft Abbruch und liest keine Stores nach. Alle Eingaben und Ergebnisse sind transportierbare Werte.
- `CollectionExportOptions.resolved()` entscheidet vor der Profilprüfung über den zulässigen Umfang. Bei ausgelassenen Bewertungen werden die betroffenen Arrays weder zugeordnet noch gezählt. Gesehen geht dem Backlog voraus. In jeder Liste und in jedem Film gilt die vorhandene Reihenfolge.
- `CollectionExportReviewers` prüft Positionen mit dem vollständigen Kader. Mehrere direkte Treffer dürfen denselben Profilschlüssel tragen. Der Namensweg nutzt `OwnMovieRatingResolver` ohne Entwurfsbezug auf einer lokalen Prüfkopie. `CollectionExportKeys` vergibt laufende Schlüssel erst bei Aufnahme in das Ergebnis. Dieses Verfahren lässt Auswahlregeln von Statistik, Empfehlungen und Rückblick unberührt.
- `CollectionExportTime` trennt UTC-Zeit und örtlichen Sichtungstag. `CollectionExportDocument` ist die vollständige Positivliste für die Encoder. `CollectionExportReview` hält nur interne Zähler und Hinweise zur Vorschau. Beide gehören zu derselben `CollectionExportProjection`.
- Die Projektion bestätigt keine fortdauernde Berechtigung. Der spätere Auftragsbesitzer muss nach Unterbrechungen den ursprünglichen PR01-Kontext neu prüfen und ab PR05 auch vorübergehende Unterbrechungen beobachten. Es gibt noch keinen Aufruf aus einer View oder einem Hintergrunddienst.

[Ausgabevertrag](Contracts/COLLECTION_EXPORT_CONTRACT.md) · [PR02](PR_NOTES/TMC_EXPORT_PR02.md)

## Sammlung exportieren · PR01/08 · 20.12.2026

- `CollectionExportSource.capture` erhält die vorhandenen Movie-, User- und Gruppenstores, den erwarteten `MovieRatingWriteContext` und die Mitgliederaktivierung. Auf dem MainActor prüft `CollectionExportValidity.read` die gemeinsame Lesegrenze über `MovieTasteSource.capture`. In derselben synchronen Operation erfasst die Quelle beide Arrays, Mitglieder und Profil. Eine gesperrte Quelle liefert einen typisierten Fehler.
- `CollectionExportAccess.check` trennt diese lokale Konsistenz vom Exportrecht. Bei Cloud-Gruppen werden beide Scopes, Rootprobleme, Konto, Zielkontext, gespeicherte Route und das aktuelle Discovery-Ticket geprüft. Das ist eine Leseentscheidung ohne neue Anfrage oder Schreibprobe. Das Profil ist nur Eingang für die spätere Auswahl.
- `UserStore.memberStateRevision` ergänzt die bestehende `MovieStore.libraryRevision`. Der flüchtige Zähler erhöht sich bei jeder Veröffentlichung des Mitgliederarrays und bei Wechsel des ausgewählten Profilwerts. Damit erkennen wir auch Rundläufe innerhalb derselben Aktivierung ohne Listenvergleich. Keine weitere Veröffentlichung, Speicherung oder Subscription. Beide Domain-Sitzungen und die drei Ticketbestandteile gehören zur punktuellen Gültigkeit.
- Die unselektierten Listen bleiben privat, bis `validated()` mit `@concurrent` außerhalb des MainActors beide vollständig geprüft hat. Aufwand linear in der Filmzahl mit lokalen UUID-Mengen. Die unveränderten Rating-Arrays benötigen keine weitere Kopie oder Normalisierung. Die geprüften Daten und der Gültigkeitswert dienen ausschließlich der lokalen Projektion.
- PR05 ergänzt den fensterbezogenen Auftrag und die dauernde Beobachtung einschließlich `localReadInterrupted` und `memberReadContextChanged`. Noch kein Aufruf beim Start, im Refresh, aus einer View oder bei einer Dateifreigabe. Die Verträge der Rückblick-PNG und der übrigen Domainabläufe bleiben bestehen.

[Entscheidungstabelle und Grenzen](Contracts/COLLECTION_EXPORT_CONTRACT.md) · [PR01](PR_NOTES/TMC_EXPORT_PR01.md)

## Rückblicke 09/09 · Nachweis an den bestehenden Grenzen · 20.12.2026

- Die lokale Abnahme verbindet die existierende Abendübernahme, die Bewertungssitzung, die Wiederherstellung aus isolierter Persistenz und den Datumseditor über `YearInReviewOpening`. Jede Kontrolle öffnet einen frischen Rückblick auf den aktuellen Stores. `YearInReviewJourneyState` vergleicht Veröffentlichungen, Entwürfe, Journal, Tokens und Warteschlangen an mehreren Grenzen. Für die Karte liest nur der lokale Empfänger die freigegebenen PNG-Bytes.
- Die Debug-Geometrie der mit `yearInReviewFootprint` gekennzeichneten Ansichten liefert ausschließlich Rollen und Rechtecke an einen injizierten Empfänger im Simulator. Die Hostingtests positionieren die echte äußere UIScrollView und warten auf neu gemessene Rahmen. Im Release liefert der Modifier die ursprüngliche View.
- Ausschließlich der isolierte AppShell-Testpfad im Debug-Simulator erkennt `-tmc-year-review-measure`. `YearReviewMeasurementRequest` bindet eine Phase an Lauf, Simulator, Sitzung, Größe und eigene Belege. `YearReviewMeasurementRun` startet erst nach dem Kaltzustand die echte Öffnung mit gezählter lokaler Arbeit. Der Messpfad setzt kein Live-Environment auf und nutzt keinen produktiven Empfänger.
- Der Starter ergänzt ausschließlich die kontrollierte Kopie um eine UI-Methode. Die Original-Targets, die Entdecken-Messung, das Datenschema und das gemeinsame Testverfahren bleiben bestehen. [Messgrenzen](Tools/TMCYearInReview/README.md) und [fachliche Zuordnung](PR_NOTES/TMC_RUECKBLICK_PR09.md).

## Rückblicke 08/09 · Freigabe im Ursprungsfenster · 20.12.2026

- Jede Öffnung besitzt über die vorhandene Vorschau eine
  `YearInReviewShareSession`. Ein `YearInReviewShareTicket` bindet die
  Schaltfläche an das fertige Bild, den Renderauftrag und die aktuelle
  Zulassung. Das Ticket bleibt außerhalb der PNG und des Providers.
- Die Statistik-Destination verbindet `YearInReviewShareRoute` mit der
  vorhandenen Shell und deren Handoff. `YearInReviewShareAnchor` ermittelt
  den Controller über die Responder-Kette der Taste. Die View im Hintergrund
  der Taste liefert auch bei Größenwechseln den Popover-Bezug. Vor dem
  Start müssen Host, Öffnung, Sichtbarkeit und freies Fenster stimmen.
- Der fensterlokale `AppRatingHandoffCoordinator` hält die Sitzung
  vom Reservieren bis zur Ablehnung oder zum bestätigten Dialogende.
  Der Rückweg ist schwach. Eine laufende Navigation sperrt den Abruf.
  Ein Systemergebnis allein gibt das Fenster nicht frei.
- `YearInReviewSharePresenter` ist standardmäßig leer. Nur die Live-Wurzel
  bietet den geschützten UIKit-Adapter an. Die Rückblick-Fixture injiziert
  im isolierten Debug-Simulator einen lokalen Empfänger. Beide verwenden
  dieselbe PNG-Repräsentation und dieselbe Berechtigungsprüfung.
- Zwei flüchtige Combine-Signale schließen die bisherige Beobachtungslücke
  bei kurzzeitigem Cache-/Journalfehler der aktiven Gruppe oder geändertem
  Lesekontext des Mitgliederbestands. Sie übertragen keine Nutzdaten.
  Die bestehende Beobachtung verwirft eine offene Karte synchron, bevor
  ein späterer Providerabruf wieder einen scheinbar gültigen Stand sieht.
  Kein zusätzlicher Refresh und keine Änderung an Speicherung oder Sync.

[Zustandswechsel, Grenzen und Testfälle](PR_NOTES/TMC_RUECKBLICK_PR08.md)

## Rückblicke 07/09 · Lokale PNG-Vorschau · 19.12.2026

- `YearInReviewDestination` bindet die Vorschau an die bestehende
  `YearInReviewCardSession` der Statistiköffnung. Sie besitzt einen
  `YearInReviewPreviewSession`-Zustand je Fenster. Es gibt keinen
  separaten Store, Präsentationsweg oder dauerhaften Bildspeicher.
- `YearInReviewPreviewControls` bindet Aktionen an den Kartenauftrag und
  den konkreten Bedienzustand. Die laufende Aufgabe hat eine eigene UUID.
  Neue Auswahl, Format- oder Layoutversion, Korrektur und Abbruch widerrufen
  sie synchron. Die bestehende Verwerfung der Auswahl beendet auch die
  Bildarbeit bei Profil-, Quellen-, Zeit-, Aktivierungs- oder Zielwechsel.
  Die Rückkehr zum vorigen Wert stellt keine Berechtigung wieder her.
  Vor jeder Ergebnisübernahme einschließlich Fehlern prüfen die Aktionen
  auf dem MainActor erneut Auftrag, Inhalt und aktuelle Lesebedingungen.
- `YearInReviewPreviewRenderer` erhält ausschließlich
  `YearInReviewCardContent` und `YearInReviewPreviewVersion`.
  `YearInReviewCardText` liefert Beschriftungen und Werte für die
  Bildgestaltung und die Textfassung aus denselben Formatfunktionen.
  Der Renderer kennt keine ungewählten Kandidaten.
- `YearInReviewRasterWorker` serialisiert die synchronen Abschnitte über
  alle Fenster. `YearInReviewTicketType` misst und formt die Zeilen mit
  Core Text. `YearInReviewTicketLayout` und `YearInReviewTicketDetails`
  platzieren sie. `YearInReviewTicketDrawing` zeichnet Kontur und Schrift
  mit Core Graphics. ImageIO kodiert genau ein Bild in Arbeitsspeicher
  und dekodiert die erzeugten Bytes in Originalgröße. Der Entwurfsbitmap
  belegt 5.832.000 Byte. Er gehört nur zum Kodierabschnitt.
- `YearInReviewPreview` bindet unveränderliche PNG-Daten, das dekodierte
  `PreparedImageBitmap` und die Textfassung. `YearInReviewPreviewView`
  verwendet dessen CGImage direkt. Der resultierende Wert trägt keine
  Besitzerkennung. PR08 muss die Berechtigung am Besitzer neu prüfen und
  genau dieses aktuelle PNG verwenden. Eine Übergabe ist noch nicht angebunden.

[PR07 mit Testzuordnung](PR_NOTES/TMC_RUECKBLICK_PR07.md)

## Rückblicke 06/09 · Karteninhalt und flüchtige Auswahl · 19.12.2026

- `YearInReviewFilmEvidence` meldet dem bestehenden Clubdurchlauf für jede
  aktuelle Mitglieds-ID, ob ein Zahlenwert vorliegt. Nur die Zahl verschiedener
  solcher Profile gelangt als `numericMemberCount` in den internen Clubbericht.
  Aktivität einschließlich Text, individuelle Wertung und Gruppennote
  behalten ihre bisherigen Regeln. Der Zähler benötigt keinen zweiten Scan.
- `YearInReviewCardProjector` prüft die gewählte Periode und bei persönlicher
  Sicht die Übereinstimmung von Quelle, Revision, Jahr und Zeitfenster.
  `YearInReviewCardFacts` beschränkt die Kandidaten pro Perspektive.
  `YearInReviewCardTitle` lässt den unveränderten Titel zu oder schließt ihn aus.
  `YearInReviewCardEditor` kapselt Verfügbarkeit, Reihenfolge und Höchstzahl.
  Ungewählte Kandidaten sind ausschließlich im lokalen Editor sichtbar.
- `YearInReviewCardContent` mit `YearInReviewCardCutoff` und
  `YearInReviewCardHighlight` ist die unveränderliche Ausgabe. Ihr Initialisierer
  bleibt auf die Datei der Projektion beschränkt. `YearInReviewCardText`
  formatiert nur diese Ausgabe. Statischer Schriftzug, deutsche Monatsnamen
  und die Dezimalformatierung aus PR03-FIX01 erfordern keine Store-Abfrage.
- `YearInReviewModel` besitzt pro Öffnung eine `YearInReviewCardSession`.
  Der lokale Auftrag enthält eine eigene UUID und die Modellgeneration.
  Keine von beiden gehört zum Karteninhalt. Der Zugriff prüft die aktuellen
  Lese- und Profilbedingungen der Jahresansicht erneut. Veraltete Aktionen
  erreichen weder die Auswahl noch den Schließen-Befehl eines Folgeauftrags.
- `YearInReviewDestination` ersetzt nur den Seiteninhalt. `AppShellState`
  verwirft beim Verlassen des Statistik-Tabs oder einer neuen Präsentation
  den Kartenauftrag. Jahreswahl, Perspektive und laufende Berechnungen des
  Rückblicks bleiben dabei erhalten. Eine Ersetzung des Statistikpfads beendet
  weiterhin die gesamte Öffnung. Ein Größenwechsel erzeugt keinen neuen Auftrag.
- `YearInReviewCardEditorView` zeigt die lokale Wahl. Die Textansicht darin
  nimmt ausschließlich `YearInReviewCardContent` an. Keine weitere
  Präsentation, Speicherung, URL, Bildanforderung, Freigabe oder Änderung
  an `GroupShareSheetView`, `CloudSharingControllerView` und
  `CloudKitShareCoordinator`.

[Positivliste und Lebensdauer](Contracts/YEAR_IN_REVIEW_CONTRACT.md) · [Testzuordnung](PR_NOTES/TMC_RUECKBLICK_PR06.md)

## Rückblicke 05/09 · Vorjahr und Clubaktion · 19.12.2026

- `YearInReviewJob` und `YearInReviewPersonalJob` erzeugen den
  Vergleich im selben abbrechbaren Worker wie den zugehörigen Bericht.
  `YearInReviewComparisonCalculator` prüft Aktivierung, Bibliotheksrevision,
  Zeitraum und Filmbasis. `YearInReviewClubCalculator` zählt Filme mit
  mindestens einer Zahl im bestehenden Durchlauf mit. Im Profil genügt
  die Zahl der eigenen numerischen Beiträge wegen der Eindeutigkeit aus PR01.
- Nur die Vorjahresmenge des `YearInReviewIndex` wird zusätzlich durchlaufen.
  Die Monatsmengen werden im Profil mit der Mitgliedsmenge geschnitten.
  `YearInReviewFilmEvidence` und `YearInReviewGenreCounter` bleiben dieselben.
  Es entsteht kein zweites Personenranking. Die Snapshots tragen den fertigen
  Vergleich. Ein verworfener Auftrag veröffentlicht keinen Teilstand.
- `YearInReviewComparisonView` und `YearInReviewComparisonText` teilen
  die Darstellung beider Perspektiven. Die lokalen Endtage stammen aus
  der eingefrorenen Kalenderinstanz. Breite und Dynamic Type bestimmen
  die Anzahl der Spalten. Die Jahreswahl benennt Perspektive, Grenzen
  und Jahr auch für VoiceOver.
- `ClubHomeModel` prüft über `MovieTasteSource.capture` die Lesbarkeit.
  Die Clubaktivierung wird auch bei Wiederkehr derselben Gruppe oder
  desselben Profils erneuert. `ClubHomeProgressView` sendet den ursprünglichen
  `ClubHomeActionRequest`. `ClubHomeSnapshotBuilder` bleibt unverändert.
- `AppShellView.consume` führt die Aktion über `YearInReviewClubHandoff`
  und den vorhandenen `AppRatingHandoffCoordinator`. Der Resolver prüft
  die Bindung vor der Übergabe, nach der Entwurfssicherung und nach dem
  tatsächlichen Schließen erneut. Nur die letzte zugelassene Navigation
  erreicht `AppShellState.apply` mit einer frischen Statistiköffnung.
  Ein Wechsel der Navigationsrevision entwertet wartende Aktionen.
  Gemeinsame Stores, Fensterbesitz und vorhandene Scrollaufträge bleiben erhalten.

[Details und Nachweise](PR_NOTES/TMC_RUECKBLICK_PR05.md)

## Rückblicke 04/09 · Perspektive pro geöffnetem Jahresrückblick · 19.12.2026

- `YearInReviewOpening` behält den bisherigen fensterlokalen `YearInReviewModel`.
  Die Ansicht übergibt Perspektive und Generation. Die zulässige Mitglieds-ID
  ermittelt ausschließlich das Modell aus dem bestehenden `MovieSearchProfileGuard`.
  Dessen lokale Instanz beobachtet die gemeinsamen Stores direkt und benötigt
  weder Suchmodell noch Dienst. Profilwahl und Statistikfilter bleiben unberührt.
- `YearInReviewObservation` trennt Wechsel von ID oder Eindeutigkeit von
  Inhaltsänderungen. Die erste Art verwirft in `willSet` persönliche Belege
  und Menüaktionen. `clubGeneration` bleibt bestehen. Eine gleichzeitig laufende
  Indizierung darf für den Club fertig werden. Jede Kaderveröffentlichung
  verwirft zusätzlich die bisherige Zuordnung aller Altbeiträge. Der jüngste
  Auftrag liest erst nach Veröffentlichung. Bei unveränderter gültiger ID bleibt
  der Wunsch nach „Mein Jahr“ erhalten.
- `YearInReviewJob` stellt Index, Clubansicht und separates lokales
  `YearInReviewDirectory` bereit. `YearInReviewPersonalJob` verarbeitet nur
  die gültige Auswahl aus diesem Index außerhalb des MainActors. Der Job
  prüft Bereich, Jahr, Mitglied, Quelle und Revision. Bei Übernahme gelten
  zusätzlich Perspektivgeneration, Profilaktivierung, Tagesgrenze, aktuelle
  Leserechte und Lebensdauer des Ziels. Auch vor der Anzeige prüft das Modell
  die Bindung. Abbruch allein ist kein Gültigkeitsnachweis.
- `YearInReviewPersonalCalculator` schneidet die zugeordneten Film-IDs mit
  den Monatsmengen. `YearInReviewPersonalScores` bildet nur Paare mit der
  ausgewählten ID. `YearInReviewPeopleCounter` zählt die beiden Rollen
  getrennt. Titel und Namen der Vergleichsmitglieder werden erst für die
  begrenzten Beispiele in `YearInReviewPersonalSnapshot` übernommen.
  Es gibt keine neue Route, Persistenz, Bildarbeit oder Personenabfrage.

[Regeln und Belege](Contracts/YEAR_IN_REVIEW_CONTRACT.md) · [Testzuordnung](PR_NOTES/TMC_RUECKBLICK_PR04.md)

## Rückblicke 03/09 · Jahreswahl und Lebensdauer im Statistikpfad · 18.12.2026

`StatsView.secondaryDestinations` bietet die Schaltfläche nur bei gesetztem
`onNavigate` an. Über `statsStack`, `AppNavigationIntent.statistics` und
den vorhandenen Handoff gelangt `.yearInReview(UUID)` in den `statsPath`
des aktiven Fensters. Die UUID bezeichnet eine Öffnung. Kontextleiste und
Toolbar kommen aus `statsDestination`. Der modale `StatsView()`, der Scrollauftrag
der Statistik und die fünf Tab-Identitäten bleiben unverändert.

`AppShellState` hält eine `YearInReviewOpening` nur für dieses Pfadelement.
Erst `YearInReviewDestination.onAppear` bindet ein `YearInReviewModel` an
die beiden vorhandenen Stores. Ein erneutes Erscheinen desselben Ziels
erhält Jahr und Index. Beim Entfernen oder Ersetzen des Pfads entwertet
`willSet` den Besitzer. Fensterende und Gruppenwechsel schließen ihn
ebenfalls. Ein bloßes Verschwinden der untergeordneten View kann auch durch
einen Tabwechsel entstehen und beendet den Besitzer deshalb nicht.

`YearInReviewObservation` beobachtet beide Filmlisten, Filmgruppe,
Filmaktivierung, Reparatur, Kader und Mitgliederaktivierung. Jede
Veröffentlichung entwertet die Generation synchron. Der verbleibende
Auftrag liest nach der Veröffentlichung die PR01-Quelle. `YearInReviewJob`
übergibt nur Werte an die abgekoppelte Berechnung. Ein Abbruch wird an
den Auftrag weitergereicht. Die neuen Abbruchpunkte bewahren die
synchronen APIs von PR01 und PR02. Zeit, Generation und `isCurrent` der
Ausgangsquelle schützen die Übernahme auch nach verspäteten Antworten.

Für die Darstellung werden nur die begrenzten Titelbelege und der
eindeutige Spitzenname aufgelöst. Die Live-Prüfung liest Aktivierungen,
Revision und Leserecht ohne Vergleich großer Listen. Die Jahreswahl prüft
auch die Generation des ursprünglichen Menüs. Die Uhr ist injizierbar.
Die vier vorhandenen Zeit- und Aktivitätsanschlüsse der Shell stoßen bei
geändertem Kalendertag oder geänderter Zone die lokale Neubildung an.
Die optionale Statistik-Personenabfrage läuft unabhängig davon.

[Vertrag](Contracts/YEAR_IN_REVIEW_CONTRACT.md) ·
[PR03 und Testzuordnung](PR_NOTES/TMC_RUECKBLICK_PR03.md)

## Rückblicke 02/09 · Rechner für „Unser Jahr“ · 18.12.2026

`YearInReviewClubCalculator.calculate(index:year:period:)` erhält den
unveränderlichen Index von PR01. `.selected` und `.previous` wählen je eine
Menge aus derselben `selection(for:)` und die zugehörigen lokalen Grenzen.
`currentMonth` kommt aus dem gleichen eingefrorenen Kalender wie
`currentYear`. Der erste Tag außerhalb des Fensters kann schon im nächsten
Monat liegen. Für die Phase des laufenden Monats ist er daher ungeeignet.

Die nach Monaten aufgeteilten Film-IDs werden in stabiler Reihenfolge
durchlaufen. `YearInReviewFilmEvidence` liest die bereinigten Beiträge
einmal, meldet dabei auch reine Textprofile an die Monatsmenge und führt
individuelle Zahlen, Fazitstimmen und Populationsstreuung getrennt.
Jahresaktivität und Mitgliederrang nutzen die Größen der vorhandenen
`byMember`-Mengen. `YearInReviewGenreCounter` akzeptiert auch die Filme
einer solchen Teilmenge. Es gibt keinen erneuten Scan je Mitglied oder
Kennzahl. Nur Schlüssel werden für die Reihenfolge sortiert.

Der flüchtige `YearInReviewClubReport` trägt Aktivierung, Revision,
Regelversion und Zeitraum. Titel bleiben im Index. Profilnamen werden
nur bei Bedarf aus der ursprünglichen Quelle aufgelöst. Vor einer späteren
Anzeige muss deren `isCurrent` den Kader erneut prüfen, auch bei gleicher
Listenrevision. Die Berechnung kennt weder Views noch Store-, Datei-,
Netzwerk- oder Statistikzugriffe. Der Aufrufer bestimmt die Ausführung
außerhalb des MainActors. Es gibt noch keinen automatischen Aufruf.

[Vertrag](Contracts/YEAR_IN_REVIEW_CONTRACT.md) ·
[Implementierungsnotiz](PR_NOTES/TMC_RUECKBLICK_PR02.md)

## Rückblicke 01/09 · Gemeinsame lokale Jahresquelle · 18.12.2026

`YearInReviewSource.capture` liest auf dem MainActor nach der Veröffentlichung
über die Zulassung von `MovieTasteSource.capture`. Die beiden Filmlisten und
der vollständige Kader bleiben kurzlebige Copy-on-write-Werte. Bei späterer
Wiederverwendung prüft `isCurrent` Aktivierungen, Leserecht, Listenrevision
und Kader erneut. Ein Kaderwechsel allein kann die Altzuordnung ändern.

Die vom MainActor unabhängige Projektion prüft zuerst sämtliche Film-UUIDs.
Ein vollständiger `MovieTasteReviewerIndex` löst die Beiträge auf.
`YearInReviewIndex` hält je Film nur reduzierte Fakten. Die Jahresmengen
verweisen über IDs auch auf Monate und beitragende Mitglieder. Nur für das
laufende Jahr entsteht im selben Durchgang die zusätzlich verkürzte
Vorjahresmenge. Eine leere Jahreslücke wird beim Vergleich nie übersprungen.

Die Berechnung erhält ihren eigenen eingefrorenen `YearInReviewCalendar`.
Eine spätere Hintergrundausführung und Veröffentlichung gehört dem jeweiligen
Verbraucher. Die bisherigen Builder für Statistik, Timeline und Clubansicht,
Empfehlungen, Refresh, Persistenz und Shell bleiben unverändert.
[Zeit- und Identitätsregeln](Contracts/YEAR_IN_REVIEW_CONTRACT.md)

## Empfehlungen 11/11 · Nachweis an beiden UI-Testwegen · 18.12.2026

Die Simulatorprotokolle auf FIX02 bestätigen den sichtbaren Trefferpunkt
für den Diagnoselink nach acht Gesten. Bei maximaler Schrift war der Link
rund 531 Punkte hoch, der nutzbare Ausschnitt nur rund 86 Punkte. Die
vier Bestätigungen in den beiden Filmabendtests erreichten jeweils die
58 Punkte hohe, feststehende Aktion. Dabei blieben das Öffnen des Menüs
und die fachlichen Folgeprüfungen erhalten.

Beim Abgleich zählt jede Testmethode je Target einmal. Das Ergebnis
eines Nachlaufs ergänzt den Nachweis der betroffenen Methode. Der
historische Status bleibt beim jeweiligen Lauf. Die getrennte
[Abnahme](PR_NOTES/TMC_EMPFEHLUNGEN_PR11_ABNAHME.md) hält auch die
Grenzen der simulierten Fenster und der Leistungsdaten fest.

## Empfehlungen 11/11 · FIX02 · Zwei Wege im UI-Test

Der Test mit maximaler Schrift nutzt `revealInViewport` auch für den
Einstieg über `settings.sync.details`. Vor jeder weiteren Geste bestimmt
die bestehende Hilfe den sichtbaren Bereich zwischen Kopf und Tableiste.
Der Test tippt einmal auf die geprüfte Mitte. Navigationstitel, Pfadtiefe
und die vollständigen Diagnosetexte bleiben Pflicht.

`MovieNightSchedulingFormView` platziert `confirmationBar` mit
`safeAreaInset` am unteren Rand. Ein Scrollen im Formular bewegt diese
Aktion nicht. `MovieNightSchedulingUITests` verwendet für Kalender und
eingebetteten Abend `checkNightFooter`. Die fachlichen Wartebedingungen
nach dem Tippen bleiben erhalten. Gemeinsame Testhilfen, Produktivcode,
Messinstrumentierung und Konfiguration bleiben unverändert.

## Empfehlungen 11/11 · FIX01 · Sichtbarkeit im Layouttest

`RecommendationLayoutScroll` gehört nur ins Debug-Unit-Target im Simulator.
Der Test wartet innerhalb desselben Zeitlimits auf die Geometrie im
Ausschnitt. Im Suchdetail bleibt die App allein für den Sprung zuständig.
Für Bibliotheksdetail und Einblenden darf der Test bei Bedarf den äußeren
vertikalen Container des eigenen Hosts bis zum Ende scrollen. Der
horizontale Posterversatz bleibt erhalten. Der Scrollbefehl zählt nie als
Nachweis. Erst neue sichtbare und stabile Rahmen aus der bestehenden
SwiftUI-Messung erlauben die unveränderten Größen-, Rand- und
Überlappungsprüfungen. Keine Änderung der Produktionsansichten.

## Empfehlungen 11/11 · Abnahme über Speicher- und Prozessgrenzen

### Ein Film über mehrere Besitzer hinweg

Die optionale Variante der `AcceptanceJourneyFixture` verbindet dieselben
Movie-, User- und Night-Stores mit `MovieSearchCollection`, dem lokalen
`MovieFeedbackStore` und der echten Suchprojektion. Pro Neustart werden
Service, Dateicache-Leser, Stores und Verbraucher aus der Testablage
neu erstellt. Die lokale Quelle erzeugt nur Seiten und Detailantworten.
Eine gehaltene Detailantwort trennt die bestätigte Aufnahme in den
Backlog vom optionalen Nachladen. Der Doppelversuch hat eine frische
Eingabe-UUID. Weiterverwendet wird die bestätigte ID aus dem Bestand.

Die Suchaktion ist der einzige Einstieg des neuen UI-Szenarios für diesen
Film. `AppShellUITestSessionSeed` schützt den Wiederanlauf. Die
Filmwahlvariante des bisherigen Hosts nimmt die vorgefundene UUID und
eine zweite Option. Der ursprüngliche Fall mit festen IDs bleibt erhalten.
Fenster besitzen Erklärung, Filter und Bedienkontext. Dieselben öffentlichen
TMDb-Seiten dürfen in verschiedenen Fenstern zu anderen Gründen führen.
Veraltete Aktionen bleiben auch nach erneuter Wahl desselben Profils ungültig.

### Beobachtung in der isolierten Testumgebung

`MovieRecommendationFootprint` erfasst bei injiziertem Debug-Beobachter
nur Rollen und Rechtecke der gerenderten Steuerelemente. Der Messhintergrund
nimmt keine Eingaben und keinen Accessibility-Fokus an. Ohne Beobachter
werden keine Koordinaten ermittelt. Die Helligkeits- und Kontrastvarianten
ergänzen die manuelle Kontrolle der Systemdarstellung.

Der Simulatorzweig von `AppShellUITestFixtureRoot` prüft die ausdrückliche
Messanforderung vor dem gewöhnlichen Host. Er lädt die versionierten
lokalen Dateien ohne Navigation zu Entdecken. Der erste Tap startet
`loadBoundDiscoveryIfNeeded`. `DiscoveryMeasurementMeter` gehört nur
diesem Verbraucher. `MovieSearchDiscoveryBinding` erfasst die
Quellenvorbereitung. Der Rangauftrag misst die Eingabeaufbereitung und
reicht das Messobjekt nur im aufrufenden Task an die Projektion in
`MovieDiscoveryStoredResponse` weiter. So bleiben neutrale Vorschau,
gemeinsame Flüge, andere Fenster und Cache frei von Messdaten.

Der Neustart für Disk verwendet dieselbe isolierte Sitzung. Die unveränderte
Rückkehr prüft im selben Prozess den veröffentlichten Auftrag. Erst danach
folgen lokales Speichern und Ausblenden. Die XCUITest-Uhr läuft separat.
Das reguläre Testprogramm startet keine Messreihe für Entdecken.
`ShellPerformanceUITests.withCollection`, `PerformanceCollection`,
Messplan, Scrollweg und Auswertung der alten Serie bleiben unverändert.

[Prüfwege und Zählregeln](PR_NOTES/TMC_EMPFEHLUNGEN_PR11.md)

## Empfehlungen 10/11 · Filmauswahl für einen bestehenden Abend

### Besitzer und Eingaben

`MovieNightFilmPollFlowView` reicht die bestehende
`MovieNightPresentationIdentity` zusammen mit der ursprünglichen
`MovieNightPlanningAuthority` an das Formular weiter. Die drei Einstiege
über Detail, Hub und gespeicherte Auswahl teilen sich diesen Weg.
`MovieNightFilmPollCreateView` löst `targetEvents` einmal pro Aufbau auf.
Beim erneuten Prüfen vergleicht `permitsCurrentTarget` das eindeutige
`currentEvent` mit dem erwarteten Eintrag und verwendet dasselbe `isEligible`.
Das begrenzt den bestehenden Zugriff auf die Abschlusssperre im Journal
auf den betroffenen Abend. Der Rechner kennt kein Journal.

Im Editor bleiben `MovieNightEditFormModel` und seine Präsentationsidentität
zuständig. Der Abgleich mit der eindeutigen aktuellen Version über
`MovieNightEventChange.matches` ergänzt `canEdit`, `requiresReview` und
`currentIssue`. Die kanonische Startzeit im Entwurf entscheidet zusätzlich,
ob die ursprüngliche Runde verwendet werden darf. Das blockiert keine
manuelle Filmwahl allein wegen einer geplanten Terminänderung.

`MovieNightPollPickerSnapshot` und `MovieNightEditPickerSnapshot` trennen
die normale Quellliste für `MovieSelectionFilterSession` von der sichtbaren
Reihenfolge. `represents` schließt die Lücke zwischen einer Store-Publikation
und dem Nachführen der Filterdaten, auch wenn dieselbe Film-UUID andere
Merkmale bekommt. Anbieterfrische und unbekannte Angaben prüft der
bestehende Filter. Es entsteht kein eigener Abruf und kein neues Budget.

### Berechnung und Gültigkeit

`MovieNightPickerChanges` zählt Änderungen an Antworten, Abenden,
Mitgliedern und im Poll an Presets direkt bei Veröffentlichung. Hinzu
kommen die lokale Ziel- bzw. Quellenwahl und im Editor die Startänderung.
Die Formularmodelle leiten ihre vorhandenen Store-Beobachtungen weiter.
`MovieNightRecommendationRequest.Key` hält außerdem Formular, Kontext,
Akteur, Aktivierungen, `libraryRevision`, Termin, Preset, Suche,
Filterrevision, Filteraktivierung, zugelassene IDs, ungeprüfte IDs und
Verfügbarkeit der Eingabe fest. Ein Rückwechsel auf dieselbe Gruppe oder
dasselbe Profil belebt die alte Berechtigung nicht wieder.

Die Ansicht besitzt die `MovieNightRecommendationSession`. Die Bindung
sitzt an der gesamten Auswahl, damit eine aus dem Bild gescrollte Kopfzeile
keine Berechnung abbricht. Nur bei eingeschalteter Option startet die Session
mit unveränderlichen `MovieNightRecommendationInput`-Werten eine Berechnung
außerhalb des MainActor. Die Eingabe nutzt die publizierten Arrays per
Copy-on-write. Eine indizierte Auswertung der Gruppenantworten liefert die
Teilmenge. `MovieTasteCalculator` und `MovieBacklogRanking` übernehmen Profil
und Rangfolge. Zurück kommen nur Film-IDs, aggregierte Angaben und Gründe.

Ein neuer Auftrag storniert den Vorgänger. Vor der Übernahme müssen Generation
und frisch aus dem Formular gelesener Schlüssel passen. Die Anzeige liest
Ergebnisse ausschließlich für ihren Schlüssel. Ein Tap prüft zusätzlich die
dargestellte Generation und die aktuelle Zulässigkeit. Nur Hinzufügen
braucht `admitCandidate`. Ausgeblendete Auswahlen und „ohne Film“ können
auch bei abgelaufenem Anbieterbeleg entfernt werden. `model.toggle`,
`model.select`, Movie-Lease und die ursprünglichen Speicherprüfungen bleiben
die einzigen Wege in die Auswahl bzw. zur dauerhaften Änderung.

Keine neue Navigation, Domaininstanz, Ablage, Hintergrundaktualisierung
oder Cloud-Repräsentation. Die DEBUG-Testumgebung verwendet eine lokale
Gruppe mit fixierter Uhr. [Zuordnung der Tests](PR_NOTES/TMC_EMPFEHLUNGEN_PR10.md)

## Empfehlungen 09/11 · Sortierung im Bibliothekssnapshot

### Besitz und Auslöser

`MovieLibraryView` hält den optionalen Schreibkontext der Wahl als
Fensterzustand. Die beiden normalen Sortierungen und Scrollpositionen
bleiben getrennt. Das Backlog-Menü schreibt die Wahl direkt über ein
Binding. Der Setter der normalen Sortierung beendet sie auch bei gleichem
Wert und prüft Modus und Aktivierung. `MovieSortOption` bleibt unverändert.
Während einer Berechnung hält der jeweilige Listen- oder Gridhost die
Suchleiste montiert. Eine Ladezeile überschreibt keinen Backlog-Scrollanker.

`MovieStore.libraryRevision` zählt im Speicher die Publikationen beider
Arrays. Der Zähler benötigt keine eigene Veröffentlichung. SwiftUI beobachtet
ihn am vorhandenen Store. Im aktiven Modus koppelt `ContentBacklogTaste`
diese Revision an beide Aktivierungen, Mitglieder und die PR01-Freigabe
einschließlich Cache- und Bewertungswiederherstellung. Im Renderpfad werden
keine Filme auf Merkmale untersucht. Die Ansicht übergibt dieselben
freigegebenen Zeilen an Zähler, Liste und Raster.

### Gültigkeit vor und nach dem Auftrag

`ContentMovieItemsQuerySignature` sperrt Gründe schon vor `onChange`.
Für direkte Aufrufer ohne Store-Revision gilt der vollständige Eingabevergleich.
`ContentMovieItemsInputSignature` vergleicht nur bei aktiver Wahl zusätzlich
Gruppen-, TMDb-, Genre- und Keyword-IDs sowie die geordneten Zeitstempel
der Beiträge. Namen, Personen-IDs, Rollen und Bewertungswerte sind bereits
in der Basissignatur enthalten. Bei identischer Neuveröffentlichung genügt
es, das fertige oder laufende Ergebnis der neuen Revision zuzuordnen. Eine
andere Eingabe ersetzt den Auftrag, entzieht die alten Gründe und erhöht
die Generation. Abbruch und Generationsprüfung schützen die Übernahme.
Der Zugriff nur mit persönlichem Kontext gibt keine Clubprojektion frei.

### Fachlicher Durchlauf

Im bestehenden ausgelagerten `ContentMovieItemsSnapshotBuilder` erzeugen
Suche, Filter und `ContentMovieSortRules` die gewöhnlichen Zeilen.
`MovieBacklogRanking` prüft ihre UUIDs gegen beide ungekürzten Listen.
`MovieTasteSource` und `MovieTasteCalculator` liefern das gemeinsame Profil.
Nur zulässige sichtbare Zeilen erreichen `MovieRecommendationRanker.local`.
Ein Index verbindet die Ergebnisse mit den ursprünglichen Zeilen und
ordnet neutrale Fälle stabil ein. `MovieBacklogReasons` prüft die Mehrzahl
einmal je verwendetem Merkmal. Die fertige Zeile enthält nur den lokalen
Wert und einen optionalen Grund. Navigation, Bearbeitung und Löschung
arbeiten weiter mit `Movie.id` und der aktuellen Quelle.

Kein zweiter Store, dauerhafter Profilcache, Discovery-Auftrag oder
Schreibpfad. Weitere Hinweise in
[PR_NOTES/TMC_EMPFEHLUNGEN_PR09.md](PR_NOTES/TMC_EMPFEHLUNGEN_PR09.md).

## Empfehlungen 08/11 · Lokale Filterung und Rücknahme im Fenster

### Ein Besitzer und zwei Arten von Änderungen

`MovieFeedbackStore.visibility(for:)` prüft den Movie-Schreibkontext,
die ausgewählte UUID und die aktuelle Freigabe. Die bestätigte
`MovieFeedbackSnapshot` enthält einen einmal aufgebauten ID-Satz.
`MovieFeedbackState.revision` kennzeichnet jede Zustandsmeldung.
Die Inhaltsrevision von `MovieFeedbackVisibility` wechselt erst bei
anderem bestätigtem Stand. Die Profilaktivierung gehört zusätzlich
zur Freigabe. Eine unveränderte Bestätigung entwertet keine Karte.
Unbekannt, bestätigt leer und Clubansicht ohne Profil sind getrennt.
Nur der bestehende PR07-Besitzer liest und schreibt die Ablage.

### Öffentlicher Bestand und persönliche Karte

Beide Suchhosts rufen `bindDiscovery(to:defaults:feedback:)` auf.
`MovieSearchDiscoveryBinding` beobachtet den injizierten Besitzer. Nach
der Store-Publikation stößt es im aktiven Fenster `projectClub()` an.
`discoveryRows` sperrt abweichende Ergebnisse schon vor diesem Callback.
Ein `MovieSearchClubJob` prüft bei Rückkehr Quelle, Leseauftrag, Zeit,
Aktivierung und lokale Freigabe. Der neutrale Zustand behält Fristen,
Abbruch und Retry. Der Ranglauf erhält nur den benötigten ID-Satz.
`MovieDiscoveryStoredResponse` übergibt ihn bei der lokalen Neuberechnung
an `MovieRecommendationPool` vor Auswahl und Limit. Ein Kartenclient
ohne vollständige Seite kann nur aus seinem vorhandenen Vorrat filtern.
Neue Requests, gemeinsame Cachewerte oder Änderungen an der Formel
entstehen dabei nicht.

Bei rein lokaler Änderung derselben Quelle bleibt die Publikation
stabil. Ein offenes Suchdetail eines anderen Films bleibt gültig, auch
wenn seine Karte aus den ersten zwölf rückt. Alte Kartenmenüs verlieren
über `feedbackRevision` ihre Berechtigung. Der bisherige Scrollanker
bleibt, soweit er noch vorkommt. Sonst übernimmt der nächste verfügbare
Platz. Beide Filmansichten bilden `MovieDetailRecommendationFeed` direkt
aus dem bestehenden Metadatenkoordinator. Filmreihen bekommen weiterhin
die Karte ohne Ausblendaktion.

### Bedienung, Wiederholung und Zugriff

Jeder Host hält eigene `MovieFeedbackActions`. Er prüft die Aktion beim
Antippen und nach vorangegangenen Schreibaufträgen nochmals. Die
Rücknahme verwendet die bestätigte Änderung samt ursprünglichem Profil
und Herkunft. Die Suchansicht prüft die Generation der Perspektive und
der Abwechslung. Die Details prüfen Host, Film, Ladeauftrag und Quelle.
`MovieFeedbackStatusView` sitzt unter dem Suchkopf beziehungsweise am
unteren Rand des Details, jeweils außerhalb der optionalen Karten.
Ein lokaler Schreibfehler kann nur im zugehörigen Kontext wiederholt
werden. Ein allgemeines Neuladen liest die Datei und führt keine fremde
Schreibaktion aus.

`SettingsDestination.hiddenRecommendations` nutzt den vorhandenen Pfad
des Einstellungstabs und den Stack von `SettingsSheetView`. Die Liste
bindet jede Zeile an die bestätigte Änderung und die jüngste Publikation.
Live- und Test-Shell behalten ihre PR07-Injektion. Die separaten
Bewertungs- und Sichtungsdatum-Fixtures reichen einen Besitzer mit ihren
isolierten Ressourcen an die echten Detailansichten.

[Abnahme und Testzuordnung](PR_NOTES/TMC_EMPFEHLUNGEN_PR08.md)

## Empfehlungen 07/11 · Lokale Ausblendungen und Gruppenende

`FilmfreaksLiveAppEnvironment` hält einen `MovieFeedbackLifecycle` mit
dem vorhandenen Movie-, User- und Gruppenstore. `FilmfreaksLiveAppRoot`
reicht dessen `MovieFeedbackStore` an alle Fenster. Die isolierte
`AppShellUITestFixture` nutzt die zugehörigen `DataSafetyResources`,
auch im Messaufbau. In der Fixture führt der Weg von
`AppShellUITestFixtureRoot` über `AppShellUITestStage` bis zum montierten
Shell-Host. Es gibt keine neue Domaininstanz oder Refreshkaskade.

### Zugriff und Speicher

`MovieFeedbackContext` enthält nur im Speicher die Movie- und
User-Aktivierungen sowie eine eigene Profilgeneration. Der
`MovieSearchProfileGuard` entzieht die vorherige Berechtigung synchron.
Der neue Kontext entsteht nach der Store-Veröffentlichung. Ein Fenster
gibt den beim Auslösen erfassten Kontext an jede Operation weiter.
`MovieFeedbackState` liefert Lesestand, Phase, Fehler und Revision zusammen.
Die Abfolge im Besitzer umfasst auch die Veröffentlichung. Eine serielle
DispatchQueue in `MovieFeedbackDisk` schließt für alle Besitzer Neulesen,
Mutation, atomaren Ersatz, Kontrolllesen und Gruppenbereinigung gegeneinander
aus. Die kurze Sperre in `MovieFeedbackLease` schützt ausschließlich den
Gültigkeitswert. Kein Dateizugriff blockiert dafür den MainActor.

`MovieFeedbackArchive` trennt Nutzdaten, Kontrollbereich und die
historische Ablage in `groups`. `MovieFeedbackFiles` nutzt den
injizierbaren `PersistenceFileAccess`, vollständigen Dateischutz und
Backup-Ausschluss. `MovieFeedbackProtection` spiegelt die Verfügbarkeit
geschützter Daten ohne UIKit-Aufruf auf der Dateiqueue.

### Ende der Gruppenberechtigung

Beide Cloud-Aktionen teilen `CloudKitGroupStore.performGroupRemoval`.
Vor der Zonenänderung muss eine Sperre dauerhaft bestätigt sein. Ein
Fehler der angeforderten Zonenänderung gibt die Reservierung wieder frei.
Die vorhandenen Empfänger für Startauswahl und Erinnerungen behalten ihre
Ticketprüfung. Ein bereits bestätigtes Ende bleibt auch bei späterer
Entwertung der Veröffentlichung gesperrt.

Der zweite Übergang in `GroupSettingsView.executeGroupAction` gibt die
lokale Bereinigung frei. Eine Unterbrechung davor lässt die Dateien
unangetastet. Nur bereits freigegebene Arbeit wird beim nächsten Start
automatisch fortgesetzt. `MovieFeedbackCleanupStatus` ermöglicht die
gezielte Wiederholung. Ein verbliebener Sperrvermerk verhindert, dass
eine alte Queue einen gelöschten Bestand wiederherstellt.

[Vertrag und Zustände](Contracts/MOVIE_RECOMMENDATIONS_CONTRACT.md) ·
[Nachweis PR07](PR_NOTES/TMC_EMPFEHLUNGEN_PR07.md)

## Empfehlungen 06/11 · Zwei Perspektiven im selben Suchfenster

### Lebensdauer und Identität

`AppShellDiscoverView` und `MovieSearchSheetView` verwenden weiterhin
`MovieSearchCollection` mit den vorhandenen Stores. Die Berechtigung
für eine konkrete Aktion bleibt an die Collection gebunden.
`MovieSearchProfileGuard` beobachtet dazu die ausgewählte UUID zusammen
mit ihrer Eindeutigkeit in der gerade publizierten Mitgliederliste.
Wechsel der UUID, Entzug oder Wiederherstellung ihrer Eindeutigkeit und
die Gruppenaktivierungen ändern das Recht synchron im Veröffentlichungsschritt.
Eine bloße Umbenennung lässt die Profilwahl bestehen. Die Mitgliedergeneration
des Readers sorgt trotzdem für die erneute Auflösung alter Namen.

`MovieSearchPerspectiveState` gehört genau einem `MovieSearchViewModel`.
Sein eigener Wächter beobachtet das Storepaar auch nach Freigabe der
modalen Collection. Beim erneuten Binden desselben Paars bleibt seine
Aktivierung bestehen. Die nächste Collection erhält neue Aktionsrechte.
Ein schneller Profilrundlauf kann eine frühere Freigabe weder im offenen
noch im geschlossenen Blatt wiederherstellen. Kein weiterer Store, kein
zweites Nutzerprofil, keine Änderung der ausgewählten Person.

### Lesen, Teilen und Veröffentlichen

1. `MovieSearchDiscoveryBinding.latest` wartet auf die abgeschlossene
   Publikation. Der lokale Schlüssel enthält die bisherigen Film- und
   Mitgliedergenerationen, Schreibkontext, Scope, Einstellungen sowie
   Profilaktivierung und Perspektive mit Generation. Die freigegebene
   Auswahl wird vor dem Hintergrundauftrag geprüft.
2. Der Auftrag ermittelt über `MovieTasteSource.personalRecommendations`
   nur bei ausdrücklicher persönlicher Wahl die persönliche Eingabe und
   den Plan. Die Clubvariante behält den bisherigen Builder. `nil` beim
   Aufbau des Requests wählt diesen Builder, ein explizit leerer Plan
   bleibt leer. `MovieSearchDiscoveryInput`, Cache und Transport verwenden
   den im Request gewählten Plan. Der öffentliche Schlüssel kennt nur IDs.
3. Beim Wechsel entfallen vorbereiteter Lesestand, persönliche Wertung,
   Gründe, lokale Quelltitel und der bisherige sichtbare Reiheneintrag.
   Der letzte Filterschlüssel hält die übrigen Reihen verfügbar. Der
   private neutrale Vorrat und laufende öffentliche Arbeit bleiben bis
   zum Planvergleich wiederverwendbar. Andere Ausgangs-IDs beenden nur
   die dazugehörige Subscription. Eine nicht freigegebene persönliche
   Auswahl löst auch bei Retry keine Empfehlungsabfrage aus.
4. Vor Transportbeginn und bei einem Ereignis wird die aktuell passende
   öffentliche Anfrage geprüft. Die lokale Wertung verwendet ausschließlich
   den freigegebenen Lesestand und den vollständigen ungefilterten Vorrat.
   `MovieSearchClubProjection` erhält seine bisherigen Prüfungen für
   Versuch, Auftrag, Sichtbarkeit, Zeit und Aktivierung. Eine verspätete
   Wertung einer alten Wahl kann keine aktuelle Publikation ersetzen.
5. Die Aktionskennung wechselt auch bei jeder Änderung der Abwechslung.
   Eine alte Karte bleibt nach der Rückkehr zur selben ID gesperrt.
   `MovieSearchDetailPresentation` prüft bei Karten der ersten Reihe
   zusätzlich die aktuelle Generation, Publikation, den Kontext und
   das noch vorhandene Ergebnis. Das gilt auch für verspätete Metadaten,
   Detailaktionen und den einmaligen Sprung zu „Mehr wie dieser Film“.
   Reguläre Suchdetails behalten ihre bisherige Gültigkeitsprüfung.

### Anzeige

`MovieSearchPerspectivePicker` wechselt die Sicht im bestehenden
`personalizedRecommendations`-Host. Dessen horizontaler Scrollbereich
bleibt auch während einer leeren oder ladenden Darstellung eingebunden.
Platzhalter schreiben keinen Anker. Der erste horizontale Anker wird
je Perspektive gehalten, während die übrigen Reihen eigene Einträge
behalten. Ein vorübergehend fehlendes Scrollziel beim Ausblenden einer
Folgereihe löscht ihren weiterhin gültigen Filmanker nicht.
Der vertikale Host und die Höhenbehandlung aus FIX02 bleiben
bestehen. Der Wechsel löst weder einen Tabwechsel noch einen Neuaufbau
der gesamten Suche aus. Die leere persönliche Ansicht enthält einen
Grund und eine Rückkehrmöglichkeit, aber keine Clubkarten.

[Vertrag](Contracts/MOVIE_RECOMMENDATIONS_CONTRACT.md) ·
[Testzuordnung und offene Prüfungen](PR_NOTES/TMC_EMPFEHLUNGEN_PR06.md)

## Empfehlungen 05/11 · FIX02 · Höhe der führenden Clubreihe

`MovieSearchIdleContentView` belässt die vertikale Scrollposition am
vorhandenen Fenster-Binding. Bei einer Bedienungshilfengröße und
`personalizedRecommendations` an erster Stelle gehören Überschrift
und diese Reihe unmittelbar zum äußeren `VStack`. Die hohe Karte bleibt
auch dann vermessen, wenn eine Folgereihe erscheint. Der `LazyVStack`
beginnt dann mit dem zweiten Eintrag und entfällt bei leerem Rest.
In allen anderen Fällen enthält er wie bisher Überschrift und alle Reihen.
Der Abstand der Reihen bleibt 18 Punkte, zum Verlauf bleiben es 16.

Die gemeinsame Funktion `discoveryShelf` reicht dieselben Aktionen,
die reihenspezifische horizontale Position und den bisherigen Clubkontext
weiter. Reihen-ID und Film-IDs bleiben an den vorhandenen Views.
Es gibt keinen zweiten Scrollhost, kein programmgesteuertes Nachführen
und keine Messwerte im Suchmodell. Die erste Clubreihe bleibt bei
Bedienungshilfenschrift auch außerhalb des Ausschnitts eingebunden.

## Empfehlungen 05/11 · FIX01 · Gültigkeit des Suchdetails

`MovieSearchView` hält `MovieSearchDetailPresentation` als `StateObject`.
Das Sheet bindet direkt an dessen `destination`. Öffnen, systemseitiges
Schließen und `resetPresentations` verwenden dieselbe Instanz. Der
Detailhost erhält eine schwache Rückfrage mit der ID dieser Öffnung.
Sie liest den Wert unmittelbar am Besitzer. Die Gruppen- und Profilprüfung
von `MovieSearchCollection` bleibt zusätzlich erforderlich. Derselbe Film
erhält bei erneutem Öffnen eine neue ID. Ein noch offenes Ziel blockiert
eine zweite Öffnung bereits vor der Erzeugung eines Coordinators.

`AppShellUITestSearch` erzeugt auch für gewöhnliche Suchergebnisse einen
lokalen Coordinator. Der bisherige Detaildienst des Clubtests bleibt separat.
Beide nutzen im Simulator ausschließlich lokale Daten.

`UserStoreNotificationIdentity` kapselt den bestehenden Lese- und
Schreibweg zum Benachrichtigungsprofil. Standardmäßig verwendet
`DefaultsNotificationIdentity` den bisherigen `CurrentUserIdentityStore`
mit denselben Defaults. Nur `CompletionWorkflowFixture` injiziert einen
eigenen Speicher für alle ihre UserStores einschließlich Neustarts.
`SelectedUserSelectionStore` und seine gruppenbezogenen Revisionen bleiben
unverändert. Kein Eingriff in die Fehlererkennung des Teststarters.

## Empfehlungen 05/11 · Von der Clubreihe zum Suchdetail

1. Im bisherigen lokalen Auftrag berechnet `MovieRecommendationRanker.clubChoices`
   die Kandidatenwerte einmal. Die Platzvergabe läuft mit den beiden bestehenden
   PR03-Regeln. Der Standard bleibt in `discoveryStates`. Nur eine abweichende
   ID-Folge belegt zusätzlich `MovieDiscoveryExploration`. Der öffentliche
   Transport und das Dateiformat kennen beide lokalen Auswahlen nicht.
2. `MovieSearchViewModel.discoveryRows` projiziert den flüchtigen `clubMode`
   auf den gültigen Stand. Ergebnisse, Ursprünge und Belege wechseln gemeinsam.
   Fristen, Teilergebnis, Fehler, Retry und die übrigen Reihen bleiben erhalten.
   Ein Moduswechsel ändert keinen Eingabeschlüssel und startet keine Arbeit im Loader.
3. `MovieSearchDiscoveryItem` bindet die Darstellung an die konkrete Reihe.
   `MovieSearchClubCards` führt Auftragskennung, lokalen Plan und Modus.
   `MovieSearchClubExplanation` gleicht die Quellen mit dem Plan ab.
   Die Karte trennt Begründung und TMDb-Metadaten. Vor einer Aktion prüft
   `acceptsCard` den aktuellen Kontext, die sichtbare Reihe, die Darstellung
   und die Sammlung. Anschließend gelten die vorhandenen Schreibprüfungen.
4. `MovieSearchDetailDestination` trägt den Einstieg und bei Bedarf den
   injizierten Coordinator in das vorhandene Sheet. Der Besitzer prüft die
   Zielidentität auch bei unveränderter Gruppe. `SearchResultRecommendationFocus`
   trennt Ladeabschluss und einmaligen Sprung. Der Coordinator meldet die
   bestehende Hintergrundaktualisierung mit ihrer Auftrags-ID. Bei bloßen
   Detaildaten wartet der leere Abschnitt auf deren Ende. Eine alte Antwort
   darf die Kennung einer neueren Aktualisierung nicht löschen.
5. Erst die montierte Zielansicht verbraucht den Scrollauftrag. Manuelle
   Bewegung, weitere Navigation und Schließen entwerten ihn. Die Transaktion
   respektiert reduzierte Bewegung. Der normale Detailweg, Filmreihen und der
   andere Detailhost erhalten keinen Auftrag.

Das isolierte DEBUG-Szenario `-shell-ui-recommendations` setzt an denselben
Grenzen an. Der echte Discovery-Dienst erhält lokale Seiten und ein eigenes
Cacheverzeichnis. Eine Factory liefert pro Öffnung einen eigenen Detaildienst.
Die injizierte Uhr und die lokale QuickAdd-Queue erreichen den gemeinsamen
MovieStore. Wiederholte Starts derselben Sitzung beachten auch einen absichtlich
geleerten Stand. Tests und offene Geräteprüfungen stehen in den
[PR05-Notizen](PR_NOTES/TMC_EMPFEHLUNGEN_PR05.md).

## Empfehlungen 04/11 · Ein Clubranking pro Suchfenster

`AppShellDiscoverView` und `MovieSearchSheetView` übergeben bereits
dieselben Domain-Stores an `MovieSearchCollection`. Die Initialisierung
in `MovieSearchCollection+Actions` verbindet nun auch den
`MovieSearchDiscoveryReader` mit beiden Stores. Der vorhandene
`MovieSearchProfileGuard` schützt weiterhin die Aktion des ausgewählten
Mitglieds. Für die Clubauswertung zählt die gesamte aktuelle Mitgliederliste.

### Lesen und Entwerten

1. Die Combine-Abos wechseln bei der Veröffentlichung der beobachteten
   Werte synchron die Film- oder Mitgliedergeneration. Sie lesen im
   `willSet` keine alten Arrays zurück. Ein zusammengefasster Auftrag auf
   dem MainActor meldet den abgeschlossenen Schreibvorgang. Ein schon
   eingetroffenes Ereignis kann auf diesen Lesezeitpunkt warten.
2. `MovieSearchDiscoveryBinding` referenziert die Collection schwach.
   `latest(for:)` bindet ein unveränderliches Lesepaket an den vollständigen
   Schreibkontext, beide Generationen, die Benutzeraktivierung und die
   wirksamen Einstellungen. Ein laufender Aufbau pro Schlüssel wird
   wiederverwendet. Der Aufbau von Filtern und Quellenplan läuft außerhalb
   des MainActor. Die Prüfung zur Anzeige braucht keine Arrayvergleiche
   und keine erneute Auflösung der Bewertungen.
3. `bindDiscovery`, `loadBoundDiscoveryIfNeeded` und `synchronizeLiveRead`
   verwenden dieselbe Quelle. Das Modell veröffentlicht auch den Wechsel
   des geprüften Lesestands, wenn die Reihen selbst noch frisch sind.
   `prepareDiscovery` unterscheidet veränderte Filter von einem Wechsel
   der geplanten IDs. Eine laufende unabhängige Reihe darf bei gleichem
   Filter auch nach dem Planwechsel fertig werden.

### Verbraucher und Lebensdauer

Die gemeinsame Abfrage besitzt nur den öffentlichen Transport. Der Loader
gibt seinen Platz vor der abschließenden Projektion für die Abonnenten frei.
`MovieDiscoveryStoredResponse` erzeugt die neutrale, bereits auf
Zulässigkeit geprüfte Vorschau außerhalb des Loader-Actors. Nur die
Clubreihe nutzt dabei `MovieRecommendationPool` einschließlich der
Titelvarianten. Die anderen Reihen behalten `MovieDiscoveryResultFilter`.
Cache, Netzwerk, Teillieferung und Ersatzantwort verwenden denselben Pfad.

`MovieSearchClubProjection` hält für dieses Fenster einen privaten
`MovieDiscoveryShelfState`. Dessen Phasen, Fehler und Fristen bestimmen
Abruf und Retry. Ein getrennter Auftrag berechnet aus dem vollständigen
Bestand die gemeinsame Kartenfolge mit den Belegen. Das Modell übernimmt
den Wert erst nach der letzten Gültigkeitsprüfung in `discoveryStates`.
Bei gleichem Schlüssel darf während des Austauschs der bisherige
gerankte Wert höchstens bis zu seiner eigenen Frist sichtbar bleiben.

Der Reihentoken kontrolliert den Stream. Für die Zeit nach Streamende
bleibt die Kennung dieses Versuchs zusätzlich beim Auftrag. Eine eigene
Auftragskennung schützt gegen überholte Neuberechnungen. Bei gemeinsam
erwarteten Streams darf nur der aktuelle Aufrufer den Stream abbrechen.
Suspend entwertet die Epoche und unterbricht laufende Arbeit. Bei Rückkehr
genügt für einen abgeschlossenen frischen Bestand die lokale Projektion.
Erzwungene, unterbrochene Aktualisierungen folgen dem bisherigen Reducer.
Die [fachlichen Grenzen](Contracts/MOVIE_RECOMMENDATIONS_CONTRACT.md)
gelten auch für die spätere Anzeige von Gründen.

## Empfehlungen 03/11 · Rangfolge und Auswahl im Verbraucher

`MovieDiscoveryRecommendationPages` sichert vor dem Entfernen doppelter
Treffer abweichende öffentliche Titel mit Datum. `MovieDiscoveryResponse`
liest und schreibt diese als optionale `titleVariants`. Die Aufbereitung
verwendet denselben Schlüssel wie `MovieSearchMapper.key(for:)`.
Abweichende Titel dürfen eine bekannte ID ausschließen. Sie begründen
keinen persönlichen Bezug. Loader, gemeinsame Aufträge, Cachefristen,
Anfrageplan und öffentlicher Schlüssel bleiben unverändert.

Der produktive Weg durch `MovieDiscoveryStoredResponse.value(for:)`
verwendet weiterhin `MovieDiscoveryResultFilter`. Daneben steht im
Ereignis der ungekürzte Bestand für die Berechnung je Verbraucher bereit.
Die Tests betreten diesen zweiten Weg mit echten PR01- und PR02-Werten.

1. `MovieRecommendationPool` prüft die Herkunft erneut gegen den Plan.
   `MovieDiscoveryMembershipIndex` erfasst Bestands-IDs und Schlüssel in
   Mengen. `MovieRecommendationSeeds` löst geplante IDs unabhängig davon
   auf eindeutige lokale UUIDs auf. Der Pool behält nur die zulässigen
   Kandidaten, die aufgelösten Quellinformationen und das Limit. Die
   Eingabemenge ausgeblendeter IDs wird nicht gespeichert.
2. `MovieRecommendationRanker(taste:mode:)` arbeitet synchron mit
   unveränderlichen Werten ohne Actorbindung. `external(_:)` ermittelt
   die Stärke einmal pro Quelle. `MovieRecommendationFormula` verwendet
   `MovieTasteResult.match` mit den Merkmalen des Kandidaten.
   `MovieRecommendationDiversity` vergibt nur die benötigten Plätze im
   validierten Pool von höchstens 80 Rohplätzen. Sie führt Häufigkeiten
   für Quellen und Genres. Die Zahl der betrachteten Kandidaten je Platz
   ist höchstens die Größe des Pools. Ein ungesicherter Bestand bleibt
   ohne Rang und durchläuft keine Auswahl nach Vielfalt.
3. `local(_:)` nimmt `MovieLocalCandidate` aus der späteren lokalen
   Auswahl entgegen. Es gibt je eindeutiger Film-UUID einen indizierten
   Abgleich der eigenen Merkmale vor dem stabilen Sortieren. Beim
   Sortiervergleich werden nur Zahlen gelesen. Kein Paarvergleich von
   Merkmalslisten und keine Kürzung der Bibliothek.
4. `MovieRankedDiscovery` und `MovieRankedLocal` liefern lokale
   `MovieRecommendationReason`-Werte. Es gibt keine neue Persistenz,
   keinen Modellbeobachter und keine Rückgabe von Mitgliedsurteilen
   an öffentliche Transport-, Cache- oder Protokollwege.

Beim produktiven Anschluss in PR04 muss der Verbraucher vor Übernahme
den gültigen Stand von Gruppe, Aktivierungen, Zielgruppe, Profil,
Sammlung, Plan, Fristen und Fensterauftrag bestätigen. Der Rechner kann
einen expliziten Gruppenkonflikt erkennen. Eine zwischenzeitliche
Neukonfiguration derselben Gruppe kann nur der Besitzer erkennen.
UI-Aktionen, Lokalisierung, Entwürfe, Journal, Refresh und Synchronisierung
bleiben in ihren bisherigen Zuständigkeiten.

## Empfehlungen 02/11 · PR02-FIX15 · Scrollen bei maximaler Schrift

Im Gesamtlauf wechselte die Scrollrichtung bei gleichbleibender
Zuglänge unmittelbar nach jedem Überschießen. Die zwei betroffenen
Testmethoden verwenden jetzt `AppShellUITestCase.revealInViewport`.
Dieser Helfer misst Fenster, Scrollfläche, Navigationsleiste, Kontext
und Tableiste vor jedem Zug. `ShellViewportGesture` verkürzt den Zug
bei Richtungswechsel. Erfolg verlangt ein bedienbares Ziel mit
Mittelpunkt im freien Ausschnitt. Die letzte Geste wird noch ausgewertet.

- Die Diagnose-Liste in `SettingsSyncDetailsView` hat keine eigene Kennung.
  `AppShellSettingsRefinementUITests` übergibt das Fenster als Grenze.
  Gruppen-ID und Retry-Taste können bei noch fehlender Zielzeile die
  Scrollrichtung anzeigen. Beide bleiben unbetätigt.
- `MovieNightAdaptiveUITests` verwendet dieselbe Kalender-Fixture wie
  der bestehende Querformattest. Das kompakte Testpanel bleibt über der
  echten Shell. `AppShellUITestPlanningData` und der lokale
  Completion-Koordinator beziehen den Ausgangszeitpunkt von
  `AppShellUITestClubData.now`. Die Agenda bleibt bei großer Schrift im
  schmalen Rahmen. Die Bereichswahl begrenzt die freie Fläche zusätzlich.
- Für den Rückweg zur Datumsauswahl darf die erste Suche ohne
  messbares Ziel nach oben führen. Sobald ein Rahmen messbar ist,
  bestimmt seine Lage die Richtung. Der neue Parameter
  `initiallyForward` hat für bisherige Aufrufer den Standardwert `true`.
  Der allgemein verwendete Helfer `revealByScrolling` und die
  Gestenberechnung selbst bleiben unverändert.

## Empfehlungen 02/11 · PR02-FIX14 · Tabwechsel im iPad-Test

`AppShellView.shellTabs` verwendet weiterhin `.sidebarAdaptable`.
Die Bindung `tabSelection` führt unverändert über den Bewertungsübergang
und den Fensterzustand. Die Testanzeige `shell.fixture.selectedTab` liest
den tatsächlichen Wert aus `AppShellUITestStatusView`.

Nur `AppShellSettingsAdaptiveUITests` überschreibt `selectTab`. Dadurch
verwenden auch die geerbten Aufrufe in `openDirectSettings` und
`leaveSettings` denselben Weg. Bei bedienbarer Tableiste gilt die Taste
innerhalb der Leiste. Sonst sucht der Test die Zelle mit dem Titel des
Ziels. Fehlt eine bedienbare Zelle, öffnet er einmal die Seitenleiste
und ermittelt die Zelle erneut. Eine freie Suche nach einer Taste mit
dem Zieltitel entfällt. Der Test prüft Existenz und Bedienbarkeit,
tippt das Ziel einmal an und prüft dann die Auswahl der Shell.

Die Prüfung mit maximaler Schrift liest vor jeder Runde den Wert von
`shell.fixture.width`. `window` steht für die verfügbare Breite und
`540` für die per Fixture gesetzte Obergrenze des Shell-Rahmens.
Der Test verändert weder den ausgewählten Tab per Fixture noch die
Systemsprache. `AppShellUITestCase` und seine übrigen Unterklassen
behalten ihren bisherigen Auswahlweg.

## Empfehlungen 02/11 · PR02-FIX13 · Sichtbare Ziele der UI-Tests

- `MovieLibraryNavigationUITestCase` prüft weiterhin die Existenz von
  `content.movies.scroll`. Das erste beliebige Element mit dieser
  Kennung hatte auf FIX12 keinen eigenen Trefferpunkt. Wie beim
  bestehenden Messweg sucht der Test einen Scrollbereich, der den
  erwarteten Film enthält. Die Filmtaste muss aktiviert und bedienbar
  sein. Dieselbe Kennung dient zum Öffnen und zur Zuordnung nach dem
  Zurückkehren. Die Messwerkzeuge bleiben unverändert.
- `MovieLibraryPull` berechnet die Koordinaten im Fenster. Die Geste
  beginnt in der sichtbaren Schnittfläche von Film und Liste und bleibt
  in derselben Spalte. Die Endposition richtet sich nach dem freien
  Listenbereich unter dem Kopf und vor Suche, Tastatur und Tableiste.
  Es gibt pro Aktualisierung eine echte Geste. Der Test lässt den
  gemeinsamen Refresh weiter über die lokale Fixture warten und prüft
  Lesevorgang, Freigabe und Abschlusszähler.
- `ClubScrollViewport` erlaubt auch in der Entwurfsliste Schwung bei
  einem gemessenen Abstand über vier sichtbare Höhen. Nach einem Sprung
  um mehr als eine Höhe in Gegenrichtung wechseln die restlichen Züge
  für dieses Ziel ins Innere der Liste. Nicht sichtbare, noch nicht
  erzeugte Ziele werden ohne Schwung gesucht. Die Editor- und
  Abschlussformularregeln bleiben erhalten.

## Empfehlungen 02/11 · PR02-FIX12 · Filmziel der Sammlung

Die bevorzugte Spalte und die Auswahl allein reichten im bereits
geöffneten Filme-Tab auf FIX11 nicht aus. Dieser Abschnitt ersetzt die
dort beschriebene Übergabe des Films als Inhalt der Standarddetailspalte.

- `AppMoviesSplitView` registriert `navigationDestination(item:)`
  einmal an der Sammlung außerhalb der lazy aufgebauten Zeilen und
  Raster. Die Standarddetailspalte enthält nur den Platzhalter.
  `MovieLibraryDetailDestination` existiert an einer Stelle und löst den
  Film weiterhin aus dem aktuellen Store. Die Detail-ID bleibt die
  `AppMovieSelection`. Das Layout bestimmt den Besitzer von Kontextleiste
  und Toolbar. Das Fenster behält denselben Split und dieselbe Sammlung.
- `AppShellState.movieSplitDestinationBinding` leitet das Ziel aus
  Aktivierung, Navigationsrevision, Auswahl und Darstellung ab. Die
  breite Darstellung kann einen in der Sammlung behaltenen Film zeigen.
  In der kompakten Darstellung fordert nur die Detailspalte ein Ziel an.
  Ein Rückweg des Systems darf die Sammlung zeigen und die Film-ID
  behalten. Die Zuweisung eines fremden Ziels startet keine Navigation.
- Die Bindungen für Spalte und Ziel verwenden für Rückmeldungen dieselbe
  Prüfung auf aktiven Filme-Tab, Kontext und Revision. Der ausdrückliche
  Zurückweg läuft weiterhin über den Bewertungscheckpoint. Veraltete
  Rückmeldungen nach einem erneuten Öffnen derselben ID oder einer
  Gruppenreaktivierung werden verworfen. Es gibt keinen zweiten Pfad,
  keinen zeitversetzten Navigationsversuch und keine neue Domainabfrage.
- Die alternative Geste in `ClubScrollViewport` gilt ausschließlich
  für die isolierte Editorprüfung. Bei großem Abstand zum Ziel darf ein
  kurzer Zug auf der Gegenseite eine festgefahrene Folge auflösen.
  Nach Bewegung beginnt die Messung erneut auf der linken Seite.
  Bedienbarkeit, Textvergleich und die drei anderen Scrollbereiche
  behalten ihre bisherigen Regeln.

## Empfehlungen 02/11 · PR02-FIX11 · Sichtbares Detail und geschütztes Formular

- `AppMoviesSplitView` verwendet den permanenten nativen Split auch als
  Navigationshost der Detailspalte. Der zusätzliche Stack in dieser Spalte
  entfällt. Kompakt folgen Spaltensichtbarkeit und bevorzugte Spalte im
  selben View-Aufbau dem geprüften Fensterzustand. Breit bleibt die
  Sichtbarkeit der Spalten separat bedienbar. Eine native Rückmeldung kann
  die Sammlung zeigen und die Filmauswahl erhalten. Die explizite Rückkehr
  prüft weiterhin Aktivierung, Auswahl, Revision und Bewertungsübergabe.
  Der Reader im Bewertungsblatt behält seine eigene Navigation.
- `MovieNightCompletionFormModel` entscheidet bei Änderungen, laufendem
  Speichern und fortzusetzenden Aufträgen über den Schließschutz. Das
  Formular meldet Änderungen der geschützten Formular-ID. Die modale
  `MovieNightDetailSheet` schützt ihr sichtbares Formular und berücksichtigt
  weiterhin persönliche Präsentationen. Das eingebettete Clubdetail
  übernimmt keinen fremden Sheet-Delegate. Die Rückfrage gehört zum
  Formular. Beim Speichern ist auch die Verwerfen-Aktion gesperrt.
- `MovieNightDismissalGuard` sucht in der Elternkette den tatsächlich
  präsentierten Controller. Er gleicht die Zuordnung nach dem SwiftUI-Update
  einmal ab, verwirft den Callback beim Abbau und gibt den vorherigen
  Delegate nur bei unveränderter eigener Zuständigkeit zurück. Bearbeitung,
  Terminplanung und Abstimmungen verwenden denselben Helfer.
- Nur im Debug-Szenario mit angehaltener Entwurfsbereinigung bietet der
  Editor die beiden Übergaben und die Freigabe ohne Schreibfehlerschalter
  an. Serielle Dateiarbeit, erneutes Lesen und Fehlerbehandlung bleiben
  aktiv. Der UI-Test prüft die Eingabe vor und nach der Ergänzung.
  Die Diagnose der Scrollziele enthält Maße und Bedienbarkeit.

## Empfehlungen 02/11 · PR02-FIX10 · Navigation bei gleichzeitigen Änderungen

- `AppMoviesSplitView` liest die bevorzugte kompakte Spalte im View-Body.
  `movieSplitColumnBinding` hält diesen Wert pro Darstellung fest. So sehen
  der vorige und der nächste Renderdurchlauf ihre jeweiligen Spaltenwerte.
  Rückmeldungen des Systems verwenden weiterhin den Setter mit Kontext
  und Navigationsrevision. Filmauswahl, expliziter Zurückweg, Split,
  Detailhost und Toolbar bleiben an ihren bisherigen Stellen.
- `AppShellView.awaitUserPull` weist bereits abgebrochene oder veraltete
  Gesten ab. Nach Annahme wartet die Shell auf genau einen Aufruf derselben
  Refresh-Closure, auch wenn SwiftUI das Steuerelement inzwischen abbricht.
  Die Aktivierung wird vor dem Start und nach Rückgabe geprüft. Der bestehende
  Koordinator entscheidet weiterhin über Zusammenführung, Abbruch einzelner
  Wartender, Accountwechsel und Übernahme der Ergebnisse.
- Bei einem entfernten Film oder Termin setzt `AppShellState` zuerst den
  Pfad zur Aktivität. Erst die zugehörige Ansicht gibt die vorgemerkte
  Nachricht für das bestehende Fenster-Alert frei. Zustell-ID, Kontext,
  Club-Tab und Ziel müssen passen. Tabwechsel, Pfadverlust, neue Zustellung
  und Aktivierungswechsel entwerten alte Meldungen. Die exklusive Inbox
  und ihre Quittierung warten auf keine zweite Zustellung.
- `RatingDraftEditor` weckt wartende Navigationsvorgänge nach Abschluss
  der laufenden Abgabe oder beim Aktivierungswechsel. Ein einzelner
  abgebrochener Wartevorgang kann andere Wartende nicht freigeben.
  `MovieRatingFlowSession.checkpointForNavigation` sichert anschließend
  den aktuellen Entwurf. Nach dem Flush müssen Abgabe-ID und
  Entwurfsrevision weiterhin passen. Eine Texteingabe während der
  Bereinigung kann dieselbe Revision behalten, wenn nur ihre Basis
  auf die tatsächlich übernommene Bewertung wechselt.

Keine weiteren Stores, Timer, parallelen Refreshkaskaden oder Persistenzformate.
Die zusätzlichen Messungen für die Entwurfsdatei laufen nur in der isolierten
Debug-Fixture. Die Produktionsoberfläche bleibt frei von Teststeuerung.

## Empfehlungen 02/11 · FIX09 · Initialisierung der Shell-Testumgebung

`AppShellUITestFixture.init(performance:)` richtet zuerst die lokalen
Stores, die Discovery-Suche und alle Statistikmodelle ein. Erst nach
`statsPersonDetailsModel` darf die bei `holdCleanup` gespeicherte Closure
die Instanz schwach erfassen. Auch ein schwacher Verweis setzt eine
vollständig initialisierte Instanz voraus. Die Registrierung erfolgt
weiterhin vor Szenariovorbereitung, frühen Pushes und Entwurfsdaten.

`RatingDraftUITestDraftFileAccess` meldet die angehaltene Entfernung
außerhalb seines Locks. Der Rückruf setzt `draftWriteHeld` weiterhin
auf dem MainActor. Die Wartezeit und die separate Sperre für das
Schreiben eines Checkpoints bleiben unverändert.

## Empfehlungen 02/11 · FIX08 · Ziel und Lebensdauer der Bedienaktionen

`MovieRatingNavigationHandoffStatusView` kennzeichnet ausschließlich
den Hinweistext mit `shell.rating.navigationHeld`. Wiederholen und
Abbrechen bleiben getrennte Tasten des registrierten Editors.
`AppRatingHandoffCoordinator` und der bestehende Flush entscheiden
weiterhin über die Freigabe. Die isolierte Dateiablage meldet das
Erreichen der angehaltenen Entfernung nach dem Lösen ihres Locks
an die Testansicht. Die Sperrfrist bleibt bei 25 Sekunden.

Die drei Verwerfrückfragen verwenden `alert`. Die Formulare behalten
ihre Bindungen, ihre Schließregeln und den Schutz beim Herunterziehen.
`MovieNightDetailSheet` prüft den gemeinsamen Kontext vor jeder Aktion.
Eine angefangene Abschlussoperation sperrt die Planung. Zur Fortsetzung
müssen Ereignis, Gruppe, Mitglied und die beim erneuten Lesen angetroffene
Vorgangs-ID zusammenpassen. Der Abgleich greift auch, wenn zwischen
Kartenanzeige und Öffnen ein anderes Fenster eine Operation annimmt.

`MovieNightPresentationIdentity` entwertet die alte Sitzung weiterhin
beim ersten Profilwechsel. Nur die unmittelbare Abwahl erlaubt bei
unveränderten Aktivierungen einen neuen `MovieNightRatingRoute` für
den weiterhin vorhandenen Gesehen-Film. Die Auswahl erfolgt im bestehenden
Bewertungshost. Jeder weitere Profil-, Gruppen- oder Mitgliedschaftswechsel
verwirft diese Möglichkeit. Frühere Routen bleiben ungültig.

`ContentMainAreaView` hält die Löschanfrage über den wiederverwendeten
Zeilen. `ContentMovieDeleteRequest` bindet die gewählten IDs und die
Quellliste an den vollständigen Schreibkontext. Die Bestätigung prüft
ihn erneut. Die kompakte Zurückaktion verwendet weiterhin den aktuellen
Auswahlwert und den bestehenden Navigationsbesitzer. Sortierzustand und
Filmtitel der Statistikblätter haben eigene Bedienmerkmale.

Die neuen Scrollmessungen gelten nur für bestimmte Testwege. Nur die
angebotene DEBUG-Testleiste erhält dort eine eigene Schriftgröße.
Die Ansichten behalten die verlangte Systemschriftgröße. Weder der
Discovery-Transport noch Poster-, Detail- oder Cloud-Caches ändern sich.

## Empfehlungen 02/11 · FIX07 · Speicherort eines Bewertungsentwurfs

`RatingDraftKey` behält seine kanonische Gruppen-UUID. Der Gruppenstore
erzeugt neue Gruppen mit `UUID().uuidString`. Im Simulator konnte die
Prüfung der kleingeschriebenen Form negativ ausfallen, obwohl der
Sammlungsordner die Anlage unter dieser Schreibweise blockierte.
Der Annahme aus FIX06, das Dateisystem werde diese Unterscheidung beim
Anlegen allein treffen, fehlt damit die Grundlage.

`RatingDraftPathResolver` prüft auf der bestehenden seriellen Disk-Queue
gezielt die beiden vom Projekt gebildeten UUID-Pfade. Die Metadaten
kommen über `RatingDraftFileAccess`. Nur ein bestätigter fehlender Pfad
gilt als abwesend. Geräte- und Dateinummer können eine gemeinsame
Verzeichnisidentität belegen. Zwei physisch getrennte Ordner erfordern
eine Entscheidung je Film und Mitglied. Doppelte Entwurfsdateien führen
zu einem sichtbaren Konflikt. Die Entscheidungstabelle steht in
[RATING_CONTINUATION_CONTRACT](Contracts/RATING_CONTINUATION_CONTRACT.md).

Ein Katalogauftrag merkt sich die Verzeichnisauskunft pro Gruppe nur bis
zum Ende des Auftrags. Vor jeder Mutation wird erneut aufgelöst. Die
Validierung des vorhandenen Inhalts und die Mutation verwenden dieselbe
URL. Zwischen Laden und Schreiben darf der Sammlungsordner entstehen.
`GroupScopedStorage` bildet die URLs weiterhin ohne I/O. Die Anlage
fehlender Komponenten aus FIX06, die atomare Speicherung, der gemeinsame
isolierte Testordner und der Prüfzugriff nach dem Schreiben bleiben bestehen.

## Empfehlungen 02/11 · FIX06 · Gruppenordner und Tastaturfläche

`AtomicRatingDraftFileAccess` läuft weiterhin auf der seriellen Queue
von `RatingDraftDiskStorage`. Erst ein Schreibauftrag sucht vom Zielordner
aufwärts das nächste vorhandene Verzeichnis. Fehlende Komponenten werden
von oben nach unten einzeln angelegt. Bei zeitgleicher Anlage durch einen
anderen Store gilt „bereits vorhanden“ nur nach erneuter Bestätigung eines
Verzeichnisses als Erfolg. Blockierende Dateien bleiben erhalten. Der
bestehende Store meldet den Fehler und hält den Entwurf zur Wiederholung vor.

Es gibt keine Ordnerinventur und keine Änderung an der kanonischen
Schlüsselbildung. Das Dateisystem entscheidet, ob die Schreibweisen
der UUID denselben Ordner bezeichnen. Die Filmdatei bleibt am bisherigen
Ort. Das Lesen erzeugt keine Verzeichnisse. Schema, atomarer Austausch,
Generationen, Vergleich der Revision vor dem Löschen und Journal bleiben
unverändert. Der isolierte Wiederholungsfall in `AppShellUITestFixture`
verwendet wieder die gemeinsame Testwurzel und prüft den gelesenen Inhalt
nach dem Schreiben. Der separate Unterordner aus FIX04 entfällt dort.

Nur der NavigationStack von „Entdecken“ ignoriert als ganzer Host die
untere Tastaturfläche. Innerhalb des bestehenden Kontext-Inset nimmt die
gesamte Suchansicht die angebotene Höhe an und bleibt oben ausgerichtet.
Das schließt die angeheftete Suchzeile ein. Die Ergebnisse behalten ihre
Tastaturreserve. Die übrigen Stacks, die obere Safe Area, Fenster- und
Tab-Identitäten sowie der Abstandstest bleiben unverändert.

## Empfehlungen 02/11 · FIX05 · Bedienung von Suche und Gruppen

Der Entdecken-Stack nimmt den unteren Tastaturbereich jetzt auch um
den Kontextkopf herum von der automatischen Höhenanpassung aus. Die
Navigationsleiste und der obere Safe-Area-Inset bleiben zuständig für
die Position des Kopfes. Der Inhalt unter der angehefteten Suchzeile
darf auf null Höhe schrumpfen. Die leere Ergebnisansicht kann scrollen
und reserviert die gemeldete Tastaturhöhe im Inhalt. Vorhandene Ergebnis-
und Discovery-Listen behalten ihre Scrollziele und Ladeaufträge.

`MovieMetadataCastSectionView` hält nur den lokalen Aufklappzustand.
Der Schalter besitzt den bisherigen Identifier und meldet seinen Zustand.
Das adaptive Raster ist ein Geschwisterelement. Jeder Personenbutton
übergibt weiterhin ID, Name und Rolle an das Ziel des aktuellen Hosts.
Andere Detailabschnitte behalten ihre bisherige Disclosure-Komponente.

`GroupSettingsView` behält einen Scrollbereich mit drei festen
Abschnitten. Die Gruppenkarten im mittleren Abschnitt waren bereits
in einem gewöhnlichen VStack. Auch die äußere Anordnung hat jetzt
konkrete Abschnittshöhen. Die Kopfkarte und das Erstellungsfeld bleiben
beim Scrollen montiert. Der zusätzliche Anfangsaufwand beschränkt sich
auf die bisher aufgeschobenen Abschnitte. Refresh, Berechtigungsprüfung,
Scope-Auswertung und das Modell der aktiven Gruppe bleiben unverändert.

## Empfehlungen 02/11 · FIX04 · Formular und Entwurfsprüfung

Die Scrollfläche von `MovieNightEditFormView` hat 16 Punkte horizontalen
Abstand zum Inhalt. Nur auf der Route `.edit` legt `MovieNightFormGesture`
die Geste in diesen rechten Rand. Bleibt die Zielhöhe relativ zur
sichtbaren Fläche gleich, ändern sich Spur und Startpunkt. Richtung und
Verkürzung bei Richtungswechsel liefert weiterhin `NightActionScroll`.
Club, Detail, Filmauswahl und feststehende Aktionen behalten ihre Wege.

Für den isolierten Online-Wiederholungsfall mit
`-shell-ui-refresh-editor-viewport` verwendet dieselbe Test-Shell
einen Unterordner `RefreshDrafts` ihrer Sitzung. Die Testdaten der
Gruppensuche verwenden Großbuchstaben in der Gruppen-UUID. Der
Entwurfsschlüssel normalisiert sie auf Kleinbuchstaben. Die getrennte
Ablage isoliert diesen möglichen Einfluss. Ein zusätzlicher Unit-Test
prüft weiterhin den gemeinsamen Ordner mit beiden Schreibweisen.
Ein ursächlicher Zusammenhang ist offen.

`AppShellUITestDraftCheckpoint` leitet die Dateioperationen an den
bisherigen Testzugriff weiter. Auf der seriellen Entwurfsqueue vergleicht
er nach atomarem Schreiben die zurückgelesenen Bytes. Bei Fehlern
bleibt die Ausnahme wirksam. An die Oberfläche gehen nur Phase und
numerische Fehlercodes aus bekannten Domänen oder ein neutraler Code.
Erst nach erfolgreichem Vergleich erscheint `verified`. Es gibt keinen
zweiten Store in der App, keinen zusätzlichen Schreibversuch und keine
Änderung an `RatingDraftEditor.flush` oder am Schließverhalten.

## Empfehlungen 02/11 · FIX03 · Bedienung im tatsächlich sichtbaren Bereich

Die beiden Großschriftfälle aktivieren über `-shell-ui-night-viewport`
die verkürzte DEBUG-Leiste der isolierten Club-Ansicht. Profilwechsel
und Breitenwahl laufen über die bisherige Aktionsleiste. Die Shell
bleibt montiert. Der Wert 540 begrenzt die Breite, das Simulatorfenster
kann schmaler sein. Die Großschrift bleibt auf `.accessibility3`.

`MovieNightViewport` wählt für Club, Filmabenddetail, Bearbeitungsformular
und Filmauswahl jeweils die zugehörige Scrollfläche. Fenster, Kopfzeile,
Navigation, Tabs und im Formular die Speichern-Taste begrenzen die Geste.
`NightActionScroll` verkürzt den Weg beim Richtungswechsel. Eine Aktion
erfordert einen erreichbaren Mittelpunkt und die Bestätigung von XCTest.
Feststehende Aktionen werden ohne Scrollen auf Bedienbarkeit geprüft.

Im isolierten Wiederholungsfall beobachtet die präsentierte Freigabetaste
dasselbe `AppShellUITestRefreshGate` wie der angehaltene lokale Lesevorgang.
Die Rückkehr aus `.settingsRetry` im aktuellen Kontext veröffentlicht
Ergebnis, abgeschlossene Domänendurchläufe und aktive Lesevorgänge.
Die Startaktualisierung kann dieses Signal nicht setzen. Der Schalter
`-shell-ui-refresh-editor-viewport` lässt hier die zwei ungenutzten
Reihen zusätzlicher Testaktionen weg. Freigabe und reguläre Schließaktion
bleiben getrennt. Das Speichern und Wiederöffnen des Entwurfs läuft
über den bestehenden Editor und den lokalen Store der Testsitzung.

## Empfehlungen 02/11 · FIX02 · Getrennte Prüfläufe

Die Änderungen im App-Target liegen in den isolierten DEBUG-Testansichten.
Die horizontale Testleiste behält `shell.fixture.refresh.release`.
Für die Freigabe innerhalb der dargestellten Ansicht verwendet der
Testmodifier `shell.fixture.refresh.releasePresented`. Beide Aktionen
erreichen weiterhin denselben angehaltenen Lesevorgang. Der Test für
die Tastaturrotation erhält mit `-shell-ui-keyboard-viewport` die kurze
Testleiste aus FIX01 und seine bisherigen Suchdaten.

Die Gruppenprüfung misst `groups.scroll` unter der Navigationsleiste
„Gruppen“ und nutzt den freien Rand der Gruppenkarten wie der vorhandene
Abnahmetest. Die Einstellungsansicht behält ihre eigene Bedienung.
Der Suchdetailtest misst `search.detail.scroll` und das tatsächliche
Ziel nach jeder Geste. Die Eingaben laufen weiterhin über die echten
Schaltflächen. Die Messdaten enthalten Geometrie, keine eingegebenen
Texte. Lokale XCTest-Anhänge bleiben im Ergebnisbundle.

Der separate Starter prüft die Projektbasis und die Methodenliste, bevor
er genau eine Auswahl an den vorhandenen Simulatorstarter weitergibt.
Nur in diesem Prozess berücksichtigt die Auswertung zusätzlich fehlende
Rückmeldungen der Ereignisschleife und der Animationen. Alle bestehenden
Testmodi, der Testplan und die Dateien unter Tools bleiben unverändert.

## Empfehlungen 02/11 · FIX01 · Suchtest bei größter Schrift

Nur der isolierte Debug-Suchtest setzt `-shell-ui-search-viewport`.
`AppShellUITestContent` zeigt in diesem Fall eine 26 Punkte hohe Zeile mit
Bereitschaft und dem bestehenden Status der Shell. Die Schriftvorgaben
der Zeile bleiben auf diesen Teilbaum beschränkt. Der echte Kontext,
Suchkopf, die Ergebnisliste und die Tabnavigation bleiben ihre Geschwister
im bestehenden Shell-Aufbau. Die Messmatrix behält ihren eigenen Zweig.

`SearchResultViewport` nutzt `ShellViewportGesture` im UI-Target. Eine
Geste bleibt innerhalb von Fenster und Trefferliste, unterhalb von
Navigation, Kontext und festem Suchkopf und oberhalb der Tabbar und einer
eventuellen Tastatur. Trefferzahl und Sortierung scrollen mit der Liste.
Verschwindet der erste Treffer nach einem Vorwärtsschritt, korrigiert
der Helfer die Richtung. Sortierung und Folgetreffer dienen bei fehlendem
Zielrahmen als Orientierung. Der gemeinsame Scrollhelfer bleibt unverändert.

Der lokale Unit-Testclient bindet seine schwache Referenz beim Wechsel auf
den MainActor erneut. Sein unveränderliches Referenzdatum ist auch außerhalb
des MainActor lesbar. Die Testuhr bleibt injizierbar.

## Empfehlungen 02/11 · Öffentliche Antworten und lokale Darstellung

Dieser Abschnitt schreibt „Inkrementelle Discovery mit geschützten Reihen“
für die Herkunft, das Antwortformat und Teilergebnisse fort. Der Weg der
größenbewussten Browsingposter, die Scrollbindungen und der Schutz vor
verspäteten Aktionen bleiben erhalten.

1. `MovieDiscoveryRequest` hält einen `MovieDiscoverySeedPlan` für die
   Lebensdauer der Anfrage. `MovieSearchDiscoveryInput` übernimmt ihn für
   die Gültigkeitsprüfung einschließlich lokaler Titeländerungen.
   `transport(for:)` gibt nur die für die konkrete Reihe benötigten
   Parameter frei. Die beiden Zugänge von `MovieDiscoveryCacheKey` laufen
   auf dieselbe Variantenbildung hinaus.
2. Der gemeinsame Loader übergibt für Dateilesen und Abruf denselben
   `MovieDiscoveryTransport`. Ein `Flight` kennt Art, öffentliche Parameter,
   Laufkennung, Status und Abonnentenkennungen. Nur die `Subscription` hält
   die jeweilige Sammlung und bei Bedarf deren bisherige Karten. Sie gibt
   diese beim Abschluss oder Abmelden frei. Ein aktiver Abruf behält seinen
   Slot bis zum Ende. Die Grenze bleibt bei zwei Reihen mit FIFO-Warteschlange.
3. `MovieDiscoveryService+Requests` nutzt die vorhandenen injizierten
   Endpunkte. `MovieDiscoveryRecommendationPages` zählt Rohplätze,
   sammelt Karten und führt Herkunft je Quelle. `+Cache` schreibt nur
   vollständige Ergebnisse nach `TMDbMetadataCachePolicy`. Das additive
   Format von `MovieDiscoveryResponse` braucht keinen neuen Schlüssel.
   Der ältere, unbenutzte `RecommendationsCacheManager` bleibt unbeteiligt.
4. Bei einem Fehler liest der Loader den Cache nochmals für den gemeinsamen
   Auftrag. `MovieDiscoverySubscription.swift` entscheidet pro Verbraucher
   über seine brauchbare Rückfalloption. `MovieDiscoveryStoredResponse.value(for:)`
   validiert Herkunft, filtert gegen die lokale Sammlung und begrenzt erst
   dann die Karten. `MovieDiscoveryShelfValue.unfilteredResponse` bewahrt
   zusätzlich den geprüften öffentlichen Bestand für diese Eingabe.
5. `MovieDiscoveryShelfState` verarbeitet den Ereignisstrom im Fenster und im
   endlichen Sammelzugang. Beim Lesen prüft `at(_:)` die ursprünglichen
   Fristen erneut. `loadShelves` behält Meldungen bei vorhandenem Inhalt,
   führt abgebrochene Reihen in `cancelledKinds` und revalidiert einen
   brauchbaren veralteten Stand nur bei expliziter Anforderung.
   Das ViewModel prüft Eingabe, Kontext, Epoche und Reihentoken weiterhin
   vor der Übernahme. Ein Abbruch beendet die aktuelle Ereignisverarbeitung.

Details und Beispiel stehen im [Empfehlungsvertrag](Contracts/MOVIE_RECOMMENDATIONS_CONTRACT.md).
Das Profil bleibt lokal. Domain-Stores, App-Refresh, Journal, Entwürfe,
Aktivierung, CloudKit und die Bildpipeline haben keine neuen Aufgaben.

## Empfehlungen 01/11 · FIX03 · Bereichswahl neben dem Kontext

Diese Platzierung ersetzt für die kompakte Höhe mit
Bedienungshilfenschrift die Toolbar-Regel aus FIX02.

- `AppShellContextInset` erzeugt weiterhin den einzigen
  `AppShellHeaderView` mit der vorhandenen fensterbezogenen Aktion und
  der gemeinsamen Aktivitätsprojektion. Der Standardaufruf reicht
  diesen Kopf unverändert durch. Die Planung kann ihn über
  `AppShellContextRow` um ein seitliches Bedienelement ergänzen.
  Es steht im selben oberen Inset und hat einen eigenen Rahmen
  außerhalb von `shell.header`. Die Leiste belegt die Höhe des höheren
  Elements. Die bekannte zweizeilige Kontextregel bleibt erhalten.
- `AppShellView.clubDestination` überlässt Kalender, Roulette und
  Abstimmungen ihren Inset in `MovieNightPlanningView`. Aktivität,
  ausstehende Antworten, Bewertungsentwürfe und Filmabenddetail
  erhalten unmittelbar ihren regulären Inset. Kontext- und
  Auswahlprüfung der Ziele, die fünf Wurzeln und die Spalten bleiben
  erhalten. Es gibt keinen zweiten aktiven Kopf am Planungsziel.
- Die Struktur um den Fachinhalt bleibt über Schrift- und
  Größenwechsel gleich. `MovieNightPlanningSectionPlacement` entscheidet
  zwischen dem bisherigen Inset der Bereichswahl und dem Platz neben
  dem Kopf. Ohne Shell-Aktion bleibt der Kontext-Inset leer. Die
  separate Präsentation behält ihre eigene Navigation und „Fertig“.
- `MovieNightPlanningContextMenu` nutzt das bestehende Menü und
  das geschützte Auswahl-Binding. Das Rastersymbol ist 26 pt groß,
  die rechteckige Fläche seines Labels 52 × 52 pt. Der äußere Abstand
  auf der nachlaufenden Seite beträgt 8 pt. Der Gruppenbereich bleibt
  flexibel. Es gibt keine zweite Avatarhierarchie oder Höhenrückkopplung.
- Der UI-Test meldet beide Maße vor den Größenassertions. Er prüft
  weiterhin das echte Menü, mindestens 44 × 44 pt und mehr als 44 pt
  freie Höhe unter Navigation, Kontext und Bereichswahl. Die beiden
  verbleibenden Aktionen in der Navigation werden unabhängig vom
  Menüort geprüft. Der Testaufbau aus FIX01 bleibt erhalten.

## Empfehlungen 01/11 · FIX02 · Kalender bei kompakter Höhe

Die folgende Regel präzisiert die Platzierung der Bereichswahl aus
FIX01. `MovieNightPlanningSectionPlacement` wählt bei kompakter Höhe,
Bedienungshilfenschrift und vorhandenem Shell-Kontext den führenden
Toolbar-Platz. Nur in diesem Fall bleibt der bisherige obere Inset der
Bereichswahl leer. Die Shell besitzt weiterhin allein den Kontextkopf.
Bei normaler Schrift, regulärer oder unbekannter Höhe sowie im separaten
`MovieNightPlanningSheetView` bleibt die bisherige Bereichsleiste
erhalten. Das Blatt setzt die geerbte Shell-Kontextaktion explizit auf
`nil`. Der bestehende Bewertungs-Handoff bleibt verfügbar.

`MovieNightPlanningSectionMenu` enthält die drei Menüeinträge für beide
Darstellungen. Die Auswahl läuft über dasselbe geprüfte Binding von
`MovieNightPlanningView`. Es gibt genau einen aktiven Menüort. Die
Toolbar zeigt das Rastersymbol mit zugänglicher Beschriftung und dem
aktuellen Bereich als Wert. Der Kalender behält Monat, Tag und Snapshot.
Weder der Zielhost noch dessen Navigations- oder Store-Identität hängt
von der Schriftgröße ab.

Die UI-Prüfung begrenzt die Fläche nach oben durch die jeweils unterste
Kante von Navigation, Kontext und Bereichswahl sowie den sichtbaren
Listenanfang. Die bisherige strikte Untergrenze von mehr als 44 pt
bleibt bestehen. Das verhindert, dass Fläche hinter dem Kontextkopf
nach dem Verschieben des Menüs als bedienbar gezählt wird.

## Empfehlungen 01/11 · FIX01 · Bedienbarkeit im Simulator

- `MovieNightPlanningSectionBar` behält den vorhandenen Picker und dessen
  Binding im oberen Safe-Area-Inset. Bei kompakter Höhe und
  Bedienungshilfenschrift bleiben außen je zwei Punkte. Sonst bestimmt
  weiterhin `cardInnerSpacing` die Abstände. Navigation und Handoff
  bleiben beim bisherigen Besitzer.
- Nur der isolierte Kalenderfall aktiviert `-shell-ui-calendar-viewport`
  zusammen mit `-shell-ui-planning`. Der bestehende Testkoordinator und
  die Planungsdaten verwenden dann denselben festen Zeitpunkt. Das
  einzeilige Testpanel bestätigt die abgeschlossene Vorbereitung und zeigt
  die echte Store-Kennung. Die Shell bleibt durchgehend montiert.
  Der Performance-Aufbau und alle anderen Testleisten bleiben unverändert.
- Der Jahr- und der Kalenderfall messen vor jeder Geste die sichtbare
  Liste. `ShellViewportGesture` arbeitet nur mit Geometrie. Die
  XCTest-Anbindung prüft das konkrete Bedienelement und protokolliert
  die Rahmen. Lokale Anhänge bleiben im Ergebnisbündel des Testlaufs.
- `Tools/TMCSimulator` bestätigt die Pfade von `simctl`, `xcodebuild`
  und `xcresulttool` für dieselbe Xcode-Auswahl. Die Umgebung gilt im
  laufenden Starter und seinen Kindprozessen. Die systemweite
  Xcode-Auswahl und die Sprache werden nicht geschrieben.

## Empfehlungen 01/11 · gespeicherte Bewertungen auswerten

1. Nach den synchronen Store-Veröffentlichungen übernimmt allein
   `MovieTasteSource.capture` auf dem MainActor die gebundenen Wertlisten.
   Die Quellprüfung umfasst Movie- und Useraktivierung, Gruppe, Reparatur,
   Filmcache und Wiederherstellung lokaler Bewertungen. Die Erfassung startet
   keine Arbeit. Der Aufrufer kann danach Projektion und Auswertung außerhalb
   des MainActors ausführen.
2. `input()` erfasst Backlog- und Mehrfach-UUIDs und bereitet in einem
   Durchgang über Gesehen den kompakten, unveränderlichen `MovieTasteInput`
   auf. `MovieTasteReviewerIndex` löst gegen alle Mitglieder auf. Der
   `StableID`-Helfer in `CloudKitUserStore.swift` ist dafür ausdrücklich
   `nonisolated`. Berechnung und Bytes seiner UUIDs sind unverändert.
   `OwnMovieRatingResolver` prüft vollständige Namensgruppen. Der erste
   Namenstreffer des Statistikindex wäre hier mehrdeutig.
3. `MovieTasteCalculator` begrenzt erst jetzt die Zielgruppe und verarbeitet
   die Beiträge in stabiler Filmreihenfolge. `MovieTasteProfileBuilder`
   sammelt je Mitglied Summen und Belegmengen. Der Abschluss besucht nur dessen
   eigene Belege. Ein Index von Merkmal zu Mitgliedswerten ermöglicht
   `MovieTasteResult.match` ohne weiteren Durchlauf durch die Filmliste.
   Die Indizes leben nur bis zum Ende der jeweiligen Auswertung oder der
   Verwendung ihres Ergebnisses.
4. Es gibt keine neue Storeinstanz, Beobachtung, Profilablage oder globale
   Task. Die App ruft den Rechner in diesem Schritt noch nicht auf. Bei einer
   späteren asynchronen Übergabe sind Quellstand, Zielgruppe, Aktivierungen und
   Fensterauftrag vor Veröffentlichung erneut zu bestätigen. Regeln und
   Rechenbeispiel stehen im [Vertrag](Contracts/MOVIE_RECOMMENDATIONS_CONTRACT.md).

Die geprüften Optimierungen des folgenden Abschlussstands einschließlich
Messgrenzen, Statistikindex, Besetzungsübernahme und Journal bleiben erhalten.

## TMC-Abschluss 5/5 · lokale Berechnungen und Übernahmegrenzen

- Nach Zeit- und Ortsfilterung erzeugt der Snapshot einen `StatsReviewerIndex`.
  Explizite UUIDs haben Vorrang. Ein alter Name trifft das erste passende Profil.
  Die Schlüssel für die Mitgliederabdeckung bleiben von der Namensauflösung
  getrennt. `StatsContributionSummary` sammelt Beiträge in Eingabereihenfolge.
  Die Rezensenten jedes Films bilden eine Teilmenge der gesamten aktiven Menge.
  Damit liefert das Histogramm bei Größe der endgültigen Menge genau die Filme
  mit vollständiger aktiver Abdeckung. Leere Filme zählen dabei nie mit.
  Gesamtwert und Monate gewichten pro Zahlenbeitrag. Filmrangfolgen verwenden
  weiter `groupAverage`. Kriterien mutieren das Wertearray im Dictionary direkt.
- Nach der Rückkehr des optionalen Transports bleiben Lauf und Kontext für die
  Freigabe maßgeblich. Eine einzelne verwertbare Antwort verwendet die lineare
  Suche. Ab zwei Credits-Antworten merkt sich `OptionalMovieMetadataPositions`
  nur die ersten Positionen der dann aktuellen Listen. Bis zur Anwendung gibt
  es keinen weiteren Suspendierungspunkt. Vorkommen in beiden Listen sperren
  die Übernahme. Quellen- und Besetzungsrevision, UUID, Gruppe, TMDb-ID und
  bisherige Besetzung bleiben erforderlich. Die Listen werden weiterhin über
  die vorhandenen Store-Setter mit ihren Journalgrenzen geschrieben.
- `entriesStrict` entscheidet vor jeder Abkürzung über Lesbarkeit. Nur alte
  Saves ohne Payload brauchen einen Filmindex. Bei fehlender Zielangabe zählt
  die ursprüngliche Backlogmitgliedschaft. Für bereits bestätigte Bewertungen
  gilt weiterhin zuerst der Cache der Zielliste. Ein Fehler im Journal
  erreicht auch bei leeren Caches den bestehenden Wiederherstellungspfad.

Alle drei Hilfsstrukturen leben nur während der jeweiligen Berechnung.
Der [native Vergleich vom 14.12.2026](PR_NOTES/TMC_ABSCHLUSS_PR5_MESSERGEBNIS.md)
zeigt bei 5.000 Filmen für die lokale Statistik, beide Ausgänge der
Besetzungsabfrage und den MovieStore getrennte Wertebereiche gegenüber FIX10.
Der Anteil der Journalprüfung an der Storezeit bleibt unbekannt.

Für die erste Bildprobe ist die Reihenfolge wichtig. `PerformanceRun.finish`
wartet auf das Ende des Cast-Auftrags, schließt ausstehende Schreibvorgänge ab
und startet anschließend die Bild- und Metadatenproben. Änderungen der
Filmlisten können zu diesem Zeitpunkt noch Arbeit in der Oberfläche auslösen.
Der Vergleich belegt die Wiederverwendung der dekodierten Bilder. Die Ursache
der Streuung beim ersten Durchlauf ist offen. Vor Änderungen am Cache die
erfolgreiche Listenübernahme und die erste Bildserie getrennt profilieren.

## Testisolation nach dem Sprachwechsel · 13.12.2026

`DisplaySettings.transient()` erzeugt pro Layoutmessung eine eigene Instanz
mit denselben Startwerten und Property-Observern. Es gibt keinen Defaults-,
Archiv- oder Prüfwertzugriff. Presets und Reset ändern ausschließlich die
Instanz. Der reguläre Initialisierer setzt weiterhin die injizierten oder
die von DataSafety gewählten Defaults ein. Die App verwendet unverändert
ihre zusätzliche Darstellungsdatei.

`TestUserDefaultsSuite` nutzt ihre eindeutige UUID ohne vorsorgliches
Löschen einer frisch angelegten Domain. Explizites Leeren und die
abschließende Bereinigung bleiben erhalten. Die beiden DEBUG-Fixtures
setzen die SwiftUI-Umgebung lokal auf `de_DE`. Die Konfiguration in
`TMC-Deutsch.xctestplan` enthält keine Sprach- oder Regionsoption. Die
Parallelisierung ist im Testplan für beide Targets abgewählt.

Der separate Simulatorstarter verwendet explizit ein Ziel aus der Schnittmenge
von CoreSimulator und dem bestehenden Scheme. Er prüft die Sprachliste über
einen rein lesenden Befehl im gewählten Simulator. Die Auswertung hinterlegt
nur Sprachkategorien, Vergleichsstatus und Anzahl passender Logzeilen.
Der bisherige PR-4-Messrunner, die Tests für echte Speichergrenzen und die
Gerätewahl in Xcode bleiben eigenständig.

## Persistenz nach PR 4 · 13.12.2026

Das prozessweite `DisplaySettings` der Liveumgebung erhält ein
`DisplaySettingsArchive` am Root des bisherigen PersistenceManager.
`display-settings-v1.json` enthält nur bewusst gesetzte Schlüssel mit
typisierten Werten. Pro Schlüssel gilt die Reihenfolge ausstehende Wahl,
gesicherte Wahl, bisherige UserDefaults, Werkseinstellung. Das Einlesen löst
keine Speicherung der Anzeigewerte aus. Ein Preset oder Reset schreibt den
gesamten jeweiligen Änderungssatz in einem Dateivorgang. Die kleine Datei wird
über `AtomicPersistenceFileAccess` synchron ersetzt und zurückgelesen.
Erst anschließend werden die betreffenden Defaults gespiegelt. Bei Fehlern
bleiben die Eingaben bis zum Prozessende im Speicher. Wiederholen liest die
Datei neu und führt offene Änderungen mit dem lesbaren Bestand zusammen.
Ein unbekanntes Format oder ein Lesefehler blockiert den Austausch.

Im regulären Debug-Start vergleicht `DefaultsLaunchProbe` nach Runtime- und
Datenschutzfreigabe den Marker der exakten App-Domain mit einer eigenen
Prüfdatei. Eine neue Prozesskennung ist Voraussetzung. Protokolliert wird nur
der Status. In Release bleibt die eigentliche Darstellungssicherung aktiv.
Die explizite DEBUG-Test-Shell verwendet für diese Prüfung ausschließlich
ihre eigene Suite und ihr Sitzungsverzeichnis.

Die Messsitzung prüft die vorbereitete Suite nach dem Dateibesitz und vor
`PerformanceRun`. Der externe Wert `launchToHittableMS` enthält den Vorabcheck.
Die internen Messuhren beginnen danach und treffen bereits gelesene Einstellungen
an. Die Filmdateien liest weiterhin der Store. Vergleiche nur Läufe mit
gleichem Prüfstand. CloudKit, Startauswahl, Journale und Outboxes bleiben
unverändert.

## TMC-ABSCHLUSS – PR 4/5 · Messgrenzen der isolierten Shell · 13.12.2026

Nur der explizite DEBUG-Pfad `-app-shell-ui-test -tmc-performance` akzeptiert
eine Messsitzung. `PerformanceRequest` bindet die UUID an die DataSafety-Auswahl.
`PerformanceOwnership` prüft Pfad, Sitzung, Rezeptversion, Größe, Cachezustand
und Ausgang des Nachlaufs. Jede Stichprobe besitzt einen Vorbereitungsprozess,
einen einmaligen Messstart und eine gesonderte Bereinigung derselben markierten
Sitzung. Fehlende Dateien, ungültige Marker oder falsche Startauswahl beenden die
Probe. Der Messpfad durchläuft keine Seed- oder Reparaturroutine der Fixture.

`PerformanceRun` erhält die echten Stores aus `AppShellUITestFixture`.
Die drei DEBUG-Beobachter melden die vollzogene Startfreigabe, das Übernehmen
der aktuellen Clubprojektion und den Statistikverlauf. Der UI-Test prüft zusätzlich
die bedienbare Planungsaktion. Das Ende des optionalen Personennachlaufs und
die Übernahme durch den Cast-Owner des MovieStore werden getrennt beobachtet.
Kontrollierte lokale Quellen bedienen die vorhandenen Dienste. Die Bildproben
haben eigene Schlüssel, damit sichtbare Poster ihre Treffer nicht vorwegnehmen.
Nur die Bildpipeline weist wiederverwendete dekodierte Objekte im RAM nach.

Der Mac-Runner führt das bestehende Scheme in einer eigenen temporären Kopie
mit einem Messplan aus. Er archiviert das xcresult außerhalb dieser Kopie
und validiert die JSON-Anlagen unabhängig. Keine Änderung an Live-Umgebung,
Refreshsteuerung, Statistikformeln, Produktivcaches, Signing oder Deployment.
[Messpunkte, Grenzen und Rückgabe](PR_NOTES/TMC_ABSCHLUSS_PR4.md)

## TMC-ABSCHLUSS – PR 3/5 · Adaptive Gruppenkarten und Monatsaktionen · 13.12.2026

`GroupSettingsView` bleibt der gemeinsame Host der Shell, der
Mitgliederverwaltung und des Content-Routers. Die aktive Karte liest
weiterhin den vorhandenen `GroupSettingsActiveCardSnapshot`. Die lokale
Karte und die nach Gruppen-ID identifizierten eigenen und geteilten Karten
verwenden dieselben Aktionen wie bisher. Die Verfügbarkeit bestimmt
weiterhin `canUseCloudActions(for:)`. Die Darstellung vergibt keine Rechte.
Discovery, Refresh, Bestätigungsdialoge und der vorhandene Übergang über
`appContextTransition` behalten ihren bisherigen Ablauf.

`GroupSettingsAdaptiveRow` misst die Kinder im angebotenen Container.
Für die Textspalte bleibt nach Abzug der benötigten Nebenflächen und
Abstände eine mit der Schrift skalierende Mindestbreite. Reicht der Platz
nicht oder ist eine Accessibility-Schrift gewählt, misst und platziert
das Layout die Kinder untereinander. Die Höhen ergeben sich aus dem Text
bei seiner tatsächlichen Breite. Die Berechnung braucht weder Bildschirmmaße
noch nachträglich gespeicherte Geometrie.

`StatsMonthActions` gibt die vorhandenen `moviesPerMonth` in ihrer
Snapshotreihenfolge an `StatsWrappingLayout`. `StatsMonthButton` trägt
Mindesthöhe und rechteckige Trefferfläche innerhalb des Labels.
`StatsMonthLabel` liefert Monatstitel und Filmzahl für sichtbaren Text und
VoiceOver. Die Monatsliste nutzt dieselbe Titelformatierung. Maßgeblich
bleiben die Locale der View und die Kalendergrenze aus der Statistik.
Die Darstellung führt keine zweite Zählung durch.

Der Button reicht das ursprüngliche Monatsdatum weiter. Der Aufrufer
übergibt den beim Aufbau erfassten `MovieRatingWriteContext` an
`presentDrilldown`. Die Prüfung von Store und Snapshot sowie
`StatsScopedSelection` vor der Sheetdarstellung bleiben erhalten.
Breiten- oder Schriftänderungen erzeugen weder neue Feature-Modelle noch
eigene Refreshaufträge.

## TMC-ABSCHLUSS – PR 2/5 · Persönlicher Tap in der Shell · 13.12.2026

Die Debug-Fixture richtet für die ausdrücklich angeforderte Reminder-Sitzung
einen `MovieNightReminderProcessOwner` auf den Movie-, User-, Night- und
Gruppenstores der Shell ein. `MovieNightReminderServices.live` verbindet
das Formular mit diesen Besitzern. Berechtigung und Einstellungen sind
lokal injiziert. Systembeobachtung und Liveumgebung bleiben gesperrt.
Die lokalen Leser liefern Mitglieder und Filmabende über die vorhandenen
Refreshmethoden. Die Stores selbst bestätigen den gelesenen Stand.
Der erfolgreiche Pflichtrefresh stößt den Abgleich an und wartet dabei
nicht auf den Mitteilungsdienst.

Präferenzen, Quellenstand, Addbelege und der simulierte Systembestand belegen
vier getrennte Dateien innerhalb der Testsitzung. Der Client prüft den
Produktionscodec und erhält den angenommenen Auftrag samt Auslösezeit für
eine spätere Zustellung. Nur der Rückweg aus dem erfolgreichen Add schreibt
über den bestehenden Reconciler einen Beleg. Die Uhr läuft beim Neustart
nicht zurück. Ein verstrichener Vorlauf löst kein Ersatz-Add aus.

`AppPushInbox.claimForShell` belässt frühe persönliche Aufträge bis zum
lokalen Leseergebnis in der Inbox. Der optionale Wartepunkt
`MovieNightStore.beforeInitialLoad` ist standardmäßig unbelegt. Die isolierte
UI kann vor dem ersten Dateizugriff asynchron warten. Splash, Quickstart,
Fensteranspruch und tatsächliche Sheetenden bleiben Aufgaben der Shell.
Die synchronen Schritte `AppShellState.activatePushGroup` und `finishPush`
werden auch in der fachlichen Abnahme verwendet. Die Aktivierung verwendet
die Einstellungen und das `NotificationCenter` des Gruppenstores.
Vor der Zielauflösung muss der persönliche Ursprung mit dem Öffnungsversuch
übereinstimmen und dessen letzte Quellenprüfung bestehen.

Der Bewertungseditor verwendet weiter `MovieRatingFlowSession`, den gemeinsamen
DraftStore und die vorhandene Fensterübergabe. Der Test hält den atomaren
Write auf der Entwurfsqueue an. Ein zweiter Editor kann währenddessen hinzukommen.
Die Fortsetzung wartet auf die Bestätigung jedes zuständigen Sheetbesitzers.
Eine spätere Eingabe erfordert einen weiteren Checkpoint derselben Session.
Ein Neustart prüft die gesicherte Revision mit einem neuen Dateileser.

## Gemeinsame Startauswahl · 13.12.2026

Nach der Runtimeprüfung wartet der Aufbau der Liveumgebung bei gesperrten
geschützten Daten auf deren Verfügbarkeit. `AppLaunchSelection` liest über
den vorhandenen `PersistenceManager` im App-Root genau eine Startauswahl.
MovieStore und UserStore erhalten dieselbe Instanz. Beide laden den gewählten
Gruppenbestand vor dem ersten Refresh. Nur die Mitglieds-UUID dieser Gruppe
darf beim Wiederherstellen ein Profil aktivieren. Zugriffstickets, Outboxes
und laufende Aktivierungs-IDs werden daraus nie abgeleitet.

Die Auswahl wird bei Gruppen- und Profilwechsel sowie bei Gruppenbenennung
aktualisiert. Nach bestätigtem Verlassen oder Löschen wird das passende
Startziel vor dem nächsten asynchronen Refresh auf lokal gesetzt. Der
sichtbare Wechsel behält seine Übergabegrenze. Ohne gespeicherte Wahl gilt
der bisherige Quickstart. Die tatsächliche Sheet-Schließung bleibt erforderlich.

## TMC-ABSCHLUSS – PR 1/5: gemeinsame Abnahme auf bestehenden Besitzern

Die neue Abschlussabnahme verwendet die tatsächliche Shell und dieselben Movie-,
User-, Night-, Draft- und Handoffbesitzer. Die vorbereiteten Abnahmestufen sind
isolierte Testdaten, keine zweite Implementierung von Planung oder Abschluss.
Termin-/Filmpolls, Antworten und Festlegungen verwenden die produktiven typisierten
Mutationsgrenzen. Abschluss, Transfer, Ratingabgabe und Weitergehen behalten ihre
vorhandenen Prozess-/Fensterbesitzer und bestätigten Speichergrenzen.

Die bisherige Prüfung auf leere Listen beim Shellstart wird durch einen dauerhaften
Vorbereitungsnachweis ersetzt. Dieser unterscheidet erstmals vorbereitete Sitzungen
von später bewusst leeren Sammlungen. Eine unvollständige oder unlesbare Vorbereitung
wird sichtbar gesperrt statt als neuer leerer Start behandelt. Ein Folgestart darf
weder übernommene Backlogfilme noch gelöschte Inhalte erneut erzeugen.

Die fachlichen Integrationstests laden Night-Snapshots, Abschlussjournal,
Movie-/Rating-Outboxes und Entwurfsdateien erneut und vergleichen Identitäten und
Annahmebelege. Frische Storeaktivierungen übernehmen keine persistierten
Schreibvollmachten. Lokale Transporte erlauben ausstehenden Versand und genaue ACKs
ohne Liveumgebung, CloudKit oder TMDb. UI-Läufe ergänzen nur die echten sichtbaren
Übergänge; die bestehenden Detailtests bleiben für Fehlerkombinationen zuständig.

Eine bei der gemeinsamen Abnahme nachgewiesene Zeitquellenlücke wird an den
Polloberflächen geschlossen: Deren vorhandene Modelluhren und Standardperformer
erhalten dieselbe bereits injizierte Zeit bis zum tatsächlichen Storeaufruf.
Die Shell leiht die Uhr des bestehenden Abschlusskoordinators; es gibt keinen
weiteren Zeitbesitzer. Ohne injizierten Besitzer gilt weiterhin die aktuelle
Systemzeit. Ein gezielter Modell-/Storetest schützt diesen Anschluss.

Es entsteht kein zusätzlicher produktiver Store, Scheduler, Refreshbesitzer oder
Modalhost. Projekt-/Scheme-/Signing-/Sprach-/Concurrencyeinstellungen und fachliche
Verträge bleiben erhalten. Die Testzuordnung und offenen nativen Schritte stehen in
`PR_NOTES/TMC_ABSCHLUSS_PR1.md` und `SERIES_ACCEPTANCE.md`.

## TMC-KALENDER – PR 5/5: Bedienung auf bestehenden persönlichen Besitzern

Die ReminderUI ergänzt die vollständige Serie um injizierbare Services,
lesende Statusprojektion, einen Formularbesitzer und einen Presenter. Sie
verwendet dieselben dauerhaften Wünsche und denselben seriellen Reconciler
der Liveumgebung. Views erzeugen weder eigene Schedulingregeln noch eine
weitere Präferenzdatei oder Navigation anhand von Notificationpayloads.
Neue Dateien werden von den vorhandenen synchronisierten Xcodegruppen erfasst.

Eine einzelne Oberfläche beobachtet Präferenzrevision, tatsächlich emittierte
System-/Berechtigungswerte und Quellenfehler. Zeilen erhalten ausschließlich
Werte; sie lesen weder OS-Einstellungen noch Dateien. Emittierte Published-Werte
werden direkt übernommen, damit ein willSet-Callback nicht den alten finalen
Systemstand projiziert. Fehlende bestätigte Reads sind kein ausgeschalteter
Wunsch. Vollständige Choice-/Generations-/Terminbindung verhindert, dass ein
alter Addbeleg für eine neue Wahl als Systemerfolg erscheint.

Der Formularbesitzer behält Auswahl und stabile Operations-ID bei lokalem
Fehler. Nur die bestehende bestätigte set-Grenze nimmt einen Wunsch an. Ihr
vorhandener Callback stößt den Prozessabgleich an; Status-/Retryaktionen
erzeugen keinen Domainrefresh und keinen zweiten Scheduler. Die Aktivierung
benötigt aktuelle autoritative Quellen. Ausschalten benutzt weiterhin gültige
persönliche Leserechte ohne fachliche Zukunfts-/Planbarkeitsanforderung.
Terminale Wahlen beginnen im Formular mit Aus und brauchen eine neue bewusste
Wahl; Wiederöffnen oder Wiedereinsetzen reaktiviert sie nicht.

Der Presenter bindet einen Versuch an die monotone Reminderlease und die
bestehenden Rating-/Fensterhandoffs. Reservierung, Montage und tatsächliches
Sheetende sind getrennt. Kalender-, Reminder-, Edit-, Completion- und
FilmPollpräsentationen teilen die vorhandene lokale Besitzgrenze. Äußere
Detailhosts behalten die Weiterleitung bis zum tatsächlichen äußeren Ende.
Ein dauerhaft angenommener Auftrag bleibt am ursprünglichen Schlüssel; spätere
Rückmeldungen verleihen einem anderen Profil keine Erfolgsmeldung oder Rechte.

Die Planungsübersicht besitzt einen unveränderlichen Gruppe/Profil-UUID-Scope
und eine MovieNightPresentationIdentity. Sie verwendet dieselbe Projektion und
dasselbe Formular; Namen sind ausschließlich Darstellung. Keine zusätzliche
Cloudinventur, Pollingschleife, Datei- oder OS-Arbeit je Zeile entsteht.

NotificationsPermissionManager bleibt einziger Berechtigungsbesitzer. Seine
Startpolitik ist bewusst geändert: Delegate/APNs und ein lesender Settingslauf
bleiben; ein automatischer Erststartdialog entfällt. Nur eine ausdrückliche
Aktion bei tatsächlich notDetermined fragt an. Ablehnung und temporärer Fehler
sind getrennt; Rückkehr liest neu. Vorläufige Berechtigung garantiert keinen
lauten Hinweis. Bestehende Runtimefreigaben bleiben vor allen Livezugriffen.

Roadmappunkt 9 ist damit im Quellstand vollständig angeschlossen. Native
Typprüfung, Debug-/Release-Builds, Warnungsprüfung, Unit-/UI-Suite und reale
Kalender-/Mitteilungs-/Accessibilityabnahme sind ohne Swift/Xcode hier offen.
Vertrag und durchgehender Weg: MOVIE_NIGHT_PERSONAL_PLANNING_CONTRACT.md und
PR_NOTES/TMC_KALENDER_PR5.md. Die historischen Abschnitte bleiben als Verlauf
erhalten; ihre damaligen offenen Folge-PRs sind durch diesen Stand ersetzt.

## TMC-KALENDER – PR 4/5: persönlicher Ursprung im bestehenden Pushweg

`AppPushInbox.Request.personalReminder` hält tatsächliche Systemkennung und
streng validierte Payload. Router/Delegates liefern nur echte Öffnungen; die
gesamte Namespacefamilie bleibt auch bei fremden Versionen vom groupId-Zweig
ausgeschlossen. Die Inbox dedupliziert die volle Zustellidentität, besitzt
denselben exklusiven Fensterclaim und hält flüchtige Leases bei Claimrückgabe.
Es gibt keinen zweiten Inbox-/Navigations-/Domainbesitzer.

`MovieNightReminderOpeningSession` schützt persönliche und quellenbezogene
Rechte ab Claim. Der Koordinator prüft vor/nach Auflösung, geschützter Aktivierung,
Refresh und letzter geschützter Übernahme. refreshFailed prüft Gegenbeweise ohne
erfolgreichen Read vorauszusetzen. Bestehende Gruppenaccess-Tickets,
Ratingcheckpoints aller Fenster und tatsächliche Sheetenden bleiben die äußere
Grenze. Gespeicherte Zielgruppenauswahl, tatsächliche ausgewählte UUID und
autoritative Mitgliedschaft sind getrennte Beweise; Namen sind Anzeigemetadaten.

Der vorhandene Reminderprozessbesitzer liefert die aktuelle Prüfung auf seinen
bestehenden Stores. Ein kleiner Belegstore sichert wirklich zurückgekehrte
OS-Adds mit Write/Read-back; der Reconciler bleibt alleiniger serieller OS-Besitzer.
Der Delegate bekommt nur eine installierte Prüfclosure. Lokaler Snapshotread
und Startup-/Quickstartfreigabe bleiben unabhängig; Unbekanntes wird gepuffert.

Unveränderter Zeitfortschritt verändert Zustand, nicht Schedulegeneration.
Transiente unbekannte Quellen blockieren Requests ohne bestätigte Identität zu
ersetzen. Bestätigte andere Fakten/Rückwechsel entwerten alte Belege. Der
Zielresolver verlangt für persönliche Requests eine zusätzliche erfolgte Prüfung
und liefert bei Ablehnung kein Ziel statt Activityfallback. Nur ausdrückliche
manuelle Wiederaufnahme erzeugt neue Rechte. Produktive Erinnerungswahl folgt PR 5.

## TMC-KALENDER – PR 3/5: Prozessbesitz und bestätigte Systemwirkung

`MovieNightReminderProcessOwner` verwendet ausschließlich die vorhandenen Stores.
Kleine Erweiterungen trennen Quellenbelege, Planung und Lebenszyklus. Die
Storecallbacks melden tatsächliche erfolgreiche Readgrenzen, ausdrücklich lokale
Annahmen und endgültige Verluste. Publizierte Arrays, lokale Seeds, Writer-ACKs
und unvollständige Reads ersetzen keinen Quellenbeweis. Änderungen werden bei
aktuell bestätigter Basis synchron in persönlichen Checkpoints festgehalten,
bevor schnelle Profil-/Gruppen-/Quellenrundläufe die Projektion verlassen.

`MovieNightReminderSourceLedger` speichert ausschließlich kleine bestätigte
Scheduling-Signaturen. Checkpoints anderer Gruppen/Profile brauchen weiterhin
bestätigten Zugriff und dieselbe ausdrückliche Choice samt gleicher dauerhaft
bestätigter Signatur. Widersprüchliche Fakten, Readfehler und bestätigte Verluste
entwerten alte Quellen. Account-Pausen werden dauerhaft gesichert; neue passende
Domain-/Mitgliederbelege heben sie nur für den betroffenen Schlüssel auf.
Discovery-Request-, Runtime- und Routing-UUIDs bleiben flüchtig und werden niemals
Accountidentität. Unbekannte oder beschädigte Ablagen werden nicht überschrieben.
Ein Checkpoint bindet zusätzlich die tatsächliche Gruppenroute aus Scope, Zone
und Zonenbesitzer, ohne deren Laufzeitrevision als Account-ID zu verwenden.

`MovieNightReminderReconciler` besitzt sämtliche eigenen Notificationmutationen.
Ein aktiver Lauf und höchstens ein zusammengeführter Folgewunsch genügen. Kein
Taskcancel ersetzt das Ende eines gehaltenen Adds/Removes. Alte Wirkungen laufen
aus; danach wird der neueste dauerhafte Sollstand angewendet. Nicht bestätigte
Entfernenoperationen sperren neue Adds, bis tatsächliche Abwesenheit gelesen
wurde. Pro äußerem Auftrag sind höchstens zwei Abgleichdurchgänge zugelassen.
Erfolgreiches Add, aktueller Pendingbeleg und fachlicher Wunschzustand werden
getrennt veröffentlicht. Zeit und Fremdbudget werden nach Systemwirkungen erneut
geprüft; Fehler bleiben lesbar.

`MovieNightUNNotificationClient` arbeitet hinter der Runtimegrenze. Trigger sind
einmalig mit vollständigem Gregorian-/UTC-Datum. Requests erhalten den engen
Namespace und eine stabile ID je Gruppe/Event/Mitglied. Payloadgeneration und
vollständige Terminidentität bleiben die Aktualitätsprüfung. Nur streng erkannte
eigene Requests werden verwaltet; unbekannte Requests einschließlich fremder
Payloadversionen bleiben unverändert und zählen zum Fremdbudget. Gezielt
entfernte IDs werden anschließend gelesen; ein Void-Remove bestätigt nichts.

Der bestehende Berechtigungsmanager bleibt der Besitzer von Bootstrap und
Remote-Registrierung. Ausdrückliche UI-Autorisierung und Settingsreads sind
injizierbar und zusammengeführt. Das Einreihen im vorhandenen Refreshabschluss
verändert weder Reihenfolge noch Erfolgsvoraussetzungen und wartet kein OS-IO
ab. Keine zusätzliche Inbox, Cloudkaskade oder Hintergrundfähigkeit entsteht.
Native Builds/Tests bleiben ohne Swift/Xcode offen. Tapweg/UI folgen in PR 4/5.

## TMC-KALENDER – PR 2/5: bestätigter Sollwunsch vor Systemaktion

Die neuen kleinen Typen unter `MovieNights/PersonalPlanning/Reminders` trennen
Choice/Operation, Quellenfakten, Schedulingcheckpoint, reinen Plan und spätere
Systembelege. Es gibt keine zweite persistierte Event-/Antwortsammlung. Der
Checkpoint hält nur Statusgrund, Terminidentität und Nachrichtendaten. Namen
sind Anzeigedaten; Schlüssel und Payloadempfänger verwenden Mitglieds-UUIDs.

`MovieNightReminderPreferenceStore` ist der gemeinsame MainActor-Besitzer.
Abwartbare `set`-/`reconcile`-Transaktionen enthalten intern keine Suspension:
frischer Read, Zulassung, Änderung, atomarer Write und identischer Read-back.
`snapshot` ist ebenfalls ein bestätigter frischer Read. Nach unklarem Abschluss
gibt es keinen optimistischen Cache. Identischer Operationsretry bestätigt nur
die ursprüngliche Annahme, überschreibt keinen jüngeren Wunsch und erzeugt
keine neuen UI- oder Zustellrechte. Unveränderte Wahlen behalten Choice und
Generation; echte Änderungen und ausdrückliche Reaktivierung erhalten neue
Choice-ID und monotone Generation. Das streng geprüfte Operationsjournal
enthält kleine Annahmebelege, keine Eventkopien.

Dateiadapter und ressourcenfreie Speicheradapter sind injizierbar. Shared
prüft die Runtime vor Livepfadauflösung; der Dateiadapter prüft jeden Zugriff.
Fehlende Dateien erzeugen beim Lesen keine Verzeichnisse. Versionen und
bekannte Feldmengen werden bis zu verschachtelten Belegen/Terminen geprüft;
Korruption ist kein leerer Bestand. Die Kalenderhistorie besitzt weiterhin
ihren eigenen unveränderten Dateinamen und Besitzer.

Die neue Reminderlease nutzt `MovieNightCalendarReadAccess` und dieselben
persönlichen Kontextgrenzen wie PR 1. Zusätzlich werden bei Annahme die
gelieferten Mitglieder-/Antwortfakten mit der erfassten Basis verglichen.
Der PR-1-Adapter verlangt einen beim Aufruf gelesenen aktuellen Faktenresolver.
Ein eigener schwacher Leaseregistrierungsanschluss neben dem Kalenderanschluss
entwertet bei Storeaktivierung und Refreshsitzungswechsel monoton. Das schreibt
keinen Wunsch und verändert keine Kalenderlease. Ausschalten benötigt aktuelle
Leserechte, aber keine zukünftige fachliche Planbarkeit des Abends.

`MovieNightReminderPlanner(now:)` kennt ausschließlich Sendable-Werte. Sein
Ergebnis enthält neue kleine Checkpoints, gewünschte Requests und begründete
Outcomes. Die Persistenzgrenze gibt Requests erst nach bestätigter Übernahme
der Checkpoints frei. SHA-256 über kanonisch längenpräfixierte Identitätsfelder
liefert reproduzierbare eigene Request-IDs. Der dauerhaft monotone Zähler
verhindert, dass A → B → A alte Zustellbelege wieder gültig macht. Status,
Nachricht oder Terminänderungen beeinflussen den Checkpoint; `updatedAt`
beweist keinen Termin. Kapazitätszurückstellung ändert das Opt-in nicht.

Die Quellenprojektion verlangt ausdrücklich vollständige aktuelle Reads oder
einen ungeklärten Zustand. Fehlende Events sind ohne expliziten Löschbeweis
ungeklärt. Bereits beobachtete bestätigte Absage, Entfernung, Completion oder
Mitglieds-/Gruppenverlust werden terminal gespeichert. Unlesbarer Abschluss
bleibt blockiert. Ein künftiger Lifecyclebesitzer muss Zwischen-Endfakten
geordnet annehmen, bevor er wieder vorhandene Quellen weitergibt; ein reiner
Planer kann einen nie gelieferten Zwischenzustand nicht rekonstruieren.
PR 3–5 besitzen diesen produktiven Anschluss und die tatsächliche OS-Grenze.
Dieser PR liefert funktionale lokale Ablage und Planung, keine Dummyregistrierung.

Der eigene Namespace und Payload-/DeliveryReceipt-Decoder sind streng
versioniert; Systembelege werden hier weder erzeugt noch gespeichert. Saved,
ready, paused, leadElapsed und deferredByCapacity sind keine bestätigten
Systemregistrierungen. Keine neue View, Refreshdomain, Cloudqueue, Berechtigung
oder Projektkonfiguration gehört zu PR 2.

## TMC-KALENDER – PR 1/5: persönliche lesende Übergabe an EventKitUI

MovieNightCalendarEligibility projiziert die fachliche Zulassung auf bestehenden
Event-/Antwort-/Mitgliedsdaten. MovieNightCalendarReadAccess unterscheidet
bestätigte Rechteverluste von vorübergehenden Cloudfehlern. Keine dieser Grenzen
verleiht Gruppenwrites oder verwendet die vorhandenen Planning-Schreibpermits.
MovieNightCalendarReadLease bindet den vollständigen ursprünglichen Kontext,
ausgewählte Mitglieds-UUID, Aktivierungen und vollständigen Event-/Terminstand.
Combine-Quellenbeobachtung und Storeaktivierungsanschlüsse entwerten monoton;
Entfernen/Wiedereinsetzen und A → B → A beleben alte Rechte nicht wieder.

MovieNightCalendarSource ist der lesende Quellstand, MovieNightCalendarDraft
die reine Vorbefüllung. MovieNightCalendarEditorFactory/Session bilden die
injizierbare UIKitgrenze. Die Livefactory prüft DataSafetyRuntime vor EventKit;
die Session besitzt EventStore, Controller und Delegate. Sie fordert keine
Kalenderrechte an, liest keine vorhandenen Kalendereinträge und speichert nicht
direkt. Unter dem unveränderten iOS-26-Deployment übernimmt EventKitUI den
bewussten externen Save im nativen Editor. Ende nach zwei Stunden ist ein
veränderbarer Vorschlag; es gibt keinen aus Completiondaten abgeleiteten Ort.

MovieNightCalendarPresentationModel besitzt einen Versuch bis zum echten
sheet.onDismiss. Tokenrelay und SaveReceipt gehören immer zum ursprünglichen
Editor. Der bestehende AppRatingHandoffCoordinator ordnet die Präsentation
hinter echten Ratingcheckpoints ein. Der Kalender reserviert vor Sheetpublikation
mit isPresented false; für bestehende register-Aufrufer bleibt true der Standard.
Der Representable meldet Montage ohne publizierte Viewmutation, onAppear prüft
erneut. cancelUnpresented löst ausschließlich eine nie montierte Reservierung,
ohne ein Sheetende zu behaupten. Montierte Editoren brauchen echtes onDismiss.
Beide Detailhosts verwenden denselben
persönlichen Ablauf; inneres Editorende und äußeres Kalender-Detailsheetende
bleiben getrennte Grenzen. Bei wartender globaler Navigation gibt finishHandoff
den Coordinator erst nach dem tatsächlichen äußeren detailDidDismiss frei.
onDisappear bestätigt keinen Abschluss. Ein spät
gemeldeter tatsächlicher Save darf nur den ursprünglichen persönlichen Beleg
schreiben, keine neue Präsentation schließen oder im neuen Profil Erfolg melden.

MovieNightCalendarHistoryStore hält prozessweit den letzten bestätigten Beleg
je Gruppe/Mitglieds-UUID/Event-ID einschließlich Source und Zeitpunkt. Eine
eigene injizierbare atomare JSON-Dateipersistenz mit Read-back unter
personalPlanning/calendarHistory-v1.json bleibt vollständig außerhalb der
Night-Snapshots und Cloudqueues. Runtimefreigabe geht der Livepfadauflösung und
jedem Dateizugriff voraus; ein fehlender Read erzeugt keine Verzeichnisse.
Korruption/Versionsfehler sind kein leerer
Bestand; lokale Fehler nach externem Save werden getrennt gemeldet. Der Beleg
garantiert weder spätere Eintragsexistenz noch duplikatfreie Wiederholung.
PR 2 darf Eligibility und persönliche Lesebindung für eigene App-Erinnerungen
wiederverwenden, ergänzt dafür aber eigene Registrierungen und Lebenszyklen.

Verbindlich: Contracts/MOVIE_NIGHT_PERSONAL_PLANNING_CONTRACT.md. Native Builds,
Warnungs-/Testläufe und tatsächliche Geräte-/Accessibilityabnahme sind hier
ohne Swift/Xcode offen. Bestehende Domainbesitzer, fünf Tabs, Navigation,
Entwürfe, Syncqueues und Konfiguration bleiben erhalten.

## TMC-QUALITAET – PR 7/7: lokale Personenfakten mit geteilter Arbeit

PersonPopularityStore bleibt MainActor-besessener lokaler Cache. Sein
PopularityRecord trägt optionalen lastKnownPopularity, observedAt und
lastFailureAt. Der manuelle rückwärtskompatible Codec liest das bisherige
Format unter FilmFreaks.personPopularity.v1; nur erfolgreiche Altbeobachtungen
begründen observedAt. Fehler behalten eine eigene sechs Stunden lange Sperre.
Erfolgsfrische endet bei 30 Tagen. Der synchrone Snapshot liefert verwendbare
last-known-Werte für lokale Sortierung; isFreshSuccess beurteilt getrennt die
tatsächliche Vollständigkeit. Eine echte erfolgreiche Null bleibt gespeichert.

Die per Init injizierten Defaults, Uhr und Transport ermöglichen vollständig
lokale Konstruktion. Neue Seeds werden vor einer gebündelten Dictionaryzuweisung
validiert und anhand ihres belegten Datums übernommen, auch wenn Werte sinken.
Unbekannt datierte Seeds ergänzen ausschließlich fehlende last-known-Werte.
Ein veränderter Bulk führt genau eine Publikation und Persistenz aus. Es gibt
keine Inventur-/Start-/Timerrevalidierung aller Personen.

PersonPopularityRequests verwaltet eine FIFO aus Datenjobs, je ID einen Flight
mit Token und zugehörige Consumer-Continuations. Höchstens sechs tatsächliche
Transporttasks sind aktiv. Consumerabbruch entfernt nur die eigene Wartemenge;
unbegonnene Jobs ohne Verbraucher starten nicht. Ein begonnener Flight darf
seinen lokalen Cacheabschluss liefern. Eine bei Start erfasste Personversion
verhindert, dass Erfolg/Fehler nach einem inzwischen angenommenen neueren
datierten Seed noch schreiben. Die erfasste Startzeit unterscheidet dabei einen
streng älteren Cachebeleg von einer neu beobachteten Antwort: Ein alter
Cachebeleg darf einen tatsächlich später begonnenen Request nicht blockieren.
Zeitgleich angenommene neue Seeds bleiben durch ihre Version geschützt.
Das Personenbudget ist von Film-/Planungsjobs getrennt.

MovieMetadataRepositoryResult enthält detailsObservedAt. Der vollständige
Detailcache übernimmt sein ursprüngliches createdAt, ein neuer Transport erfasst
die injizierte Uhr unmittelbar nach der Detailantwort und schreibt genau dieses
Datum. Geteilte Repositoryarbeit liefert denselben vollständigen Resultwert.
Die Coordinator-Abhängigkeit ingestPopularityFromCredits erhält Credits und
optionales Datum. Der bestehende PR-6-Seed-Sink reicht dessen observedAt jetzt
weiter; GoalsView verwendet bereits ausschließlich diesen Nachlauf. Allgemeine
Repositoryprofile, Filmfelder, CloudKit und Refreshbesitzer bleiben erhalten.

StatsPopularityClient.using konstruiert denselben Adapter mit einem lokalen
Store. preload wartet tatsächlich auf geteilte Arbeit, prüft Consumerabbruch
und meldet nur frische erfolgreiche Personfakten als vollständig. Der Liveadapter
öffnet den Singleton erst bei tatsächlicher Nutzung. StatsViewModel-Pipeline,
lokale Erstpublikation, PendingOrder, Häufigkeitsgleichstände und UI-Rechte
verbleiben unverändert bei den bestehenden Statistikbesitzern.

Die Qualitätsserie ist im Quellstand umgesetzt; native Abnahme bleibt offen.
Quelle, Tests und Paketprüfungen belegen keine gemessene Laufzeitverbesserung.
Durchgehende Abnahme: SERIES_ACCEPTANCE.md; Details: PR_NOTES/TMC_QUALITAET_PR7.md.

## TMC-QUALITAET – PR 6/7: optionale Nachläufe ohne Refreshbesitz

MovieStore besitzt OptionalCastMetadataEnrichmentOwner und
OptionalGoalsMetadataEnrichmentOwner. Beide erfassen endliche Wert-Snapshots,
teilen passende laufende Arbeit und führen zusätzliche Ziele in höchstens einem
wartenden Snapshot zusammen. Selbst erzeugte Moviepublikationen lösen keinen
weiteren Lauf aus. Castinit und erfolgreiche Movie-/Ratingsreads verwenden
denselben Besitzer; ein Gruppen-/Runtime-/Reparaturwechsel entwertet ihn sofort.
Der Vergleich der Lauf-ID verhindert, dass ein später alter Abschluss einen
neueren Besitzerzustand entfernt. Ein nicht abbrechbarer Transport darf auslaufen.

OptionalMovieMetadataService ist der gemeinsam verwendete MainActor-Besitzer
einer FIFO-Datenjobqueue für genau diese optionalen Credits-/Detailsendpunkte.
Es gibt höchstens drei Worker-Tasks und damit drei tatsächliche Netzaufrufe
insgesamt; keine Task je Film und kein Semaphore. Endpoint und TMDb-ID sind der
geteilte Flight-Schlüssel. Request.sourceID hält dagegen die Quellenidentität
eines Verbrauchers und seine Beobachtungsbelege getrennt. Das Planungssystem
und sein 20er-Batchlimit bleiben eigenständig. Der optionale Dienst besitzt keine
zweite Filmsammlung, Domainqueue oder Verantwortung für Cloudrefreshreceipts.

OptionalMovieMetadataContext hält den ursprünglichen vollständigen
MovieRatingWriteContext, cloudRefreshRuntimeID, GroupContextStore-Routingrevision
und die optionale Reparatur-/Invalidierungsgeneration. Zulassung, unbeschädigter
Cache und ausbleibende Reparatur werden erneut geprüft. Der lokale
OptionalMovieMetadataSourceState wird an den vorhandenen ListendidSets auch bei
Cache-/Cloudübernahmen fortgeschrieben: Entfernen/Wiedereinsetzen, Listenlage,
TMDb- und Gruppenzuordnung ändern Quellenrechte; eine eigene Castrevision ändert
sich zusätzlich bei Caständerungen. Ratings, Datum/Ort und fachfremde Metadaten
entziehen einer sonst überlebenden Quelle keine Rechte.

Gruppen-/film-/listenbezogene Quellen-UUIDs mit TMDb-/Gruppenzuordnung werden
lokal in den vorhandenen Defaults erhalten und beim erneuten Laden derselben
überlebenden Quelle wiederverwendet. Eine neue Aktivierung allein ist keine neue
Quellenidentität; ihre Veröffentlichungsrechte bleiben durch den vollständigen
Kontext getrennt. Entfernen/Wiedereinsetzen, Listen- und Quellenwechsel erzeugen
neue UUIDs. Castrevisionen bleiben flüchtig und sind reine Veröffentlichungsrechte.

Nach dem Await werden die vollständigen aktuellen Modelle frisch aufgelöst.
Cast prüft zusätzlich seine ursprüngliche Castbaseline/-revision und schreibt
nur nichtleere Castwerte. GoalsMetadataEnrichment wendet weiterhin ausschließlich
angeforderte Genre-/Keyword-/Regisseurfelder an und lässt zwischenzeitlich
veränderte Zielfelder gewinnen. Pro Liste beziehungsweise Goalsbatch erfolgt
höchstens eine veränderte Zuweisung. Die vorhandenen didSet-, Dirty-Journal- und
Persistenzgrenzen bleiben wirksam; isApplyingCloudUpdate wird für optionale
Patches nicht gesetzt. Ein Journalfehler bleibt ein Fehler.

Beobachtungsbelege sind lokale Metadaten: Fehler sperren dieselbe
Quelle 15 Minuten, alle erfolgreichen Antworten 24 Stunden, einschließlich
erfolgreich leerer Credits oder unvollständiger Details. Erst ein späterer
äußerer Trigger kann neu anfragen. Neue sourceID umgeht alte Belege; derselbe
noch laufende Endpunkt kann weiterhin geteilt werden. Kein Timer und keine
selbst ausgelöste Retrykette entstehen. observedAt bezeichnet die tatsächliche
Transportrückkehr und bleibt bei Belegwiederverwendung erhalten. Der Seed-Sink
bekommt diesen Zeitpunkt ohne zusätzliche Personrequests; der Liveadapter nutzt
noch die bisherige PersonPopularityStore-Politik. PR 7 ändert deren Frische.

OptionalMovieMetadataReceiptStorage persistiert ausschließlich negative Belege:
Endpoint, TMDb-ID, stabile sourceID, Fehler, erfolgreich leere Credits oder
erfolgreiche Details ohne alle fünf Goalsfelder, observedAt und retryAfter.
So gelten 15 Minuten beziehungsweise
24 Stunden auch über Neustarts. Erfolgreich leere Credits werden ohne Cast-/
Crew-/Personpayload rekonstruiert; vorhandene Legacynamen bleiben geschützt.
Vollständig für Goals leere Details werden als minimale erfolgreiche Antwort
ohne Genre-/Genre-ID-/Keyword-/Keyword-ID-/Regisseurpatch und ohne Seeds geladen.
Erfolgreiche vollständige Antworten bleiben ausschließlich im RAM. Ablauf wird
nur an äußeren Triggern geprüft. Der Livedienst öffnet seine Defaults erst nach
Runtimezulassung; injizierte Tests müssen ihre lokale ReceiptStorage ausdrücklich
übergeben. Der wirkungslose Dienst und gewöhnliche Servicetests öffnen nichts.

Dependencies erlauben isolierte Transporte, Automatikfreigabe, aktuelle Zulassung
und Seedübergabe. Ohne Injektion bleiben isolierte Starts am wirkungslosen Dienst;
Livezugriff wird zusätzlich durch DataSafetyRuntime begrenzt. Pflichtrefresh,
Baseline-/Readreceipts, zentrale Recoveryreihenfolge und sämtliche Rating-/
Completionverträge behalten ihre vorhandenen Besitzer. Native Builds und Tests
bleiben ohne Swift/Xcode hier offen. Details: PR_NOTES/TMC_QUALITAET_PR6.md.

## TMC-QUALITAET – PR 5/7: Actor-besessener, flüchtiger Diskindex

ImageCacheStore hält ImageCacheDiskInventory als ausschließlich Actor-besessenen
Wert. ImageCacheDiskAccess ist eine kleine synchrone Sendable-Dateigrenze;
Uhr und Dateizugriffe sind injizierbar. Ein zulässiger Write beziehungsweise
Diskhit versucht genau eine Initialinventur je Epoch. Ein Inventurfehler sperrt
weitere Diskwrites in dieser Epoch, statt einen unvollständigen Gesamtbestand
als null zu behandeln oder ständig neu zu scannen. Keine Indexdatei entsteht.

Der Index zählt reguläre, nicht versteckte Dateien direkt im vorhandenen
Bildcacheverzeichnis. Writes ersetzen bekannte Größen erst nach Erfolg;
Diskhits übernehmen ihre tatsächliche Bytezahl und setzen Recency auf das
Maximum aus bisherigem Datum und injizierter Uhr. Datumswrites sind best effort.
Bei Druck sortiert ausschließlich dieser bekannte Bestand nach Datum und
lexikografischem Dateinamen. Jeder Kandidat wird einmal versucht. Nur bestätigte
Löschung oder gezielt frisch bestätigte Abwesenheit entlastet den Index; bei
anderen Fehlern bleibt die Schuld bestehen. Einzelne Read-/Deletefehler erlauben
eine Pfadprüfung ohne gecachte URL-Ressourcenwerte, keine Vollinventur. Neue
fremde Dateien ohne Cachezugriff werden erst in der nächsten Epoch erfasst.

250 MiB bleiben Standard, kleinere Budgets sind unverändert möglich. Nullbudget
und größere Einzelbilder überspringen Write und Trim; vorhandene andere Bilder
bleiben dabei erhalten. Raw-RAM und PreparedImageMemoryCache behalten ihren
bisherigen Besitz und ihre Budgets. Diskfehler lassen erfolgreiche Quelldaten
für RAM, Preparer und Verbraucher verwendbar. Die Settingsmessung aus PR 4
verwendet weiterhin unabhängige echte Dateibytes, keine Indexschätzung.

Alle Inventuren und Mutationen laufen ohne await innerhalb desselben Actors.
Die vorhandene Epoch-/DataFlight-ID-Prüfung steht vor Write und Wartung; bis
zur tatsächlichen Mutation wird nicht suspendiert. removeAll entwertet beide
Flightarten, beide RAM-Ebenen und den Index und entfernt den Diskbestand best
effort in einem ununterbrochenen Actorabschnitt. Kein alter asynchroner Scan
kann diese Grenze überleben. Ein vor Clear gehaltenes Netzresultat verliert
bereits vor der nächsten möglichen Wartung seine Rechte. Bei fehlgeschlagenem
physischem Clear wird der Rest in der nächsten Epoch erneut inventarisiert.

PreparedImageKey, Hashnamen, Cachepfad, Requestsharing, Verbraucherabbruch,
Downsampling und +PreparedImages bleiben unverändert. Die isolierte Livequelle
bleibt auch bei injiziertem Verzeichnis vor RAM und Disk gesperrt. Neue Tests
verwenden temporäre Dateien, kontrollierte Quellen/Preparer und gezählte
Dateizugriffe. Zählerassertionen prüfen Arbeit statt Laufzeit; native Ausführung
ist hier ohne Swift/Xcode offen. Keine Provider-, Domain-, Sync-, Runtime- oder
Projektkonfigurationsänderung. Details: PR_NOTES/TMC_QUALITAET_PR5.md.

## TMC-QUALITAET – PR 4/7: IO-Grenze und Veröffentlichungsrechte der Cacheanzeige

Die Cacheanzeige behält ihre bestehende Definition: reguläre, nicht versteckte
Dateien rekursiv unter genau ImageCacheStore und TMDbMetadata, mit logischen
Dateigrößen statt RAM- oder gesamter Appbelegung. Die Messung erstellt keine
Verzeichnisse. Fehlende Verzeichnisse liefern null Bytes; echte Enumerations-
und Attributfehler bleiben in einem kleinen vollständigen, teilweisen oder
fehlgeschlagenen Ergebnis erkennbar. Bereits lesbare Bytes sind bei Teilfehlern
ein ausdrücklich unvollständiger Wert, kein bestätigter Gesamtbestand.

Der injizierbare Messworker überbrückt auf eine eigene serielle Utility-Queue.
Enumeration und Dateiattribute laufen dort tatsächlich außerhalb des MainActor;
ein nonisolated-Rechner oder ein gewöhnliches Task allein ersetzt diese Grenze
nicht. MainActor besitzt nur die kleine Koordination, Zustandsveröffentlichung
und ByteCountFormatter-Ausgabe. Bestehende synchrone Rechnerzugänge bleiben für
ihre isolierten Tests erhalten; Settings verwendet ausschließlich den Worker.

SettingsCacheService besitzt prozessweit eine Bereinigungsgeneration, die
Löschsperre und den gemeinsam nutzbaren laufenden Messauftrag.
SettingsCacheViewModel besitzt je Ansicht die aktive Lebenszeit und eine
Requestkennung. Er beobachtet den Service nur während der Sichtbarkeit mit
schwacher Rückreferenz. Jede Ergebnisübernahme prüft Lebenszeit, Request und
Generation, bevor sie Wert oder Loader verändert. Disappear entwertet diese
Rechte und beendet nur den lokalen Verbraucher. Ein weiteres Fenster darf
denselben laufenden Read weiterhin verwenden. Ein erneutes Öffnen erhält neue
Rechte; alte Abschlüsse erhalten sie auch dann nicht zurück.

Eine angenommene Bereinigung sperrt weitere Taps synchron vor der ersten
Suspension und entwertet alle älteren Messungen. Der Service besitzt ihren
Abschluss unabhängig vom auslösenden View. Die vorhandene Reihenfolge bleibt:
ImageCacheStore, MemberAvatarImageCache mit ausschließlich RAM-Varianten,
TMDbMetadataCacheFileStore und URLCache. Nach dem Ablauf gibt eine neue
Generation den anschließenden Read frei. Mehrere Fenster verwenden diese
gemeinsame Grenze; kein während der Bereinigung gelesener Altbestand erhält
später neue Veröffentlichungsrechte. Die neue Messung darf bereits wieder
angelegte legitime Cachedateien zeigen. Es gibt keinen künstlichen Nullwert.

Die bestehenden Void-/best-effort-Lösch-APIs werden nicht umdefiniert.
Bereinigung ausgeführt benennt ihren Abschluss neutral; eine fehlgeschlagene
oder unvollständige Nachmessung bleibt sichtbar. Avataroriginale und sämtliche
Domain-, Bewertungs-, Entwurfs- und Journaldateien werden weder inventarisiert
noch neu gelöscht. Keine Änderung der Cachewartung aus PR 5, der Runtimepolicy,
von CloudKit, Datenformaten, Navigation, Refresh oder Projekt-/Buildkonfiguration.
Die Settingsfactory entscheidet vor Live-Singletonzugriffen über Isolation;
isolierte Hosts verwenden einen konstant fehlgeschlagenen Leser und eine
ressourcenfreie Bereinigung statt produktiver Ressourcen.

Kontrollierte Leser und Abschlussgrenzen prüfen Teilfehler, Off-Main-Dateiarbeit,
Lebenszeitwechsel, mehrere Fenster, Doppeltaps und veraltete Reads nach einer
Bereinigung. Temporäre Dateien prüfen erhaltene Original-/Domain-/Draft-/
Journalbytes und nachträglich neu entstandenen Cachebestand. Bestehende Tests
bleiben erhalten. Native Builds, Warnungs- und Testprüfung bleiben ohne
Swift/Xcode offen; der Lieferumfang trennt diese von tatsächlich ausgeführten
Quell-/Paket-/Installerchecks. Details: PR_NOTES/TMC_QUALITAET_PR4.md.

## TMC-QUALITAET – PR 3/7: prozessbesessene Präsentationsgrenze

AppStartupPresentation ist ein kleiner MainActor-Präsentationsbesitzer ohne
Domainabhängigkeiten. FilmfreaksLiveAppEnvironment hält genau eine Instanz;
Fenster leihen sie über AppStartupPresentationHost. Der Host behält seinen
Content bedingungslos im ZStack. Weder Shell, StateObjects, Navigation noch
Stores erhalten eine neue id oder werden zum Freigabezeitpunkt neu aufgebaut.
SplashView ist reine statische Marke ohne State, Task oder verzögerte Callbacks.

AppShellView.onLocalSetup wird am Ende von appear aufgerufen: nach lokalem
Modellbinding, Handoffregistrierung und navigation.activate. Davor darf die
Präsentation nicht freigeben. Ein erstes zulässiges Fenster startet genau eine
injizierte Animationsgrenze. Die Livegrenze verwendet withAnimation mit
easeOut(0.2) und completionCriteria removed. opacity wird sofort Zielwert null;
phase bleibt fading und isReady false bis zur tatsächlichen Completion.
Die Freigabe entfernt den Splash mit identity-Transition in einer Transaktion
mit disablesAnimations. Kein weiterer animierter Entfernungsübergang deckt die
bereits freigegebene Shell ab. Hit-Testing und Accessibility des Shellinhalts
folgen derselben Präsentationsfreigabe.

Die Zustandsmaschine hält Fenster-IDs und einen Generationstoken, keine Views.
Animationsänderung und Completion erfassen den Besitzer schwach. Weitere
Fenster starten keine parallelen Abläufe. Verschwindet ein anderes Fenster,
bleibt die Completiongrenze bestehen. Verschwindet der Presenter, werden alle
noch vorhandenen Deckflächen ohne Animation entfernt und der Prozess endgültig
freigegeben. Damit hängt ein späteres Fenster nicht von einem verschwundenen
Animationshost ab. Reduce Motion beim lokalen Mount oder während des Fades
beendet denselben Zustand ohne Animation und entwertet die alten Callbacks.
Die Livepräferenz wird ausschließlich gelesen; isolierte Hosts dürfen lokal
reduceMotionOverride injizieren. Es gibt keinen Aktivierungsreset und keinen
Timeout, Sleep, Task, Timer, Refreshaufruf oder neuen Readinessbegriff.

Die reale Shell-Fixture verwendet denselben Host mit einer sofortigen Grenze;
nur -shell-ui-hold-startup-completion hält dessen Abschluss explizit an.
isReady bleibt fixture.isReady UND presentation.isReleased. -shell-ui-hold-ready
und vorhandene lokale Datenvorbereitung bleiben unabhängig steuerbar. Die neue
opt-in Statuszeile im tatsächlichen Quickstartsheet liest lediglich dessen
vorhandenen Owner und die injizierte Inbox. Sheetende, Pushhandoff und sämtliche
Bewertungscheckpoints werden weiterhin von ihren bisherigen Besitzern geliefert.
Die Fixture erzeugt keine FilmfreaksLiveAppEnvironment. Zwölf neue Unit- und zwei
neue UI-Tests ergänzen die unveränderten bestehenden Regressionen. Native
Ausführung bleibt ohne Apple-Toolchain offen; kein Messgewinn wird behauptet.

## TMC-QUALITAET – PR 2/7: adaptive Timelinepräsentation

TimelineCardPresentation ist die unveränderliche lesende Projektion für sichtbare
Texte und das zusammenhängende Kartenlabel. Datum wird mit lokal übergebener
Locale, Kalender und Zeitzone formatiert; nil heißt Datum unbekannt. Nichtleere
Orte bleiben unverändert, leere/fehlende Orte entfallen. Die bestehenden
groupAverage-/displayAverage-Funktionen und alle drei Bewertungsoptionen
bestimmen denselben optionalen Wert für Oberfläche und VoiceOver.

TimelinePosterCardView misst über onGeometryChange ausschließlich seine Breite
und eine verborgene vollständige TimelineCardInformationView. Diese Messfläche
hat keine Bilder, Aktionen, Scrollkoordinaten oder Accessibilitykinder. Ihre
Ergebnisse sind an Breite, Projektion, Schriftgröße, Schriftentwurf und Dichte
gebunden; sie verändern keine Domainwerte. Eine geänderte Komposition verändert
die Messgrundlage nicht. Die reine TimelineCardLayoutPolicy entscheidet:
Accessibility immer vertikal; sonst nebeneinander ab 240 + 320 × Schriftfaktor
+ zweimal Padding + Zwischenraum. Unterhalb dieser Grenze bleiben ab xxLarge
oder unter 300 Punkten breite Karten vertikal. Eine normale Überlagerung ist
nur zulässig, wenn die vollständige natürliche Information höchstens 36 Prozent
der Posterhöhe und höchstens 150 × Schriftfaktor Punkte benötigt.

AnyLayout erhält die gemeinsame Posterkomponente beim Wechsel zwischen Zeile
und Spalte. Die Informationsfläche wächst unabhängig von der Posterhöhe;
vertikale Poster sind höchstens 360, seitliche höchstens 280 Punkte breit.
TimelineCardInformationView verwendet natürliche Texthöhen und ViewThatFits für
Metadaten; Accessibility-Schrift stapelt Datum und Ort ausdrücklich.
DisplaySettings liefert Metriken, Rundungen und Schriftentwurf. Die opake
sekundäre Systemfläche und MovieRatingCardStyle.border verwenden die bestehende
Oberflächen-/Kontrastbasis, ohne neuen Material- oder Blurpfad.
Die dunkle Informationsbasis auf dem Poster wird bei reduzierter Transparenz
oder erhöhtem Kontrast vollständig opak. Bereits vor der ersten Breitenmessung
reserviert das Seitenverhältnis einen tatsächlichen begrenzten Posterplatz.

TimelinePosterViewport trennt statisches und bewegtes Rendering vor der
Geometrieabfrage. Bei reduzierter Bewegung wird nur die Viewportgröße gelesen;
es gibt keine frame(in:)-Abfrage und keinen Parallaxüberhang. Nur der bewegte
Zweig liest die bestehende timelineScroll-Koordinate, begrenzt den Offset und
fordert denselben vorbereiteten Posterpfad mit mindestens 70 Punkten Überhang
an. Beide Zweige bleiben zugeschnitten; der bekannte Filmicon-Fallback bleibt.

Die ganze Karte bleibt das Label des bestehenden NavigationLink. Poster und
Messfläche sind dekorativ; das Kartenlabel ignoriert untergeordnete Elemente
und spricht ausschließlich die gemeinsame Projektion. TimelineMovieDestination,
aktuelles Storebinding, Ablehnung veralteter Aktivierungen, Snapshotbuilder und
ViewModel bleiben unverändert. Keine neuen Stores, Routen, Sheets, Tasks,
Persistenz-, CloudKit- oder Projektkonfigurationsänderungen. Die PR-1-Helfer und
Bewertungsabläufe bleiben erhalten. Native Hostingtests müssen gemountete
Karten nach den Geometriecallbacks prüfen; eine erste synchrone sizeThatFits-
Messung allein belegt die endgültige Komposition nicht. Abnahme und offene
Apple-SDK-Prüfungen: PR_NOTES/TMC_QUALITAET_PR2.md und VALIDATION.md im ZIP.

## TMC-QUALITAET – PR 1/7: gemeinsames lesendes Bewertungslayout

MovieRatingAdaptiveGrid verwendet ein kleines eager SwiftUI-Layout für höchstens
zwei gleich breite Spalten. Die angebotene Containerbreite, skalierte
Mindestspaltenbreite und Dynamic Type bestimmen die Anordnung; Accessibility
erzwingt eine Spalte. Jede Zeile übernimmt die größte natürliche Kinderhöhe.
Es gibt keine Geometry-State-Rückkopplung, neue Tasks, Scrollhosts oder Domainbesitzer.
ForEach-Kriterien behalten ihre Identität und Reihenfolge beim Größenwechsel.

MovieRatingReviewerIdentityView teilt den vollständigen Mitgliedskopf zwischen
Karte und Reader. Bestehende Hosts und Rezensionsrouten bleiben bestehen.
MovieRatingCardStyle übernimmt die vorhandene Material-/Opak-Regel des Readers
und verstärkt bei erhöhtem Kontrast die Ränder. Layoutmetriken, Rundungen und
Schriftentwurf kommen aus DisplaySettings. MovieRatingAccessibility liefert die
von den Kriterien- und Kennzahlviews verwendeten vollständigen VoiceOver-Labels.
Dekorative Segmente und doppelte Avatarbeschriftungen werden nicht vorgelesen.

Berechnung und MovieRatingGroupSummary, Stores, Entwürfe, Checkpoints, Save-/Sync-
und Mehrfenstergrenzen bleiben unverändert. Die Warnungsbereinigung bleibt
bytegleich erhalten. Neue lokal injizierte Hosting-/Labeltests unter RatingQuality
ergänzen unveränderte bestehende Tests. Vertragsdetails: Contracts/QUALITY_CONTRACT.md;
Abnahme und tatsächliche Prüfgrenze: PR_NOTES/TMC_QUALITAET_PR1.md und VALIDATION.md
im Lieferpaket. Native Typ-/Build-/Test-/VoiceOverprüfung bleibt ohne Xcode offen.

## TMC-WARNUNGEN-83 – PR 2/2: ausdrückliche Callbackzuständigkeit

Die bestehende Refresh-Abschlussclosure besitzt ihre fünf Domainreferenzen
außen ebenso schwach wie der innere MainActor-Task. Ihr Körper bleibt exakt
erhalten: Erfolg prüfen, Push freigeben, ursprünglichen Kontext erfassen,
Completion-Recovery abwarten, Besitzer und Kontext prüfen, Poll-Recovery
abwarten. Die dauerhaften Environment-/Storebesitzer ändern sich nicht.

Sieben lokale Handoff-Aktionen tragen den erwarteten MainActor-/Sendable-Typ;
Zulassungen bleiben live gelesene Bedingungen im ursprünglichen Aktionskörper.
Die Poll-Editor-Schließaktion erhält nur eine lokale isolierte Wrapper-Closure,
keine fachfremde Signaturänderung. Bewertungscheckpoint, Verwerfentscheidung,
Registrierung und tatsächliches Sheetende bleiben maßgeblich.

Der lokale Fortschrittscallback ist ausdrücklich asynchron, MainActor-isoliert
und Sendable, mit eigenem schwachem self-Capture. Sein Aufrufer wartet ihn
weiterhin ab; es gibt keinen zusätzlichen Task oder neue Veröffentlichungsrechte.
Token-/Cancellationprüfung und completed-/Merge-/receive-Reihenfolge bleiben
erhalten. Der Recoveryjournalaufruf verwirft nur seinen Rückgabewert ausdrücklich;
Fehlerweitergabe und Queueverhalten ändern sich nicht.

Alle PR-1-Domainänderungen und deren Tests bleiben bytegleich. Bildgültigkeits-
Callbacks sind bereits durchgehend `@MainActor @Sendable`; ohne reproduzierte
Compilerdiagnose wird der Bildpfad nicht umgebaut. Drei neue Tests verwenden
den vorhandenen isolierten Refreshkoordinatorzugang für die tatsächliche
Abschlusszustellung; die Liveumgebung wird für Tests nicht geöffnet. Bestehende
Recovery-/Handoff-/Metadaten-/Bild-/Journalregressionen bleiben erhalten.
Projektkonfiguration und Fachverträge ändern sich nicht. Native Builds, Tests,
abschließender Diagnosevergleich und Bilddiagnose bleiben ohne Swift/Xcode offen.
Details: `PR_NOTES/TMC_WARNUNGEN_83_PR2.md`.

## TMC-WARNUNGEN-83 – PR 1/2: explizite Isolation reiner Extensions

Die 13 betroffenen Extensions der bereits `nonisolated` deklarierten
MovieNights-Werttypen tragen dieselbe explizite Deklaration. Damit gehören
Termin-/Antwort-/Schedulingprüfungen, Aktivitätsprojektionen, Poll-Baseline-
und Filmübernahmelogik sowie die sieben manuellen Codable-Grenzen zur reinen
Domain. Codec-`CodingKeys`, `knownKeys` und erreichbare Helper sind berücksichtigt;
die bestehenden Helper sind bereits ausdrücklich nicht actorisoliert.

Ausschließlich die Extension-Deklarationen ändern sich in Produktionscode.
Alle Körper, gespeicherten Werte und Formate bleiben erhalten. Persistence-
Actors und MainActor-Stores/-Services behalten ihre Zuständigkeiten. Es gibt
keine neuen Tasks, Hops, Isolation-Ausnahmen oder geänderten Buildsettings.
Fachverträge und sämtliche Kontext-/Aktivierungs-/Routinggrenzen gelten weiter.

Die Regression in `filmfreaksTests/MovieNights/DomainIsolation` ruft eine
synchrone generische Codable-Grenze und repräsentative reine Fachprüfungen
innerhalb eines eigenen Actors auf; lokale Codecs, vollständige Wertgleichheit
und `assertIsolated()` sichern den beabsichtigten Aufrufkontext. Bestehende
Tests bleiben unverändert. Ohne Swift/Xcode sind native Typprüfung, Builds,
Tests und der konkrete Diagnosevergleich weiterhin offen. Details und
Abnahme: `PR_NOTES/TMC_WARNUNGEN_83_PR1.md`.

## TMC-PLANUNG-PR 12/12 – gemeinsame Streamingentscheidung

Die vorhandene flüchtige MovieSelectionFilterSession bleibt Besitzer der lokalen
Wahl. Streamingkriterien und Providerfakten sind kleine Werte; reine
dreiwertige Auswertung, lokale Cachearbeit, begrenzte Netzprüfung und SwiftUI
bleiben getrennt. MovieStore/MovieNightStore und der appweite Refresh behalten
ihre bisherigen Zuständigkeiten. Die persönlichen Anbieterpräferenzen werden
nur über den bestehenden Store gelesen und ausdrücklich kopiert, niemals durch
Planungsfilter geschrieben oder als Gruppenabonnement interpretiert.

Provider- und Angebotsartenmengen werden jeweils ODER verknüpft; Genre,
maximale Laufzeit und Streamingdimension gelten gemeinsam per UND. Ein
aktivierter Filter mit ungültiger Region oder leerer Anbieter-/Artenmenge wird
validiert und erzeugt keinen ungefilterten Ersatzpool. Ein Katalogwert beweist
kein Filmangebot. Region und echte Cachezeit gehören zur Faktenentscheidung;
Providerfrische wird beim ausdrücklichen Prüfen erneut gegen die aktuelle Uhr
bewertet. Stale positive und negative Werte bleiben zuletzt bekannt und sind
kein aktueller Verfügbarkeitsbeweis. Ein frischer erfolgreicher leerer Read
ist dagegen ein belegter Nichttreffer.

Die Sitzung verwendet den vorhandenen PR-11-Dienst für bewusste endliche
Filmbatches. Regionswechsel sind echte Verbrauchergenerationen, auch bei
DE → AT → DE. Öffentlich nutzbare Cachewerte können geteilt werden; abgelaufene
Veröffentlichungsrechte bleiben abgelaufen. Die Katalogauswahl hat eine eigene
begrenzte, deduplizierte Lesegrenze und keine Zeilenrequests. Sie öffnet weder
einen zweiten persönlichen Präferenzspeicher noch eine zweite Domainqueue.

Klassisches Roulette friert den tatsächlich zulässigen Pool beim Spinstart ein.
Eine ausdrückliche Ergebnisaktion muss die aktuelle Filter-/Regions-/Pool- und
Aktivierungsgrundlage erneut prüfen. Zeitablauf oder ein Kontext-/Filterrundlauf
darf einen alten Gewinner nicht legitimieren. Null Treffer bleibt leer.
Der PR-09-Losentscheid verwendet weiterhin ausschließlich seinen veröffentlichten
und gebundenen Siegerpool; persönliche spätere Filter verändern ihn nicht.

Persistierte Domain-Schemas, Journals, CloudKit-Feldtypen/-indizes/-routing und
Projektkonfiguration ändern sich nicht. Bestehende PR-01–11- und Abschluss-
Cloudvoraussetzungen gelten in Development und Production weiter. Die Serie ist
im Quellstand vollständig; native Typprüfung, Builds, Tests, Geräte-/Accessibility-
und Mehrgeräteabnahme werden nur nach tatsächlicher Ausführung bestätigt.
Abnahme und Grenzen: PR_NOTES/TMC_PLANUNG_PR12.md, SERIES_ACCEPTANCE.md und
VALIDATION.md im Lieferpaket.

## PR-11-Testnachtrag 01 – vollständiger Hinweis für ältere Cachewerte

Die stale-Beschreibung nennt wieder keine aktuelle Netzprüfung und weiterhin
die ausdrückliche erneute Prüfbarkeit. Der vorhandene reine Filterprojektor
fügt unverändert den gespeicherten Stand hinzu. Die in PR 11 vereinfachte
Formulierung hatte die bestehende korrekte Textassertion verletzt.
Frische, Filterregeln, Cacheherkunft und IO-/Sitzungsbesitz ändern sich nicht;
keine Testerwartung wird abgeschwächt oder ersetzt. Die native Wiederholung
bleibt hier ohne Apple-Toolchain offen.

## TMC-PLANUNG-PR 11/12 – eigener begrenzter Metadatenverbraucher

Die bestehende Liveumgebung besitzt den gemeinsamen Planungsdienst. Er ergänzt
die PR-10-Faktenprojektion und erhält deren fensterbezogene Sitzung; er besitzt
keinen Movie-/User-/MovieNight-Store und keine Refreshkaskade. Bestehende
MovieMetadataLoadCoordinator-Instanzen und QuickAdd behalten ihre bisherige
Repositorylebensdauer. Das Requestbudget gilt ausschließlich den neuen
Planungstransporten und zählt Endpunkte, nicht Filme oder Taskgruppen.

Explizite Batches begrenzen unterschiedliche positive TMDb-IDs auf zwanzig.
Begrenzte Worker teilen einen gemeinsamen deduplizierenden Transportbesitzer.
Ein Permit bleibt bis zum tatsächlichen Ende des Transports belegt, auch bei
einem nicht kooperativen Abbruch. Verbraucherrechte sind davon getrennt;
abgebrochene bzw. veraltete UI-Aufträge veröffentlichen keine späten Ergebnisse.
Facts und Provider verwenden gemeinsam dasselbe Dreierbudget. Es gibt keine
automatische Folgeseite, keinen automatischen Retry und keine Zeilenrequests.

TMDbMetadataRepository verwendet frische vollständige Detailcachefakten oder
den eigenen planningFacts-Schlüssel. Der kleine Facts-Payload ist explizit
Schema 1. Strikte Filterreads behalten beschädigte/unbekannte Bytes; bestätigte
neue Cachewrites verwenden Write/Read-back. Diskzugriff bleibt im Cacheactor.
Schmale Fakten überschreiben keinen vollständigen Detailpayload. Anbieter-
Erfolg erhält eine optionale Herkunft im bestehenden Cacheumschlag. Ein Fehler
überschreibt keinen brauchbaren positiven Stand und erzeugt keinen bestätigten
Nichtangebotsnachweis. Fehlende Herkunft alter negativer Einträge ist unknown.

Die UI bindet Quellenrevision, Suche, Kriterien, Originalaktivierung und
Profil-/Mitgliedskontext an jeden Batch. Teilerfolge werden als kleine
Wertmengen veröffentlicht. Eine alte Antwort darf gruppenunabhängig im Cache
nützlich bleiben, aber keine veraltete konkrete Auswahl oder Navigation ändern.
PR 12 erhält eine regionsgebundene Provider-API mit Herkunft und Frische;
sichtbare Providerfilter werden hier nicht ergänzt. Domainpersistenz und
CloudKit-Routing, Rechte, Schema und Projektkonfiguration bleiben unverändert.

Gezielte isolierte Tests stehen neben den bestehenden Metadata- und
SelectionFilters-Suiten. Tatsächlich ausgeführte Prüfungen und verbleibende
native Typ-/Build-/Geräteabnahme stehen im Lieferpaket VALIDATION.md.

## TMC-PLANUNG-PR 10/12 – gemeinsame lokale Kandidatenfilter

SelectionFilters trennt kleine unveränderliche Candidate-Facts, exakte
Genrezuordnung, reine dreistufige Auswertung, cache-only Lesedienst,
MainActor-Präsentationssitzung und native Controls. Die bestehende Movie-UUID
bleibt Identität. Genre-IDs/abgebildete lokale Namen stehen sofort bereit;
Laufzeit und ergänzende Genres stammen nur aus brauchbaren bereits gespeicherten
TMDbMovieDetails. Movie erhält kein Laufzeitfeld und wird nicht kopiert oder
geschrieben. Fehlender Schlüssel, Lesefehler, fehlende ID und Cachefrische bleiben
unterscheidbar. Der strikte Filterread löscht oder repariert keine Cachedateien.

Bekannte positive TMDb-IDs werden außerhalb MainActor in begrenzten Blöcken
gelesen und Ergebnisse gebündelt übernommen. Wiederverwendete Schlüssel erzeugen
bei Suche/Filter/Resize keine weiteren Reads; keine Dateiinventur, Zeilentasks,
Netzwerkfunktion oder zweite vollständige Metadatenablage. Runtimeisolation sperrt
den produktiven Standardzugang; Tests injizieren lokale Quellen.
Ohne aktive Kriterien oder bei vollständig lokal erfüllbaren Genreprüfungen
startet kein Detailread; Laufzeit und offene Genres laden ausschließlich den
bereits vorhandenen Cachewert.

Eine Filterpräsentation besitzt ihre eigenen Werte sowie Originalkontext und
Generation. Gruppen-/Profilaktivierungen entwerten alte asynchrone Publikationen.
Roulette bindet Spin/Gewinner zusätzlich an die tatsächliche Poolrevision;
geänderte Filterpools erneuern keine Vorschlagsrechte. Gewählte Movie-IDs sind
von Suche/Kriterien getrennt. Veröffentlichte Film-Polls und deren Auswertung
kennen diese späteren lokalen Betrachterfilter nicht.

Die neue Film-Poll-Erstellung startet bei Backlog und Preset mit leerem
selectedMovieIDs-Satz; useSource verändert die Quelle, übernimmt aber keine
Filme automatisch. Explizite Wahlen bleiben unabhängig von späteren Kriterien
erhalten. Die bisherige automatische Presetvorwahl wird gezielt ersetzt;
Veröffentlichung, Commands und bestehende Persistenzgrenzen bleiben zuständig.

Bestehende Stores, Domainrefresh, Planning-/Poll-/Completionannahmen, persistierte
Schemas, CloudKit-Routing/-rechte und Rating-/Handoffbesitzer bleiben zuständig.
Keine neuen Schemaaktionen. Vollständiger Vertrag und PR-11/12-Anschluss stehen
in Contracts/MOVIE_NIGHT_SELECTION_FILTER_CONTRACT.md; native Prüfung bleibt offen.

## TMC-PLANUNG-PR 09 – Testnachtrag 01 vom 26.10.2026

- Der native Nutzerlauf bestätigt erfolgreiche Appkompilierung und laufende App, meldet aber drei getrennte Fehlergruppen. Ein exakt bereits gespeicherter früherer Wiederzulassungsauftrag darf nach einer neueren Zulassung ausschließlich den aktuell gelesenen vollständigen Pollstand bestätigen. Der Cloudadapter behandelt diese lesende Wiederholung jetzt idempotent; weder eine alte Baseline noch ein veränderter Auftrag erhält neue Schreibrechte.
- Die Filmübernahmeoberfläche beobachtet aktuelle Mitglieds-IDs unmittelbar. Eine tatsächliche Mitgliedschaftsänderung beendet unbestätigte Spins synchron, entwertet ihre Inputgeneration und verlangt erneute Prüfung. A → B → A erneuert keine Rechte. Reine Reihenfolge-/Namensänderungen erzeugen keine neue Entscheidungsgrundlage; festgehaltene Ergebnisse bleiben unverändert.
- Der Test für unbekannte Abschlussdaten scheiterte bereits beim Aufbau: Der gewöhnliche Testadapter verwendete den produktiven Writer, der Schema 999 zu Recht ablehnt. Ein ausdrücklich benannter Testeinstieg injiziert jetzt bereits vorhandene rohe Cloudfelder. Die eigentliche Übernahmesperre, fehlende Writes und der exakte Erhalt des unbekannten Felds werden weiterhin streng geprüft. Produktive Abschlussprüfung und Quarantäne bleiben unverändert.
- Zwei produktive Dateien und drei Testdateien geändert; gezielte Regressionen ergänzen die bisherigen Assertions. Keine Deaktivierung, abgeschwächten Erwartungen oder erhöhten Timeouts. Datenformate, CloudKit-Schema/-rechte, Projekt-/Buildkonfiguration und Appdaten bleiben unverändert. Ausgeführte Syntax-/Paket-/Installer-/Rollbackchecks stehen in VALIDATION.md des Nachtragspakets. Swift/Xcode/Simulator fehlen; native Testwiederholung bleibt offen.



## TMC-PLANUNG-PR 09/12 – Filmplan im gemeinsamen Übernahmebesitz

MovieNightFilmPollDecisionPool ist eine reine Projektion der aktuellen gültigen
Filmfavoriten und zulässigen Optionen. Sie begrenzt leader, tieChoice,
tieRoulette und noVotesRoulette ausdrücklich; Reihenfolge und Animation sind
keine Stimme. Die Filmoberfläche verwendet MovieRouletteSpinEngine und bestehende
Stage-/Resultbausteine. Änderungen an Poll, Stimmen, Kandidaten oder ursprünglicher
Aktivierung entwerten eine noch unbestätigte Spinentscheidung.

MovieNightPollFinalizationPlan bleibt der gemeinsame unveränderliche Replayplan.
Schema 1 beschreibt weiterhin die Datumübernahme, Schema 2 ergänzt filmDecision
mit ausgewähltem aktuellem MovieRef, Methode, eingefrorener Auswertung,
zulässigen Originalreferenzen und Eventbaseline. Die Originaloperation bleibt
über Intent, Claim, Eventcommit und finalen Receipt identisch. Ergänzende
filmApplications im beanspruchten Poll halten ausdrückliche frische
Zielzulassungen fest, ohne Film, Methode oder Zielidentität zu ändern.
Der bestehende Annahmebeleg sichert zuvor pendingFilmApplication lokal mit
Read-back. So kann ein verlorener Zulassungs-ACK dieselbe Autorisierung erneut
prüfen; ein neuer Retry bindet keinen anderen Film oder Baselinestand.

Der vorhandene Persistenceactor bestätigt dieselbe Snapshotdatei durch atomaren
Write und exakten Read-back. Der bestehende Cloudwriter liest Poll/Ballots,
geroutete aktuelle Movie-Records und Ziel-Event; Pollclaim und gezielter
Eventpatch verwenden serverseitige Recordversionen. Weder eine globale
Transaktion über Poll/Event noch eine neue serverseitige Erstellerrolle wird
behauptet. Quellen-/Aktivierungs-/Account-/Routingprüfungen bleiben nach Awaits
verbindlich, und der vorhandene Domainrefresh bleibt der einzige Recoveryauslöser.

Ein angenommener Cloud-Filmclaim bleibt zunächst claimed/cloudPending und
belegt nur die ausstehende Zustellung; das lokale Event erhält noch keinen
Film oder Operationsnachweis. Erst der tatsächliche geroutete Cloudzielread
nach Event-CAS belegt den angewandten Auftrag. confirmFilmFinalizationTarget
übernimmt dann den tatsächlichen Eventstand mit Nachweis in den bestätigten
Snapshot; bestehendes Aktivitätsjournal, finales Resultat und ACK folgen erst
danach. Ein Serverkonflikt kann so keinen vermeintlich schon angewandten
lokalen Nachweis erzeugen.

Event-Planning Schema 2 hält eine separate Filmrevision und erhaltene
filmSelectionOperations. Der PR-01-Patch verändert den Terminbezug nicht und
erhält unberührte Notizänderungen, Antworten und gültige Festlegung. Ein bereits
vorhandener Operationsnachweis bestätigt den historischen Commit auch nach
späterem manuellem Filmwechsel; er erlaubt keinen erneuten Eventwrite.
Das ersetzt einen unzureichenden einzelnen letzten Operationstoken.

Snapshot 5, vorhandene Poll-/Ballotumschläge, CloudKit-payload-Stringfelder,
Group-Root-Parents und Queryindizes genügen. Unbekannte oder beschädigte neue
Plan-/Planningdaten bleiben erhalten und schreibgesperrt. Klassisches Roulette,
fünf Haupttabs, persistente Domain-Stores und Rating-/Sheet-/Mehrfensterhandoffs
bleiben erhalten. Native Swift-/Xcodeprüfung ist hier weiterhin offen.

## TMC-PLANUNG-PR 08/12 – flüchtige Filmabstimmung über vorhandener Domain

FilmPollUI/Create trennt Draft/Kandidatenprojektion, Modell, Picker, Vorschau und Formular. FilmPollUI/Detail trennt eigenes Ballotmodell, PR-07-Auswertung mit Namensprojektion, adaptive Posterzeile und Detailhost. MovieNightFilmPollFlowView verbindet ausschließlich IDs mit denselben geliehenen Stores; weder Domainkopie noch neuer IO-/Refreshbesitzer entsteht. Die gemeinsame Poll-Liste filtert die typisierte Art und erklärt unlesbare Inhalte weiterhin getrennt.

Erstellung bindet aktuelle Quellen und Zielabend vor dem Commit. Explizite Zielbestätigung wird bei dessen Änderung ungültig; ursprüngliche Sitzungsauthority bleibt unabhängig von frischer Aktionsauthority verbindlich. Der einmal erzeugte Command bleibt für Speicherprüfung erhalten. Eigene Stimmen verwenden ganzes submitted/withdrawn-Payload und exakte eigene Baseline. Keine Favoriten ist ausdrücklich submitted leer. Bestätigte Annahme stammt aus den vorhandenen Receipts, Pending/ACK aus dem bisherigen Store. Kein eigener Gewinneralgorithmus oder Eventwrite.

MovieNightFilmPollPresentation und die lesende MovieNightFilmPollLinkRoute halten Originalaktivierung und monotone Quellen-/Profillebensdauer. Lokale Kalender-/Preset-Sheets puffern Links bis onDismiss; die Shell wiederholt danach bestehenden Ratingcheckpoint und aktuelle Auflösung. Der vorhandene Poll-Schließschutz schützt flüchtige Eingaben einschließlich unsicherer Speicheraufträge, ohne Ratingentwürfe zu erzeugen. Lifecycle-/Workflow-Readfehler geben keine Abstimmfreigabe.

Die zwei bestehenden Pollrecordtypen samt payload String, groupId Queryable und Group-Root-Parent, Snapshot 5 sowie Journal-/Payloadversionen ändern sich nicht. Kein Public-Fallback für kontextlose UUID-Gruppen, keine CloudKit-/Rechteaktion. Kandidaten und Historie bleiben unabhängig von Sternen, Sichtung und Presets. PR 09 (Gewinnerübernahme/Los) bleibt offen. Isolierte Tests und manuelle Abnahme sind in PR_NOTES/TMC_PLANUNG_PR08.md dokumentiert; Swift-Typprüfung und native Tests fehlen hier weiterhin.

## PR-07-Testnachtrag 01 – echte Preset-Schreibgrenze in der Fixture

MovieNightFilmPollTargetTests prüft weiterhin, dass eine veröffentlichte
Filmabstimmung ihre kopierte Presetquelle und Originaloptionen nach Änderung/
Löschung des Presets sowie Änderung der Eventinformationen behält. Direkte
Zuweisungen an presetsByGroup sind jedoch kein haltbarer Preset-Schreibauftrag.
Bestätigte folgende Poll-/Eventoperationen dürfen den tatsächlich gespeicherten
Stand erneut veröffentlichen; die bisherige Fixture hatte nur die ursprüngliche
Presetanlage ausdrücklich gespeichert.

Die Fixture verwendet jetzt saveRoulettePreset und deleteRoulettePreset für den
ganzen Ablauf. Abgewartete Persistenz, strikter Read und Neustartprüfung belegen
die tatsächlichen Quelländerungen. Die ursprünglichen Fachassertionen bleiben
erhalten. Produktionsbesitzer, Merge-/Read-back-/Queuegrenzen, Snapshot-/Cloud-
Versionen und Projektkonfiguration ändern sich nicht. Das ist eine Testkorrektur,
keine neue Preset- oder Filmabstimmungsregel. Native Wiederholung bleibt offen.

## TMC-PLANUNG-PR 07/12 – typisierte Filmfragen im bestehenden Pollbesitz

MovieNightPollKind trennt date/film; die bereits opaken Umschläge tragen neue
Film-Inhalte Schema 1 ohne äußeren Versionswechsel. Typabhängige Decoder prüfen
bekannte verschachtelte Schlüssel konservativ. Unbekannte Varianten bleiben
verlustfrei und mutierbar ist nur ein vollständig validierter bekannter Inhalt.
Datumantworten und Favoritensätze haben getrennte Fachtypen. submitted mit leerer
Menge ist eine Antwort; withdrawn mit leerer Menge ist eine dauerhafte Rücknahme.

MovieNightFilmPollCandidates verwendet den RouletteBacklogIndex auf aktuellen
MovieStore-Werten. MovieNightFilmPollEvaluation enthält aktuelle Mitgliedschaft,
Originaloptionen, historische Stimmen und getrennte aktuelle Verfügbarkeit.
Keine IO/TMDb-/Storemutation in Wertprojektionen und kein zweiter Backlog.
MovieNightFilmPollCreationRequest hält den einmal gebauten Command für Retry.

Der vorhandene Store-/Persistence-/Journal-/Cloudpfad löst beide Varianten auf.
Ein Film-Poll referenziert einen existierenden Event derselben Gruppe; dessen
originalSuggestedMovie bleibt im fixen Inhalt als spätere Übernahmebaseline.
Ziel-Lifecycle und originale Authority/Quellenlease gelten über Annahme und
Cloudzustellung hinweg. Bestehende Event-/Abschlussreservierungen koordinieren
laufende Filmoperationen. Keine globale Poll-Einzigartigkeit und keine atomare
Transaktion über getrennte Cloudrecords wird behauptet.

Snapshot 5, bestehende Receipts/Queueeinträge, Recordtypen, Stringpayloads,
groupId-Queryindizes, Routing und Group-Root-Parent reichen aus. Neue
Filmoberfläche und verbindliche Eventfilmwahl folgen erst in PR 08/09;
Terminoberfläche/Terminübernahme bleiben auf date begrenzt. Die Terminliste
überspringt bekannte gültige Film-Polls; unbekannte Inhalte bleiben geschützt
lesbar statt zu vermeintlichen Terminfragen zu werden. Vollständige
Schema-/Altclient-/Abnahmegrenzen: MOVIE_NIGHT_POLL_CONTRACT.md. Native
Apple-Typprüfung und Testausführung sind hier ohne Toolchain offen.

## PR-06-Testnachtrag 01 – Zukunftsfixture und Snapshot 5

Die äußere Snapshotversion 5 ist seit PR 06 unterstützt. Der alte Poll-
Kompatibilitätstest verwendet deshalb Version 6 für die unverändert strikte
unsupportedVersion-Grenze. Der Byteerhalt wird nach abgewiesenem Read und Write
getrennt verlangt. Legacyversionen 1–3 entfernen auch pollFinalizations vollständig;
die leere Projektion darf weiterhin keinen Migrationswrite auslösen. Keine
Produktions-, Format-, Schema- oder Konfigurationsänderung.

## TMC-PLANUNG-PR 06/12 – Übernahme im bestehenden MovieNight-Besitz

PollFinalization trennt unveränderlichen Wertplan, bestätigte Actorpatches,
Quellenlease, Storekoordination und Adapter derselben Eventoutbox. Der Plan
enthält die gesamte frozen Auswertung und das exakte explizit festgelegte Event.
Er wird vor Cloudaktionen lokal bestätigt und im erfolgreichen Poll-CAS auf dem
Server vollständig gebunden. claimed/resolved sind Pollstatuswerte; Eventstatus
und PR-03-Festlegungsfakt bleiben unverändert. Kein Response-/Movie-/Ratingwrite.

Snapshot 5 und Dirty-Journal-finalizationPlan sichern Phasen-/Tokenbesitz.
Serverseitige Zustellungsmarken und create-only/Eventidentitätsprüfung verhindern
Wiederanlage bei unklarer Löschung; spätere Änderungen werden nie zurückgesetzt.
Retirierte unbeanspruchte Absichten bleiben Audit. Unbekannte Plan-/Receiptdaten
werden konservativ schreibgesperrt, alte Snapshots können weder Claim noch Phase
oder Löschnachweis zurücksetzen. Der vorhandene Refreshabschluss startet passende
Recovery ohne neue Kaskade; derselbe Flush und dessen begrenzte Versuche bleiben.

PollUI/Finalization rendert bewusste Auswahl und frozen Ergebnis getrennt vom
laufenden Stimmenbestand. AppShellView+PollResult prüft die ursprüngliche
persönliche Aktivierung vor/nach Ratingcheckpoint und nach tatsächlichem
Sheetende. Projekt-/Scheme-/Signing-/Concurrencykonfiguration bleibt unverändert.
Keine neue CloudKit-Schemaänderung; vollständiger Vertrag und Geräteweg stehen
in MOVIE_NIGHT_POLL_CONTRACT.md. Native Verifikation bleibt ohne Appletools offen.

## PR-05-Nachtrag – Lesestatus und Fehlerdarstellung

MovieNightPollCloudIssue bildet ausschließlich rohe Fehlertexte auf sichere
deutsche Anzeigetexte ab. Eine konkrete fehlende Polltyp-/groupId-Indexmeldung
wird von gewöhnlichen Netzwerk-, Rechte- und sonstigen Fehlern unterschieden;
Unknown Item allein belegt kein fehlendes Schema. Rohfehler bleiben bei den
bestehenden Store-/Syncbesitzern. MovieNightPollStatusProjection bündelt die
mehrfach beobachtete Cloudursache und erhält eigenständige Datenprobleme.

ClubHomeRefreshMessage erklärt den tatsächlichen Pollread und die bisherigen
Syncfehler gemeinsam. Das vorhandene Home-Binding beobachtet dazu zusätzlich
pollCloudReadByGroup. Ein Upload-ACK kann den Gruppen-Writerfehler räumen,
bestätigt aber keinen zuvor gescheiterten Pflichtread. Alle Token-, Backfill-,
Persistenz-, Berechtigungs- und zentralen Refreshgrenzen bleiben unverändert.

## TMC-PLANUNG-PR 05/12 – Flüchtige Bedienung über der Poll-Domain

PollUI/Form trennt strikte zivile Datumsauflösung, Entwurfswerte, Erstellung und
Erstellerinformationen. PollUI/Detail trennt eigene Ballotsitzung, reine
Mitglieder-/Ergebnisprojektion und adaptive SwiftUI-Darstellung. Der kleine
PollUI-Listenhost liefert Gruppen-/Lesezustände, konkrete Einstiege und die
reine Aufteilung offen/vergangener Stand. Er startet keinen automatischen Read;
Erneut laden verwendet die bestehende zentrale Refreshweiterleitung.

Originale MovieNightPlanningAuthority und vollständiger WriteContext bleiben bis
zum Verlassen der Sitzung bestehen. Ein neuer kurzlebiger Commandpermit ersetzt
keine Originalrechte. Fremde Baselines werden nur nach ausdrücklich sichtbarer
Prüfung übernommen, Eingaben bleiben dabei erhalten. Ein bestätigter Ballot nimmt
seine eigene Baseline aus dem exakten Annahmebeleg, nicht aus einem möglicherweise
bereits neueren Snapshot. Ungeklärte IO-Writes behalten denselben Command.

Die bestehenden AppNavigationIntent-/Club-Destination-/Home-Actiontypen erhalten
polls. Der vorhandene Planungspicker passt drei Bereiche adaptiv an. Neue Ziele
passieren den vorhandenen Ratinghandoff und prüfen danach den ursprünglichen
Kontext erneut. Ein flüchtiger Poll-Schließteilnehmer verwendet dieselbe
Fensterregistrierung, ohne Ratingentwürfe zu speichern. Bei Detail→Informations-
editor wartet die Registrierung auf die tatsächliche Freigabe des vorherigen
Besitzers; abgehängte Sitzungen können sich nicht erneut registrieren.

MovieNightStore.pollRecords ist Published, damit ein bestätigter dauerhafter ACK
auch ohne weiteren Cloudread sichtbar wird. Die Metadatenprojektion liest nur
bereits vorhandene Receipts und gruppengebundene Syncfehler. Keine neue Persistenzdatei,
Queue, Transportgarantie, Schema-/CloudKit-/Projektkonfigurationsänderung.
Der aktuelle Pollvertrag beschreibt Oberflächenzustände und native Abnahme.

## TMC-PLANUNG-PR 04 – Testnachtrag 03: aktuelle Speichererwartungen

writeVerified erzeugt seit PR 04 ausdrücklich Snapshotversion 4. Lesen alter
Versionen bleibt unterstützt; ein darauffolgender Write erhält aber nicht deren
ältere äußere Versionsnummer. Die bestehenden Roundtrip-/Fallback-/Presettests
prüfen jetzt diese tatsächliche Grenze bei unveränderten alten Eingaben und
vollständigem Nutzdatenvergleich. Ein kaputtes File muss vom strikten Reader
weiterhin abgewiesen und unverändert aufbewahrt werden.

Der Snapshotdecoder baut Pollgruppen aus tatsächlich enthaltenen Einträgen auf;
ein leerer Bucket kann beim Roundtrip fehlen. Der Löschtest prüft deshalb die
fachliche Abwesenheit und zusätzlich den expliziten Tombstone samt exaktem
widerrufenem Annahmebeleg. Erst der strikte Read bestätigt den Bestand, nicht die
Arraylänge oder der Dictionarykey. Keine Produktions-/Codec-/Cloudänderung.

## TMC-PLANUNG-PR 04 – Testbuild-Nachtrag 02: eindeutiger lokaler Name

In withdrawalRetainsOrderedBaselineAndOldACKCannotRemoveIt war content nach dem
ersten Makrofix zweimal im selben Scope deklariert: als Pollinhalt und als
späterer Rücknahmeballotinhalt. Der erste Wert heißt jetzt pollContent. Der
zugehörige require-Check liest weiter dieselbe Option; alle späteren Prüfungen
und expliziten Fehlergrenzen bleiben erhalten. Keine Domain-/Format-/Cloud- oder
Buildänderung. Native Bestätigung ist hier mangels Swift/Xcode nicht möglich.

## TMC-PLANUNG-PR 04 – Explizite Fehlergrenzen in Testmakros

Der Testbuild-Nachtrag trennt 15 werfende Auswertungen vom anschließend weiterhin
werfenden require-Optionalcheck. Lokale Werte enthalten das Ergebnis der originalen
CKRecord-/JSON-/Datei-/Command-/Datecontent-Aufrufe; das Makro bekommt nur deren
nichtwerfende Projektion. Ein nativer Compilerfehler der ursprünglichen Expansion
ist dadurch im Quellcode gezielt korrigiert. Alle fachlichen Erwartungen und
Testabläufe bleiben erhalten. Neun neue PR-04-Testdateien und Dokumentation sind
betroffen; Apparchitektur, Datenformate, CloudKit und Buildkonfiguration bleiben
unverändert. Native Wiederholung des Testbuilds ist hier mangels Swift/Xcode offen.

## TMC-PLANUNG-PR 04/12 – Poll-Domain im vorhandenen Besitzer

MovieNightPoll und MovieNightPollBallot sind gemeinsame versionierte Umschläge;
DateContent, DateCommands und DatePollEvaluation enthalten die Terminregeln.
Rohpayloads und unbekannte Zusatzfelder bleiben erhalten und schreibgesperrt.
Command erfasst Originalbaseline und Operations-ID; der kanonische Unixcodec
gleicht die erste persistierte Date-Repräsentation exakt ab. performPoll verwendet
MovieNightPlanningAuthority und PollSourceLease. Keine zweite Domain oder UI.

Snapshot 4 ergänzt Polls, Ballots, Receipts, Quarantäne, Backfillversionen und
gruppengebundene Tombstones. Der echte Guard liest 1 bis 4; alle Write-/ACK-/
Abschlusswege verwenden writeVerified mit Version 4. Kleine Persistence-/Merge-
Module ergänzen dieselbe Actorgrenze. Belege reparieren dasselbe Dirty-Journal.
Coordinator-/Journal-Pollmodule liefern unabhängige geordnete Recordketten,
erneute Actorzulassung und gruppen-/tokengebundene ACKs. Kein LWW/Union/Rebase.

Der Cloudwriter verwendet bestehenden Recordzugang, Fachbaseline und bedingte
Saves. Getrennte Ballots schützen parallele Profile. Es gibt keine atomare
Cross-Record-Transaktion mit Abbruch; Root-Parent und Routing bleiben bestehen.
Der zentrale Read liest erforderlichen vollständigen Backfill vor dem Delta;
PollReadMerge kombiniert vor dauerhaftem Commit. Nachfolgende Cancel/Delete
gewinnen. Marker bezeichnet Version 1 je Route/Accountnamespace; commitToken
verschiebt die frühe Zonentokenquittung hinter Write/Read-back und Kontextprüfung.
Getrennte Event-/Pollzustände verhindern falschen Erfolg bei Capabilityfehlern.

Schema, Migration, Abnahme und PR-5/6-Anschluss stehen im neuen Pollvertrag und
SERIES_ACCEPTANCE.md. Kein Schemadeployment. Fünf Tabs und bestehende Refresh-,
Rating-, Completion- und Mehrfensterbesitzer bleiben. Swift/Xcode fehlen hier;
statische und Paketchecks ersetzen keine native Typprüfung oder Swift-Testläufe.

## TMC-PLANUNG-PR 03/12 – Ausdrücklicher Fakt auf derselben Planungsgrenze

MovieNightSchedulingState enthält einen schema- und terminbezogenen established-
oder released-Beleg im optionalen Eventfeld schedulingPayload. released entfernt
den Fakt und erhält den Nachweis der Rücknahme. MovieNightEffectiveResponses
bleibt die gemeinsame reine Regel für Status und Teilnahme; ein gültiger Fakt
ergibt scheduled unabhängig von Antworten. Keine konkurrierenden Viewstatuswrites.

MovieNightEventChange erhält eine optionale typisierte scheduling-Absicht und
vergleicht im Originalbaseline zusätzlich das neue Feld. Kleine Storewrapper
benutzen die vorhandene bestätigte apply-Pipeline. Snapshotactor, Receipts,
Journal, geordnete Cloudpatchkette, Change-Tag-Bedingung, Originalaktivierungen
und Discoveryzulassung behalten ihre Zuständigkeit. MovieNightSchedulingMerge
schützt vor fieldlosen Produzenten und hält unbekannte Werte fest. Vollständige
Eventcodierung in Abschlussrevision und -grenzen erfasst die neue Planung.

MovieNightSchedulingFormModel hält originale Präsentationsidentität, Authority,
Baseline und stabilen Auftrag über ungeklärte IO-Grenzen. Kleine Inlineviews
verwenden beide vorhandenen Hosts; dauerhafte Stores und Modal-/Rating-Handoffs
bleiben bestehen. Home trägt das Feld im reinen Input weiter. SchedulingActivity
nutzt editPayload Schema 2 mit statusChanged; Bearbeitungsschema 1 bleibt geprüft.

Nur MovieNightEvent.schedulingPayload ist als optionaler CloudKit-String neu,
ohne Index, Typ-/Rechte-/Routingänderung oder ausgeführtes Deployment. Aktueller
Vertrag, Altclientgrenze, Meilenstein A und offene native Prüfungen stehen im
Planungsvertrag und SERIES_ACCEPTANCE.md. Ältere Anschlusspläne sind historisch.

## TMC-PLANUNG-PR 02 – Journal- und Zeitfixtures im Testnachtrag 02

Der vorhandene Eventjournaleintrag trägt die vollständigen Planungsbelege unter
planningRecords. Deren activity wird vom vorhandenen sendPlanningActivities vor
dem passenden ACK versandt. Ein zusätzliches gewöhnliches activity-Feld oder
ein separater Activityjournaleintrag wird dafür nicht benötigt. Der Testhelfer
trennt diese beiden Strukturen jetzt ausdrücklich: planningRecord prüft außen
Gruppe/Event-ID/.event/.save und innen dieselbe Operation/Gruppe/Event-ID.
Die Tests prüfen den vollständigen Beleg und dessen Aktivität über Neustart/Retry;
ein altes Journal-ACK darf neuere verschachtelte Belege nicht entfernen.

Die MovieNight-Snapshotdatei codiert Unixsekunden als Double. Exakte Dategleichheit
mit einem ursprünglichen Date.now kann an feinsten binären Epochendifferenzen
scheitern; die produktive Abschlussbaseline berücksichtigt diese Codecgrenze
bereits. Der Testnachtrag ändert ausschließlich die nondeterministische Legacy-
Fixture auf einen exakt darstellbaren Zeitpunkt. Zusätzliche Bruchteilsfälle
prüfen volle Gleichheit zum ersten realen Diskread und identische Millisekunden
zum Eingabewert. Keine globale Datumstoleranz, Codec-/Format-/Produktionsänderung.
Die bisherigen Tests bleiben aktiv; native Ausführung des Nachtrags ist offen.

## TMC-PLANUNG-PR 02 – Compiler-Nachtrag für Aktivitätstests, 24.10.2026

`filmfreaksTests/MovieNights/Editing/MovieNightEditActivityTestLookup.swift` kapselt
ausschließlich die bisher identischen UUID-Suchen für Aktivitäten, Journalbelege
und pending Planungsbelege. Konkrete nichtwerfende for-Schleifen ersetzen die vom
Compiler beanstandeten generischen Predicate-Spezialisierungen. Reihenfolge,
erstes Journalmatching und exakte UUID-/cloudPending-Kriterien bleiben gleich.
ActivityTests, FormTests und FailureTests werten die Ergebnisse vor den Makros
aus; ihre fachlichen Erwartungen, echten isolierten IO-/Recoverygrenzen und
Timeouts bleiben erhalten. Keine App-, Store-, Format- oder Buildoptionänderung.
Der native Buildbefund stammt vom Nutzer; die native Bestätigung des Nachtrags
ist mangels Swift/Xcode hier offen.

## TMC-PLANUNG-PR 02/12 – Präsentation über der bestätigten Planungsgrenze

| Modul | Verantwortung |
|---|---|
| Editing/MovieNightEditDraft | Flüchtige Werte, exakte Unverändert-/Setzen-/Entfernen-Patches und ausschließlich ausdrücklich ausgelöste Prüfung einer neu gezeigten Baseline. Kein IO. |
| Editing/MovieNightEditFormModel | Originalrechte, lokale Eingabe, Quellenlease ab Auswahl, ein Command während Save/IO-Retry; einzig MovieNightStore.apply mutiert Domain/Persistenz. |
| Editing/MovieNightStore+Editing | Lesende fachliche Verfügbarkeit. Strikter Workflowread an Aktionsgrenzen; Renderabfragen bleiben ohne IO. Commit prüft unverändert nochmals über PR 01. |
| Editing/MovieNightEditMovieCatalog | Vorhandener MovieRouletteBacklogIndex plus Ausschluss gesehener/mehrdeutiger UUIDs. Auch die API-Sourcelease verwendet diese Regel. |
| Editing/*View / UI/MovieNightStartFieldsView | Kleine adaptive Formular-, Vergleichs-, Umfangs- und lokale Suchflächen im vorhandenen Stack; wiederverwendbare Startfelder mit bestehenden Datumspicker-Defaults. |
| MovieNightDetailSheet+Editing | Gemeinsamer Inlineeinstieg beider Hosts, unveränderte Dauerstores und tatsächliche Rating-/Sheet-Handoffbesitzer. |
| Editing/MovieNightEditActivity / ActivityEvent+Coding/+Editing | Versionierte optionale Detailhülle unter dem vorhandenen Aktivitätstyp; verlustfreie Legacy-/Quarantänedaten und natürliche alte/neue Termindarstellung. |
| MovieNightEditActivityCloudField | Ein optionales Stringfeld am vorhandenen Activityrecord; opaque nicht als String übertragbare Werte werden gesperrt. Kein Container in lokalen Tests. |
| CompletionWorkflow-Koordinator | Laufende Aufträge sind zusätzlich Published für die lesende Verfügbarkeit. Annahme-, Checkpoint-, Transfer-, Retry- und Recoveryregeln bleiben gleich. |

Es gibt keine zweite Mutation oder Persistenz im Editor. No-op, stabile Operation,
Read-back, Receipt, Dirty-Journal, ACK und gegenseitige Abschlusssperre liegen bei
den bestehenden PR-01-Besitzern. Formularprojektionen lesen keine Workflowdateien
aus body. Kontext-/Profilrundläufe und neue Discoverygenerationen bleiben gesperrt,
auch wenn wieder dieselben sichtbaren IDs gewählt sind. Konflikte erhalten Werte;
erst ausdrückliche Prüfung übernimmt eine aktuelle Storebaseline. Eine ungeklärte
Speicherung friert denselben Command ein, bevor weitere Eingaben erlaubt werden.

Snapshotschema 3 und Receiptschema 1 bleiben erhalten; editPayload ist additiv im
bestehenden Activitymodell/Journal. Genau eine neue optionale CloudKit-Spalte:
MovieNightActivity.editPayload, String ohne neuen Index. Kein Typ-/Routing-/Rechte-
oder Schemadeployment. Vollständige UI-/Versions-/Altclient-/Abnahmegrenzen stehen
in MOVIE_NIGHT_PLANNING_CONTRACT.md und SERIES_ACCEPTANCE.md. Native Builds/Tests
bleiben hier ohne Swift/Xcode offen. Die spätere manuelle Festlegung und Umfragen
sind nicht implementiert. Ältere Anschlussplanungen darunter bleiben historisch.

## TMC-PLANUNG-PR 01/12 – Eine Terminrevision über bestehenden Besitzern

`Contracts/MOVIE_NIGHT_PLANNING_CONTRACT.md` ist der neue verbindliche Anschluss für PR 2/3. Ältere Local-only- und Anschlussplanungen darunter bleiben historisch.

| Modul | Verantwortung |
|---|---|
| Revision/MovieNightTermIdentity, PlanningState, AnswerContext, PlanningPayload | Kanonische Millisekunden, UUID-Terminbezug, explizite Version und verlustfreie optionale Payloadhülle. |
| Revision/MovieNightEffectiveResponses | Eine reine Gültigkeits-/Zähl-/Einstimmigkeitsregel für sämtliche bisherigen Oberflächen. Kein IO. |
| Revision/MovieNightEventChange, AnswerChange, PlanningRecord | Zielgerichtete Baselineabsicht, getrennte optionale Patches, stabile Operation und dauerhafter Annahmebeleg. |
| Revision/MovieNightPlanningAuthority, SourceLease | Bestehende Besitzer, volle Originalaktivierung, Profil/Mitglied, Discoverygenerationen und synchrone Rundlaufentwertung. Keine Domaininstanz/Refresharbeit. |
| MovieNightStore+Planning / +PlanningRecovery | Geordnete Storeannahme, klare Ergebnisse, originale Veröffentlichung und Reparatur derselben vorhandenen Queue. |
| MovieNightLocalPersistence+Planning | Strikter Commit/Read-back im bisherigen Actor; Receipts, ältere Snapshots und exakte ACK-Marker. |
| MovieNightPlanningResponseHistory | Reine Ergänzung fehlender historischer Antworten für genau einen vorhandenen Event einer Gruppe; der Persistenceactor ruft sie nur bei einem vom Snapshot noch nicht gekannten Annahmebeleg auf. Keine IO-, Cloud-, Zeitstempel- oder Revisionsentscheidung. |
| MovieNightPlanningSourceRemoval / Store+PlanningRecords | Bestätigte Tombstones, widerrufene Erstanlagebelege und monotone Belege auch bei spät fortgesetzten Actorreceipts. |
| MovieNightCloudDirtyJournal+Planning / Entry+Decoding | Additive geordnete Patch-/Antwortmetadaten im bisherigen Journal; unbekannte Versionen/null sperren. |
| MovieNightCloudSyncCoordinator+Planning / +PlanningDelivery | Vorhandene Queues, Prefix-/Tokenregeln, frische Zulassung ursprünglicher aktueller Actoren, begrenzte Wiederholung. |
| MovieNightEventCloudWriter+Planning / RecordCodec | Fachbaseline zusätzlich zum frischen Change-Tag, nur intendierter Patch, geprüfter bedingter Save, kein LWW-Rebase. |
| ClubHomeSnapshotInput / Builder, bestehende Details-/Kalenderhosts | Beide Bezüge erhalten; unveränderte Fokusregel und eine wirksame Darstellung. |
| MovieNightPlanningAccess / bestehende isolierte Shell-Fixture | Ausdrückliche lokale Testzulassung, bestätigte Fixturedatei vor Antwortannahme und einmaliges Seeding für Neustarts. |

Die akzeptierten Operationen liegen als versionierte Belege im bestehenden MovieNight-Snapshot. Ihre Arrayordnung ist Commitreihenfolge, keine Termin-Integerrevision. Darin enthaltene Auditaktivierungen verleihen nach Neustart keine Rechte. Wiederaufnahme verlangt denselben aktuell ausgewählten ursprünglichen Actor und neue aktuelle Zulassung. Ein alleiniger fehlender Cloudrecord erzeugt kein Erstanlagerecht. Nur der ursprüngliche ausdrücklich journalisierte Vorschlags-Createbeleg erlaubt eine bedingte Erstanlage.

Beim Erhalten eines Events gegenüber einem verzögerten Snapshot werden nun dessen fehlende gespeicherte Antworten ebenfalls ergänzt. Eventänderungsbelege haben kein `response`-Feld mit Inhalt; die bisherige Sicherung eigener Antwortbelege deckte Legacy-Antworten daher nicht ab. Vorhandene eingehende Response-Identitäten bleiben erhalten, die spezifische Sicherung neuer eigener Antworten läuft anschließend unverändert. Kennt der Snapshot sämtliche gespeicherten Belege, wird dieser zusätzliche Historienschutz nicht angewendet. Keine neue Sammlung, kein Journal-/Schemafeld und keine Änderung der bestehenden atomaren Write-/Read-back-Grenze. Der Detailvertrag steht in `MOVIE_NIGHT_PLANNING_CONTRACT.md`; der gemeldete bestehende Test bleibt unverändert.

Automatische Planung wird aus gültigen Antworten projiziert, ohne bei jeder Antwort einen Eventwrite durch einen anderen Vorschlagenden auszulösen. Raw-Status, Absage, Abschluss und Historie bleiben gespeichert. Zwei schnelle eigene Patches bleiben mit ihren Baselines geordnet, ein verlorenes ACK bestätigt lediglich den bereits angewandten Präfix; alte ACKs beseitigen keine neueren Tokens. Fachkonflikte bleiben pending und werden nicht mit Gerätezeit überschrieben. Erstanlage, Patch und Abschluss sind keine Cloudtransaktion über mehrere Recordtypen.

Die vorhandene Abschlussinstanz registriert eine lesende Sperrprüfung am bestehenden Nightstore. Laufender oder angenommener unfertiger Abschluss sowie ein unlesbares Workflowjournal sperren neue Planungsannahme. Eine Eventreservierung schützt umgekehrt die Abschlussannahme; bestehende vollständige Abschlussdaten bleiben unabhängig unveränderlich. Keine Planung schreibt Filme, Ratings oder Entwürfe.

Genau zwei neue optionale Stringfelder: MovieNightEvent.planningPayload und MovieNightResponse.answerContextPayload. Keine neuen Indizes/Recordtypen oder Rechte, kein Deployment. Unveränderte Projektkonfiguration und alte Tests; tatsächlich ausgeführte statische/Installerprüfungen und offene native Abnahme stehen im Paket. PR 2/3 erhalten die neuen Storegrenzen ohne vorgezogene Oberfläche oder manuelle Festlegungsregel.

## TMC-CLUB-ALLTAG-PR 8/8 – Revisionsgebundener Saveabschluss vor Editorwechsel

Der aktuelle Serienabschluss ergänzt die bisherigen PR-1–7-Verträge. Frühere
Angaben zu noch nicht implementierten Folge-PRs beschreiben ihren damaligen Stand.

| Modul | Verantwortung |
|---|---|
| MovieRatingContinuationRun / Presentation | Endliche Film-ID-Momentaufnahme, voller persönlicher Originalkontext, Usergruppenaktivierung, Run-/Requestidentitäten und lesender Restzähler. Keine Persistenz. |
| MovieRatingContinuationModel | Fensterbesessene Auswahl und Originalrechte über dieselben Movie-/User-/Home-/Handoffbesitzer, synchrone Entwertung sowie aktuelle Zielauflösung nach tatsächlichem Sheetende. |
| MovieRatingContinuationModel+Submission | Doppeltapsperre vor Await, derselbe Submissionpfad, aktueller Abschlussbeleg und gemeinsame Handoffpriorität. |
| MovieRatingFlowSaveReceipt / Session+Submission | Exakter Submission-/Eingabe-/Profil-/Operationsbeleg zusätzlich zum lokalen Saveergebnis; normale Save-API unverändert. |
| RatingDraftEditor | Bestehendes Raw-Draft-/Baseline-/Cleanupverfahren plus flüchtige Eingaberevision und tatsächliche Abschlussquittung. Erfolgreiches Cleanup auf nil gilt nicht als neue Eingabe. |
| AppRatingHandoffCoordinator | Bestehende einzige Navigationsgrenze plus Navigationsrevision und finale optionale Zulassung nach letztem Checkpoint. Neue globale Aufträge ersetzen auch die alte Weiterzulassung. |
| AppShellView+RatingContinuation | Bestehender Shell-/Sheetbesitz, neuer bewusster Homeeinstieg, letzter Kontext-/Prioritätscheck und neue unveränderliche Ratingrequest. |
| MovieRatingFlowHost / MovieRatingsSheetView / SaveBar | Gemeinsamer Editor, separate Saveaktionen, keyboardgebundene adaptive Aktionsanordnung und erhaltene Gruppen-/Rezensionsnavigation. |

Home und Durchlauf verwenden unmittelbar denselben deterministischen Comparator.
Ein geöffneter erster Film kann bereits bewertet sein; Folgeziele sind nur aktuelle
fehlende eigene Beiträge in Gesehen. Entwürfe werden weiterhin vom einen Editor
geladen, Textbeiträge von OwnMovieRatingResolver erkannt. Revalidierung entfernt
entfallene Ziele aus der endlichen Auswahl, fügt keine späteren Filme hinzu und
führt keine Metadaten-, Datei-, Refresh- oder Pollingarbeit aus der Darstellung aus.

Die lokale Annahme allein berechtigt nicht zum Weitergehen. Session, ursprünglicher
voller Schreib-/Profilkontext, Movie/Reviewer, Saveoperation, Editoraktivierung,
Eingaberevision, aktuelle Beitragsbaseline und erfolgreiche ursprüngliche Bereinigung
müssen vor dem Handoff und nach dem letzten asynchronen Checkpoint passen. Eingaben
während des Saves bleiben möglich. Neuere Revisionen einschließlich identischer
erneuter Werte sowie Cleanup-/Checkpointfehler verhindern den Wechsel. Kein
automatischer Submit, keine neue Konfliktwahl und kein Warten auf Cloud-ACKs.

Alle drei produktiven Rating-Sheetbesitzer bestätigen tatsächliches onDismiss.
Host-onDisappear sichert nur und entwertet die sichtbare Session. Root-Sheetende
und danach aktuelle Navigationsrevision/Originalrechte bleiben zusätzlich geschützt.
Fensterbesitz, Shared-Domainstores, fünf Tabs, dauerhafte Split-/Featureinstanzen,
exklusive Pushinbox und globale Mehrfensterregistry bleiben bestehen. Frühere
PR-4-Aussagen zu bytegleichen Handoffimplementierungen gelten für dessen damaligen
Stand; die Protokollsemantik wird hier an denselben Besitzern vervollständigt.

Die bestehende normale Save-Rückgabe bleibt MovieRatingSaveResult?. Die neue
interne gemeinsame Submission liefert zusätzlich einen optionalen Abschlussbeleg;
nil, lokaler Fehler, notAllowed oder Konflikt erzeugen keinen. Fehler bei der
Draftbereinigung bleiben sichtbar. JSON, Ratingmaßstäbe, Checkpoints, Syncqueues,
ACK-/Tombstone-/Retryregeln und die zentrale Refreshzuständigkeit werden erhalten.

Neue Tests verwenden eigene DataSafetyResources und vollständig lokale Quellen.
Alle bisherigen Unit-/UI-Testdateien und Assertions bleiben bytegleich. Tatsächlich
ausgeführte statische und Installerprüfungen sind im Paket dokumentiert; native
Debug/Release-Builds, gezielte und vollständige Suite sowie VoiceOver-/Geräteprüfung
bleiben mangels Apple-Toolchain offen. SERIES_ACCEPTANCE.md enthält die gesamte
Serienzuordnung. Keine neuen CloudKit-Felder oder Schemaaktionen in PR 8.

## TMC-CLUB-ALLTAG-PR 7/8 – Projektion und geschützte Fortsetzen-Absicht

| Modul | Verantwortung |
|---|---|
| `ClubRatingDraftSource` / `ClubHomeDraftTasksView` | Optionale geliehene Shellbesitzer und deren Beobachtung; keine neue Domaininstanz oder Dateiarbeit. Eigenständige Dashboardhosts behalten ihre bisherigen Abhängigkeiten. |
| `ClubRatingDraftPresentation` | Reine Metadatenverknüpfung mit aktuellen Gesehen-Filmen, maximal drei Fortsetzungen, stabile Ordnung, Änderungskennzeichnung und deduplizierte offene Vorschau bei unverändertem Fehlend-Zähler. |
| `ClubHomeDraftsView` / `ClubRatingDraftRow` / `ClubRatingDraftReadStatus` | Kleine Poster, vollständige Titel, absolute Änderungszeit, explizite Aktionen, natürliche Höhen und einzelne/partielle Fehler. Keine Rohtextvorschau. |
| `ClubRatingDraftListView` / `.ratingDrafts` | Vollständiger aktueller Katalog im vorhandenen Club-Navigationsstack mit erhaltenem Rückweg nach dem bestehenden Ratingsheet. |
| `ClubRatingDraftSelection` / `ClubRatingDraftActionResolver` | Eigene Metadatenabsicht mit vollem ursprünglichem Homekontext, Scope-/Anfrage-/Aktivierungs-/Reviewer- und Draftrevisionsrechten. `.ownRating` bleibt missing-only. |
| `AppShellView+RatingDrafts` / `consume` | Frische Prüfung bei Tap, nach Ratinghandoff und nach tatsächlichem Sheetende; verständliche Ablehnung statt alter Editorfassung. |
| `MovieRatingFlowSession` / `MovieRatingFlowHost` | Bestehender einzelner Editor mit zusätzlicher ursprünglicher Zulassung vor/nach seiner asynchronen Erstladung; danach gelten die bisherigen expliziten Member-/Schreibverträge. |
| DEBUG-Shell-Fixture und neue Tests | Eigene DataSafetyResources, lokal persistierte Neu-/Änderungsentwürfe und beschädigte Datei, Neustart ohne Reseeding, echte Shell-/Editorpfade und kontrollierte Handofffehler. |

Die Home-Domainprojektion bleibt unverändert. Nur die Darstellung verknüpft deren fehlende IDs mit dem katalogisierten lokalen Bearbeitungsstand. Alle fortsetzbaren IDs, auch außerhalb der drei sichtbaren, entfallen in der zusätzlichen offenen Vorschau. Zähler und vollständiger Gesehen-Filter enthalten sie weiter. Ein Entwurf zu einem gespeicherten Textbeitrag bleibt eine angefangene Änderung und verändert keinen Beitragsstatus. Bestätigt null Entwürfe erzeugt keinen zusätzlichen Block; fehlender Kontext bleibt ein Auswahl-/Verfügbarkeitszustand.

Die Shell verwendet ihren einen aufgelösten Draft-Store und ihren vorhandenen Katalog. Eine explizite Modellinjektion darf ausschließlich denselben Store verwenden. Katalogrevision und einzelne Entwurfsrevision sind getrennt: Neuere Metadaten eines anderen Schlüssels oder geklärte Fehler dürfen eine unverändert gültige Zielrevision erhalten, aber niemals eine neue Draft-ID/Revision oder eine frühere Anfrage/Aktivierung übernehmen. Das neueste Katalogsnapshot muss durch `isCurrent` gültig sein. Profil-/Gruppen-/Mitgliedsrundläufe entwerten alte Rechte synchron, auch bei gleichen Namen. Entfernte oder gleichzeitig im Backlog vorhandene Filme fehlen im Scope.

Die Fortsetzenabsicht enthält keinen Drafttext. Der vorhandene Editor löst seine Baseline und mögliche Konflikte selbst auf; seine Rohwerte, Submissiontokens, Compare-and-remove, ACK-/Retry-/Tombstone-Regeln und Checkpoints bleiben erhalten. Eine kurzlebige injizierte Zulassung schließt zusätzlich die Lücke zwischen endgültiger Shellauflösung und späterer Host-/Editoraktivierung. Fehlgeschlagene Erstzulassung zeigt keine alten Entwurfsaktionen. Nach erfolgreicher Zulassung darf derselbe Editor wie bisher neue Revisionen anlegen und einen ausdrücklich gewählten Profilwechsel nach erfolgreichem Checkpoint durchführen.

Es gibt keine neue Viewtask, Pollingschleife, Refreshkaskade, Dateiablage, Cloudspalte oder Migration. DisplaySettings, natürliche Texthöhen und mindestens 44 Punkte hohe Fortsetzen-Aktionen gelten für Home und Liste. Die übrigen Homeplätze und ihre Besitzer bleiben bytegleich. Neue Tests ergänzen bestehende Regressionen; sämtliche bisherigen Unit-/UI-Testdateien, Projektdaten und Build-/Concurrency-Einstellungen bleiben bytegleich. Die tatsächliche statische/Installerprüfung wird im Paket dokumentiert; native Debug/Release-, gesamte Swift-/UI-Suite, VoiceOver und Geräteprüfung bleiben ohne Apple-Toolchain lokal offen. PR 8 erhält diese endgültigen Grenzen auf dem danach erneut gelieferten Projekt.

## TMC-CLUB-ALLTAG-PR 6/8 – Metadaten aus demselben Draft-Store

| Modul | Verantwortung |
|---|---|
| `RatingDraftSummary` / `RatingDraftCatalogScope` | Unveränderliche kleine Metadaten, explizite Gesehen-/Gruppen-/Reviewergrenzen und ursprüngliche Aktivierungen. Keine Rohtexte oder Beitragsheuristik. |
| `RatingDraftCatalogSnapshot` | Originalscope, Request-ID, Storemetadatenrevision und getrennte Lade-/Teil-/Fehlerzustände. Bestätigte Abwesenheit erzeugt keine Zeile. |
| `RatingDraftStore+Reading` / `RatingDraftReadBatch` | Gemeinsame Receipts für Editor-/Batchreads auf derselben bestehenden Diskqueue, Annahme nach Originalschlüssel und individueller Leserevision. Kein zusätzlicher Entwurfsbesitzer. |
| `RatingDraftStore+Catalog` | Gebündelte Auflösung unbekannter erlaubter Schlüssel und rein lesende Projektion der vorhandenen Cachewerte/Fehler. |
| `RatingDraftCatalogModel` / `+Stores` | Fensterbezogene, synchron entwertbare Präsentationsrechte über ausdrücklich injiziertem Draft-Store und vorhandenen Movie-/Userstores. Keine Schreib-/Refresh-/Pollingarbeit. |
| `AppShellView` / `+Lifecycle` | Einmalige Auflösung des bisherigen Livefallbacks, gleiche Draftinstanz für Editor und Katalog, stabile Modelinstanz, Bind/Stop an bestehenden Shellgrenzen. Noch keine Homefläche. |

Der Draft-Store bleibt alleinige Rohdatenwahrheit. Seine bisherigen Schlüssel, Schema-1-Dateien, Ordner, Pendingwrites, Debounce und Diskgenerationen bleiben kompatibel. Ein Batchjob liest nur ausdrücklich erlaubte unbekannte Schlüssel außerhalb des MainActor und behält pro Datei Erfolg oder Fehler. Laufende Einzelreads werden geteilt. Bekannte In-Memory-/Pendingwerte und bestätigte Abwesenheit/Fehler lösen keine wiederholten Reads aus. Ausdrückliches Fehlerretry liest ausschließlich; weder beschädigte Dateien noch verwaiste/fremde Entwürfe werden gelöscht.

Nach echter Mutation ist zuerst der Cache vollständig kohärent, dann steigt `catalogRevision`, danach sendet `catalogChanges`. Das nachgelagerte Signal verhindert eine um eins veraltete Revision durch die willSet-Semantik von `@Published`. Erfolgreiche Readannahme, tatsächliches Staging, bestätigte Entfernung und relevante Fehleränderung werden sichtbar. Identisches Staging und veraltetes Compare-and-remove ändern nichts. Individuelle Leserevisionen und einmalige Batchannahme verhindern, dass alte Reads eine neue Generation ersetzen. Ein alter Removefehler bleibt ohne Veröffentlichungsrecht gegenüber neuerem Staging; die bisherige Neuausgabe nach aktueller fehlgeschlagener Entfernung bleibt erhalten.

Das Modell erhält keinen `.shared`-Fallback. Die Shell reicht dieselbe aufgelöste Instanz auch an die bestehenden Detail-/Ratinghosts. Bindung verlangt ausgewähltes tatsächliches Mitglied, passende Movie-/Usergruppe und bestätigbaren Sammlungscache. Der Scope enthält volle Movieaktivierung, Profil- und Usergruppenaktivierung und erlaubte UUIDs ohne Backlog. Quellenpublisher entwerten Präsentationsrechte synchron, eine zusammengefasste Modellaufgabe erfasst danach den vollständigen neuen Zustand. Vor Taskbeginn und nach dem Await gelten Scope, ursprüngliche Requestgeneration und Livegates. Nach dem Await wird frisch aus demselben Store projiziert. `snapshot` prüft außerdem aktuelle Quellen beim Lesen; `isCurrent` verlangt auch die Metadatenrevision. Gruppen-/Profil-/Mitgliedsrundläufe können alte Rechte nicht wiederherstellen.

Der Katalog projiziert keine Konfliktwahl oder eigene Beitragsauflösung. Ein gespeicherter Textbeitrag bleibt abgegeben; nur ein echter lokaler Entwurf ergänzt dessen Fortsetzbarkeit. Ohne Entwurf erscheint keine Zeile. Datei-/Versions-/Identitätsfehler bleiben einzeln erhalten und verhindern einen leeren Erfolgsstand. Der maßgebliche neue `Contracts/RATING_CONTINUATION_CONTRACT.md` beschreibt Fehlerzustände, Readretry, Datenschutz, unveränderte Schreibgarantien und den Handoffanschluss für PR 7/8. Homeoberfläche und neue Fortsetzungsaktionen folgen erst in diesen eigenen Aufträgen.

Neue Tests verwenden eigene DataSafetyResources, lokale kontrollierte Dateioperationen, kontrollierte Zeit und suspendierbare Gates. Sie prüfen Lesen ohne Schreibnebenwirkung, Originalschlüssel, Teilerfolge, aktive Bearbeitung, Löschung/Neuausgabe, ältere Fehler und echte Store-/Profil-/Gruppenwechsel. Alle bestehenden Tests, Handoff-/Baseline-/Cleanupmodule, Domainstores, Projektkonfiguration und älteren Verträge bleiben erhalten. Ausgeführte statische und Installerprüfungen stehen im Paket; ohne Swift/Xcode bleiben native Debug/Release, gezielte Tests, Gesamtsuite und spätere UI-/VoiceOver-/Performanceabnahme offen. Kein neues CloudKit-Feld oder Schemaauftrag.

## TMC-CLUB-ALLTAG-PR 5/8 – Präsentation über der vorhandenen Abschlussgrenze

Dieser Abschnitt ersetzt ausschließlich die bisherige Anschlussplanung „Oberfläche erst in PR 5“. Datenmodell, Ablaufzustände, Zulassung, Diskcommit und Cloudregeln aus PR 3/4 bleiben maßgeblich.

| Modul | Verantwortung |
|---|---|
| `MovieNightCompletionEnvironment` | Optionale Injektion des einen Livekoordinators, fensterbezogene Ratingaktion und lesender Zeitwert der vorhandenen Home-Projektion. Keine Fallback-Domainstores. |
| `MovieNightCompletionFormModel` / `Draft` | Flüchtige Eingaben, Originalaktivierung, Profil-/Quellenrechte, stabile Vorgangs-ID, Sperren und ergebnisgeprüfte Bestätigung/Fortsetzung. Kein Domainwrite oder Journalcodec. |
| `MovieNightPresentationIdentity` | Bestehende PR-3-Session plus synchron veröffentlichte dauerhafte Entwertung bei Profil-/Gruppen-/Mitgliedsrundlauf. Namen bleiben Anzeige. |
| `MovieNightCompletionCoordinator+Presentation` | Strikter, rein lesender Zugang zu bestehenden Absichten für die Oberfläche. Keine zusätzliche Queue oder Recovery. |
| `MovieNightCompletionFormView` / `FieldsView` / `MoviePicker` | Inline im vorhandenen Host, ausdrückliche lokale Auswahl, Feedback und natürlich wachsende Hauptaktion. |
| `MovieNightCompletionDatePicker` / `DateSelection` | Nativer Picker, wenn er passt; sonst zugängliche Komponentenmenüs. Kalenderrechnung begrenzt den Tag korrekt bei Monats-/Jahreswechsel und erhält die geplante Uhrzeit. |
| `MovieNightDismissalGuard` | Bestätigungsdialog bei interaktivem Verwerfen im vorhandenen Sheet; sichert/wiederherstellt dessen vorherigen Delegate. Während Commit kein Verwerfen. |
| `MovieNightDetailSheet+Completion` | Detailaktion, finale Fakten, aktuelle Filmauflösung und Ratingroute; liest ausschließlich vorhandene Besitzer. |
| `MovieNightRatingRoute` | Exakte aktuelle Gesehen-UUID, ursprüngliche Aktivierung, Profil-/Event-/Quellenlease für alle verzögerten Übergaben. Fehlendes Profil bleibt dem Ratinghost überlassen. |
| Kalender-/Aktivitäts-Sheet-Hosts | Bestehende Auswahl schließen, reale `onDismiss`-Grenze abwarten, dann die Route an dieselbe Shell übergeben. |
| `AppShellView+MovieNightRating` | Bestehenden Ratingcheckpoint und tatsächliches Root-Sheet-Ende durchlaufen, Ziel erneut prüfen, ausschließlich bisherigen Ratinghost präsentieren. |

Vor Annahme bleiben sämtliche Eingaben lokal im Formular. Bestätigung erfasst den Request synchron vor der ersten Suspension. Nach jedem Await gelten ursprüngliche Aktivierung, Profil-/Mitgliedsrechte und Requestgültigkeit; ein entwerteter Task veröffentlicht keinen Erfolg. Angenommene Arbeit bleibt unter der Originalgruppe gespeichert. Eine entfernte oder zwischenzeitlich ersetzte Quelle erfordert vor Annahme eine ausdrückliche neue Wahl; nach Annahme entscheidet ausschließlich der bestehende Ablaufdienst über Retry/Konflikt. Wiederöffnen liest dessen Absicht einschließlich unveränderter ID und Ortswerte. Ungeklärte Journalreads nach einem Commitversuch lassen Eingaben vorsichtig gesperrt.

Abgeschlossene Details zeigen tatsächliche statt nur vorgeschlagene Sichtung. Vorschlag und Abschluss bleiben getrennt. Antwort-/Vorschlagsaktionen sind dann unsichtbar und deren alte Callbacks erneut gesperrt. Ein noch nicht final bestätigter Ablauf darf nur über Fortsetzen denselben Auftrag prüfen; er erzeugt keine neue Abschlussabsicht. Lokaler Erfolg und ausstehender Cloudversand bleiben verschiedene Meldungen.

Die Ratingroute trägt Rechte durch das echte innere Sheet-Ende und den unveränderten Shell-Handoff. Die Domainauflösung erfolgt per UUID aus dem aktuellen Store, ohne Detail-View, TMDb-Metadatenauftrag, neue Bewertung oder Tabwechsel. Der vorhandene `MovieRatingFlowHost` behält Profilwahl, Entwurf, Save, Checkpoints und sämtliche Skalen. Die alten beiden Handoffkoordinatoren bleiben bytegleich.

Die vorhandenen Homebeobachter projizieren die Filmübernahme und den Eventabschluss; Beitragserkennung bleibt beim bisherigen Resolver. Der neue lesende Zeitwert wird an vorhandenen zentralen Grenzen erneuert und erzeugt keinen Timer. Kalenderinitialisierung, neue Darstellung und Formularänderungen starten keine zusätzlichen automatischen Domain-/TMDb-Reads. PR-4-Zulassungsreads erfolgen weiterhin erst im ausdrücklich bestätigten Abschlussdienst; Poster verwenden ausschließlich die vorhandene Pipeline.

Neue Tests verwenden `CompletionWorkflowFixture` mit eigenen DataSafetyResources, lokale Fault-/Gate-/Transportquellen und explizit lokale Bildclients beim nativen Hosting. Die opt-in Shell-Fixture ergänzt ausschließlich `night-completion*`-Szenarien mit kontrollierter Uhr, lokalen Abbrüchen und Commitgates. Zwei native Hostingfenster teilen dieselben Domainstores und denselben Koordinator. Alle bisherigen Testquellen und Fachassertions bleiben erhalten. Apple-Typprüfung, Debug/Release, gezielte und gesamte native Suite, VoiceOver und Performance sind hier ohne Toolchain offen; ausgeführte statische und Installerprüfungen sind im Lieferpaket benannt.

PR 5 ändert keine Projekt-/Build-/Signing-/Concurrencyeinstellung, kein Datenformat, keinen Cloudrecord und keinen Refreshbesitz. Das bereits in PR 3 eingeführte optionale CloudKit-String-Feld muss in Development und Production wie dort dokumentiert vorhanden sein. PR 6–8 sind nicht vorgezogen und müssen die nun vollständigen Abschluss- und Handoffverträge erhalten.

## TMC-CLUB-ALLTAG-PR 4/8 – Bestätigte storeübergreifende Absicht

`Contracts/MOVIE_NIGHT_COMPLETION_CONTRACT.md` ist die maßgebliche Zustands- und Fehlergrenze. PR 3s Codec, kompletter Eventrevisionsmerge, bedingter Cloudwrite, Outboxmarker und Tokenregeln bleiben erhalten; PR 4 ergänzt den getesteten Ablauf ohne Oberfläche.

| Modul | Verantwortung |
|---|---|
| `FilmfreaksLiveAppEnvironment.movieNightCompletion` | Ein Prozessbesitzer über den vorhandenen Stores und derselben Inbox-Handoffregistrierung. |
| `MovieNightCompletionCoordinator` / `+Prepare` | Ursprüngliche Session, vollständige Aktivierung/Profilidentität, Auswahl/Datum/Ort, Doppeltap-/Fensterzusammenführung und typisierte Ergebnisse. |
| `MovieNightCompletionCoordinator+Run` / `+Recovery` | Bestätigte Teilschritte, erneute Validierung, Wiederanlauf nach passenden Storeloads, erhaltene Konflikte und ausschließlich vorhandene Queueadapter. |
| `MovieNightCompletionIntent` / `MovieNightCompletionWorkflowJournal` | Kleine lokale Ablaufabsicht, Schema 1, Eventrevision, Metadatenfingerprints, stabiler Transfer-Savetoken, Stufen und Pausengrund. Kein Moviearchiv und keine Cloudqueue. |
| `MovieNightCompletionMoviePlan` / `EventRevision` | Reine Identitäts-/Metadatenprüfung, kanonischer Eventvergleich und ausdrückliche Fachfehler. Ratings haben eigene Revisionen. |
| `MovieNightCompletionMovieLease` | Synchrone Entwertung des ursprünglichen Eventpermits bei Quellenänderung; kein neues Recht durch Löschen/Wiedereinsetzen. |
| `MovieNightCompletionLiveAccess` | Aktuelle Discoveryzulassung, frische Account-/Rootprüfung und bestätigte Schreibteilnahme bei Shared-Gruppen, ausschließlich lesend. |
| `MovieStore+CompletionMovieSource` / `+CompletionTransfer` | Auflösung ausschließlich aktueller UUIDs derselben Gruppe; unverändertes Verknüpfen bzw. bestätigter Save nach Gesehen ohne Delete-Diff. |
| `MovieNightStore+CompletionPreflight` | Tatsächlichen Eventbestand nach der vorhandenen Persistence-Tail strikt lesen, bevor der andere Store mutiert. |
| `AppWindowRatingHandoffs+Completion` | Vorhandene Checkpoint-/Close-/didDismiss-Grenze abwarten und lokale Mutation im letzten synchronen Callback ausführen. Die beiden bisherigen Handoffklassen bleiben bytegleich. |

Der dauerhafte Weg lautet: Absicht `accepted` → Movie-Schritt samt bestätigten Caches und vorhandenem Savejournal → Ablauf `movieCommitted` → PR-3-Eventcommit einschließlich Recoverymarker/Outbox → Ablauf `finished`. Ein Absturz zwischen zwei Stufen wiederholt nur prüfbare Schritte. Es gibt keine Transaktion über Cloudrecordtypen. Ohne Film entfällt der Moviewrite; bei einem bereits gesehenen Film bleiben sämtliche persönlichen Felder unverändert. Unterschiedliche Film-UUIDs werden bei Dublettenverdacht ausdrücklich zur Wahl gestellt, niemals aufgrund ähnlicher Namen verschmolzen.

Der Movie-Save wird erst nach bestätigter Baseline journalisiert; beide Listen werden anschließend unter unterdrückten didSet-Diffs veröffentlicht und unmittelbar bestätigt. Die Presence-Revision schützt ältere laufende Reads auch nach einem Queue-ACK. Der vorhandene Moviekoordinator übernimmt denselben Token erst nach dem Cachecheckpoint. Lokal ohne Writer wird nur der passende Recoverytoken entfernt. Bei Fehlern bleiben angenommener Save und aktueller Stand erhalten. Spätere lokale Edits/Deletes ersetzen noch vorhandene Recoveryintentionen auch ohne Cloudwriter. Beim Replay eines unterbrochenen Cachepaars besitzen die Ratings des journalisierten Zielcaches Vorrang; ein alter Movie-Payload oder eine alte Backlogkopie ersetzt keinen neueren Ziel-ACK.

Jede neue Fortsetzung prüft ursprüngliche volle Movieaktivierung, ursprüngliche User-/Profilaktivierung, Mitglieds-UUIDs, Eventpermit, Quellenrevision und ursprüngliches Discoveryticket. Das diskseitige Eventpermit wird außerdem unmittelbar bei Quellenänderung oder Taskabbruch entwertet. Eine linearisiert angenommene Teilmutation darf auf Disk verbleiben, ohne alten Fenstern späten Erfolg zu erteilen. Wiederanlauf erstellt eine frische Session unter aktueller Auswahl; alte Audit-IDs sind keine Autorisierung.

Die vorhandene `appRefresh.didComplete`-Verdrahtung startet nach passenden erfolgreichen Storeloads die Prüfung offener Abläufe. Sie startet weder Discovery noch eine neue Domainkaskade. Ein pausierter Konflikt wird nur lesend veröffentlicht; fertige Aufträge werden automatisch übersprungen. Explizite Wiederholung eines fertigen Auftrags liest Event/Marker und repariert gegebenenfalls nur eine bestehende Outboxabsicht. Es gibt keinen zweiten Abschluss oder zusätzliche Aktivität.

PR 5 muss die vorhandene Prozessinstanz injizieren, Formularauftrag und UI-Rückmeldungen an dessen ursprüngliche Aktivierung binden und `prepare`/`complete` sowie die fünf Ergebnisarten verwenden. Es darf keine eigene Ablauf- oder Storeinstanz, automatische Bewertung oder Metadatenrekonstruktion hinzufügen. Bestehende Sheet-Hosts bleiben maßgeblich. UI-/VoiceOver-Abnahme folgt mit dieser Integration; native Debug-/Release-, gezielte und vollständige Testläufe sind bereits für PR 4 lokal erforderlich. Tatsächlich ausgeführte Prüfungen und Installerabnahme stehen im Paket.

## TMC-CLUB-ALLTAG-PR 3 – Vollständige Eventrevision beim Abschlusserhalt

Die lokale Xcode-Abnahme meldet nach erfolgreichem Appbuild/-start zwei Revisionsvergleiche und zwei Gruppenjournalassertions. `MovieNightCompletionMerge.preserving` hat bislang nur den Abschlussstring übertragen und dabei die gewöhnliche Eventrevision eines verspäteten Inputs übernommen. Bei vorhandenem gespeichertem Abschluss wählt die gemeinsame Grenze nun die vollständige gewöhnliche Revision mit dem höheren `updatedAt`; bei Gleichheit bleibt die gespeicherte Revision maßgeblich. Anschließend wird der originale gespeicherte Abschlussstring erhalten. Die Konfliktprüfung zweier vorhandener Fakten bleibt vor dieser Auswahl, sodass auch eine ältere konkurrierende Version keine stillschweigende Annahme oder Feldmischung erzeugt. Ohne gespeicherten Abschluss bleibt der bisherige normale Schreibpfad unverändert.

Diese Korrektur wirkt an den drei bestehenden Aufrufern für lokale Snapshots, Dirty-Journal und Wiederaufnahme bestätigter Diskabschlüsse. Cloudmerges wählen bereits dieselbe gewöhnliche Revision und behalten ihren bisherigen Konflikt-/Refreshvertrag. Kein neuer Besitzer, Task, Store, Recordtyp, Codec oder Schemawechsel. Der Recoverymarker und alle Token-/ACK-Grenzen bleiben erhalten.

Die Gruppenregression war eine inkonsistente Fixture: Das zweite Event trug intern `group-a`, obwohl der Journalauftrag `group-b` nannte. Der Helper erhält eine explizite Gruppe und liefert jetzt ein korrektes `group-b`-Event; sämtliche bisherigen Assertions bleiben bestehen. Ein Journalparameter ist keine Umgruppierung eines Events. Die bestehende produktive Identitätsprüfung bleibt unverändert, ergänzt um lokale Regressionen für falsch geroutete Events mit/ohne Abschluss und unveränderte Einträge beider Gruppen. Weitere Integrationsprüfungen vergleichen ganze Eventrevisionen über Snapshot-/Journalneustart, Restore, späte ACKs und Diskrecovery sowie unveränderte Bytes bei älteren Konflikten.

Movie-, Sammlungs-, Rating-, Entwurfs-, Checkpoint- und übrige Persistenz-/Syncquellen, Projektkonfiguration und die unabhängigen Fachverträge bleiben bytegleich. Der Fix enthält keine Datenmigration. Tatsächlich ausgeführte statische/Installerprüfungen stehen im Paket; native Debug-/Release-Builds und die vollständigen Swift-/UI-Tests bleiben hier mangels Toolchain lokal offen. PR 4 und PR 5 verwenden weiterhin die bestehende bestätigte Abschlussgrenze.

## TMC-CLUB-ALLTAG-PR 3/8 – Unveränderlicher Abschluss auf vorhandener Speicher- und Syncgrenze

Dieser Abschnitt und `Contracts/MOVIE_NIGHT_COMPLETION_CONTRACT.md` ergänzen PR 2. Historische Local-only-Kommentare sind keine Arbeitsaufträge. Vorhandene Status-, Datums-, Runtime-, Discovery-, Refresh-, Bewertungs- und Navigationsverträge gelten weiter.

| Modul | Verantwortung |
|---|---|
| `MovieNightCompletion` | Versionierter unveränderlicher Fakt mit stabilen IDs und unabhängigem Unixsekunden-Datumscodec; kein Filmwrite. |
| `MovieNightCompletionPayload` / `JSON` | Originalstring bzw. falsch typisierten JSON-Wert erhalten, gültige Fakten prüfen und Quarantäne erklären. |
| `MovieNightCompletionMerge` | Bereits vorhandenes Payload erhalten; zwei unterschiedliche Fakten ausdrücklich ablehnen. |
| `MovieNightCompletionRequest` / `Receipt` | Vollständige ursprüngliche Rechte und klare Trennung lokaler Annahme von Queuing/Retry; kein behaupteter Clouderfolg. |
| `MovieNightCompletionSession` / `Permit` | Übergebene vorhandene Stores beobachten, Request-/Profil-/Gruppen-/Eventrechte dauerhaft entwerten und tatsächlichen Diskcommit mit synchroner Entwertung linearisieren. |
| `MovieNightFileAccess` / `MovieNightLocalPersistence+Completion` | Injektion, strikter Read, nicht reentrante Read/Merge/Write/Verify-Grenze, monotone Abschlüsse, ACK-bezogene Wiederanlaufmarker. Derselbe vorhandene Actor. |
| `MovieNightStore+Completion` | Bestehende Taskkette erweitern, nach jedem Await Rechte prüfen, bestätigten Fakt veröffentlichen und vorhandene Queue verwenden/reparieren. |
| `MovieNightCloudDirtyJournal` / vorhandener Coordinator | Optionales Payload dauerhaft erhalten, strikte Eventannahme/-ACKs, Tokens/Restore/Retry bewahren; lokale Writer-/Routing-/Scheduling-Injektion. |
| `MovieNightEventRecordAccess` / `MovieNightEventCloudWriter` | Aktuellen Record samt Version lesen und genau einen Event-Save bedingt bestätigen. Fakes verwenden dieselbe fachliche Savegrenze. |
| `MovieNightCloudCompletionField` | Einziger neuer Cloudfeldvertrag: optionaler String `MovieNightEvent.completionPayload`; fehlendes Feld löscht nichts. |
| Bestehender Home-/Kalender-/Detailpfad | Reine Phasenleser und zusätzlicher Fokusausschluss; keine neue Schaltfläche, Domaininstanz oder View-Aufgabe. |

### Commit und Wiederanlauf

Die Snapshotversion bleibt 3; alte v1-/v2-Felder bleiben kompatibel. Storestart verwendet den fehlerliefernden Read und meldet beschädigte Dateien als Fehler. Das bisherige `load`/`save`-Paar bleibt als kompatible best-effort API vorhanden, ist aber keine Grundlage einer Abschlussbestätigung. Der bestätigte Abschluss liest den echten vollständigen Snapshot und schreibt ausschließlich dessen neues Abschlussfeld und den Wiederanlaufmarker. Die übrigen Event-/Antwort-/Activity-/Presetbestände werden übernommen. Normale Snapshots bleiben serialisiert und müssen gespeicherte Abschlüsse auch gegenüber älteren oder unvollständigen Inputs erhalten.

`pendingCompletionIDs` ist ein mitgesicherter Recoverymarker pro exakter Gruppe/Event-ID/Completion-ID für die vorhandene Dirty-Queue, kein neuer Transport. Ein Absturz zwischen Snapshot und Journal verliert deshalb keinen angenommenen Fakt. Restore ersetzt keinen passenden vorhandenen Token. Nach einem passenden aktuellen Event-ACK entfernt erst der strikte Journalschritt den Pendingeintrag; der ACK-Nachlauf baut den Marker im selben Persistenceactor ab. Ein fehlgeschlagener Markerabbau verursacht höchstens eine idempotente erneute Zustellung. Ein älterer normaler Snapshot kann keinen Marker entfernen oder nach einem ACK wiederherstellen. Interne Eventkeys enthalten Gruppe und Event-UUID, damit gleiche UUIDs in verschiedenen Gruppenzonen samt Restore und ACK getrennt bleiben; Recordnamen und Journalformate ändern sich nicht.

Requestrechte sind sitzungsgebunden. Profil-/Mitglieder-/Gruppenwechsel entwerten synchron, nicht erst im nächsten SwiftUI-Render. Das Permit enthält nur ein lockgeschütztes Gültigkeitsbit; es hält keine UI, keinen Store und keine asynchrone Arbeit unter dem Lock. Während der synchronen IO-Grenze liegt der lineare Annahmepunkt entweder vor oder nach der Entwertung. Nach dem Await gilt wieder der komplette ursprüngliche Kontext. Späteres Lesen eines bereits gespeicherten Fakts ist keine Wiedererteilung alter Sessionrechte. Lokaler Kontext und die benannte Gruppe `default` bleiben verschieden.

### Cloud und unabhängige Phase

Event-Saves wechseln ausschließlich für diesen Recordtyp vom neu erzeugten Changed-Keys-Record zum aktuellen Record mit Change-Tag und `ifServerRecordUnchanged`. Das optionale Payload wird weder durch einen fehlenden lokalen Wert gelöscht noch bei Konkurrenz überschrieben. Der konkrete Save-Result wird geprüft. Bei einer Versionsänderung muss der Retry neu lesen; dann ist der Fakt identisch oder ein lesbarer Konflikt. Response-/Activity-/Presetbatches, Recordnamen und Gruppenrouting bleiben erhalten. Es gibt keine atomare Transaktion über Filme und Filmabende.

Merge trennt gewöhnliche Eventversion und unveränderlichen Abschluss. Ältere/feldlose Cloudantworten und Tombstones entfernen keinen lokalen angenommenen Fakt. Neu gelesene Abschlussdaten werden auch bei älterem normalen Eventzeitstempel berücksichtigt. Unterschiedliche vorhandene Fakten lassen das gesamte lokale Event bestehen; der Refresh meldet einen Fehler. Unbekannte/beschädigte Abschlussdaten bleiben lesbar als Fehlerzustand und werden nicht zu einem leeren Gruppenbestand erklärt.

Home, Kalender und Detail verwenden dieselben gespeicherten Fakten. Bestehende Statuswerte behalten ihre Darstellung, abgeschlossene Events verlassen Fokus/Antwortaufgaben/Aktionsbestand, und die automatische Zusagenlogik öffnet sie nicht wieder. Ein bestätigter Abschluss bleibt im Kalender auch bei späterem `cancelled` sichtbar. Besitz und Identitäten der vorhandenen Fenster-, Tab-, Split-, Sheet-, Checkpoint- und Pushpfade bleiben erhalten. Das vorhandene Vorschlagsmenü ist bei Abschlussdaten gesperrt und prüft alte Rückrufe erneut am aktuellen Event.

### Datenerhalt, Abnahme und Anschluss

Kein MovieStore-, Movie-/Rating-Persistence-, Rating-, Draft-, Checkpoint-, Filmcloud- oder Sammlungsmodul wird verändert. Es gibt keine Filmverschiebung, Datumsänderung, Bestandsmigration oder Löschung. Die neuen Integrationstests halten vollständige Filme/Backlog, Textbewertungen, Dateien, Movie-/Rating-Journale samt Token/Retryzustand und Entwurf über Commit/Neustart/ACK fest. Alle Dateitests besitzen eigene DataSafetyResources und lokale Abhängigkeiten; CloudKit-Tests arbeiten mit lokalen CKRecords ohne Container/Account. Bestehende Tests bleiben bytegleich.

Neue native Tests decken außerdem Snapshot-/Journalkompatibilität, Quarantäne und Erhalt anderer Events, IO-Fehler und Verifikation, geordnete Writes, unterschiedliche Abschlüsse, parallele Refreshantworten, Versionskonflikte und A → B → A ab. Die wirklich ausgeführten statischen und Installerprüfungen sowie lokale Abnahme stehen im Patchpaket. Ohne Swift/Apple-SDK werden keine Typprüfungs-, Test-, VoiceOver- oder Performanceerfolge behauptet. Manuelle Schema-Schritte für Development und Production stehen im neuen Fachvertrag; sie wurden nicht ausgeführt.

PR 4 muss stabile Abschlussaufträge und getrennte Film-/Event-Commit-/Retryergebnisse verwenden. PR 5 ergänzt erst danach die öffentliche Abschlussoberfläche. Dieser PR implementiert keine dieser Folgefunktionen vorzeitig.

## TMC-CLUB-ALLTAG-PR 2 – Stabile native Hostinggrenze für Datumstests

Die lokale Abnahme meldet einen Timeout des bestehenden PR-1-Hostingtests nach dem Tabwechsel. Die bisherige Fixture kombinierte SwiftUI-Tabauswahl, Breite und Dynamic Type als Veröffentlichungen desselben beobachteten Roots und nutzte den fachlichen Onboarding-Zähler als einzigen Rückkehrnachweis. Der fehlende zweite Zählerstand beweist keinen Datumswrite. Der gemeinsame Wartehelfer und seine zehnsekündige Grenze bleiben vollständig erhalten; ohne Apple-Toolchain ist der konkrete Frameworkablauf hier nicht reproduziert.

`MovieWatchedDateNativeTabHost` ist ausschließlich ein Testhelfer. Ein UIKit-Tabcontroller besitzt zwei dauerhafte `UIHostingController<AnyView>`-Unterklassen und das isolierte Testfenster. Echte `viewDidAppear`-/`viewDidDisappear`-Abschlüsse melden sich über MainActor-Callbacks. Die Auswahl verwendet die vorhandenen Controller, ohne Reinstallation des Inhalts oder künstliche Appearance-Aufrufe. Die Fensterinitialisierung wählt bevorzugt eine aktive Szene und deren Bounds; das Aufräumen löst den Root und stellt nur bei weiterhin passendem Keywindow ein sichtbares vorheriges Fenster wieder her.

`MovieWatchedDateTestFixture` behält eigene DataSafetyResources, Movie-/UserStore, Offline-Transport, Entwurfswurzel und denselben Präsentationseditor. Genau ein eigenes `DisplaySettings` wird jetzt ebenfalls vor dem Hosting erzeugt. Die SwiftUI-Detailhülle beobachtet Breite und Schrift, injiziert diese bestehenden Besitzer und enthält denselben tatsächlichen `MovieDetailView`. Die Tabwahl steuert allein den bestehenden UIKit-Container. Der initiale Mount wartet sowohl auf das echte Editorziel als auch auf ein abgeschlossenes natives Erscheinen im Testfenster.

Der zuvor fehlgeschlagene Test prüft nun zusätzlich native Auswahl, Verlassen/Wiedererscheinen und dieselbe Controlleridentität. Seine ursprüngliche Bedingung eines erneut gestiegenen Onboarding-Zählers und alle Datums-/Datei-/Queueassertions bleiben bestehen. Die zusätzliche Regression führt zwei weitere Breiten-/Schrift-/Tabrundläufe mit einer bereits ausstehenden Movie-Mutation durch; vollständige Filme, Listen, Dateibytes und Journaleintrag samt Token bleiben vergleichbar. Es gibt keine abgeschwächte Assertion, deaktivierte Variante, neue Timeoutpolitik oder direkten Testaufruf der produktiven Appearancefunktion.

Dieser Fix verändert ausschließlich drei Testquellen und die beiden Notes. Alle Appquellen einschließlich der PR-2-Fokusregel und PR-1-Datumskorrektur, der bisherige Metadaten-Testfix, die Fachverträge und alle Projekt-/Builddateien bleiben bytegleich. Tatsächlich ausgeführte statische/Installerprüfungen und die noch lokal erforderliche native Abnahme stehen im Fixpaket. Mangels Swift/Xcode/Simulator ist ein grüner nativer Lauf hier ausdrücklich nicht bestätigt.

## TMC-CLUB-ALLTAG-PR 2/8 – Reiner Filmabendfokus auf derselben Home- und Shell-Grenze

Dieser Abschnitt und `MOVIE_NIGHT_LIFECYCLE_CONTRACT.md` ersetzen die reine `proposedStart >= now`-Fokusauswahl und den 1-ms-Auslauf aus Club-PR 4. Die dortige Zukunftsregel für Antwortaufgaben bleibt ausdrücklich erhalten. PR 1 und `WATCHED_DATE_CONTRACT.md` bleiben unverändert; Home löst keinen Datumsschreibauftrag aus.

| Modul | Verantwortung |
|---|---|
| `ClubHomeMovieNightFocus` | Reine gruppenbezogene Auswahl, exklusive obere Zeitgrenze, getrennte kommende Termine, Aktionsbestand und nächste Zeitgrenze. |
| `ClubHomeMovieNightTiming` | Mit denselben Eingaben erfasste Tageslage, neutraler Beginnhinweis und formatierbare Überschrift. Kein eigener Zeitgeber. |
| `ClubHomeSnapshotBuilder` | Verbindet den einzelnen Fokus mit den bisherigen Antwort-/Zusagenwerten; alle kommenden Antwortaufgaben bleiben separat. Bestehende übrige Projektion unverändert. |
| `ClubHomeNextMovieNightView` / `ClubHomeMovieNightDateView` | Bestehende Karte, vollständige Terminsituation und kombinierte Accessibility-Aktion; natürliche Höhen und DisplaySettings. |
| `ClubHomeModel` | Unveränderter Fensterbesitz, detached Build-/Livegates und genau eine Einmalaufgabe; deren Abschluss prüft zusätzlich den ursprünglichen vollen ClubHomeContext. |
| `ClubHomeActionResolver` | Nach dem bisherigen Handoff live Fokus oder noch kommenden Antworttermin prüfen; bestehende Zielnavigation erhalten. |
| `AppShellUITestMovieNightClock` / `Controls` | Ausschließlich opt-in DEBUG-Fixture, kontrollierte Zeit und lokale Ereignisse ohne Echtzeitpolling; echte Shell-/Aktionsregressionen. |

Das Fokusende ist `max(Calendar.dateInterval(.day, start).end, start + 21.600 Sekunden)` mit exklusiver Obergrenze. Die explizite Inputzeitzone wird zuerst am Kalender gesetzt. Eine pauschale Tagesdauer wird nicht verwendet. Unter gültigen begonnenen Terminen gilt Start absteigend, UUID aufsteigend; sonst Start und UUID aufsteigend für kommende Termine. `nextMovieNight` bleibt als Schnittstelle bestehen und bezeichnet diesen Fokus. Die Antwortarrays und -anzahl verwenden weiterhin ausschließlich Starts ab einschließlich now. Antworten und Ereignisse werden nicht verändert oder nachträglich klassifiziert.

Der nächste Start kann eine noch laufende Fokusfrist ablösen. Die Einmalgrenze ist deshalb das Minimum aus nächstem echten zukünftigen Beginn, Fensterende des gewählten begonnenen Fokus und nächster lokaler Tagesgrenze. Der Model-Sleeper, Generation und Abbruch bleiben am bestehenden Besitzer. Rückkehr-/Kalender-/Zeitzonen-/Uhrzeithooks sowie Domainrefreshkoordination bleiben bytegleich. Größen- und Schriftwechsel lesen denselben Snapshot und starten keine weitere Arbeit aus der Karte.

Die Tageslage wird im Builder mit dessen injizierter Zeit berechnet. Formatierung verwendet weiterhin die Umgebung für Datumssprache, Kalender und Zeitzone; die neue UI-Fixture injiziert dazu passend ihre kontrollierten Kalender-/Zeitzonenwerte. Der nach Beginn sichtbare Hinweis beschreibt ausschließlich den vorgesehenen Beginn und die unbestätigte Durchführung. Status und eigene Antwort bleiben voneinander getrennt. Der ursprüngliche Home-Aktionskontext einschließlich persönlicher Aktivierung wird weitergereicht; vor und nach dem bestehenden Checkpoint-/Sheet-Handoff gelten unverändert die Shellgates. Der Resolver liest erst danach aktuelle Storewerte und dieselbe Fokusregel. Ein abgelöster vergangener Fokus wird abgewiesen; kommende Ziele aus der vollständigen Antwortliste bleiben zulässig.

Neue pure Regressionen prüfen exakte Grenzen, Mehrfachauswahl/UUID-Ties, Antworten, Sommer-/Winterzeit und Kalender-/Zeitzonenwechsel. Isolierte echte Storetests verwenden DataSafetyResources, lokale Transports/Reader, kontrollierte Zeit und einen abbrechbaren Einmal-Sleeper. Sie vergleichen vollständige Modelle, Dateien und Defaults über Start/Mitternacht/Ende und prüfen die bestehende Shell-State-Navigation sowie A → B → A. Fünf neue UI-Tests ergänzen tatsächliche Kartenaktionen, Ablauf, Tagesbezug, Layout-/Schriftwechsel und Gruppenrundlauf. Die vier bestehenden geänderten Testdateien ersetzen nur die ausdrücklich obsolete Fokus-/1-ms-Erwartung; alle anderen Regressionen bleiben erhalten. Tatsächliche statische/Installerprüfungen stehen im Paket, native Builds und Swift-/UI-Läufe bleiben ohne Apple-/Swift-Toolchain lokal offen.

Es entstehen keine neuen Domainstores, Abschluss-/Persistenz-/CloudKit-Felder, View-Refreshschleifen oder Schema-Schritte. Projekt/Scheme und sämtliche Build-/Signing-/Concurrency-Einstellungen bleiben unverändert. Folge-PRs müssen bestätigte Abschlüsse als zusätzlichen gemeinsamen Ausschlussgrund ergänzen und die bewusste Abschlussaktion weiterhin strikt vom Lesen eines Termins trennen.

## TMC-CLUB-ALLTAG-PR 1/8 – Explizites Datum ohne Lifecycle-Write

Dieser Abschnitt und `WATCHED_DATE_CONTRACT.md` ersetzen die historische Öffnungsdatumsregel des UX-PR-5-Abschnitts. Alle anderen aktuellen Fach-/Runtime-/Refresh-/Discovery-/Ratingverträge bleiben bestehen.

| Modul | Verantwortung |
|---|---|
| `MovieDetailEditTarget` | Unveränderliches Ziel mit Film-ID, Liste, vollständiger erster Aktivierung und lokaler Zielrevision. |
| `MovieDetailPersonalInfoEditor` | Flüchtiger Besitzer der Ziel-/Bindungsprüfung; lesende Appearance und direkte, nur durch Nutzeraktionen ausgelöste Ort-/Vorschlagenden-Setter. Kein Domainstore. |
| `MovieDetailPersonalInfoEditor+Date` | Auswahl-UUID, ursprüngliches optionales Datum, geprüfte Bestätigung/Entfernung und requestgebundener Dismiss. |
| `MovieWatchedDateEditorView` | Nativer DatePicker mit ausschließlich lokalem Auswahl-State, Speichern/Abbrechen und verständlicher Nichtverfügbarkeit. |
| `MovieDetailWatchedSectionView` | Aktuelles optionales Datum bzw. „Datum unbekannt“ und ausdrückliche Datumsaktionen; bestehende Menüs und Backlogaktion. |
| `MovieDetailView+Lifecycle` / `+Content` | Bestehenden Detailbesitz anbinden; keine schreibende Initialisierung oder `onChange`-Rückkopplung persönlicher Angaben. |
| `MovieDetailView+TMDb` | Vor Taskstart erfasstes Ziel und bestehende Koordinatorgates bis zum Storepatch; kein Write in verschwundene Filme. |
| `MovieLibraryDetailDestination` | Zusätzlich zur bestehenden Auswahl-/Aktivierungs-/ID-Prüfung die ursprüngliche Listenauflösung beim Setter erhalten. |

Der Detailview behält einen `@StateObject` für seine flüchtige Bearbeitungsgrenze; echte Domainstores kommen unverändert aus dem Environment. Dieselbe erste Aktivierung bleibt auch bei erneutem Erscheinen maßgeblich. Ein bewusstes anderes Filmziel in derselben Aktivierung erhält eine neue Revision. Alte Bindings werden über die beim Erzeugen erfasste Zielrevision geprüft und lösen aktuelle Listenwerte per UUID auf. Der DatePicker-Fallback heute existiert ausschließlich im noch unbestätigten Formularauftrag. Nichtoptionaler Picker-State und optionaler Movie-Wert sind getrennt.

Vor Bestätigung muss außerdem das aktuell gespeicherte Datum dem optionalen Ausgangsdatum entsprechen. So kann eine ältere Auswahl keine zwischenzeitliche Datumsänderung überschreiben. Andere Änderungen am Film, etwa Ort, Titel, Ratings oder Anreicherung, bleiben erhalten, da ausschließlich das Datumsfeld des neuesten Modells mutiert wird. Ein identischer Wert vermeidet den Bindingwrite. Interaktiver Dismiss trägt die ursprüngliche Auswahl-ID; ein älterer Abschluss kann keinen neueren Auftrag schließen.

Alle persönlichen Schreibzugriffe prüfen aktuelle volle Aktivierung, aktuelle Zielrevision, Film-ID der Eingangsbindung und Mitgliedschaft in der ursprünglich erfassten Liste. Gruppenwechsel entwertet synchron über den Storekontext, ohne auf den späteren SwiftUI-Observer zu vertrauen. Der Observer räumt nur noch Formular und laufende Metadatenpräsentation auf. Ein alter Editor übernimmt keine neue Gruppenaktivierung. `nil` und benannte `default`-Gruppe bleiben unterschiedliche Identitäten. Diese gruppenbezogenen Metadaten erzeugen weder eine Profilzuordnung noch Rating-Schreibrechte; die bestehenden profilabhängigen Rating-/Handoffprüfungen bleiben bytegleich.

Die Ort-/Vorschlagenden-Menüs behalten ihre Inhalte und bisherige Semantik einschließlich der Backlog-Ortssperre; die Umstellung auf direkte geprüfte Setter entfernt lediglich die Rückkopplung durch programmgesteuertes Lesen. `OnboardingProgress.incrementDetailOpenCount` erhält kompatibel optionale Defaults; die Detail-Länderpräferenz nutzt dieselben bereits injizierten UI-Defaults. Live-Defaults bleiben unverändert, neue Hostingtests öffnen ausschließlich eigene Ressourcen.

Die existierende Anreicherung verwendet jetzt ihren vorhandenen `isCurrent`-Parameter auch im Sammlungsdetail. Die Aufgaben erfassen das ursprüngliche Ziel vor dem Taskstart und prüfen außerdem TMDb-ID und Filmgruppe. Der bestehende Koordinator schützt weiterhin seine Anfrage-/Anbieterrevision, Cancellation und Folgepublikationen. Der Storepatch liest den aktuellen Film; sein Datenformat bleibt unverändert und enthält kein Sichtungsdatum. Eine tatsächlich fehlende Metadateninformation darf weiterhin ihren bisherigen Patchwrite auslösen. Ein identischer Patch und reines Öffnen schreiben keinen Film.

Tests ergänzen den echten Detail-Appearance-/Bindingpfad mit injiziertem Präsentationseditor, eigenen Defaults/Dateien, lokalen Repositoryantworten und der vorhandenen Queue mit offline geschaltetem Testtransport. Persistierte Filme und ausstehende Mutationen samt Token werden verglichen; weitere Fälle sichern Datumsauswahl, Abbruch, Entfernen, veraltete Rückrufe, Film-/Listen-/Gruppenrundläufe und unveränderte Statistik-/Timeline-Inputs und Filter. Die existierenden Unit-/UI-Testdateien bleiben vollständig erhalten. Apple-Typprüfung, native Builds, alle Swift-/UI-Tests und visuelle/VoiceOver-Abnahme sind mangels Toolchain lokal offen; ausgeführte Grammatik-/Quell-/Installerprüfungen stehen im Paket.

Statistik-/Timeline-Regeln, QuickAdd-Flag, Rating-/Draft-/Queue-/ACK-Verträge, fünf Tabs, dauerhafte Splitinstanzen, fensterbezogene Navigation und zentrale Refreshkoordination bleiben unverändert. Es gibt keine CloudKit-Schemaänderung und keine Development-/Production-Migration. Der nächste PR beginnt erst auf dem erneut gelieferten aktuellen Projekt; insbesondere spätere Filmabendabschlüsse dürfen Lesepfade nicht wieder zu Datums-Schreibpfaden machen.

## TMC-WARNINGS-PR 2/2 – Explizite Callback-Grenzen bei bestehenden Lebenszyklen

Die Cancellation- und Termination-Handler behalten ihre äußere schwache Referenz. Jeder innere MainActor-Task erhält eine eigene schwache Capture-Liste, statt die äußere schwache Variable erst in seiner späteren Ausführung zu lesen. Nur die vorhandene zugehörige Waiter-/Anfrage-ID wird bearbeitet. Es gibt keine zusätzliche Aufgabe, stärkere Lebensdauerbindung oder Änderung an den bestehenden Request-/Continuation-/Retry-Übergängen.

Die lokale Zurück-Operation im unveränderten Split ist ausdrücklich `@MainActor @Sendable () -> Void`. Ihre Capture-Liste enthält ausschließlich die vorhandenen MainActor-isolierten Store-/Navigationsreferenzen; der Körper erfasst zusätzlich die unveränderliche Sendable-Auswahl und die ursprüngliche UUID-Revision. Der Kontext wird beim tatsächlichen Handoff-Abschluss aktuell gelesen und die Navigation prüft weiterhin Auswahl, volle Aktivierung und Revision. Native Kompaktspaltenrückmeldung, explizite Auswahl, Sheet-Ende und Detailidentität bleiben getrennt wie im Library-Navigationsfix festgelegt.

Der Bild-Gültigkeitsvertrag ist von `PosterImageScope` über Property/Initialisierer von `CachedAsyncImage` bis zu `CachedImageLoadModel.phase` und `.load` ausdrücklich MainActor-/Sendable-typisiert. Alle bisherigen Funktionskörper und Default-Gates bleiben erhalten. Der Gate wird weiterhin synchron erneut aufgerufen; ein Gruppen-/Profilrundlauf kann weder alte Phasen noch verspätete Erfolge oder Fehler wieder zulassen. Öffentliche URL-/Größenvarianten dürfen unabhängig davon dieselbe Arbeit teilen.

Die fünf PR-1-Quellkorrekturen, alle bestehenden Testquelldateien und alle Konfigurations-/Datenverträge bleiben bytegleich. Bestehende Refresh-, Navigations-/Handoff-, Discovery- und Bild-Admissiontests sind der lokalen Abnahme zugeordnet; es wurden keine Assertions, Wartezeiten oder Parallelitätsregeln verändert. Die zweiteilige Quellenbereinigung ist abgeschlossen, während die tatsächliche Apple-Typprüfung, null Compilerwarnungen in allen Konfigurationen und die vollständige Swift-/UI-Testabnahme hier ohne Toolchain noch ausstehen.

## TMC-WARNINGS-PR 1/2 – Explizite Grenzen ohne neuen Besitzer

Die Inbox bleibt prozessweit MainActor-isoliert. Nur die Auflösung der Live-Standardabhängigkeit wechselt aus dem Standardargument in einen isolierten Funktionskörper: `AppShellView` verwendet `pushInbox ?? .shared`, der Router einen kleinen delegierenden Einstieg ohne Inbox-Argument. Der ausdrücklich injizierte Router-Einstieg bleibt nichtoptional; sein Parsing-/Enqueue-/Notification-Körper bleibt bytegleich. Isolierte Shells behalten ihre eigene Inbox und sämtliche bisherigen Besitzer.

`ratingDraftURL(root:key:)` erhält an seiner Extension-Definitionsstelle ausdrücklich `nonisolated`. Der vorhandene nonisolated Basistyp, Sendable-Schlüssel und die reinen URL-Helfer ermöglichen denselben synchronen Pfadaufbau auf der seriellen Entwurfs-Queue. Es ändern sich weder Pfadkomponenten noch Format, Generationen, Dateiarbeit oder Fehlervertrag. Entsprechend wird ausschließlich der unveränderliche Notification-Name für Anbieterpräferenzen ausdrücklich `nonisolated`; Store, Speicherkeys und synchrone Posts bleiben erhalten.

Der eigene Avatar-Reader-Actor deklariert seinen Lesezugang ausdrücklich `async throws`. Der vorhandene asynchrone Sendable-Adapter behält sein `try await`; der Readerkörper bleibt bytegleich und enthält keine neue Suspension. Cacheactor, lokale Dateiquelle, ImagePreparationWorker, Flights und Consumer-/Epochengates bleiben unverändert.

Alle bestehenden Testquelldateien bleiben bytegleich; die direkt betroffenen Inbox-, Entwurfs-, Preferences- und Avatarprüfungen sind der lokalen Abnahme zugeordnet. Es gibt keine neuen ungeprüften Sendable-Grenzen oder geänderten Compileroptionen. Native Swift-/Apple-Typprüfung und die Entfernung der sechs konkreten Diagnosen sind hier mangels Toolchain nicht bestätigt. Die vier Callback-/Capture-Positionen bleiben für PR 2 erhalten; der aktuelle Library-Navigationsfix und die separaten Runtime-/Refresh-/Discoveryverträge gelten unverändert.

## TMC-FEINSCHLIFF-PR 7 – Breitenangepasste Agenda und Datumsauswahl

Die Nutzermessung von 339,333 statt maximal 281 Punkten präzisiert die vorherige Assertion: Es liegt ein Breitenüberstand vor. Der neue Upload enthält den vorherigen Rasterfix. Seine Vermutung zur Ursache ist für diese Meldung überholt; Raster und ursprünglicher Regressionstest werden in dieser Korrektur nicht erneut geändert. Der kleinste Raster-Mindestwert beträgt 342 Punkte, sodass das schmale Angebot die Agenda betrifft. Hier werden die Mindestbreitenrisiken des eingebetteten nativen Datumsfeldes und langer horizontaler Beschriftungen beseitigt; ein isolierter SDK-Messwert allein für den DatePicker wird nicht behauptet.

- `MovieNightCalendarDayPicker` besitzt nur die vorhandene Monatsprojektion und Tagesbindung. Bei normaler Schrift prüft `ViewThatFits` zuerst die natürliche kompakte DatePicker-Breite; die Fixierung betrifft nur dessen Kandidatenmessung, keinen Eltern-/Testframe. Bei Accessibility-Schrift wird dieser Controltyp vollständig durch ein Tagesmenü ersetzt. Dessen kurzer Auslöser zeigt „Datum“, sein Accessibility-Label „Tag auswählen“ samt vollständigem Datumswert. Die vollständige Tagesliste und Auswahlmarkierung kommen aus denselben bereits vorhandenen Monatsdaten.
- Der Get-Fallback für eine außerhalb des angezeigten Monats liegende Auswahl und der Setter `calendar.startOfDay` sind aus dem bisherigen inline DatePicker übernommen. Native Auswahl und Menü verwenden dieselbe Bindingfunktion, denselben Kalender, dieselbe Zeitzone und dieselben ersten/letzten Monatstage. Es entsteht keine eigene Kalender-/Ereignisquelle und kein Domainmodell.
- `MovieNightCalendarAgendaView` verwendet eine kurze Überschrift, natürlich mehrzeilige Texte und bei Accessibility-Schrift eine vertikale Symbol-/Datumsanordnung. Vollständige Datums-/Eventlabels, ausgewählte Tage, Leertage und Ereignissortierung bleiben erhalten. Es werden keine Schriftobergrenze, Schrumpffaktoren, festen Kalenderbreiten oder Clippingpfade eingeführt.
- Der Root mit Snapshotinput und vollem `MovieRatingWriteContext`, Kalenderarithmetik, Raster, Monat/Agenda-Entscheidung, Datenbesitzer, Cloudrefreshes und Roulette bleiben bytegleich. Größen-/Schriftänderungen beginnen keine Arbeit und verändern keine Auswahl; das Menü ist nur eine andere Darstellung derselben Tagesauswahl.

`MovieNightCalendarAgendaLayoutTests` trennt die bisher zusammen gemessenen Verbraucher: vier Fälle für den inneren Datumsauslöser, vier Fälle für die Agenda mit sieben vollen Wochentagsnamen/lokalen langen Eventtiteln und zwei Locale-Fälle für unveränderte Auswahl über wiederholte Neuvermessung. Alle verwenden eigene DataSafetyResources und keine Livequellen. Die vorhandene fehlgeschlagene Testdatei samt sämtlicher Breiten-/Höhenassertions und vorherigen Fünf-/Sechswochenfällen bleibt vollständig bytegleich. Ein zusätzlicher `MovieNightAdaptiveUITests`-Fall prüft die echte Menüauswahl mit der vorhandenen isolierten Planungsfixture; alle alten UI-Testkörper bleiben unverändert.

Die Nutzer-Rückmeldung ist der tatsächliche native Befund vor dieser Korrektur. Ein erfolgreicher nativer Nachtest wird hier nicht behauptet: Swift-Typprüfung, Xcode/Simulator und Instruments fehlen weiterhin. Grammatik-, Quell- und Installerprüfungen sowie die konkrete lokale Nachprüfung werden im Paket getrennt dokumentiert.

## TMC-FEINSCHLIFF-PR 7 – Vollständig vermessenes Monatsraster

Nach der lokalen Xcode-Abnahme wird ausschließlich das kleine Monatsraster samt gezielter Messregression korrigiert. `MonthGridView` verwendet ein reguläres SwiftUI-`Grid`: eine Kopfzeile, anschließend je sieben vorhandene `MovieNightCalendarDayItem` pro Wochenzeile. Alle Zellen werden vor der Darstellung vermessen, ohne Lazy-Viewport oder feste Höhe. Führende/folgende Leerslots nehmen mit `gridCellUnsizedAxes` an keiner zusätzlichen Achsenexpansion teil; Tageszellen bestimmen weiterhin die natürliche Wochenhöhe. Die bisherigen sieben Mindestbreiten, Abstände, Innenabstände und Flächen bleiben aus dem vorhandenen Vertrag erhalten.

Die stabilen `.day(Date)`-/`.blank(month:slot:)`-IDs bleiben für die Datums-/Leerslots maßgeblich. Wochenzeilen verwenden ihren stabilen Index innerhalb desselben Monats. Die vorhandene Wochentagsreihenfolge und der komplette Tageszellenkörper bleiben bytegleich. Auswahl, Datumsermittlung, Snapshotbuilder, Monat/Agenda-Umschaltung, volle Aktivierungsgates sowie Kalender-/Roulettebesitzer und deren Aufgaben ändern sich nicht.

`MovieNightAdaptivePresentationTests` behält sämtliche ursprünglichen Breiten-/Höhenbedingungen. Die bisher verschachtelte Kalenderassertion wird getrennt, damit die tatsächlich fehlgeschlagene Dimension sichtbar wird. Zwei zusätzliche Fälle für fünf/sechs Kalenderwochen prüfen die vollständige natürliche Höhe vor Präsentation; ein verdoppeltes vertikales Angebot darf sie nicht vergrößern. Alle bisherigen Roulette-Testkörper und Standard-Messparameter bleiben erhalten. Es gibt keinen Testframe, der einen Überstand verbergen würde. Native Tests konnten hier mangels Swift-/Apple-Toolchain nicht wiederholt werden. Die Verbindung zwischen Lazy-Messung und gemeldeter Assertion ist ein Codebefund, kein hier erhobener SDK-Messwert; der neue lokale Regressionstest prüft genau diesen Vertrag.

## TMC-FEINSCHLIFF-PR 7/7 – Adaptive Planung ohne neue Domainbesitzer

Der Abschluss ändert die Präsentation des vorhandenen Kalender-/Roulette-Features. Snapshotbuilder, Roulette-ViewModel, Engine, Stores und Cloud-Pipelines bleiben unverändert. Die vorherigen Daten-/Aktivierungsverträge und die Vertragsdateien bleiben maßgeblich; ältere Angaben zu zufälligen Kalenderidentitäten oder fixer Bühnenhöhe gelten nur historisch.

| Modul | Verantwortung / Grenze |
|---|---|
| `MonthGridBuilder` / `MovieNightCalendarDayItem` | Vorhandene Kalenderarithmetik mit stabilen Datum- und Monats-/Slot-IDs; keine Events und keine UUID-Erzeugung. |
| `MovieNightCalendarMonthPresentation` | Kleine synchrone Projektion der bereits gefilterten `eventsInMonth`; Ereignisse je Kalendertag, geordnete Datumsslots, Agenda-Tage mit Ereignissen oder Auswahl. Keine zweite Datenquelle oder neue Filterregel. |
| `MovieNightCalendarMonthView` | Auswahl zwischen Raster und Agenda über Accessibility-Schrift bzw. wirklich angebotene Breite und skalierte Mindestzellbreite. Beide Darstellungen nutzen dieselbe Projektion und Binding. |
| `MonthGridView` / `MovieNightCalendarAgendaView` | Vollständige Datumslabels, stabile Tagesidentität und Auswahl; Agenda-Datumsauswahl für jeden Monatstag, Ereignisvorschauen und leere Tagesauswahl. Keine Modellbesitzer, Aufgaben oder Refreshes. |
| `MovieNightCalendarDateLabel` / `DayEventListView` / `MovieNightEventRow` | Vollständiges Datum, Uhrzeit, Status, Film, Vorschlagende, Notiz und Antwortzahlen; natürliche Text-/Zeilenhöhen. Formatter lebt am MainActor, ohne Bild-/Netzwerkarbeit. |
| `MovieNightCalendarContentView` | Behält Monat, Tagesauswahl, ursprünglichen Snapshotbuilder und Refresh-/Sheet-Lebenszyklus. Flüchtiger Snapshotinput enthält volle Aktivierung, Monat und Tag; unpassende Zwischenstände werden nicht als passende Ereignisse angeboten. |
| `MovieNightAdaptiveRow` / `MovieNightWrappingLayout` | Platzieren dieselben kleinen Inhalts-/Aktionsslots anhand angebotener Breite und natürlicher Höhe. Null/ein/zwei Slots und RTL sind berücksichtigt; keine dauerhaften Zustände und kein Wechsel von Featurewurzeln. |
| `MovieNightPlanningSectionPicker` | Bestehende Bereichsauswahl, normal segmentiert und bei großer Schrift/geringer Breite umbrechend. Bewusster Kalender-/Roulettewechsel behält den bisherigen Besitzervertrag. |
| `MovieNightSurface` | Tatsächlich wiederverwendete Planungsflächen für Karte, Inset und Bereichsleiste; DisplaySettings-Rundung/Dichte, semantisch deckend bei Reduce Transparency, stärkere Konturen bei erhöhtem Kontrast. |
| `MovieRouletteStagePresentation` | Reiner Leser des bestehenden Auslosungszustands: leer, bereit, laufend, Gewinner. Laufend gibt absichtlich keinen Kandidaten vorzeitig frei. Keine Ziehung, Requestqueue, Uhr oder Task. |
| `MovieRouletteTrackLayout` / `MovieRouletteStripCandidateView` | Natürliche Kartenhöhe und animierbare bestehende Indexposition; Zentrierung, Kartenbreite, Abstand und Fade bleiben aus den bytegleichen Strip-Metriken. Posterhöhe wird vor dem messenden Overlay reserviert, PR-3-Posterpipeline bleibt in `GoalPosterTileView`. |
| `MovieRouletteQuietStageView` / `MovieRouletteSpinStripView` | Ruhige vertikale Alternative bei Reduce Motion, Accessibility-Schrift oder schmalem Angebot. Normaler Streifen bleibt erreichbar; kein wanderndes Band oder Pulsieren bei Reduce Motion. |
| `MovieRouletteHeaderCard` / `StageCard` / `CandidatesCard` / `ResultCard` | Adaptive Reihen, natürliche Titel-/Ergebnishöhen, bedienbare Folgeaktionen; vorhandene Quellen, Kandidatenvorschau, Wahrscheinlichkeiten und Aktionen bleiben fachlich gleich. |
| `MovieRouletteView` | Genau ein bestehendes StateObject, bisherige Store-Abonnements/Refreshaufgabe. Alle bisherigen Ergebnisaktionen behalten volle Kontextgates; Modellkontext verhindert Bedienung eines noch nicht umgestellten Modells. Reduce Motion deaktiviert zusätzlich Ergebnissprünge und Transaktionsanimationen. |
| `AppShellUITestPlanningData` / `AppShellUITestPlanningControls` | Nur DEBUG und nur im bestehenden explizit isolierten Shellmodus: lokale Film-/Eventdaten, gleiche Domainstore-Besitzer, keine Poster-URLs, flüchtige Text-/Breiten-/Accessibilityschalter. Keine System-Accessibilitywerte oder produktiven Defaults schreiben. |

### Zustands- und Integrationsgrenzen

- Kalender-Raster und Agenda besitzen keine eigene Monats-/Tagesauswahl. Die beiden Bindings bleiben in `MovieNightCalendarContentView`; dieselben Snapshotereignisse bestimmen Punkte, Vorschauen und Tagesliste. Der kompakte Datumspicker erhält exakt denselben Kalender und dieselbe Zeitzone. Bestehende Monats-/Heute-Logik, Sortierung und Ausblenden abgesagter Events bleiben im bisherigen Builder bzw. Elternfeature.
- `MovieRouletteSpinStripLayout` bleibt als Typ im bisherigen Quellpfad und vollständig bytegleich, damit die vorhandenen Layouttests unveränderte Zentrierungswerte prüfen. Nur die umgebende Höhenmessung und die alternative Komposition ändern sich. Die alte 260-Punkte-Begrenzung sowie pulsierende Skalierung sind entfernt. Ein kleines reserviertes Poster-Overlay misst nur seine feste verfügbare Fläche; es besitzt nicht die natürliche Bühnenhöhe.
- Reduzierte Bewegung ändert ausschließlich die Darstellung. Gewinner und Completion kommen weiter aus der unveränderten Engine und ihren bisherigen Aufgaben. Keine View erstellt Generatoren, Timings, neue Stores oder erneute Spins aus einer Größen-/Accessibilityänderung. Entfernen und nochmal drehen verwenden weiterhin die ursprünglichen ViewModelmethoden.
- Kalender-Eventöffnung, Vorschlags-/Preset-Sheets und Roulette-Folgeaktionen sichern weiterhin den vollständigen `MovieRatingWriteContext`, einschließlich Reaktivierung nach A→B→A. Ein bloßer Gruppenname oder dieselbe Gruppen-ID ersetzen diesen Vertrag nicht. Die beiden ursprünglichen `.task(id: context)`-Refreshes sowie der explizite Kalender-Retry sind in Anzahl und Zuständigkeit erhalten.
- Der Serienabgleich bestätigt die unveränderten fünf Tabs und deren behaltene Besitzer, safe-area-basiertes Kontext-Inset, Settings-Ziele, Scanner-/Suchkontext, vorbereitete und aktivierungsgeschützte Poster, Discovery-Teilereignisse sowie frühe lokale Statistik und den kontextgeschützten Taste-Anker. Eine native Sicht-/Bedienprüfung wird daraus nicht abgeleitet.

### Tests und verbleibende native Abnahme

`MonthGridIdentityTests` prüft beide Leerslotarten, Datums-/Monatsidentität, Wochentagsbeginn in drei Zeitzonen einschließlich DST, Schaltjahr und die unveränderte Snapshot-/Agendaauswahl. `MovieRouletteStagePresentationTests` verwendet drei deterministische Engine-Seeds und prüft laufenden/abgeschlossenen Zustand ohne zweite Ziehung. `MovieNightAdaptivePresentationTests` misst echte SwiftUI-Hosts mit isolierten DisplaySettings bei 280/360/540 Punkten und normaler/Accessibility-Schrift, langen natürlichen Bühnen-/Ergebnishöhen sowie einer einzelnen verbleibenden Aktion. Es prüft am bestehenden ViewModel, dass Neuvermessung und Accessibilitywechsel keinen Spin starten oder resetten.

Die vier neuen `MovieNightAdaptiveUITests` verwenden ausschließlich die bestehende Shell-Testumgebung: Raster/Agenda und Eventöffnung, normale/reduzierte Bewegung bei einem deterministischen Kandidaten, große Schrift mit deckenden Flächen/Kontrast sowie Entfernen und tatsächlicher Gruppenwechsel während des Folgespins. Sämtliche bestehenden 297 Unit- und 60 UI-Quelldateien, insbesondere Kalender-/Roulette-/Kandidaten-/Shell-/Handoff- und korrigierte Statistiktests, bleiben bytegleich.

In dieser Linux-Umgebung sind nur Swift-Grammatik-, Quellintegritäts- und Python-/Shell-Installerprüfungen ausführbar. Swift-Typprüfung, Apple-Build/Test, native Layout-/VoiceOverprüfung und Instruments fehlen. Das Paket dokumentiert Ergebnisse und konkrete offene Schritte einschließlich vollständiger Serienmatrix; es enthält keine erfundenen Laufzeit- oder Speicherwerte. Der Patch ändert keine `.xcodeproj`, Buildoptionen oder Persistenz-/Domainverträge.

## TMC-FEINSCHLIFF-PR 6/7 – Statistikpräsentation in einer behaltenen Featureinstanz

Die lange Anordnung aus PR 5 wird ausschließlich auf Präsentationsebene ersetzt. `StatsViewModel`, seine Pipeline, Snapshot, sämtliche Builder/Insights, Popularitätsclient/-store, Darstellermodell und Personendetails bleiben bytegleich. Auch die nach PR 5 im aktuellen Upload ergänzte SwiftUI-Importkorrektur im Lifecycle bleibt erhalten. Die früheren Beschreibungen der langen Kartenfolge sind damit historisch; der Datenvertrag aus PR 5 bleibt aktuell.

| Modul | Verantwortung |
|---|---|
| `StatsView` / `StatsView+Presentation` | Derselbe Scrollhost und dieselben StateObjects; Übersicht, drei stabile Bereiche und vorhandene sekundäre Ziele zusammensetzen. Keine zusätzlichen Navigationsstacks für Themenbereiche. |
| `StatsOverviewSummaryView` | Vorhandene Werte formatieren, Durchschnitt samt Maßstab/Modus erklären, früh verfügbare lokale Kennzahlen zeigen. Keine fachliche Berechnung. |
| `StatsPresentationSection` / `StatsSectionHeaderView` | Stabile drei Arten, ihre Reihenfolge, Titel und beschreibenden Vorschautexte; Header mit mindestens 44 Punkten Bedienhöhe und zugänglichem Öffnungszustand. |
| `StatsPresentationSectionView` | Inhalte im vorhandenen Feature auf-/zuklappen; keine Modellbesitzer und keine `.task`-/Refresharbeit. |
| `StatsPresentationState` | Flüchtige offene Bereiche, ein aktueller Sprungauftrag, verbrauchte Request-ID und gemounteter Taste-Anker samt Aktivierung. Reiner testbarer Wert. |
| `AppStatisticsScrollRequest` / bestehende Shell | Bisherigen Overview-/Taste-Auftrag um seine ursprüngliche volle Aktivierung ergänzen. Timeline/Ziele behalten ihre bisherigen Ziele und Navigationspfade. |
| `StatsMetricGrid` / `StatsWrappingLayout` | Natürliche Maße anhand tatsächlicher Breite messen, ein/zwei Spalten beziehungsweise Umbruch und RTL platzieren. Keine Bildschirmheuristik oder Geometrie-State-Schleife. |
| `StatsCards` | Vorhandene semantische Karten an DisplaySettings für Dichte, Rundungen und Kartenstil anbinden; erhöhte Kontraste und natürliche Texthöhe. |

### Vollständige Karten- und Zugangszuordnung

| Bisheriger Bereich | Aktueller Platz | Erhaltene Inhalte/Aktionen |
|---|---|---|
| `filterCard` | Ganz oben | Derselbe Zeitraum und derselbe kontextgeschützte Ortsfilter, jetzt mit natürlichem Umbruch. |
| `heroCard` / Dashboard | Gemeinsame Übersicht | Filmzahl und Durchschnitt zusammengeführt; aktive Mitglieder und letzte Sichtung als Zusatztexte. |
| `kpiRow` / KPIs | Gemeinsame Übersicht | Filme, Durchschnitt, Beiträge, Zahlenwertungen, aktive Mitglieder und Bewertungsabdeckung; keine doppelte große Zusammenfassung. |
| `ratingDimensionsCard` | Unser Geschmack | Stärkstes/schwächstes/kontroverses Kriterium und persönlicher Schwerpunkt unverändert. |
| `tasteDynamicsCard` | Unser Geschmack | Geschmackspaare, Bewertungsstil, Hot-Take; unveränderter `.tasteDynamics`-Anker. |
| `pickInsightsCard` | Unser Geschmack | Sämtliche bisherigen Picks und zugehörige Filminformationen. |
| `criticsCard` | Unser Geschmack | Vergleich mit TMDb; beide Abweichungsrichtungen und vollständige Filmlisten. |
| `trendsCard` | Filmjahr & Entdeckungen | Beide Charts, Monatswerte und Monats-Filmlisten. |
| `highlightsCard` | Filmjahr & Entdeckungen | Vollständige bisherigen Top- und kontroversen Highlights. |
| `genresCard` | Filmjahr & Entdeckungen | Bisherige Rangfolge, Mehr-anzeigen-Bereich und Genre-Filmlisten. |
| `actorsCard` | Filmjahr & Entdeckungen | PR-5-Karte mit Top 9/25/50, optionale Sortierung und Personendetails/zugehörige Filme. |
| `locationsCard` | Filmjahr & Entdeckungen | Bisherige Orte, Mehr-anzeigen-Bereich und Orts-Filmlisten. |
| `groupHealthCard` | Mitglieder & Vorschläge | „Bewertungsbeteiligung“: Aktivität, Bewertungsabdeckung und gemeinschaftlich bewertete Filme. |
| `ratingsPerPersonCard` | Mitglieder & Vorschläge | Sämtliche Mitglieder, Beiträge, Zahlenwertungen, Durchschnitte und fehlende Bewertungen. |
| `suggestionsCard` | Mitglieder & Vorschläge | Mengen, Mehr-anzeigen-Bereich und Filmlisten je vorschlagender Person. |
| `suggestionQualityCard` | Mitglieder & Vorschläge | Sämtliche Qualitäts-/Tempoinsights mit bisherigen Stichprobengrenzen. |
| Timeline / Ziele | Beschriftete sekundäre Zugänge unter den Themenbereichen sowie bisheriges Shellmenü | Dieselben typisierten Navigationziele und Timeline-Filmnavigation. |

Es entfällt keine der 13 Vertiefungskarten. Ein zusätzlicher Highlightauszug in der Übersicht wird bewusst nicht dupliziert; die vollständigen Highlights stehen im Filmjahrbereich. Karten greifen weiter auf denselben kontextgültigen Snapshot zu. Derselbe Zeitraum-/Ortsinput gilt auch für sämtliche bestehenden Sheets. Die UI-Prozentdarstellung verwendet bei leerem Bestand den tatsächlichen Text „0 von 0“; die bisherigen gegen Null geschützten Fortschrittsberechnungen bleiben identisch.

### Kontextgebundene Bereichsöffnung

Die bestehende Shell erstellt bei `.statistics(.overview/.tasteDynamics)` weiterhin einen neuen UUID-Auftrag und leert denselben Stats-Navigationspfad. Dieser Auftrag trägt zusätzlich `capturedContext` einschließlich tatsächlicher `activationID`; es gibt keine Identität aus Gruppennamen oder alleiniger Gruppen-ID. `StatsPresentationState.receive` akzeptiert ausschließlich passende Overview-/Taste-Aufträge. Geschmack öffnet synchron seinen Bereich, ohne auf Basis- oder Personenarbeit zu warten.

Ein geschlossener Bereich besitzt noch keinen Taste-Anker. Dessen Mount-/Kontextsignal startet denselben Scrolltask erneut. Nur aktueller lokaler Stand plus passender gemounteter Anker erlauben den Geschmacksprung. Nach einem Layout-Yield prüft der reale Aufrufer erneut Cancellation, Request-ID, aktuellen vollen Kontext, lokalen Stand und Anker. `pendingScrollRequest` verhindert, dass ein alter Abschluss einen neueren Auftrag als verbraucht markiert. Overview benötigt keinen fertigen Snapshot. Timeline/Ziele werden nie versehentlich als In-Content-Sprung ausgeführt. Es gibt keine Wartezeitheuristik, kein Polling und keinen neuen Navigationskoordinator.

Offene Themenbereiche sind ein `@State`-Wert derselben StatsView; normale Tabwechsel und Layoutänderungen behalten ihn. Auch bei echter Gruppenreaktivierung darf diese neutrale Viewpräferenz bestehen bleiben. Der bestehende Lifecycle entwertet weiter Orts-/Film-/Genre-/Personenauswahlen; alte Request-/Mountkontexte bleiben synchron unbrauchbar und werden anschließend aufgeräumt. Unabhängige Fenster besitzen ihre eigenen Zustände. Es gibt keine neue Persistenz für Bereiche.

### Unveränderte Daten- und Testgrenzen

Auf-/Zuklappen ändert keinen `StatsViewModel.Inputs`-Wert und besitzt keinen Transport. Personenanreicherung bleibt allein vom PR-5-Auftrag gesteuert, auch bei geschlossenem Filmjahrbereich. Der numerische Snapshot wird weiterhin genau nach dem detached Basisjob nutzbar. Nur die bestehende beobachtete Darstellerkarte erhält optionale Folgepublikationen. Deren Sichtbarkeits-/Disclosure-/Detail-Interaktionsschutz bleibt erhalten.

Neue Tests kontrollieren die reine Öffnungs-/Mountfolge, echte Shellaufträge mit voller Aktivierung, Wiederholungen und alte Abschlüsse sowie den lokalen Stand bei gehaltenem Basis-/Popularitätsloader. Layouttests verwenden nur `DataSafetyResources` und lokale Werte; UI-Tests denselben isolierten DEBUG-Shellroot. Bestehende Unit-/Kontext-/numerische Regressionstests werden nicht geändert. Die UI-Abnahme ergänzt keine produktiven Defaults, CloudKit-Konten, Metadaten- oder Netzwerkabrufe. Apple-Builds, native Swift-/UI-Ausführung, visuelle Geräteprüfung und Instruments bleiben mangels Toolchain offen; ausgeführte Nachweise und konkrete lokale Prüfungen stehen im Paket.

## TMC-FEINSCHLIFF-PR 5/7 – Getrennter lokaler Statistikabschluss

Der aktive Statistikpfad wartet nach dem Basisbuild nicht mehr auf Personenpopularität. Die historische Beschreibung der Stats-Pipeline weiter unten wird durch die folgenden Veröffentlichungs- und Besitzgrenzen präzisiert. Die lange bestehende Statistik-Anordnung bleibt für PR 6 erhalten.

| Modul | Verantwortung |
|---|---|
| `StatsViewModel` / `StatsViewModel+Pipeline` | Bestehende 200-ms-Deduplizierung/Debounce und detached Basisaggregation; sofortiger lokaler Abschluss; eigene Generation und volle Input-/Aktivierungsgates vor jedem Ergebnis. |
| `StatsSnapshot` / `StatsSnapshotBuilder.computeSnapshot` | Unveränderte numerische Projektion mit bisherigen Bewertungs-, Filter-, Identitäts-, Stichproben- und Insightregeln. Keine optionale Datenquelle innerhalb der Aggregation. |
| `StatsPopularityClient` | Zwei injizierbare MainActor-Seams für Wert-Snapshot und asynchrones Preload; live ausschließlich derselbe bestehende `PersonPopularityStore.shared`. Teilfehler bleiben optionale Unvollständigkeit. |
| `StatsActorPopularitySelection` | Unveränderter Häufigkeitsschwellenwert einschließlich aller Gleichstände. `visibleLimit` begrenzt nicht die Anzahl Personenrequests. |
| `StatsActorsModel` / `StatsActorsPresentation` | Eigene beobachtbare Darstellerwerte, optionale Phasen und höchstens eine fertig sortierte vorgemerkte Reihenfolge. Kein Domain-/Cachebesitz. |
| `StatsActorsCardView` / `StatsActorsStatusView` | Dieselbe Top-9-/25-/50-Karte und dieselben Personenaktionen; einzige Viewbeobachtung optionaler Modelländerungen; Sichtbarkeit/Disclosure/Personensheet schützen eine bereits benutzte Reihenfolge. |
| `StatsView+Lifecycle` / `+Calculations` | Livegates lesen vorhandene Besitzer und aktuelle Filterbindungen vor verspäteten Viewtasks. Die Closure erfasst keine StatsView beziehungsweise ihr eigenes Modell. |
| `StatsSnapshotPhase` / `StatsSnapshotStatusView` | Berechnung, lokal verfügbar und leere gefilterte Daten getrennt erklären. Die dauerhafte Kartenkomposition bleibt während der Basisberechnung als nicht interaktiver Platzhalter bestehen. |
| `AppShellUITestStatsProgress` | Opt-in im bestehenden isolierten DEBUG-Root: 80 lokale Gleichstandskandidaten, manuelle optionale Antwort, lokale Personendetails und logische Fixturezähler. |

Ein gültiger Auftrag liest den bestehenden Popularitätssnapshot ohne neue Personenrequests. Derselbe detached Job berechnet anschließend genau einen Basis-Snapshot und sortiert dessen Darsteller mit diesen Cachewerten. Unmittelbar nach dem Job prüft die MainActor-Publikation Cancellation, Generation, vollständige `Inputs` sowie den live aktuellen vollständigen `MovieRatingWriteContext`. Der Snapshot wird genau hier nutzbar. Der optionale Task hält danach für die zusätzliche Sortierung nur die Darstellerliste bereit, keinen zweiten berechneten numerischen Snapshot.

Die Kandidatenauswahl stammt unverändert aus dem bisherigen `actorIdsNeedingPopularity`-Körper: `max(1, visibleLimit)`, bei mehr Personen die Häufigkeit am Grenzplatz, dann alle Personen ab dieser Häufigkeit. Ein großer Gleichstand kann daher deutlich mehr als 50 Kandidaten umfassen. Die bestehenden sechs parallelen Requests je Storebatch und die serielle Batchfolge bleiben bytegleich; weder hartes Prefix noch eine neue Queue werden eingeführt. Auch die bestehende tatsächliche Cachepolitik bleibt erhalten: `preloadPopularity` lädt echte fehlende positive IDs und überspringt vorhandene/inFlight-Werte; dieser PR aktiviert keine neue TTL-/Retrywartung.

Nach dem asynchronen Preload wird nur die Darstellerliste ein weiteres Mal detached sortiert. Die optionale Veröffentlichung ersetzt weder `StatsSnapshot` noch `snapshotContext` und benachrichtigt nicht den numerischen Elternbesitzer. `StatsView+Cards.Helpers` liest keine Singletonwerte mehr beim Rendern; Popularitätsbadges stammen aus derselben injizierten Präsentation wie die Reihenfolge. Häufigkeit bleibt der primäre Vergleich, Popularität der sekundäre und der lokalisierte Name der nächste. Eine Personen-ID löst ausschließlich ansonsten vollständig gleichwertige Namen deterministisch auf. Die fachliche Castzählung und Personenauflösung im Basisbuilder bleiben unverändert.

Für die lange sichtbare/aufgeklappte Liste und ein offenes Detail darf ein später großer Gleichstand nicht automatisch die Zeilen umstellen. Der Darstellerbesitzer hält genau eine vollständige neue Sortierung zurück und zeigt eine bewusste Übernahmeaktion. Nach Verlassen der geschützten Interaktion darf dieser Kandidat übernommen werden. Der Gate wird auch dann erneut geprüft; ein Filter-/Aktivierungswechsel verwirft ihn synchron. Es gibt keine per-Person-, per-Batch- oder animierte Zwischenrangfolge. Die bestehende Detailauswahl bleibt an die stabile Personen-ID und den bisherigen `StatsPersonDetailsModel` gebunden.

Beide asynchronen Stufen vergleichen dieselben vollständigen Inputs einschließlich Filme, Mitglieder, Bewertungsmodus, Zeitraum, Ortswahl und voller Gruppenaktivierung. Die Viewclosures lesen dafür die tatsächlichen vorhandenen Storewerte und Filterbindungen. Ein alter Task kann weder nach einem noch nicht beobachteten Filterwechsel veröffentlichen noch nach A→B→A zurückkehren. Ein `defer` beendet nur seine eigene Generation. Die synchronen Darstellungszugänge verbergen nicht mehr passende Werte, ohne gespeicherte Daten zu löschen. Identische laufende oder lokal fertige Inputs bleiben dedupliziert. Es wird keine Vollbestandsrevision oder allgemeine Statscachearchitektur ergänzt.

`StatsView` und Personendetails bleiben dieselben StateObject-Besitzer im bestehenden Fenster-/Tabinhalt. Zwei kompatibel optionale Shellinjektionen erlauben lokale Fixturemodelle; normale Liveaufrufer behalten ihren bisherigen Besitz. Die fünf Tabs, permanente Splits, Navigationspfade und Bewertungsentwürfe bleiben bestehen. Overview und Geschmacksdynamik verwenden dieselben Scrollziele und Request-IDs; die inhaltliche Positionierung wartet auf den lokalen Stand, unabhängig von Popularität. Die Kartenfolge wird nicht in neue Abschnitte oder Navigation umgebaut.

`PersonPopularityStore`, `StatsSnapshot`, der gesamte `computeSnapshot`-Körper und sämtliche Insight-/Ratingfunktionen bleiben bytegleich. Auch die drei aktuellen separaten Verträge und alle Projekt-/Builddateien bleiben bytegleich. Die neue Testinjection berührt zwei vorhandene Stats-Testdateien ausschließlich an ihren Konstruktoren; sämtliche bisherigen fachlichen Assertions, Personen- und numerischen Regressionen bleiben erhalten.

Neue native Tests steuern Basisbuild und Personenantwort unabhängig und beobachten den lokalen Stand ausdrücklich vor dem optionalen Ende. Ein echter isolierter MovieStore liefert neue Aktivierungs-UUIDs für A→B→A. Große Gleichstände werden mit der bisherigen Sortierfunktion für dieselben Popularitätswerte verglichen; Interaktionsfälle prüfen vorgemerkte und bewusst übernommene Reihenfolgen. Die Shell-Fixture verwendet ausschließlich lokale Zahlen-, Personen- und Bildquellen. Native Builds, Swift-/UI-Ausführung, visuelle Abnahme und Instruments sind hier mangels Apple-Toolchain offen; `VALIDATION.md` und `LOCAL_ACCEPTANCE.md` im Paket trennen ausgeführte Nachweise von den erforderlichen lokalen Prüfungen.

## TMC-FEINSCHLIFF-PR 4/7 – Inkrementelle Discovery mit geschützten Reihen

Der frühere Ablauf „alle Shelves laden, geschlossen anwenden, gegebenenfalls alle Shelves revalidieren“ ist im aktiven Entdeckenpfad abgelöst. Die folgenden Grenzen aktualisieren ausschließlich diese Präsentation und ihren bestehenden TMDb-Service.

| Modul | Verantwortung |
|---|---|
| `MovieDiscoveryShelfEvent` / `MovieDiscoveryShelfValue` | Flüchtige, Sendable Teilereignisse und gefilterte Präsentationswerte mit den tatsächlichen Fresh-/Stale-Grenzen. Keine neuen persistierten Payloads. |
| `MovieDiscoveryClient` | Injizierbarer endlicher Ereignisstrom für angefragte Arten. Live teilen Fenster denselben Discovery-Service; Tests besitzen lokale Clients und eigene Quellen. |
| `MovieDiscoveryShelfLoader` | Actor mit Verbraucherregistrierung, Key-basierter Zusammenfassung, FIFO-Warteschlange und höchstens zwei laufenden Regaloperationen. Cachelesungen warten nicht auf eine Netzwerkreihe. |
| `MovieDiscoveryService+Cache` | Lesen vorhandener Einträge, Prüfung von Key/Art/Brauchbarkeit, negative Einträge und unveränderte Persistenz-/TTL-Policy. Fehlerfallback wird zum tatsächlichen Fehlerzeitpunkt erneut gelesen. |
| `MovieDiscoveryService+Requests` / `+Dependencies` | Unveränderte bisherigen Endpunkte und Seed-/Similar-/Providerlogik, aus dem Service in eigene kleine Dateien verschoben. Keine allgemeine Transportmigration. |
| `MovieDiscoveryShelfState` | Reiheneigene Phasen, brauchbarer Inhalt, Fehler, Unterbrechung und fortzusetzender Revalidierungsauftrag. Frische abgeschlossene Reihen benötigen keinen neuen Abruf. |
| `MovieSearchViewModel+Recommendations` / `+DiscoveryState` | Fensterbezogene Reihentasks, Tokens, sofortige Anwendung einzelner Ereignisse und geschützter Abschluss. Das ViewModel besitzt keinen Cachetransport und keinen Netzwerkscheduler. |
| `MovieSearchCollection+DiscoveryInput` | Synchrones Lesen der bereits vorhandenen Sammlung und Preferences für den Gültigkeitsgate vor einem späteren View-Observer. Keine neue Storeinstanz und keine Schreiboperation. |
| `MovieSearchDiscoveryShelfView` / SectionHeader / IdleContent | Feste kind-Reihenfolge, dieselben Scrollbindungen und Karten, je Reihe Lade-/Refresh-/Leer-/Fehlerstatus, gezielter Headercallback und bewusster Gesamtrefresh. |
| `AppShellUITestDiscoveryProgress` | Nur opt-in in der bereits isolierten Shell: gehaltene lokale Reihen, vorhandene lokale Karten-/Posterwerte, explizite Freigabe/Fehler und Aufrufzähler. |

Die Flighteinheit ist der bestehende öffentliche `MovieDiscoveryCacheKey`. Bestandsfilter und Limit sind kein Teil dieses Keys und werden deshalb erst pro registriertem Verbraucher aus dessen vollständigem Request angewandt. Personalisierte Seeds und Anbieter-/Regionvarianten bleiben genau in den bisherigen Keys enthalten. Ein personalisierter Flight führt höchstens die drei bisherigen Recommendation-Seeds nacheinander und gegebenenfalls den bestehenden Similar-Fallback aus; diese Folge belegt zusammen einen der zwei Plätze. Kein TaskGroup-Fan-out wird eingeführt.

Ein Consumer erhält zunächst seinen Cachezustand. Frisch bedeutet Abschluss ohne Netzwerk, stale bedeutet sofortiger Inhalt plus Revalidierung, unbrauchbar bedeutet kein aktueller Inhalt. Ein expliziter Refresh zeigt auch frischen Cache, lädt aber weiter. Positive 24-Stunden-/7-Tage- und negative 6-Stunden-/24-Stunden-Fristen stammen unverändert aus der vorhandenen Policy beziehungsweise dem gelesenen Eintrag; eine Anzeige verlängert sie nicht. Fehler erhalten ausschließlich noch brauchbare passende Inhalte. Ein nach Fehler verbleibender stale Wert wird nicht auf jeder View-/Defaultsbenachrichtigung erneut revalidiert. Expliziter Retry oder ein neuer fachlicher Input kann wieder laden.

Consumerabbruch entfernt nur dessen Registrierung. Ein wartender Flight ohne Consumer wird entfernt. Ein laufender Flight wird weder pauschal abgebrochen noch vor seinem tatsächlichen Abschluss aus dem Parallelitätszähler genommen. Weitere identische Verbraucher können ihn weiterverwenden; ein verspäteter neutraler Cacheeintrag autorisiert keine alte UI-Veröffentlichung. Das bewahrt die Grenze auch bei Transportschnittstellen, die Cancellation ignorieren. Die vorhandenen Bildflights/-budgets/-Epochengates bleiben vollständig unangetastet.

Vor jedem Ereignis gelten gleichzeitig: gespeicherter und live aktueller vollständiger `MovieRatingWriteContext`, Discoveryepoche, reiheneigener UUID-Token, aktueller DiscoveryInput einschließlich Region/Anbietern/Bestand/Seedwahl/Limit, keine Cancellation, kein suspend, sichtbares Discovery, kein Query/Fokus und keine aktive Titelsuche. Die bestehenden persönlichen Aktions-/Posteraktivierungen aus PR 2/3 bleiben zusätzlich an ihren bisherigen Grenzen. Suchdaten bleiben nach dem bestehenden Vertrag gruppenbezogen. Abbruch und `defer` schließen ausschließlich den eigenen Token ab, sodass ein älterer Task keine neueren Ladeflags entfernt. Die Live-Inputclosure erfasst nur die vorhandene Collection; sie hält keine Searchview über ihr eigenes Modell fest.

`suspend` beendet die Ladeflags sofort, behält passende Daten und Scrollanker und markiert nur tatsächlich laufende Reihen als unterbrochen. Resume überspringt frische fertige Reihen. Eine unterbrochene Revalidierung behält ihre Netzwerkabsicht auch bei noch frischen angezeigten Daten; reine anfängliche Loads dürfen inzwischen frisch gewordenen Cache übernehmen. Vollständige Gruppenaktivierung und fachliche Inputänderungen entwerten weiterhin die alten Präsentationen. Eine alte A-Antwort wird nach A→B→A auch bei identischen Film-/Regal-IDs abgewiesen.

`MovieDiscoveryResponse`, `MovieDiscoveryShelf`, Metadata-Entry, Cachekey und Cachepolicy bleiben bytegleich. Der endliche `loadShelves`-Zugang bleibt für kompatible Aufrufer mit seiner bisherigen Cache-first-Policy erhalten. Die reale ViewModel-/View-Kette konsumiert ausschließlich Teilereignisse. Titelsuche, Pagination, Ranking, Matching, Anbieterwahl, PR-2-Karten, PR-3-Bitmapvorbereitung und Domain-/Cloud-/Refreshbesitz werden nicht neu definiert. Alle Projekt-/Buildkonfigurationen und die drei separaten Verträge bleiben bytegleich.

Neue Tests beobachten gehaltene Teilantworten ausdrücklich vor dem Gesamtabschluss. Sie verwenden ausschließlich injizierte lokale Ereignisse/Transporte, eine kontrollierte Uhr und eigene temporäre Metadatencaches. Vorhandene fachliche Erwartungen werden erhalten; die frühere Stale-ViewModelprüfung wird auf den realen Ereignisvertrag umgestellt. Native Swift-/UI-Ausführung, Apple-Typprüfung, visuelle Geräteabnahme und Instruments sind hier mangels Toolchain offen. Paketnachweise und die konkrete lokale Reihen-/Scroll-/Messabnahme stehen getrennt in `VALIDATION.md` und `LOCAL_ACCEPTANCE.md`.

## TMC-FEINSCHLIFF-PR 3/7 – Größenbewusste Browsingposter auf der bestehenden Pipeline

Die aktuellen Besitz-, Runtime-, Refresh-, Rating- und Discoveryverträge bleiben gültig. Dieser Abschnitt erweitert nur die Präsentationsconsumer der vorhandenen Club-Bildpipeline.

| Modul | Verantwortung |
|---|---|
| `PreparedPosterImage` | Kleiner gemeinsamer Pfad-/URL-Adapter; reale Punktgröße, Displaypixel und ursprüngliche Consumeraktivierung an denselben CachedAsyncImage-Weg übergeben. Frames, Aktionen und alle Phasen bleiben beim Aufrufer. Nullgeometrie lädt keine Originaldaten. |
| `PosterImageRequest` | Kompatible Pfad-API plus URL-Adapter für bestehende TMDb-Poster-URLs. Bekannte Quellbreiten wählen, fremde/lokale URL-Injektionen erhalten. Optionales `fillsBounds` bildet den vollständigen 2:3-Bitmaprahmen eines beschnittenen Posters; bisheriges Fitverhalten bleibt Standard. |
| `PosterImageScope` | Flüchtiger Consumerwert aus tatsächlicher Aktivierung und synchronem MainActor-Gate; ausdrücklich kein Bitmap-Cacheschlüssel, Store oder eigener Aktivierungsbesitzer. |
| `ClubHomeModel+PosterImages` / Shell | Vorhandenen vollständigen Live-Clubkontext einschließlich ursprünglicher Gruppenaktivierung, Profilkennung und persönlicher Epoche an sämtliche Shell-Browsingziele weitergeben. Kein neuer Observer, Modellbesitz oder Refreshlebenszyklus. |
| `MovieSearchCollection+PosterImages` | Exakt den Aktionskontext aus PR 2 verwenden. Suche erfasst den aktuellen Wert; Suchdetails verwenden ihre bereits besessene ursprüngliche Aktion. A→B→A reautorisiert keine Präsentation. |
| `CachedAsyncImage` / `CachedImageLoadModel` | Optionaler kompatibler Admission-Gate bei synchronem Phasenlesen, vor Start und nach dem Bildawait für Erfolg wie Fehler; vorhandene Generation, URL, Zielgröße, Identität, Cancellation und Transaction bleiben maßgeblich. |
| Posteraufrufer | Feste Maße direkt übergeben; Grid-/Discoverymessung nur innerhalb des bereits höhenbestimmenden Poster-Overlays. Timeline verwendet ihre vorhandene Geometrie samt Überhang. |
| Isolierte Poster-Hosting-/Admissiontests | Echte Views mit lokalen Clients und isolierten Stores/Defaults; angebotene Breite statt Gerätegröße, Größenwechsel, Quellen-/Skalenvertrag und abgewehrte alte Antworten. |
| `AppShellUITestBrowsingArtwork` und vorhandene DEBUG-Fixture | Opt-in lokales großes PNG und zusätzliche Scrollfilme; gleiche lokale Discovery- und Bildclient-Injektion, explizites Leeren des richtigen Fixturecaches. Kein Release-/Normalstartverhalten und kein neuer Livezugang. |

Alle umgestellten Poster verwenden nach der Ableitung physischer Pixel weiterhin `ImagePixelSize` mit 32er-Buckets und maximal 2048 Pixeln. Die neue Coveroption ist nötig, weil der unveränderte ImageIO-Worker beide Zielachsen einpasst: Ein quadratischer, flacher oder besonders hoher Ausschnitt benötigt das vollständige zugehörige 2:3-Bild. Das sichtbare Rechteck bleibt unverändert. Der kleine Backdrop-Ersatz behält seine URL und erhält entsprechend seinem bestehenden 16:9-Bild einen ausreichenden Rahmen für den 148×204-Ausschnitt. Das Ziele-Personenbadge behält ausdrücklich seine bisherige w185-Quelle. Es gibt keine allgemeine Cover-/Personenpipeline oder Änderung der Vorbereitung, Orientierung oder Cachebudgets.

Die aktiven Sammlungspfade sind `ContentMovieRowView`, `ContentCompactMovieRowView` und `ContentPosterGridCellView`; Aktivität verwendet weiter `GroupActivityRowView`. Die aktive Entdecken-Kette bleibt `MovieSearchIdleContentView -> MovieSearchDiscoveryShelfView -> MovieSearchDiscoveryCardView -> MovieSearchRecommendationCardView -> MovieSearchPosterView`. Deren innerer reservierter Posterplatz misst die Breite nach dem bestehenden Kartenpadding. Die Ergebnisliste übergibt die festen Maße aus `MovieSearchUI`. Der einzelne GeometryReader im Overlay bestimmt keine Zellhöhe und schreibt keinen Geometriezustand; die Timeline behält ihren bisherigen Reader. Layout-/Scrollzielidentitäten werden nicht ersetzt.

Die vollständige Consumeraktivierung wird vor dem asynchronen Laden erfasst und gegen die Livequellen geprüft. Die Shell verwendet dieselbe persönliche Epoche wie Club, die Suche dieselbe wie ihre Benutzeraktionen. Ein bereits ungültiger Kontext kann weder einen neuen Transport starten noch eine frühere Phase zeigen; ein älterer Erfolg oder Fehler wird auch ohne bereits gestarteten Ersatz-Viewtask verworfen. Öffentliche URL-/Größenvarianten bleiben unabhängig davon gemeinsam wiederverwendbar. Es wird kein consumerweiser Abbruch in gemeinsame Cacheflights weitergeleitet.

`ImageCacheStore`, `+PreparedImages`, `ImagePreparationWorker`, `ImagePixelSize`, `PreparedImageKey` und beide Speicherbudgets bleiben bytegleich. Nicht umgestellte CachedAsyncImage-Aufrufer behalten URL, scale, transaction und Originaldatenpfad. Die neuen Aufrufer benötigen keine UIKit-Dekodierung oder Dateiarbeit auf dem MainActor. Metadaten-, Anbieter-, CloudKit-, Avatar- und Domainkoordination sind nicht beteiligt.

Alle bisherigen Tests und Projektdateien bleiben bytegleich. Neue Tests ergänzen die tatsächlichen Consumer und die erweiterte Admissiongrenze, ohne fachliche Erwartungen abzuschwächen. Die opt-in Browsing-Fixture ermöglicht reproduzierbare lokale Scrollläufe mit voller 1200×1800-Quelldekodierung; ihr stark komprimiertes Zweifarben-PNG repräsentiert keine echte Sammlung oder Netzwerk-/Fotoverteilung. Native Apple-Typprüfung, Swift-/UI-Testausführung, visuelle Geräteabnahme und Instruments sind hier nicht verfügbar und werden nicht als bestanden oder gemessen dargestellt. Die konkreten offenen Schritte stehen im Änderungspaket.

## TMC-FEINSCHLIFF-PR 2/7 – Stabile Suchkomposition und profilgebundene Aktionen

Die Besitz-/Lifecycle-Regeln aus TMC-CLUB-PR 2/6 gelten weiter. Dieser Abschnitt aktualisiert die aktive Präsentation und präzisiert den bisherigen ausschließlich gruppenbezogenen Aktionsgate um die Profilaktivierung.

| Modul | Verantwortung |
|---|---|
| `MovieSearchAdaptiveRow` | Reine SwiftUI-Layoutmessung zweier bestehender Kindplätze, natürliche Höhen, skalierte primäre Mindestbreite, echte verfügbare Breite und RTL-Platzierung. Accessibility erzwingt eine vertikale Anordnung. Kein Modell- oder Fokusbesitz. |
| `MovieSearchStickyHeaderView` | Ein einziges bestehendes Textfeld, dieselbe FocusState-Bindung, ein initialer Indikator am stabil reservierten Lupenplatz sowie Scanner/Clear mit mindestens 44 Punkten. |
| `MovieSearchResultsToolbarView` | Trefferzahl und bisherige Sortierbindung im scrollbaren Ergebnisinhalt. Dieselben beiden Controls brechen ohne alternative View-Hierarchie um. |
| `MovieSearchRecommendationCardView` | Tatsächlich aktiver Renderkern hinter DiscoveryCard; natürliche Titelhöhe und getrennte Detail-/Backlog-/Menüaktionen. Der alte RecommendationsSection-Pfad wird nicht als aktive Oberfläche vorausgesetzt. |
| `MovieSearchDiscoveryCardWidth` / `MovieSearchPosterView` | Schriftabhängige, auf die tatsächliche Scrollbreite begrenzte Karte; ein reservierter 2:3-Posterplatz für alle Ladephasen. Keine Bildschirmgrößenabfrage, keine Geometrie-Feedbackschleife und keine zusätzlichen Metadatenabrufe. |
| `MovieSearchCardMetadataView` / `MovieSearchCardActionsView` | Öffentlicher TMDb-Wert mit Quelle und 10er-Skala ohne Stimmenzahl; gemeinsame direkte Backlogaktion und bestehende Details-/Gesehen-Callbacks. Nur Darstellung, keine Domain-/Cloudverantwortung. |
| `MovieSearchSurface` / `MovieSearchLoadingIndicator` / Skeleton-Motion-Modifier | Bestehende DisplaySettings und MovieDetailAccessibility, semantische Oberflächen, Kontrastkonturen, ruhige Reduce-Motion-Ladezustände. Endlosanimationen existieren ausschließlich bei erlaubter Bewegung. |
| `MovieSearchProfileGuard` / `MovieSearchActionContext` | Lokale synchrone Aktivierungskennung für Benutzeraktionen. Der Observer liest die ausgewählte ID aus dem vorhandenen UserStore-Publisher; keine Defaults, Dateiarbeit, neue Domain-Stores oder Dienste. |
| `MovieSearchCollection+Actions` | Kompatibler Initialisierer mit vorhandenem UserStore und zusätzliche Aktionsprüfung vor derselben synchronen Add-Methode. Die vorherige Gruppenprüfung bleibt erhalten. |
| `SearchResultDetailView` | Erfasste Aktion als Präsentationszustand; Neuberechnung reautorisiert keinen alten Profilauftrag. Verschachtelte Suchdetails erben dieselbe Aktion, Metadaten-Veröffentlichungen verwenden denselben aktuellen Gate. |
| `AppShellUITestDiscoveryData` | Ausschließlich ausdrücklich aktivierte lokale Antworten in der bereits isolierten Shell-Fixture, bestehender Duplicate-Filter und zwei lokale Suchseiten. Kein Netzwerktransport. |

Die direkte Kartenaktion ruft weiterhin `MovieSearchView.handleAdd`, anschließend `MovieSearchCollection.add` und exakt die bisherige `MovieStore.addMovie`-API auf. Nach Annahme werden dieselben Sammlungseingaben synchronisiert. `nil` bleibt ein verworfener Auftrag; `didInsert == false` bleibt die vorhandene Mitgliedschaft. Sichtbare Karten beziehen Status aus den aktuellen Arrays über `MovieDiscoveryMembershipResolver`; gesehene Filme bieten keine unwirksame Backlogaufnahme an. Discoveryrequest, Matching, Filter, Seedwahl, Ranking, Limit, Dienste, Anbieter und Cachefristen sind bytegleich.

Such-/Pagination-/Discoveryarbeit bleibt bei ihren bisherigen getrennten Tokens und dem echten `MovieRatingWriteContext`. Die zusätzliche Profilkennung betrifft kurzlebige Aktionen und Präsentationen; ein Profilwechsel löscht keine Suchanfrage, fertige Seite oder Scrollbindung. Eine tatsächliche neue Gruppenaktivierung verwendet unverändert den vorhandenen Modellreset. `MovieSearchProfileGuard` rotiert seine UUID synchron im `selectedUser`-Publisher vor der Zuweisung; die View-Veröffentlichung folgt erst im nächsten MainActor-Turn. Dadurch schützt der Gate auch vor noch nicht zugestellten SwiftUI-Observern und Profil A→B→A. Derselbe Mitglieds-ID-Wert mit neuem Namen/Avatar rotiert ihn nicht.

Scanner-/Kandidatenrückrufe behalten ihre konkrete ursprüngliche Aktion; verzögerte manuelle Fokussierung, Shell-Fokus nach Yield und Toastrücknahme prüfen sie erneut. Suchdetails halten ihre ursprüngliche Aktion als State über die Präsentationslebensdauer. Derselbe Collection-Initialisierer wird auch an den vorhandenen modalen und Metadaten-Detailzugängen benutzt; es entsteht keine weitere Navigations- oder Refreshpipeline. Dauerhafte Tab-/Split-/Fensterbesitzer und AppShellContextInset bleiben bytegleich bis auf die Injection des erweiterten Collection-Initialisierers am Entdecken-Host.

Die Layoutkomponenten verändern weder ViewModel-Instanz noch Scrollzielidentitäten. Ergebnisliste, vertikale Discovery und horizontale Regale behalten dieselben modellbesessenen Scrollbindungen. Titel, Status und Aktionen wachsen natürlich; Poster haben unabhängig von der Bildantwort feste, aus der aktuellen Kartenbreite abgeleitete Plätze. Die vorgesehene Reduktion unnötiger Bewegung verwendet ausschließlich den vorhandenen `MovieDetailAccessibility`-Wrapper einschließlich seiner isolierten Overrides. Die Systemumgebung wird nicht überschrieben.

Fünf zusätzliche isolierte Verhaltenstests prüfen echte lokale Add-Ergebnisse und abgewehrte alte Aktionen, darunter eine kontrolliert gehaltene asynchrone Aktion. Sechs UI-Methoden prüfen die reale Shell/aktive Discovery mit lokalen Antworten. Es gibt keine Tests, die reine Stylingkonstanten spiegeln, und keine Anpassung bisheriger fachlicher Erwartungen. Apple-Typprüfung, Swift-/UI-Ausführung, Fokus-/Scrollabnahme auf Gerät und Instruments sind hier nicht verfügbar. `VALIDATION.md` und `LOCAL_CHECKLIST.md` trennen verfügbare Nachweise von dieser lokalen Abnahme.

## TMC-FEINSCHLIFF-PR 1/7 – Lesende Settings-Komposition und neutrale Design-Presets

Der ältere Abschnitt „TMC-SETTINGS-TAB“ bleibt für Besitz, Navigation und Handoffs gültig. Sein bisheriger ausführlicher Status im Root und seine fünf Unterziele werden durch diese Komposition mit dem zusätzlichen Ziel `syncDetails` ersetzt.

| Modul | Verantwortung |
|---|---|
| `SettingsView` | Darstellung/Streaming zuerst, lokale Suche und unveränderte Cache-/Infobereiche. Statuszugänge filtern nach bestehenden Suchabschnitten; Wiederherstellung bei ausdrücklichem Suchtreffer direkt anbieten. |
| `SettingsSyncContentView` | Dieselben vorhandenen Live-Eingaben mit unveränderten Snapshot-/Presentation-Buildern lesen. Zwischen rein lesender Summary und bestehenden Detailsektionen komponieren; ausschließlich ausdrücklicher `.settingsRetry` mit erfasstem Kontext. |
| `SettingsSyncSummaryView` | Getrennte, natürlich hohe native Links für Sammlung/Mitglieder und Gruppenprüfung. Fehlerhinweis und Pending-Zahl neben Offline-/Aktualisierungszustand erhalten; keine neue fachliche Aggregation. |
| `SettingsSyncDetailsView` | Native Liste innerhalb des vorhandenen Fensterpfads; volle Status-/Gruppeninformationen, bestehende Retry-Aktionen und Wiederherstellung. Kein eigener Stack, Store oder automatischer Read. |
| `SettingsRecoverySectionView` | Derselbe `collectionRecovery`-Link für Detail und ausdrücklichen Suchtreffer, keine neue Reparatur-/Ladelogik. |
| `SettingsDestination` / `SettingsSearchSection` | Ein zusätzlicher flüchtiger typisierter Pfadwert; lokale Suchstichworte und gemeinsame Tokenisierung unterscheiden echte Filter von leerem/punktuiertem Suchtext. |

`SettingsSyncSnapshot` und `SettingsSyncStatusPresentation` bleiben bytegleich. Die Summary erhält den passenden Pending-Zähler derselben Projektion; ein Fehler bleibt auch bei vorrangigem Offline-/Aktualisierungsstatus als Hinweis sichtbar. Vollständige Texte bleiben ausschließlich in den bestehenden Detailkomponenten ohne neue Kürzung. Gruppenerkennung bleibt davon getrennt und bestätigt keine Domain-Syncgarantie.

`retrySynchronization` ist aus dem Root in die lesende Statuskomposition verschoben. Die Aktion speichert die ursprüngliche vollständige Aktivierung vor dem Task, prüft sie vor dem Appauftrag und wartet weiterhin auf den vorhandenen tatsächlichen Abschluss. Ihr Busy-Zustand endet durch `defer`; es gibt keinen neuen Retrykoordinator. `SettingsGroupDiscoverySectionView` erfasst denselben Kontext vor ihrem Task für `.groupsRetry`. Keine Navigation/Suche startet diese Aktionen automatisch. Die Fenster-, Bewertungscheckpoint-, Close- und Aktivierungsgrenzen der Shell bleiben unverändert.

Die Presetkonfiguration umfasst nur noch tatsächlich angewandte Darstellungswerte. `ratingDisplayMode` ist weder Konfigurationsfeld noch Teil der abgeleiteten Gleichheit; `currentPreset` bleibt daher nach rein manuellem Moduswechsel gültig. Alle bisherigen sichtbaren Presetoptionen bleiben enthalten. Defaults-Schlüssel, Initialisierung, Persistenz, Reset und Bewertungsarithmetik werden nicht geändert. Vorschau und Hilfetext erklären die unabhängige Wahl; das öffentliche TMDb-Beispiel ist vom Gruppenmodus unabhängig.

Neue Tests verwenden die vorhandene isolierte Defaults-Suite und die echte opt-in Shell mit lokal injizierten Store-/Refreshdaten. UI-Tests für Gruppen-ID und lange Fehler navigieren ausdrücklich zu den Details; der gehaltene Settings-Retry-Test prüft weiter Busy bis zum realen Domainabschluss und denselben Rating-Retryzähler. Der Testdatensatz mit Settingsfehlern enthält zusätzlich zwei ausstehende Änderungen. Apple-Builds, Swift-/UI-Testläufe und visuelle Abnahme sind hier mangels Toolchain weiterhin offen; verfügbare Prüfungen und ihre Grenzen stehen im Änderungspaket.

## TMC-LIBRARY-NAV-FIX 1/1 – Native Spaltenrückmeldung ohne erneute Filmnavigation

Der frühere Splitvertrag hat Filmauswahl und Kompaktpräsentation gekoppelt: Der Getter lieferte für jede behaltene Auswahl immer `.detail`, während der Setter native Rückmeldungen vollständig verwarf. Ein nativ zur Sammlung zurückgekehrter Split konnte dadurch bei einer Aktualisierung oder Tabreaktivierung erneut die alte Detailanforderung erhalten. Dieser nachvollziehbare Zustandsfehler wurde korrigiert; der konkrete iPhone-Auslöser ist hier mangels Apple-Laufzeit nicht reproduziert.

| Modul | Verantwortung |
|---|---|
| `AppShellState` | Fensterlokale Auswahl, zusätzliche Kompaktspalte und flüchtige Navigationsrevision. Explizite Movie-/Missing-Ratings-Aufträge und Aktivierungen verwenden dieselben kleinen Übergänge. |
| `AppShellState+MovieNavigation` | Beidseitige native Bindung mit Aktivierungs-/Revisionsprüfung, ausdrücklich erneutes Öffnen derselben ID, gemeinsames Zurücksetzen und geschützter Abschluss einer verzögerten Zurück-Aktion. |
| `AppMoviesSplitView` | Derselbe permanente Split, dieselbe Sammlung und derselbe aktivierungsgebundene Detailhost. Kontext/Toolbar folgen der tatsächlich bevorzugten Spalte; nur der explizite Zurückweg entfernt die Auswahl über den vorhandenen Rating-Handoff. |
| `AppShellView+Tabs` | Der Suchshortcut folgt ebenfalls der sichtbaren Sammlung. Tabwechsel lösen weiterhin keine Filmnavigation aus. |
| Isolierte Shell-Fixture / Navigationstests | Kontrollierte native Rückmeldung durch die produktive Bindung; echte Pull-Gesten auf stabil benannten Scrollflächen und ein manuell gehaltener gemeinsamer Refresh. |

Eine native `.sidebar`-Rückmeldung speichert ausschließlich die Präsentation. Sie darf bei einem Breitenwechsel weder die Film-ID löschen noch einen Editor schließen. Die gespeicherte Filmauswahl bleibt damit als Splitdetail verfügbar, ist aber kein erneuter Präsentationsbefehl. `.detail` ohne Filmauswahl wird zu `.sidebar` normalisiert; die in diesem Zweispaltensplit nicht vorhandene `.content`-Spalte wird zurückgewiesen. Gleichlautende Rückmeldungen veröffentlichen keinen neuen Zustand.

Ein ausdrücklicher Filmauftrag erzeugt eine neue Revision und präsentiert Detail, selbst wenn die vorhandene Auswahl schon dieselbe ID hat. Alte Bindungen behalten ihre erfasste Revision und Aktivierung und können diesen Auftrag nicht überschreiben. Ein ausdrücklich ausgelöster Zurückweg erfasst ebenfalls die aktuelle Revision vor dem bestehenden asynchronen Rating-Handoff. Eine zwischenzeitliche neue Navigation oder Gruppenaktivierung macht den alten Abschluss unwirksam.

Es gibt weder eine `onAppear`-Korrekturschleife noch verzögerte Rücksprünge, einen tababhängigen Inhaltstausch, eine neue Detail-ID, ein weiteres ViewModel oder zusätzliche Cloud-/Metadatenarbeit. Suche, Filter, Scrollanker, der einzige Detailhost und Ratingpräsentationen bleiben in ihren bisherigen Besitzgrenzen. Die historischen Abschnitte über die schreibgeschützte Bindung sind insoweit ersetzt. Apple-Typprüfung, tatsächliche Frameworkrückmeldungen, iPad-Drehung und Geräteabnahme bleiben lokal zu prüfen; die kontrollierte UI-Callback-Fixture ersetzt diesen Nachweis nicht.

## TMC-LAYOUT-PR 1/1 – Inhaltsbezogener Kontext statt äußerem Tab-Inset

Dieser Vertrag ersetzt die historischen Beschreibungen eines einzelnen außerhalb der TabView montierten Kontextkopfes. Er ändert ausschließlich die Präsentationszuständigkeit, nicht den appweiten Datenbesitz.

| Modul | Verantwortung |
|---|---|
| `AppShellContextInset` | Nativer oberer Inhalts-Inset mit natürlicher Headerhöhe und Inline-Titel; derselbe Modifier bleibt auch ohne sichtbare Leiste erhalten. Kein Inset um TabView, NavigationStack oder NavigationSplitView. |
| `AppShellContextAction` / `AppShellView.contextAction` | Optionale fensterbezogene Umgebung, ursprünglicher `MovieRatingWriteContext`, synchroner Live- und Navigationskontextgate, Weitergabe an den bisherigen geschützten Aktionsweg. |
| `AppShellView+Tabs` / `+Destinations` | Gemeinsame Präsentationsgrenze an den fünf Wurzeln und den vorhandenen typisierten Zielen. Settings behält seine native NavigationBarDrawer-Suche. |
| `AppMoviesSplitView` | Kompakt ohne Auswahl: Kontext in der Sammlung; breit oder mit Auswahl: Kontext im Detail. Ein sichtbarer Host, dieselben dauerhaften Spalten, derselbe Detailhost. |
| Aktivitäts-, Timeline- und Ziele-Filmzugänge | Derselbe Inhalts-Inset auch am tatsächlich gepushten Filmziel, nicht nur an dessen Vorgängerseite. Bestehende Filmbindungen und Navigation bleiben zuständig. |
| `ContentContextLayoutPolicy` / `ContentContextLayout` | Kleine reine Breitenregel und Layoutmessung derselben Kindplätze, skalierte Minima, optionale Aktivität ohne Leerplatz, natürliche Zeilenhöhen und gespiegelte RTL-Platzierung. |
| `ClubContextHeaderView` | Gemeinsame vorhandene Aktivitätsprojektion; ein Fallbackmodell wird nur für eigenständige Aufrufer ohne injizierte Projektion konstruiert. |
| `MovieNightCalendarMonthControls` | Monatsnavigation direkt am Monat; bestehende Elternzustände und Änderungen an Monat/Tag, ohne eigene Daten- oder Refreshzuständigkeit. |
| `AppShellToolbar` | Eigene Fachaktionen erhalten Platz; der Filmsuch-Shortcut bleibt bei Bedarf mit unveränderter Navigationsabsicht im Mehr-Menü. Der vorhandene explizite Push-Retry bleibt direkt. |
| Shell-Fixture / Layoutregressionen | Echte native Navigationshosts, reservierter Platz für Fixturekontrollen und geometrische Trennung einschließlich tatsächlicher Bedienaktionen. |

Die Kontextzeile wird bewusst am Inhalt innerhalb der zuständigen Navigation befestigt. Ihr Platz folgt aus der SwiftUI-Messung; es gibt weder einen geratenen Bildschirmversatz noch einen gemessenen Höhen-Feedbackzustand. Die normale neue Zeile verwendet skalierte Gruppen-/Profilminima von 96/88 Punkten. Der Aktivitätsbutton wird mit seiner natürlichen kompakten Breite und mindestens 44 Punkten berücksichtigt. Kann die Zeile nicht passen, werden Gruppe und Profil/Aktivität auf getrennte Zeilen verteilt; reicht die zweite Zeile ebenfalls nicht, stehen alle Kontrollen untereinander. Accessibility erzwingt mindestens die zweizeilige Variante. Die bisherigen vollständigen Accessibility-Namen und höchstens zwei sichtbaren Namenszeilen bleiben erhalten.

Alle aktiven Inset-Hosts lesen dasselbe in `AppShellView` besessene `ContentActivityPreviewModel`. Das bestehende `bind` bleibt idempotent. Ein Größenwechsel baut keine Aktivitätsprojektion, keinen Domainstore, keine Suche und keinen Detailhost neu auf. Das eigene Kontextlayout misst maximal drei bereits vorhandene Kindplätze; es gibt keine zweite alternative Avatarhierarchie. Die bisherige kontextgeprüfte Zähl-/Gelesen-Semantik und die Avatar-/Poster-Generationen bleiben erhalten. Breiten-/Schriftänderungen fordern keinen eigenen Apprefresh an.

Ein modaler Shell-Auftrag erhält eine explizit leere Kontextaktionsumgebung. Gruppen-/Profilwahl wird weiterhin erst über `openPresentation`, `AppRatingHandoffCoordinator` und den tatsächlichen Präsentationsabschluss abgewickelt. Normale Tabwechsel und Film-Splitwechsel erhalten ihre vorhandenen Zustände; tatsächliche Gruppenaktivierungen behalten ihre bisherigen synchronen Entwertungen, auch nach A→B→A. Es gibt keinen zweiten Router und keine Änderung am persistierten Kontext.

Der Kalender besitzt weiterhin Monat, gewählten Tag, Snapshot und kontextgesicherte Vorschlags-/Detailpräsentationen. Die verlagerten Monats-/Heute-Aktionen ändern exakt diese bisherigen Zustände. Das Suchmodell behält Sammlung, Anfragegenerationen, Fokusbindung, Scrollanker und Scanner. Entfernt sind ausschließlich der pauschale Titelspacer und seine zusätzliche Fokusvergrößerung samt zugehöriger Präsentationsanimation. Settings verwendet weiterhin die native Suche; ihre Fläche muss nicht künstlich in die Kontextzeile verlegt werden.

Die Fixturekontrollen stehen vor der echten Shell in einem normalen, Platz reservierenden `VStack`. Sie legen selbst keinen äußeren Safe-Area-Inset um die Navigation. Neue UI-Prüfungen unterscheiden Toolbaraktionen oberhalb des Kontextes von lokalen Inhaltskontrollen darunter und prüfen tatsächliche Rahmen, Bedienbarkeit und Zustandsbeibehaltung. Eine vorhandene/hittable Teilfläche allein gilt nicht als Beweis vollständiger Sichtbarkeit. Parserprüfungen können weder SwiftUI-Typprüfung noch die native Safe-Area-Weitergabe beweisen; Apple-Builds, vollständige Tests und Geräteabnahme bleiben lokal erforderlich.

Projektdateien, Deployment, Concurrency, Runtime-Isolation, allgemeine Refreshkoordination, Domainformate, Persistenz, Outboxes, Bewertung und CloudKit-Routing bleiben bytegleich. Historische Abschnitte darunter beschreiben den jeweiligen damaligen Implementierungsstand.

## TMC-CLUB-VISUAL-PR 3/3 – Stabile adaptive Gesamtkomposition

Die visuelle Serie ist im Implementierungsstand abgeschlossen; die lokale Apple-Abnahme bleibt offen. Frühere PR-Abschnitte sind historische Stände. Die appweite Datenzuständigkeit und die fensterbezogene Projektion werden durch diesen Abschluss nicht verändert.

| Modul | Verantwortung |
|---|---|
| `ClubHomeView` | Vorhandener Scroll-/Refreshhost, bedarfsabhängiges Onboarding, unveränderter Live-Lesegate und lesbare Inhaltsbreite bis 1040 Punkte. |
| `ClubHomeDashboardView` | Vier feste Präsentationsplätze in zwei unabhängigen Paaren; skalierte Mindestbreiten, Abstände aus DisplaySettings, ursprüngliche Snapshotwerte und Callbacks. |
| `ClubHomeAdaptivePair` | Ein SwiftUI-Layout mit denselben beiden Kindplätzen, Messung mit unbeschränkter natürlicher Höhe, Oberkanten-Ausrichtung und Rückfall ohne Leerplatz. |
| `ClubHomeLayoutPolicy` | Reine endliche Breitenprüfung und Zuteilung zusätzlicher Breite; Accessibility erzwingt vertikale Anordnung. |
| `ClubHomeSurface` / `ClubHomeRefreshNotice` | Abgestufte visuelle Gewichtung, semantische Flächen, kompakte laufende Aktualisierung und vollständige Fehlertexte ohne neue Fachregel. |
| `MovieDetailAccessibilitySettings` / vorhandener Wrapper | Kompatible gemeinsame Override-Grenze für reduzierte Bewegung/Transparenz und erhöhten Kontrast, ausschließlich lesende Systemabfrage im Livebetrieb. |
| `ClubHomeLayoutTestProbe` / Shell-Fixture-Erweiterungen | Ausschließlich explizite DEBUG-Fixturediagnostik für tatsächliche Geometrie, Kindidentität, Schrift und akzeptierte Bildzielgröße; keine produktive Benutzeroberfläche. |

Die obere Paarentscheidung verwendet normal 380 + 320 Punkte zuzüglich dichteabhängig 16/20/24 Punkten Abstand, die untere 360 + 280 zuzüglich desselben Abstands. Alle vier Mindestbreiten wachsen mit der Body-Schrift. Es wird die tatsächlich vorgeschlagene Inhaltsbreite verwendet, nicht der Bildschirm oder der Gerätename. Eine schmale iPad-Szene folgt derselben Regel wie jedes schmale Fenster. Bei Accessibility greift unabhängig von der Breite eine Spalte, ergänzt um die bisherige lesbare 760-Punkte-Grenze des gemeinsamen Breitenmodifiers.

Messung und Platzierung verwenden dieselbe Anordnung mit natürlichen Höhen. Im Spaltenmodus bestimmt die höhere Karte nur den Beginn der folgenden Zeile; der kürzere Kartenhintergrund wird nicht aufgezogen. Ein leerer optionaler Kindplatz belegt weder eine Spalte noch eine zusätzliche Lücke. Es werden keine Inhalte in alternative H-/V-Viewbäume verschoben; der gleiche Layouttyp, die beiden gleichen Wrapper und die vier fachlichen Views bleiben bestehen. Layoutänderungen erzeugen keine Modelle, Stores, NavigationStacks oder Aktivierungstoken. Die vorhandenen nativen Tabs einschließlich Einstellungen bleiben bytegleich.

Der Posterfokus aus PR 1 und die visuellen Zeilen aus PR 2 bleiben zuständig. Spaltenbreite ist kein neuer Bildvariantenschlüssel; bei gleichbleibender Schrift bleiben die skalierten Poster-/Avatarmaße gleich. Wenn sich die Schriftgröße ändert, gelten weiterhin die normierten physischen Zielgrößen. Download-/Dateicache, 32-MiB-Poster-/8-MiB-Avatar-LRU und die Grenze von jeweils 150 vorbereiteten Varianten sind unverändert. Diese Budgets betreffen vorbereitete Cachebitmaps, nicht den gesamten Prozessspeicher. Cacheleeren, gemeinsam benötigte Flights, Epochen, Generationen, Quell-/Ziel-/Kontextidentität und Cancellation behalten ihre bestehenden Verträge. Neue lokale Regressionen prüfen die Wiederverwendung früherer Größen, gemeinsames Laden während eines Größenwechsels, die aktuelle Veröffentlichung und anschließendes Leeren beider Caches.

`ClubHomeModel`, dessen Live-Kontextprovider, `ClubHomeSnapshotBuilder`, gemeinsamer Aktivitätsbestand, Erkenntnisauswahl, Jahreszuordnung und sämtliche ActionResolver bleiben bytegleich. Die sichtbare Projektion darf nur innerhalb ihres vollständigen ursprünglichen Kontexts verwendet werden. Bei einem Wechsel wird der bestehende Gate nicht zugunsten alter hübscher Inhalte umgangen. Gleichkontextige Aktualisierung darf dagegen vorhandene gültige Inhalte behalten. Der neue kleine Ladehinweis unterscheidet sich vom initialen Laden; der unveränderte vollständige Fehlertext bleibt separat sichtbar. Es entstehen weder zusätzliche Abrufschleifen noch neue Domain-, Bewertungs-, Entwurfs-, Antwort-, Ziel- oder Gelesen-Aktionen.

Die gemeinsame Kontextzeile bleibt an derselben Stelle mit denselben Aktionen und mindestens 44-Punkte-Kontrollen. Nur ihre Darstellung verwendet jetzt ebenfalls den bestehenden Override-Wrapper für deckende Flächen/klare Konturen sowie die eingestellte Rundung. Der zusätzliche Kontrastparameter hat einen Standardwert und verändert keine bisherige Aufrufsignatur oder Persistenz. Schreibgeschützte Accessibility-Systemwerte werden nicht über Environment-Setter gesetzt. Auf Club sind dekorative Lade-/Bildinhalte verborgen; reduzierte Bewegung verwendet statische Symbole, keine zusätzlichen Timer oder dauerhaften Layoutanimationen.

Die isolierte Shell begrenzt angeforderte Testbreite über `maxWidth`, sodass ein kleineres reales Fenster nicht künstlich auf 540 Punkte verbreitert wird. Nur die expliziten Layoutproben machen Instanzkennungen und tatsächliche Geometrie sichtbar. Die vorhandenen lokalen Bildquellen bleiben die einzige Testquelle; zusätzliche akzeptierte Zielgrößen helfen bei Schriftwechseln. Gruppen-/Profilrundläufe verwenden weiterhin echte Storeaktivierung und den bisherigen persönlichen Epochentoken. Die Fixture-Verfügbarkeitsfälle ändern ausschließlich isolierte injizierte Stores; `DataSafetyRuntime` wird nicht gelockert.

Neue Testmethoden ergänzen die bisherigen Fach-, Offline-, Kontext-, Sheet-/Checkpoint-, Refresh- und Testisolationsregressionen. Der vorhandene UI-Prioritätstest prüft schmal weiterhin die vollständige Filmabendkarte vor persönlichen Aufgaben, breit die erste Spalte bei gleicher Oberkante. Build, Swift-/UI-Testlauf, visuelle VoiceOver-/Kontrastabnahme und Instruments-Messungen sind hier ohne Apple-Werkzeuge nicht ausgeführt. Die Paketdokumentation enthält die tatsächlich ausgeführten Quellen-/Syntax-/Installerprüfungen und eine separate lokale Abnahmecheckliste. Keine Änderungen an Projektdateien, Paketen, Deployment, Signing, Entitlements, Concurrency, Domainformaten oder Rating-/CloudKit-Verträgen.

## TMC-CLUB-VISUAL-PR 2/3 – Kleine Präsentationsmodule und lokale Avatarvarianten

| Modul | Verantwortung |
|---|---|
| `ClubHomePersonalRatingsState` / `ClubHomeSnapshotBuilder` | Positive Erledigt-Evidenz über den bestehenden Beitragsresolver; vollständige Mengen und bestehende Vorschauordnung bleiben gleich. |
| `ClubHomeRatingsView` / `ClubHomeRatingRow` | Drei kompakte, natürlich hohe Posterzeilen und der bisherige eigene Bewertungs-/Gesehen-Zugang. |
| `ClubHomeResponsesView` / `ClubHomePendingNightLabel` / `ClubHomeCalendarBadge` | Begrenzte Home-Vorschau, vollständige Antwort-Unterseite, dekoratives Datum und vorhandene Detailnavigation. |
| `ClubHomeActivityPresentation` / `ClubHomeActivityLabel` / `ClubHomeActivityAvatarView` | Darstellung des gemeinsamen Ereignisses mit genau den Mitgliedern des gültigen Snapshot-Kontexts, Symbol und optionalem Ereignisposter. |
| `MemberAvatarResolver.activityMember` | Explizite IDs nur eindeutig aktuell zuordnen; bei ID-losen Legacy-Ereignissen ausschließlich die vorhandene Namensauflösung verwenden. Die Rating-Schnittstellen bleiben erhalten. |
| `MemberAvatarImageRequest` / `MemberAvatarFileReader` | Versionierte lokale Variantenidentität, unveränderter Dateipfad und Dateilesen auf einem eigenen Actor. |
| `MemberAvatarImageCache` / `MemberAvatarImageClient` | Speicherbegrenzte Varianten, zusammengefasste Aufbereitung, Consumer-Trennung und explizit injizierbare lokale Testquellen. |
| `ClubHomeImageIdentity` / vorhandenes `CachedImageLoadModel` | Vollständige Gruppen-/persönliche Aktivierung vor jeder Bildübernahme einschließlich A→B→A und Avatarversionwechsel. |
| `ClubHomeYearlySummaryView` / `ClubHomeYearlyGoal` | Tatsächliche Jahreszahl/Filmzahl, explizites gegenüber vorgeschlagenem/nicht verfügbarem Ziel und sichere begrenzte Ringgeometrie. |
| `ClubHomeInsightView` / `ClubHomeSecondaryButton` | Redaktionelle Erkenntnisnotiz und native beschriftete Aktionslabels mit mindestens 44 Punkten Trefferfläche. |

`ClubHomeModel` bleibt fensterbezogen; seine gemeinsame Storebindung, Detached-Projektion, Live-Kontextprüfung und Refreshzuständigkeit bleiben bestehen. Die neue Bewertungszustandsentscheidung ist Teil der reinen Projektion: Eine leere Missing-Liste reicht bei ambigen Beiträgen oder unvollständigen Daten nicht aus. Keine View liest Entwurfsdateien, berechnet Beitrags-/Antwortregeln neu oder erzeugt einen Editor. `ClubHomeActionRequest`, Resolver und `appNavigation` übernehmen weiterhin ursprünglichen Schreibkontext, aktuelle Zulassung und den bestehenden Checkpoint-/Sheet-Handoff.

Die Avatarpipeline hat keinen Netzwerkweg und keinen neuen Dateicache. Ihr Default-Leser öffnet nur lokale Dateien auf einem seriellen Actor; die Livepfadfunktion verwendet dieselben `GroupScopedStorage`-Pfade wie `MemberAvatarStorage`, jeweils für die aktuelle Runtime. `MemberAvatarStorage`, seine öffentlichen Operationen und sämtliche Domain-Dateiformate bleiben bytegleich. Der Dateipfad mit Querywerten für Gruppe/Mitglied/Version ist ausschließlich eine Speicheridentität; vor dem tatsächlichen Lesen werden Query und Fragment entfernt. Die vorbereitete Variante enthält zusätzlich die vorhandenen auf 32 Pixel normierten Zielmaße.

Ein eigener Actor hält den wiederverwendeten `PreparedImageMemoryCache` mit 8 MiB hartem Budget nach `bytesPerRow * height` und maximal 150 Varianten. Der vorhandene `ImagePreparationWorker` übernimmt ImageIO-Verkleinerung und Orientierung außerhalb des MainActor. Es werden ausschließlich die bereits begründet Sendable-verpackten unveränderlichen CGImages übertragen. Identische Consumer teilen einen Flight; ihr Abbruch betrifft nur ihre Übernahme. Cacheleeren erhöht eine Epoche, entwertet Flights und verhindert, dass alte Antworten Cachewerte zurückschreiben oder neuere gleichartige Flights entfernen. Profilbilder bleiben gespeichert. Der bisherige Download-/Dateicache aus PR 1 wird unverändert weiterverwendet.

`MemberAvatarView` erhält dieselben bisherigen Initialisierungsparameter mit dem zusätzlichen optionalen `requestIdentity`. Es verwendet intern den bestehenden `CachedAsyncImage`/`CachedImageLoadModel`-Weg, explizite Zielpixel und einen separaten lokalen Klienten. Quellen-, Größen-, Versions- und Aktivierungswechsel verbergen alte Phasen schon vor dem neuen Task. Home liefert hierfür den vollständigen `ClubHomeContext`; die Bitmap selbst darf innerhalb derselben Quelle/Version weiter geteilt werden. Auf Home bleiben unbekannte/historische Personen neutral, aktuelle Mitglieder ohne lesbares Bild erhalten Initialen. Zusätzliche URLSession-/TMDb-Zugänge existieren nicht.

Die Jahreszuordnung bleibt dieselbe Kalender-/Zeitzonenprojektion. `areGoalsAvailable` ist nur die vorhandene Gleichheit zwischen GoalsStore- und MovieStore-Aktivierung; sie löst keinen Read aus. `ClubHomeYearlyGoal.isAvailable` und `hasExplicitTarget` verhindern einen Ring für einen fremden, vorgeschlagenen oder ungültigen Zielstand. Die vorhandene Fortschrittszahl wird zusätzlich nach unten begrenzt; reale Film-/Zielzahlen bleiben ungekürzt. Erkenntnis-Builder, Mindestmengen, Stichproben und Tagesrotation sind bytegleich; nur die Darstellung ist ausgelagert.

Die echte isolierte Shell-Fixture injiziert unabhängig lokale Poster- und Avatarquellen. Opt-in-Szenarien ergänzen volle Gesamtzahlen trotz drei Vorschauen, aktuelle/ambige/fehlerhafte Bewertungsstände, fehlende Jahreszuordnung, verschiedene Zielzustände, historische Personen, defekte Bilder, Gruppen-/Profilwechsel und nicht abbrechbare alte Antworten. Ein ausdrücklicher Testkontrollpunkt vergleicht Filme, Domain-/Entwurfsdateien, gespeicherte Ziele und Gelesen-Zeitpunkt vor/nach dem Scrollen; ausschließlich Bildcachedateien sind aus diesem Domainvergleich ausgenommen. Das Seeding setzt Ziele als Fixturewerte ohne eine Zielabgabe zu simulieren. Normale Appstarts erhalten keine dieser Kontrollen.

Neue kleine Dateien liegen ausschließlich in den bestehenden synchronisierten Quell-/Testordnern. Keine Projekt-, Paket-, Deployment-, Signing-, Entitlement-, Concurrency-, Runtime-, Refresh-, Rating- oder CloudKit-Konfiguration wurde verändert. Die Prüfung mit einem Swift-Syntaxparser und die ausgeführten Quell-/Paket-/Installerchecks sind kein SDK-Typcheck: Xcode-Build, Swift-/UI-Testlauf sowie iPhone-/iPad-/VoiceOver-Abnahme bleiben hier mangels Apple-Werkzeugen ausstehend.

## TMC-CLUB-VISUAL-PR 1/3 – Lesende Poster-Karte und größenabhängige Bildpipeline

| Modul | Verantwortung |
|---|---|
| `ClubHomeNextMovieNightView` und kleine Header-/Poster-/Datums-/Leerzustandsviews | Eine dominante natürliche Filmabend-Karte, bestehende Kontextnavigation und vollständig beschriftete Hauptaktion. |
| `ClubHomePosterLayout` | Poster 2:3, unverdeckter vollständiger Titel, skalierte Mindestbreiten und Accessibility-Fallback ohne feste Kartenhöhe. |
| `PosterImageRequest` / `ImagePixelSize` | Bestehende TMDb-Poster-URL-Helfer, explizite physische Zielgröße, 32-Pixel-Buckets und 2048-Pixel-Obergrenze. |
| `ImageCacheStore` / `+PreparedImages` / `ImageDataSource` | Vorhandener Daten-/Dateicache, Zusammenfassung gemeinsamer Requests, explizite lokale Quellen und unverändert gesperrter Default-Livezugang. |
| `ImagePreparationWorker` / `PreparedImageBitmap` | Serieller Actor, ImageIO-Thumbnail inklusive Orientierung und unveränderliches CGImage als begründet Sendable-verpacktes Ergebnis. |
| `PreparedImageMemoryCache` | Actor-eigener LRU mit hartem Budget für dekodierte Bytes; maximal 32 MiB und 150 Varianten, keine neue Datei-/Domainstruktur. |
| `CachedImageLoadModel` / `CachedImageClient` | Generation, explizite Quell-/Größen-/Aktivierungsidentität, synchrone Phasensperre und lokale Dependency-Injektion. |
| `AppShellUITestArtwork` / lokale Quelle / Fixture-Kontrollen | Opt-in-Bildszenarien in der echten isolierten Shell, kontrollierte verzögerte Antworten und ausschließlich lokale PNG-Daten. |

Der bestehende `CachedAsyncImage`-Initialisierer behält URL, scale und transaction semantisch bei. Nur explizite Zielpixel aktivieren die neue Vorbereitung. Die Bitmap-Cacheschlüssel enthalten URL und normierte Pixelmaße; die Consumeridentität enthält zusätzlich die ursprüngliche Gruppen-/persönliche Aktivierung und den Termin. Öffentliche TMDb-Bildbytes können weiter gemeinsam wiederverwendet werden, ohne alte persönliche Aktionen oder Bildphasen zu reaktivieren. Metadaten-, Anbieter- oder Statistikkoordinatoren sind an diesem Weg nicht beteiligt.

ImageIO liest die Quellmaße ohne vollständige Dekodierung, berücksichtigt gedrehte Achsen und bereitet eine in beide Zielachsen passende Bitmap auf dem eigenen Actor vor. Der unveränderliche CGImage-Wrapper besitzt eine begründete `@unchecked Sendable`-Grenze; UIKit-Objekte oder veränderbare Pixelpuffer werden nicht übertragen. UIKit-Dekodierung bleibt ausschließlich im kompatiblen bisherigen Pfad ohne explizite Zielgröße. Der vorbereitete LRU berechnet tatsächliche Zeilenbytes mal Höhe; komprimierte Dateigrößen gelten nicht als Bitmap-Speicherlimit.

Das vorhandene `ImageCacheStore.removeAll` entwertet vor dem Leeren sämtliche Daten-/Bitmapflights per Epoche. Alte Antworten können weder neue Flights entfernen noch Dateien oder vorbereitete Cachewerte zurückschreiben. Consumerabbruch beendet nur dessen Übernahme; ein gemeinsamer Flight bleibt für andere Consumer nutzbar. Das Viewmodell prüft Generation, Anfrageidentität und Cancellation vor Erfolg wie Fehler. Eine echte Quellenänderung zeigt schon vor dem nächsten Task keine frühere Phase. Das bestehende Settings-Cacheleeren verwendet weiterhin denselben Besitzer und dieselbe API.

Alle fachlichen Filmabend-, Antwort- und Berechtigungswerte bleiben in der bisherigen Projektion. Der Kalenderblock und die kombinierte Aktionsbeschriftung verwenden dieselbe Locale-/Kalender-/Zeitzonenformatierung. Es entsteht kein zweiter Detailhost, keine Antwortaktion auf Home und keine Persistenzänderung. Die gemeinsame Shell mit fünf Tabs, Onboarding, app-eigene Domain-Stores und Refresh-/Bewertungshandoffs bleiben erhalten.

Der neue Default-Livetransport prüft dieselbe unveränderte Runtimegrenze vor jedem Zugriff; auch vorbereitete Cachezugriffe beginnen mit der Default-Serviceprüfung. Tests injizieren explizit lokale Quellen und eigene Verzeichnisse. UI-Szenarien sind reine DEBUG-Fixtureerweiterungen; normale Appstarts erhalten weder Fixturequellen noch technische Statuskontrollen. Vorhandene Tests bleiben bytegleich. Build, Swift-/UI-Testlauf und Simulator-/Geräteabnahme sind hier ohne Swift/Xcode nicht ausgeführt; das Paket unterscheidet sie von tatsächlich ausgeführten Quell-/Paket-/Installerprüfungen.

## TMC-SETTINGS-TAB – Fensterbezogene Einstellungen und lokale Bereichssuche

Dieser Abschnitt ersetzt für die aktuellen Einstiegspunkte die historischen Beschreibungen einer Shell mit vier Bereichen und modalem Einstellungszugang.

| Modul | Verantwortung |
|---|---|
| `AppTab` / `AppShellView+Tabs` | Fünf dauerhaft identifizierte native Tabs; Einstellungen zuletzt, derselbe adaptive iPad-Stil. |
| `AppShellState.settingsPath` | Typisierter Fensterpfad; erhalten bei Tabwechsel und redundanter Aktivierung, geleert bei tatsächlicher Gruppenaktivierung. |
| `AppNavigationIntent.settings` | Derselbe aktivierungsgeprüfte Navigationsauftrag und vorhandene Editor-/Sheet-Handoff; kein zusätzlicher Router. |
| `SettingsView` | Einbettbare bestehende Einstellungen mit lokaler Suchtexteingabe und unveränderten fachlichen Aktionen. |
| `SettingsSearchSection` | Reine Auswahl der acht bestehenden Bereiche durch normalisierte Suchwörter und fachnahe Stichworte; keine Dienste oder Persistenz. |
| `SettingsDestination` / `SettingsDestinationView` | Fünf typisierte bestehende Unteransichten für Darstellung, Land, Anbieter, Wiederherstellung und Attribution. |
| `SettingsSheetView` | Ausschließlich der kompatible modale Rahmen des unabhängigen ContentView. |
| `AppShellHeaderView` / `AppShellToolbar` | Ein gemeinsamer Kontext ohne Zahnrad; globale Aktionen ohne zweiten Settings-Einstieg. |

Der Tab besitzt seinen NavigationStack in der Shell. Die Settings-Inhalte und Unteransichten erzeugen weder einen zusätzlichen Wurzelstack noch neue Domain-Stores. SettingsNavigation ist flüchtig und fensterlokal; keine neue Defaults-/Dateistruktur. Die neutrale Bereichssuche bleibt bei einem Gruppenwechsel erhalten, gruppenbezogene Navigationsziele werden dagegen verworfen. Ergebnisse zeigen vorhandene Sektionen und öffnen die bisherigen Unteransichten; sie ändern keine Einstellungen automatisch.

Der DEBUG-Editorhook verwendet jetzt dieselbe typisierte `.settings`-Absicht, deren Verarbeitung weiterhin erfolgreiches Entwurfssichern und tatsächliches Verschwinden des Editors abwartet. Die native Tab-Bindung behält ihren vorhandenen Bewertungscheckpoint. Der bestehende `retrySynchronization`-Code und die Cloud-/Refreshverträge sind unverändert. Neue Tests verwenden weiterhin die isolierte echte Shell. Apple-Build, Swift-Tests und native iPhone-/iPad-Abnahme sind mangels Swift/Xcode lokal ausstehend.

## TMC-RUNTIME-FIX 1/1 – Gemeinsame Betriebsmodusgrenze

`DataSafetyRuntimeEvidence` und der reine Klassifikator trennen Startnachweise von passiv verfügbaren Testframeworks. `DataSafetyRuntimeDecision` beschreibt Modus und festen Grundcode. `DataSafetyRuntimePolicy` hält die Startentscheidung und eine durch `NSLock` geschützte, ausschließlich in Richtung Isolation schließende Sicherheitsentscheidung. Neue Ressourcenauflösung und Livezulassung lesen denselben Snapshot; die Policy enthält keine rohe Prozessumgebung und keinen globalen Freischalter.

Die erste gespeicherte App-Property bereitet diese Grenze vor Delegate-Adaptor und AppState vor. Deren eigene Einstiegspunkte und der failable Liveumgebungs-Initializer verhindern isolierte Liveerzeugung zusätzlich. Die unterstützten Hosted-Starts müssen bereits hier erkannt sein, bevor das Testbundle nachgeladen wird. Die echten XCTest-/Swift-Testing-Hostprüfungen verlangen deshalb eine isolierte ursprüngliche Startentscheidung und `live == nil`; eine erst im Testcode geschlossene Sperre reicht nicht.

Passive Klassen-/Frameworkverfügbarkeit ändert weder Modus noch Defaults-/Dateizuordnung. Ein später belastbar nachgewiesener aktiver Test schließt die Servicezulassung dauerhaft und isoliert neue Runtime-Ressourcenauflösungen. Das widerruft keine bereits begonnene Betriebssystemoperation und migriert keine vorhandenen Storeobjekte. Die echten CloudKit-Lese-/Schreibadapter prüfen vor weiteren Servicezulassungen erneut; reine `CloudKitRouting`-Berechnungen und injizierte Fakes bleiben ausführbar. Die frühe Hostgrenze bleibt zwingend.

UI-Fixtureauswahl, UUID-Sitzung beziehungsweise prozessisolierter Fallback und Defaults-Suite besitzen eine gemeinsame Quelle. Die vorhandenen expliziten Fixtureargumente bleiben maßgeblich. Sperrfehler und die storefreie Sperransicht zeigen nur feste Beschreibungen samt Code. Bestehende Gruppenfehleranzeige, Domain-Syncstatus und fachliche Zähler werden nicht zusammengeführt.

Der vollständige Erkennungs-/Ressourcenvertrag steht in `RUNTIME_ISOLATION_CONTRACT.md`. Keine Änderungen an zentralem Refresh, CloudKit-Adressierung, Berechtigungslogik, Persistenzformaten oder Projektkonfiguration. Apple-SDK-/Gerätetests sind lokal ausstehend. Der konkrete Auslöser auf dem betroffenen iPhone wurde hier nicht nachgewiesen; eine bestätigte Gerätebehebung wird nicht behauptet.

## TMC-NACHARBEIT-PR 3/3 – Eine appweite Lesezuständigkeit

| Modul | Verantwortung |
|---|---|
| `FilmfreaksLiveAppEnvironment+Refresh` | Einmalige Liveverdrahtung, sofortige abhängige lokale Aktivierung, Netzwerk-/Accountbeobachtung und Writer-Flush. |
| `AppRefreshCoordinator` / `+Requests` | Ein serieller Arbiter für typisierte Anfragen und erhaltene ältere Action-APIs; passende Joins, ein stärkerer Folgeauftrag, einzelne Verbraucherabbrüche. |
| `AppRefreshCoordinator+Execution` | Discovery-/Routingprüfung und überprüfbare Ergebnisse der vier erforderlichen Domains. |
| `AppRefreshCoordinator+Retry` | Begrenzte, abbrechbare Wiederholung mit tatsächlichem Retryhinweis und geschützten externen Ereignissen. |
| `AppRefreshServices` / Environmentaktion | Injizierbare Dienste und dieselbe appweite Grenze für alle Fenster/Ansichten, keine zusätzlichen Domain-Stores. |
| `DomainRefreshResult` / Store-Receipts | Tatsächliche Erfolg-/Fehlerabschlüsse, geeignete laufende Reads teilen, alte Antworten zurückweisen. |
| `automaticallyLoadInitialCloudData` | Ausschließlich automatische Anfangs-/Aktivierungsreads delegieren; Writer-/Queuezuständigkeit bleibt erhalten. |
| `AppPushNavigationServices.live` | Produktive, testbare Zugriffszulassung über gemeinsamen Refresh und abschließenden frischen Rootread. |
| `AppContextTransitionAction` | Additive Abbruchrückmeldung für den bestehenden zweiten Checkpoint nach asynchroner Gruppenmutation. |

`APP_REFRESH_CONTRACT.md` dokumentiert Start, tatsächlichen Abschluss, Joins, Folgeabruf, Generationen und Wiederholungsbudget. Der PR-2-Discoveryvertrag bleibt Grundlage; er wird nicht durch Arraylängen oder `lastCloudSyncSuccessAt` als Read-Erfolgsheuristik ersetzt. Ein Writererfolg ist kein Nachweis eines abgeschlossenen Leseabrufs. `.skipped` erfüllt keinen erforderlichen Cloudread; ein vorhandenes ausreichend aktuelles erfolgreiches Receipt dagegen schon.

Die Accountgeneration der Gruppen-Discovery wird nur für Sitzungs-/Accountwechsel entwertet. Lokale Metadatenbenachrichtigungen entwerten Anfrage/Revision, ohne einen eigenen Gruppenwechsel als Accountwechsel zu behandeln. Ein ausgewählter Aktivierungswechsel entwertet Domainreads und Appaufträge; die accountweite Gruppeninventur darf unabhängig davon gültig bleiben. Cancel/Accountwechsel können ihre Veröffentlichung ausdrücklich entwerten.

Automatische Wiederholung besitzt maximal zwei Folgeversuche pro externem Auslöser und keine View-eigene Schleife. Einstellungen, lokale Daten und Profilwahl bleiben während Fehlern nutzbar. Outboxes und Writer werden nicht mit einem abgeschalteten `useCloud` oder `automaticallyStartCloudSync` umgangen. Reale Homescreen-/Xcode-Abnahme bleibt erforderlich; eine konkrete CloudKit-/Signingursache ist weiterhin nicht nachgewiesen.

## TMC-NACHARBEIT-PR 2/3 – Gruppenbestand mit lesbarem Abschlussvertrag

| Modul | Verantwortung |
|---|---|
| `GroupDiscoveryModels` | Abwartbarer Ergebnisvertrag, separate Scopes, Zielverfügbarkeit, typisierte Fehler und Generationsticket. |
| `GroupDiscoveryReading` / Liveadapter | Schmale Account-/Zonen-/Root-Lesegrenze; Fakes benötigen keinen CloudKit-Container. |
| `GroupDiscoveryLoader` | Einzelne Rootfehler unterscheiden, erfolgreiche Gruppen behalten, Cache nur als zuletzt bekannte Darstellung verwenden. |
| `CloudKitGroupStore+Discovery` | Anfrage-/Sitzungsgeneration, kontrollierte Veröffentlichung, gültige bestätigte Kontexte speichern. |
| `GroupContextStore.revision` | Synchrone prozessinterne Mutationsidentität, einschließlich Entfernen/Wiedereinsetzen vor asynchronen Benachrichtigungen; kein neues Persistenzfeld. |
| `CloudKitGroupStore+Access` / `+PushResolution` | Frische tatsächliche Rootprüfung und Gültigkeitsgrenzen für Cloudaktionen und Pushnavigation. |
| `GroupDiscoveryPresentation` / Statusansichten | Vollständige Ursachen, Lade-/Teilstatus und klare Cache-/Zugriffskennzeichnung. |
| `SettingsGroupDiscoverySectionView` | Separater Gruppenfehlerbereich ohne Verrechnung mit Domain-Synczählern. |

Der genaue Ergebnis- und Aufrufvertrag für die folgende Start-/Retrykoordination ist in `GROUP_DISCOVERY_CONTRACT.md` dokumentiert. `ownedGroups`/`sharedGroups` sind kompatible Anzeigeprojektionen und ausdrücklich keine Autorisierung. Vollständiger Bestand bedeutet abgeschlossene Prüfung; gespeicherte, inzwischen nicht verfügbare Gruppen dürfen darin zur Erklärung weiterhin sichtbar sein. „Keine Cloud-Gruppen“ setzt ein vollständiges erfolgreiches Ergebnis ohne angezeigte Einträge voraus.

Die neuen Testreader injizieren ausschließlich Werte und freigebbare Wartepunkte. Die reale Storelogik, Generationen und die vorhandene Shell bleiben unter Test. Der Liveadapter ist weiterhin durch `DataSafetyRuntime` abgesichert. Keine neue View-eigene Abrufschleife, kein automatischer lokaler Gruppenwechsel und kein stiller Beitritt. Die zentrale App-Start-/Retrypolitik bleibt PR 3.

## TMC-NACHARBEIT-PR 1/3 – Settingszugang außerhalb der Navigationsleisten

| Modul | Verantwortung |
|---|---|
| `AppShellHeaderView` | Ein gemeinsamer nativer Einstellungsbutton neben dem umbruchfähigen Gruppen-/Profilkontext; keine Navigation oder Storehaltung. |
| `AppShellView.contextHeader` | Übergibt die bestehende, aktivierungsgeprüfte `presentationAction(.settings)`. |
| `AppShellView+Tabs` / `+Destinations` | Globale Toolbar im tatsächlichen Navigationsinhalt statt außerhalb des NavigationStack. |
| `AppMoviesSplitView<GlobalToolbar>` | Unveränderte permanente Splitstruktur mit genau einem globalen Toolbar-Eigentümer je Breiten-/Auswahlzustand. |
| `AppShellToolbar` | Bestehende Aktionen mit stabilen ToolbarItem-IDs; separater Menü-Identifier für Settings. |
| `SettingsSyncSnapshot` | Rein lesende aktuelle Gruppenzuordnung vor der unveränderten gemeinsamen Synczusammenfassung. |
| `SettingsSyncSectionView` | Vollständiger vorhandener Fehlertext, auswählbar, mit sichtbarem Bezug auf aktuelle Gruppe/ID. |
| DEBUG-Shell-Settingsaktion | Testhook für den realen geschützten Präsentationsweg während eines offenen Editors; Release bleibt Identität. |

Die Shell-Kopfzeile existiert einmal oberhalb der vier dauerhaft identifizierten Hauptbereiche. Ihr Zahnrad ist unabhängig davon, welche native Navigationsleiste gerade eine Spalte oder Unteransicht besitzt. Die Darstellung reserviert den Platz für den Button; Gruppen-/Profilinhalt verwendet weiterhin die vorhandene adaptive Kontextdarstellung. Es entstehen keine größenabhängigen Identitätsresets, zusätzlichen Domain-Stores oder neuen Settingsrouter.

Der Film-Split behält seine Auswahl-, Detail- und Entwurfsidentitäten. Der eingereichte globale Toolbarinhalt erscheint breit im Detail, kompakt ohne Film in der Sammlung und kompakt mit Film im Detail. Die native Zurück-Aktion und die bisherigen Detailtoolbars bleiben erhalten. Club-/Statistikziele erhalten ihre globalen Aktionen im zuständigen Stackinhalt. Das Menü behält alle bisherigen Ziele; allein die Settingskennung unterscheidet jetzt direkten Button und Menüeintrag.

Die Settings-Präsentation durchläuft unverändert `AppRatingHandoffCoordinator`, Checkpoint und echtes Host-/Sheet-Ende. Der neue DEBUG-Testhook ruft genau diese Action auf und setzt niemals die Präsentation direkt. Das Schreiben, die Sicherung neuer Revisionen und sämtliche Fehler-/Wiederholenentscheidungen bleiben im bisherigen Bewertungsablauf.

Die lesende Syncprojektion vergleicht normalisierte MovieStore-/UserStore-Gruppen, bevor sie Mitgliederdaten zur Anzeige hinzunimmt. Unpassende Mitgliederfehler und -zähler sind keine Fehler der aktuell sichtbaren Sammlung. Movie-/Ratingzähler bleiben genau einmal enthalten; vorhandene Fehlertexte werden nicht umgedeutet oder als neue CloudKitdiagnose ergänzt. `SettingsView.retrySynchronization` bleibt bytegleich.

Gruppenerkennung, Cloudzugriffe, Startkoordination und Wiederholungsabrufe sind nicht Teil dieses PRs. Projektdateien, Datenformate, Deployment und Signing bleiben unverändert. Die Lieferung dokumentiert statische/Installerprüfungen und noch offene lokale Xcode-/Geräteabnahme getrennt.

## TMC-CLUB-PR 6/6 – Eine adaptive Shell, geschützte Push-Zielauflösung

| Modul | Verantwortung |
|---|---|
| `AppShellView.shellTabs` | Dieselben vier nativen Tabs mit `.sidebarAdaptable`; keine gerätespezifische zweite Navigation. |
| `AppMoviesSplitView` / `AppShellLayoutPolicy` | Ein permanenter Split, tatsächliche Spaltenbreite und skalierte Schriftmetriken; eine aktivierungsgebundene Filmauswahl und ein Detailhost. |
| `MovieLibraryDetailDestination` | Aktueller Store statt Filmkopie, nicht verfügbarer Zustand und Weitergabe der Ratinganforderung an die vorhandene Shell-Präsentation. |
| `AppSectionReadableWidth` | Begrenzte Lesebreiten in bestehenden Club-/Such-/Statistikinhalten; keine weiteren Master-/Detailumbauten. |
| `PushDeepLinkRouter` / `AppPushInbox.Request` | Tatsächlich gelieferte UUID-Ziele und Reviewer-Kontext; dieselbe gepufferte exklusive Zustellung. |
| `CloudKitGroupStore.resolveAccessiblePushGroup` | Lesende Prüfung des echten Gruppen-Roots in privater/geteilter Zone; keine Beitritte oder Public-Fallbacks. |
| `AppPushNavigationCoordinator` | Anfragegeneration, volle Ursprungs-/Zielaktivierung und erneute geschützte Übergabe vor Aktivierung und Zielübernahme. |
| `AppPushTargetResolver` | Aktuelle IDs nach dem Refresh, bestehende Film-/Rating-/Filmabendziele oder vollständige Aktivität. |
| `CloudRefreshCompletion` / `waitForCurrentRefresh` | Abbrechbares Warten auf tatsächlich beendete Storearbeit; nur Pushnavigation wählt diese zusätzliche Wartepolitik. |
| `UserStore.groupActivationID` | Zurückweisung verspäteter Mitgliederantworten auch bei A→B→A; kein persistierter Zustand. |
| Erweiterte isolierte Shell-Fixture | Dieselbe produktive Shell mit lokalen Diensten, gemessenen Breiten, Detailproben und kontrollierten asynchronen Vorgängen. |

Die native Split-Struktur bleibt bei Breiten- und Schriftänderungen identisch. Die Detail-ID enthält ausschließlich Film und Gruppenaktivierung. Ein Frameworkcallback für die bevorzugte Kompaktspalte ist keine fachliche Zurück-Aktion und verändert daher keine Auswahl. Der explizite kompakte Zurück-Button verwendet denselben `AppRatingHandoffCoordinator` wie bereichsübergreifende Aktionen. Die UX-Detailkomponenten und die bestehenden Backlog-/Ratingregeln bleiben zuständig.

Im Hauptdetail besitzt die Shell den Ratinghost. Das Entfernen des Films darf dessen Checkpoint nicht durch Entfernen eines lokalen Präsentationsankers umgehen. Der Host zeigt weiterhin den vorhandenen nicht verfügbaren Editorzustand und sichert über den bisherigen Close-Vertrag. Nach dem Ende aktualisiert eine flüchtige Revision die rein lesende Entwurfsanzeige. Eigenständige Detailverwendungen bleiben kompatibel.

Gruppenauflösung und Refresh sind zwei asynchrone Grenzen. Gültige IDs allein geben keine Navigationsberechtigung. Der Resolver liest nur bereits zugängliche Zonen und den Gruppen-Root; erst der generation-/aktivierungsgeprüfte Callback übernimmt den `GroupContext`. Vor dieser Übernahme und vor dem abschließenden Ziel werden die aktuell registrierten Editoren aller Fenster erneut geprüft. Alle tatsächlichen Sheet-Enden werden abgewartet. Ein während eines Refreshs geöffneter Editor kann deshalb weder ersetzt noch automatisch abgegeben werden.

Pushs warten bei Bedarf auf die echte vorhandene Refresharbeit, prüfen erneut die Aktivierung und fordern dann den aktuellen Bestand an. Mehrere wartende Aufrufer prüfen die Refreshbelegung nach jeder Suspension erneut. Cancellation beendet nur den wartenden Verbraucher. Normale Refreshaufrufe behalten ihre bisherigen frühen Rückgaben und Drosselung. Keine Änderungen an allgemeiner Push-Synchronisierung, Benachrichtigungsberechtigungen oder Subscriptionkonfiguration.

`Entry.allRatings` ist eine kompatible Alias-Schreibweise für den bestehenden Gruppenbewertungsbereich. Sie erzeugt keine neue Pickeroption, Reviewer-Auswahl oder Schreibregel. Fehlende/ungültige Ziel-IDs werden nicht aus Kind, Subscription oder Recordnamen ergänzt. Entfernte Einzelziele führen erst nach erfolgreicher Gruppenprüfung zum vollständigen Feed; unzugängliche Gruppen werden nicht aktiviert.

Neue Tests und die konkrete lokale Abnahme sind im Paket dokumentiert. Statische Prüfungen sind kein Xcode-Build; iOS-Swift-/UI-Tests und native iPad-Darstellung müssen lokal ausgeführt werden. Projektdatei, Datenformate, Deployment und Bewertungsberechnung/-Sync bleiben unverändert.

## TMC-CLUB-PR 5/6 – Home-Darstellung auf bestehenden Verträgen

| Modul | Verantwortung |
|---|---|
| `ClubHomeSnapshotBuilder` und Eingaben | Einzige fachliche Ableitung von eigenen Antworten, vollständigen offenen Terminen/fehlenden Film-IDs, Jahresdaten und Verfügbarkeit. |
| `ClubHomeContext.personalActivationID` | Fensterlokale persönliche Aktivierung; synchrone Entwertung vor verspäteten Taps, einschließlich Profil A→B→A. Keine Persistenz. |
| `ClubHomeView` und kleine Präsentationsviews | Priorisierte Darstellung, native Aktionen, DisplaySettings, dynamische Höhen und verständliche Accessibility. |
| `ClubHomeActionRequest` / `ClubHomeActionResolver` | Erfasster vollständiger Ursprungskontext; aktuelle Zulässigkeit und Zielauflösung anhand der PR-4-Projektion. |
| `AppShellView.consume` | Bestehender Bewertungscheckpoint und echtes Host-/Sheet-Ende vor finaler Auftragsauflösung; verständliche Verfügbarkeitsmeldung. |
| `ClubPendingResponsesView` | Vollständige offene kommende Termine derselben Projektion; vorhandene Detailansicht und Rückweg zur Liste. |
| `MovieLibraryNavigationRequest` / Bibliotheks-Scrollziel | Bestehender missingOwnRating-Filter, bewusstes Entfernen der Gesehen-Suche und des Personenfilters, ausdrücklicher Bibliotheksanfang. |
| `AppRefreshCoordinator.refreshNow` / Live-Root | Gemeinsame app-eigene Refreshkaskade mit abwartbarem Ende und zusammengeführten Anforderungen. |
| Opt-in `AppShellUITestClubData` | Deterministische Daten und Uhr innerhalb der echten isolierten Shell, keine Live-Dienste. |

Home besitzt keine eigenen Antwortbuttons, Bewertungseditoren oder Navigationspräsentationen. Alle bereichsübergreifenden Aufträge laufen über `appNavigation` und den bestehenden Entwurfshandoff. Erst dessen Abschluss erlaubt die aktuelle Zielauflösung. Ein Termin-Snapshot liefert niemals eine schreibende Movie-Quelle. Profil-/Mitgliederänderungen erneuern den persönlichen Epochentoken synchron über die bestehenden Publisher; der Live-Lesegate verhindert vor dem nächsten Render alte persönliche Inhalte. Gruppenwechsel verwenden weiterhin die vorhandene Aktivierungs-ID und das bestehende A→B→A-Verhalten.

Die Darstellung liest nur fertige Projektionen. Fehlende Profildaten und nicht geladene/fehlerhafte Sammlung erzeugen neutrale Zustände. Filme ohne Sehdatum bleiben bei der Jahreszuordnung ausdrücklich unzugeordnet; ein vorgeschlagenes Ziel wird weiterhin nicht durch das Anzeigen gespeichert. Die gemeinsame Aktivitätsvorschau liest höchstens drei Ereignisse und markiert nichts gelesen; erst das ausdrücklich geöffnete bestehende Feed-Ziel behält seine bisherigen Gelesen-Aktionen.

Lokale Quell-/Paket-/Installerprüfungen ersetzen keinen Xcode-Build. Die Lieferung enthält ergänzende Regressionen und eine konkrete lokale visuelle Abnahme für große Schrift, schmale Fenster, VoiceOver, Dark Mode und reduzierte Bewegung/Transparenz. Projektdateien, Deployment, Datenformate sowie Ratingberechnung und -Sync bleiben unverändert.

## TMC-CLUB-PR 4/6 – Reine Home-Projektion und gemeinsame Aktivitätsquelle

| Modul | Verantwortung |
|---|---|
| `ClubHomeSnapshotInput` / Filmabendadapter | Unveränderliche Sendable-Werte; MainActor liest vorhandene Stores, keine neue Domain oder Persistenz. |
| `ClubHomeContext` | Vollständige Gruppenaktivierung und persönlicher Kontext einschließlich Mitglieder/Namen; Live-Lesegate vor Observercallbacks. |
| `ClubHomeSnapshotBuilder` | Reine Filmabend-, Antwort-, Beitrags-, Jahresziel- und Zeitgrenzprojektion. |
| `ClubHomeInsightBuilder` | Bestehende `computeTasteDynamics`-Regeln, stabile lokale Tagesrotation, originale Stichproben. |
| `ClubHomeModel` / `+Stores` | Fensterbesitz, selektive Beobachtung, gebündelte Eingabeerfassung, detached Berechnung, Generation/Abbruch/Live-Kontext und nächste Einmalaktualisierung. |
| `ContentActivityPreviewModel` / `ContentActivitySourceBinding` | Gemeinsamer kontextgesicherter Aktivitätsbestand für Vorschau, Indikator und vollständigen Feed. |
| `clubActivityModel`-Umgebung | Eine Projektionsinstanz pro Shell bzw. eigenständigem Legacy-Host; keine weiteren Domain-Stores. |
| `FilmfreaksLiveAppRoot.requestSharedRefresh` | Vorhandene gemeinsame Aktivierungs-/Resume-Refreshkoordination einschließlich Ziele; prüft Originalaktivierung nach jedem Await. |

Der Builder erhält nur die aktuelle Gesehen-Projektion für eigene Beiträge und Jahresfortschritt. Er verwendet die bestehende Editor-Kontextvalidierung und Reviewer-Auflösung statt einer neuen Namensheuristik. `.ambiguous`/`.unavailable` sind niemals sicher fehlend; reine gespeicherte Textbeiträge zählen. Lokale Ratingannahme und -löschung werden ausschließlich über die vorhandenen eingebetteten Store-Beiträge sichtbar. Entwurfspfade und Journale werden nicht gelesen. Die maximal drei fehlenden Filme haben eine totale Ordnung aus Sehdatum (fehlend zuletzt), Titel und UUID.

Filmabende bleiben unverändert gespeicherte Vorschläge/geplante/abgesagte Ereignisse. Die Projektion betrachtet nur passende Gruppen, nicht abgesagte Starts ab einschließlich `now`, geordnet nach Start/UUID. Eigene fehlende und explizit offene Antworten sind gleichrangig offen, unabhängig vom Vorschlagenden. Doppelte Antwortwerte werden deterministisch nach Änderungsdatum/Entscheidung aufgelöst; Zusagen zählen eindeutige derzeitige Mitglied-IDs. Vergangene Termine und historische Antworten werden weder entfernt noch umklassifiziert.

Home und Aktivität haben je einen angewendeten Kontext sowie eine lesende Verbindung zum echten aktuellen Kontext. Damit sind sichtbare Werte und verspätete Build-Abschlüsse schon während des Store-Wechsels gesperrt. Store-Publisher werden nach dem synchronen Mutationsblock erfasst, damit `@Published`-willSet nicht halb aktualisierte Zustände abbildet. Ordinary Tabwechsel ändern keine Eingaben und starten keine Requests. Die Home-Berechnung läuft außerhalb des MainActor; SwiftUI liest nur den fertigen Snapshot und formatiert die kleinen sichtbaren Beschriftungen.

Aktivität wird einmal über die bisherigen Unified-/Preview-Snapshot-Regeln berechnet. Das Vorschau-Limit begrenzt ausschließlich `items`, niemals `allItems`. Header und Feed lesen denselben fertigen kontextgeprüften Bestand. Das bisherige Gelesen-Speicherformat bleibt erhalten; nur der vollständige Feed ruft `markViewed` auf. Dessen zusätzliche lokale Benachrichtigung erneuert die Indikatoren ohne Domain-Schreiben oder Neubau der Sammlung. Home und Projektion besitzen keinen Gelesen-Aufruf.

Das Jahresziel verwendet den gemeinsamen `GoalsStore` und die bestehende Kalenderjahrregel von `GoalsView+Derived`. Fehlender Jahreswert liefert einen ausdrücklich vorgeschlagenen Standard von 50, ohne einen Write auszulösen. Die Erkenntnis verwendet den reinen Stats-Builder, keine vollständige Statistikinstanz. Ein deterministischer Tagesindex rotiert die gültigen bestehenden Kandidaten mit denselben Mindestmengen und Stichproben. Einmalige Timer enden am früheren nächsten lokalen Tagesende bzw. 1 ms nach einem relevanten Start, damit die inklusive `>= now`-Regel korrekt ausläuft. App-Aktivierung, Tages-/Jahresgrenzen, Zeitzonen und signifikante Uhrzeitänderungen erneuern die Projektion; keine Sekunden-Ticks.

Neue Regressionen verwenden kontrollierte asynchrone Gates und eine injizierte Uhr/Einmal-Wartefunktion. Sie prüfen verspätete Ergebnisse, A→B→A, Profil-/Mitgliederwechsel, Off-Main-Berechnung, Zeitgrenzen, echte Offline-Abgabe/Löschung und unveränderte Dateien/Defaults/Gelesen-Zustände beim Lesen. Swift/Xcode fehlen hier; statische Integritäts-/Paket-/Installerprüfungen sind keine Aussage über einen grünen iOS-Build. Lokale gezielte Tests, Gesamtlauf und Geräteabnahme bleiben erforderlich. Projektdatei, Deployment, Concurrency, Datenformate und Rating-/Entwurfsverträge wurden nicht geändert.

## TMC-CLUB-PR 3/6 – Zentrale App-Shell und endgültige Hauptbereiche

- `FilmfreaksLiveAppRoot` zeigt `AppShellView`. Der native `TabView` verwendet die stabilen `AppTab`-Identitäten `club`, `movies`, `discover`, `stats` und vier dauerhaft identifizierte Inhalte. Es gibt keinen tababhängigen Inhaltstausch und keine Tab-`.id`. Domain-Stores bleiben ausschließlich in der vorhandenen `FilmfreaksLiveAppEnvironment`; jede Shell besitzt nur ihre Fenster-Navigation, Featuremodelle, Präsentationen und den Bewertungsübergabekoordinator.
- Club enthält die bestehende Onboarding-Checkliste sowie echte Zugänge zu Kalender, Roulette, vollständiger Aktivität und fehlenden eigenen Bewertungen. Filme verwendet die bestehende Bibliothek samt Listen/Grid/Karten, beiden Suchen, Filtern und Sortierungen. Entdecken verwendet das in PR 2 vorbereitete langlebige Modell und die aktuelle Sammlungsgrenze. Statistik behält sämtliche bisherigen Karten und Filter; Timeline und Ziele liegen im selben Navigationskontext als sekundäre Ziele. Geschmacksdynamik und Übersicht scrollen die vorhandene Statistik, statt eine zweite Statistikinstanz zu öffnen.
- `AppNavigationIntent` und die fensterbezogene `appNavigation`-Umgebung verbinden die Bereiche. Ziele tragen Film-/Event-IDs; `AppMovieSelection` und `AppMovieNightSelection` enthalten zusätzlich ursprüngliche Gruppe und Aktivierungs-ID. Details lösen aktuelle Filme per ID auf. Die Statistik benutzt `NavigationPath`, damit bestehende Timeline-Filmziele denselben Stack verwenden können. Kalender-/Roulette-/Aktivitätsinhalte bleiben einbettbar; Filmabenddetails besitzen einen expliziten eingebetteten Modus.
- Normale Tabwechsel behalten Pfade und Featurezustände. Die Bibliothek besitzt getrennte Scrollanker für Gesehen/Backlog. Gruppenaktivierungen leeren gruppenabhängige Pfade, Auswahlziele, Suchtexte und Präsentationen auch nach A→B→A; Hauptsektion, Bibliotheksmodus, Sortierung, Ansichtsart und neutrale Statistikzeitwahl bleiben bestehen. Persönliche Filter projizieren Profilwechsel neu. Kalender, Filmabendaktionen, Vorschläge und Roulette prüfen Originalaktivierungen unmittelbar vor Mutationen; alte Spins/Präsentationen werden entwertet.
- Die vorhandene getrennte Kontextzeile steht genau einmal oberhalb aller Tabs. Gruppen-/Profilwahl, Aktivitäten, Einstellungen und weitere Ziele sind überall erreichbar. „Film suchen“ und Quickstart-/Checklistenaktionen wählen Entdecken. Quickstart verwendet weiterhin `Onboarding_HasSeenQuickStart` und bestehende Fortschrittsregeln; eine prozessweite Besitzkoordination verhindert gleichzeitige Erststartpräsentationen mehrerer Fenster. Neue Fenster starten im Club, bestehende Fenster behalten ihre Sektion.
- `PushDeepLinkRouter` legt Absichten vor NotificationCenter-Zustellung in `AppPushInbox` ab. Die Shell hört oberhalb der Tabs zu, wartet auf Splash-/Quickstart-Bereitschaft und beansprucht jede Absicht exklusiv für ein Fenster. Eine geschlossene Shell gibt unverarbeitete Ansprüche zurück. Zielgruppenauflösung und Aktivität bleiben der vorhandene Vertrag; genauere Film-/Event-Payloads folgen in PR 6. Refresh-Fortsetzungen prüfen die ursprüngliche Aktivierung nach jedem Await.
- `AppRatingHandoffCoordinator` wartet auf den bestehenden Close-/Checkpoint-Vertrag und tatsächliches Verschwinden des registrierten `MovieRatingFlowHost`. Alle produktiven Hostwege erben denselben Fensterkoordinator. `AppWindowRatingHandoffs` koordiniert zusätzlich alle geöffneten Fenstereditoren vor einem Push-bedingten oder ausdrücklich angeforderten Gruppenwechsel; die Sammlung wird erst nach deren erfolgreichen Checkpoints und Schließbestätigungen umgeschaltet. Die Session sichert bis zur letzten sichtbaren Revision; es entsteht kein zweiter Editor und keine automatische Bewertungsabgabe. Fehler lassen Editor und Auftrag offen. Wiederholen/Hierbleiben bleiben im Editor erreichbar. Abgebrochene oder ersetzte Push-Aufträge werden zurückgegeben und prozessweit bis „Mitteilung öffnen“ angehalten. Ein anderes Fenster kann damit keinen abgebrochenen Push sofort erneut übernehmen.
- Die explizite DEBUG-Fixture `-app-shell-ui-test` verwendet dieselbe produktive Shell, eigene lokale Movie-/User-/MovieNight-/Goals-Abhängigkeiten, isolierte Defaults, einen lokalen Push-Puffer und Offline-Suchantworten. `DataSafetyRuntime` verhindert Live-CloudKit/TMDb. Bestehende RatingDraft-Fixture und ihre Tests bleiben verfügbar. Neue Unit-/UI-Regressionen prüfen Besitz, Ziele, erhaltene Zustände, A→B→A, mehrere Fensteransprüche, Bereitschaft/Quickstart und sichere Bewertungshandoffs.
- Keine Änderungen an `.xcodeproj`, Deployment-/Concurrency-Einstellungen, Persistenzformaten, Ratingberechnung oder Rating-Sync. Hier sind Swift und Xcode nicht installiert: kein iOS-Build und kein Swift-/UI-Testlauf ausgeführt. Statische Quell-/Integritätsprüfungen sowie Installer-/Paketprüfungen sind von der noch lokal erforderlichen Abnahme getrennt in `VALIDATION.md` und `LOCAL_CHECKLIST.md` des Pakets dokumentiert.

## TMC-CLUB-PR 2/6 – Suchbesitz, aktuelle Eingaben und Lebenszyklus

Dieser Abschnitt ersetzt die historische Annahme eines vollständig im modalen Sucheinstieg besessenen Zustands. Die Hauptnavigation bleibt unverändert.

| Modul | Vertrag |
|---|---|
| `ContentRoutingModifier.searchViewModel` | Ein Suchmodell über gewöhnliche Sheet-Präsentationen hinweg, keine Neuerzeugung bei Listenänderungen. |
| `MovieSearchSheetView` | Wurzel-NavigationStack und Abbrechen; injiziert dasselbe Modell und eine Store-Lesegrenze. |
| `MovieSearchView` und Extensions | Einbettbarer Inhalt, bestehende Suche/Scanner/Regale/Sortierung/Pagination/Präsentationen; keine Hauptbereichsnavigation. |
| `MovieSearchCollection` | Synchrone Live-Lesezugriffe und Add-Gate gegen ursprüngliche `groupId` plus `activationID`; optionales Ergebnis der bestehenden Store-API bleibt erhalten. |
| `MovieSearchViewModel+Lifecycle` | Aktuelle Sammlungseingaben, explizites Suspend/Resume und Aktivierungsreset. |
| `MovieSearchDiscoveryInput` | Nur bestehende Mitgliedschafts-/Seed-/Regions-/Providerabhängigkeiten für Invalidierung und Deduplizierung; keine Empfehlungsermittlung. |
| `SearchResultDetailView` | Beobachtet aktuelle Sammlung, hält ursprüngliche Aktivierung für sämtliche verschachtelten Aktionen; keine Startkopien/optimistischen Zustände. |
| `MovieMetadataLoadCoordinator` und `+Revalidation` | Anfragegeneration und optionales lesendes Admission-Gate vor Übernahme; globale Repository-Caches bleiben gemeinsam. |

Der bisherige Suchpfad wird weiterhin modal geöffnet. Das Modell gehört zum stabilen Router-Host und wird vom Suchinhalt als StateObject verwendet. Der Inhalt besitzt keine eigene Stack-/Abbrechen-Logik. Das Modell hält Suchfeld, abgeschickte Suchidentität, Ergebnisse, Seitenstand, Sortierung und stabile Scrollziel-IDs. Treffer, vertikale Discovery und horizontale Regale binden diese IDs an die vorhandenen ScrollViews. Gruppenwechsel verwerfen auch die Scrollanker; normale Präsentationswechsel erhalten sie. Detail-/Scannerpräsentationen sind kurzlebig und erfassen den ursprünglichen Kontext ausdrücklich.

Sammlungsänderungen kommen über die bestehende Store-Publikation, danach werden VM-Eingaben aktualisiert. Render-/Schreibgates lesen zusätzlich den echten Store; eine noch nicht verarbeitete SwiftUI-Aktualisierung eröffnet kein Schreibfenster. Nach einer angenommenen Quick-Add-Mutation werden die VM-Eingaben unmittelbar synchronisiert. Mitgliedschaften stammen ausschließlich aus aktuellen Arrays mit bestehenden Discovery-/Metadaten-Matchingregeln. `nil` aus `MovieStore.addMovie` bleibt eine verworfene Aktion: kein Toast, kein lokaler Insert und kein erfolgsbedingtes Schließen. `didInsert == false` ist weiterhin eine angenommene bestehende Mitgliedschaft; Quick-Add benennt diese entsprechend.

Such-/Seiten- und Discoveryarbeit besitzt getrennte Anfragekennungen plus ursprünglichen Aktivierungskontext. Suspend entwertet diese Kennungen und setzt `isLoading`, `isLoadingMore` und `isLoadingDiscovery` synchron zurück. Alte Defers dürfen nur ihre eigene noch aktive Anfrage bereinigen. Wiederaufnahme erhält fertige Seiten und setzt nur unterbrochene Arbeit fort. Eine neuere ungesendete Eingabe bleibt dabei erhalten; Pagination darf keine Ergebnisse verschiedener Suchbegriffe mischen. Die globale Suchhistorie wird erst nach einer weiterhin gültigen Antwort aktualisiert.

Discoveryinvalidierung vergleicht normalisiertes Land, Anbieter, aktuelle Matching-Schlüssel/IDs und die ersten drei von `MovieDiscoverySeedBuilder` tatsächlich verwendeten Seeds einschließlich Titel. Rating-/Datumsänderungen werden über diese bestehende Seedreihenfolge wirksam. Veränderte Eingaben entwerten auch verdeckte Regale; geladen wird erst wieder bei sichtbarer, ungefokussierter Discovery. Unveränderte frische Eingaben werden nicht bei jedem Erscheinen neu geladen. Die bestehenden positiven/negativen Empfehlungscachefristen sowie Stale-Cache-Revalidierung bleiben erhalten. Präferenzmutationen melden eine Aktualisierung; zusätzlich wird UserDefaults beobachtet und beim Erscheinen neu gelesen. Keine neue persistierte Einstellung, kein Cacheformatwechsel, keine neue Datenquelle.

Metadatenabrufe und Provider-Neuladungen prüfen Anfragegeneration und optionalen Live-Kontext vor jeder Veröffentlichung und beim Revalidieren. Suspend retiert nur den Verbraucher; die vorhandene gemeinsame Repository-Deduplizierung wird nicht aufgehoben. Personen-, Trailer-, Filmreihen-, Empfehlungen- und Länderfunktionen bleiben an denselben Stellen erreichbar.

Neue Tests verwenden kontrollierte asynchrone Gates und die vorhandenen isolierten Stores. Sie prüfen Unterbrechung einschließlich sofortigem Verlassen vor Workerstart, Wiederaufnahme ohne hängenbleibende Flags, fertige Zustände ohne erneuten Request, aktuelle Add/Delete/Move-Mitgliedschaft, Anbieter/Land, relevante Rating-Seeds, veraltete Aktionen und verspätete Antworten bis A→B→A. Xcode-Builds, Swift-/UI-Tests sowie Scrollposition und realer Scanner müssen lokal geprüft werden; diese Lieferung behauptet keinen ausgeführten Swift-Testlauf. Projekt-/Deployment-/Concurrency-, Persistenz-, Rating- und Entwurfsverträge bleiben unverändert.

## TMC-DATASAFETY-PR 1 – Testfix 3: Ereignisbeobachtung, Dateiarbeit und Testlebensdauer

Die wiederholt gemeldeten Draft-/Profilwechsel-/Persistence-Fehler verwenden einen gemeinsamen Testmechanismus: Ein Fake hält eine synchrone Dateioperation an, der Test verändert währenddessen den fachlichen Kontext und gibt anschließend frei. Bisher hatten sowohl Startbeobachtung als auch Worker-Freigabe kurze unabhängige Zwei-Sekunden-Fristen. Die Beobachtung per blockierendem `Task.detached` konnte Worker des kooperativen Swift-Executors belegen; die MainActor-Testfortsetzung konnte erst nach Ablauf der Fake-Freigabefrist laufen. Ein dann bewusst vom Fake geworfener `CancellationError` erklärt die Folgeerwartungen `writes == 0`, nicht gewechseltes Mitglied und fehlende Entwurfsdatei. Das ist keine vom Profilwechsel zu umgehende Speichersperre: Der produktive Pfad muss einen fehlgeschlagenen Checkpoint weiterhin ablehnen.

Die neue TestSupport-Grenze besitzt zwei kleine Hilfstypen. `TestEventCounter` ist ein thread-sicherer, gespeicherter Ereigniszähler mit asynchroner Beobachtung, Frist und Cancellation. Registrierung, frühe Cancellation, Timeout und verspätetes Signal lösen die jeweilige Continuation höchstens einmal auf; unter Locks werden keine Continuations fortgesetzt. `TestFileOperationGate` ist ein einmaliger Hold für die ausdrücklich kontrollierte synchrone Dateioperation. Nur dieser echte Dispatch-Dateiworker wartet synchron. Freigabe ist idempotent und persistent, auch wenn Cleanup dem Workerstart zuvorkommt. Eine separate Notfrist besitzt einen erkennbaren Testfehler statt `CancellationError`.

`whileHeld(operation:)` kapselt den Testablauf: auf Start suspendieren, fachliche Interleaving-Aktionen ausführen, freigeben, den tatsächlichen Produzenten abwarten. Bei einem geworfenen Beobachtungs-/Bodyfehler wird vor Weitergabe ebenfalls freigegeben und abgewartet. Die ursprünglichen positiven und negativen Speicher-/Revisions-/Mitgliedschaftserwartungen bleiben erhalten. Der Persistence-Test startet seine synchronen `writeImmediately`-Aufrufe auf GCD und überbrückt das Ergebnis mit Continuations; das synchrone interne `queue.sync` läuft somit nicht auf einem kooperativen Swift-Taskthread. Sein zweiter Aufrufer wird auch bei Fehlern vor dem Ressourcen-Cleanup beendet.

Die ergänzende Prüfung aller Unit-Testwartepfade beseitigt pauschale `waitForUpdates`-Fertigstellungsannahmen. Statistik-/Timeline-Tests unterscheiden aufeinanderfolgende Veröffentlichungen auch bei unveränderter Aktivierung durch eindeutige synthetische Snapshots. Die Suche wartet den erfassten Such-/Pagination-Task ab und liefert eine alte Antwort ausdrücklich erst nach der neuen Antwort. Der synchrone Aktivitäts-Builder behält seine kurze simulierte Rechenlatenz; sie ist keine Start-/Abschlussbeobachtung. Gemeinsame Rating-/Goals-Helfer warten mit der vorhandenen monotonen Frist statt nach einer festen Anzahl Executor-Turns abzufragen. Goals-Enrichment verwendet ein persistentes Gate. Der Personen-Fake schließt ausstehende Continuations und weist spät gestartete Anfragen nach Cleanup zurück.

Dieser Nachtrag ändert ausschließlich Testcode und diese Projektnotizen. Datenformate, fachliche Fehlerbehandlung, Live-Checkpoint, Wiederherstellung, CloudKit, Ratingberechnung und Entwurfsverträge bleiben unangetastet. Die zusätzliche unabhängige Codeprüfung hat keinen konkreten Defekt in den produktiven Entwurfs-/Profilwechsel-/Dateikoordinationspfaden ergeben. Das ist eine statische Aussage; ohne Swift/Xcode wird kein grüner Build oder Testlauf behauptet. Die frühere Prüfung war unvollständig, weil sie den gemeinsam verwendeten Datei-Fake und weitere feste Beobachtungsbudgets nicht erfasste.

## TMC-DATASAFETY-PR 1 – Testfix 2: beobachtbarer Abschluss und Suite-Besitz

Die verbleibenden Fehler lagen in den Testorakeln. `ContentMovieItemsModel.isBuilding` wird vor dem Start einer neuen Berechnung synchron gesetzt und erst nach Übernahme des aktuellen Snapshots zurückgesetzt. Die Modelltests warten deshalb mit dem vorhandenen `dataSafetyEventually` auf diese Veröffentlichung statt nach einer festen kurzen Schlafzeit leere Anfangsarrays zu prüfen. Vor der zweiten Änderung wird der erste Abschluss abgewartet, damit auch Build-Zähler aussagekräftig bleiben. Der Test eines überholten Builds verwendet das bestehende suspendierende Gate mit Freigabe im Cleanup. Keine Modell- oder Scheduling-Änderung im App-Code.

UserDefaults-Suchwerte und der persistente Besitz einer Suite sind unterschiedliche Prüfgegenstände. Der Fremdbestands-Test muss sämtliche durch die synthetische fremde App-Suite gespeicherten Werte erhalten. Deshalb werden zwei vollständige `persistentDomain(forName: foreign.suiteName)`-Snapshots verglichen; fehlende Domains sind Testfehler. Der Vergleich ist keine Whitelist einzelner Schlüssel. Die unveränderten Dateivergleiche umfassen Gesehen, Backlog, Mitglieder und Filmabendbestand. Geerbte Systemwerte aus `dictionaryRepresentation()` können durch andere parallel laufende Foundation-/UI-Arbeit ergänzt werden und gehören nicht zu dieser Suite. An der tatsächlichen Ressourcenisolation wird nichts gelockert oder geändert.

## TMC-DATASAFETY-PR 1 – Testfix 1: Checkpoint-Leases und kooperative Test-Gates

Die Runtime-Isolation gilt jetzt auch für die bisher unbedingte `RatingDraftBackgroundLease`. Vor der Konstruktion des UIKit-Backends wird entschieden, ob Plattform-Hintergrundzeit erlaubt ist. Der eigentliche Entwurfs-Flush bleibt derselbe. Der kleine Backend-Vertrag erlaubt Tests für Abschluss, Ablauf und ungültige Kennungen, ohne echte UIApplication-Aufgaben zu erzeugen. Die Kennung wird vor dem Backend-Ende ungültig gemacht; Abschluss und Ablauf können sie nicht doppelt beenden.

Die vorhandenen Snapshot-Builder-Seams von Stats, Timeline und Content sind asynchron aufrufbar. Standardbuilder berechnen unveränderte Snapshots weiterhin innerhalb der bestehenden detached Tasks. Das ersetzt ausschließlich die notwendige blockierende Verzögerung der Testbuilder: `SnapshotBuildTestGate` suspendiert über Continuations, ohne kooperative Worker-Threads zu belegen. Cancellation gibt absichtlich gehaltene alte Builds nicht vorzeitig frei; die vorhandenen Regressionen liefern weiterhin wirklich verspätete Ergebnisse und prüfen deren Ablehnung. Zeitraumanpassung und Timeline-Fallback verwenden denselben Builder und awaiten beide Schritte.

Recovery-Testtransporte haben begrenzte Startbeobachtung und freigebende Cancellation-Handler. Fixture-Cleanup beendet den Reparaturzustand, pausiert anschließend beide Writer und beendet ausstehende Dateiarbeit vor dem Entfernen des isolierten Verzeichnisses. Die Fehlerfristen verändern keine produktiven CloudKit- oder Speicheroperationen. Erwartete Fault-Injection-Logs bleiben sichtbar und sind allein kein Nachweis eines Testfehlers. Eine eindeutige Zuordnung des ursprünglich hängenden Einzeltests ist ohne Xcode-Testresultat nicht möglich; die behobenen unbegrenzten beziehungsweise threadblockierenden Wartepfade und die UIKit-Seiteneffekte sind im Code nachgewiesen.

## TMC-DATASAFETY-PR 1 – Ressourcen-, Aktivierungs- und Reparaturgrenzen

`DataSafetyRuntime` ist die frühe Prozessgrenze für gehostete Tests, UI-Fixtures und Previews. `FilmfreaksAppState` konstruiert dort keine Live-Umgebung; App-/Scene-Delegate und externe Dienste prüfen dieselbe Grenze. Produktive Standardeinstellungen und Dateiwurzeln sind nur für reguläre App-Starts erreichbar. Isolierte Defaults sind kein globales Zurücksetzen produktiver Einstellungen. Test-/Preview-Fabriken injizieren eigene Dateiwurzeln und Suites; die bekannte UI-Fixture behält ihre vorhandene sitzungsgebundene Suite.

Die Movie-Aktivierung läuft synchron über den ID-Beobachter und `activateGroup`. Ein direkter Wechsel kann keine alten Arrays unter einer neuen Gruppenkennung belassen. Movie-Queue-Schlüssel enthalten Gruppe und Film; jedes Pending trägt den ursprünglichen Aktivierungskontext und ein Mutationstoken. Vor späteren Batches werden bereits ersetzte Intentionen verworfen. Ein ACK entfernt nur seine eigene Journalgeneration und publiziert keinen alten Aktivierungserfolg. Rating-Sends erfassen ihre Aktivierung separat vom unveränderten dauerhaften Rating-Payload; alte Abschlüsse aktualisieren nur ihren ursprünglichen dauerhaften Cache. Die bestehende fachliche Rating-Synchronisierung bleibt erhalten.

Cache-/Journalfehler sperren die betroffene Gruppe statt leere Listen als neue Wahrheit zu behandeln. Strikte Journalzugriffe propagieren Fehler; unverstandene Originaldateien bleiben erhalten. Listendifferenzen werden als eine atomare Änderung im bestehenden Journal aufgenommen, bevor Presence-Ledger, Queue und Cache sie übernehmen; ein Fehler nimmt die Arrayänderung zurück. Doppelte oder fremde Filmkennungen werden verworfen. Legacy-Saves ohne Payload benötigen ihren exakt passenden lesbaren Filmcache. Coordinator-Gruppengates verhindern, dass eine fehlgeschlagene Reparatur andere gesunde Gruppen global blockiert. Reconnect, Deep Links und automatische Refreshes respektieren die aktive Reparatur.

Der neue Reparaturpfad ist vom normalen Refresh getrennt. `MovieCacheRecoveryLoading` besitzt ausschließlich vollständigen Read, Validierung und lokalen Checkpoint-Commit. `MovieCacheRecoveryLoader` erfasst Route und Originaltokenbytes; `CloudKitMovieCacheRecoveryReader` liest sämtliche Seiten mit requestlokalen Cursors und führt keine Migration/Cloud-Mutation aus. Moderne private/shared Zonen werden einmal vollständig für Movies und Ratings gelesen. Legacy-Records werden vollständig paginiert und nach Gruppe validiert, einschließlich alter payloadbasierter Zuordnung.

`MovieStore+CacheRecovery` pausiert beide Writer vor der ersten Suspension und wartet auf laufende Requests sowie einen früheren normalen Refresh. Nach jeder Suspension prüft es Request-ID und volle Aktivierung. Bereits vorher vorhandene Intentionen bleiben auch nach einem ACK während des Drains geschützt. Die Vorschau übernimmt keine Daten. Die ausdrückliche Übernahme berechnet lokale Overlays erneut und läuft ohne Suspension zwischen Kontextvalidierung, Dateitransaktion und Token-Commit.

`MovieCacheRecoveryTransaction` ersetzt ausschließlich die beiden vorhandenen Movie-JSON-Dateien. Vorher wird der ursprüngliche Gruppenordner samt Metadaten außerhalb der Gruppe dauerhaft gesichert und die Kopie überprüft. Ein vorbereiteter Marker verlangt Rollback vor jedem weiteren Movie-Read/Write; ein abgeschlossener Marker bedeutet, dass beide neuen Dateien vorliegen. Ein Absturz vor dem anschließenden Token-Commit lässt alte Tokens auf einem vollständigen neuen Cache zurück, wodurch Änderungen erneut eingelesen werden können. Ein unvollständiger Rollback bleibt gesperrt und wiederholbar; Journale, Entwürfe und Mitglieder werden dabei nicht zurückgeschrieben. Bestehende Dateiformate und Pfade bleiben erhalten.

Eine vollständige leere Cloud-Antwort ist weiterhin fachlich gültig. Der Reparaturpfad lädt lokale Altbestände nicht automatisch hoch und entfernt keine vermeintlichen Testdaten. Er garantiert keine Wiederherstellung serverseitig nicht mehr vorhandener Datensätze. Automatisierte Tests verwenden ausschließlich synthetische, isolierte Daten. Hier sind weder Swift noch Xcode verfügbar; lokale Build-/Unit-/UI-/Geräteabnahme bleibt erforderlich, getrennt von ausgeführten statischen und Installerprüfungen.

## TMC-CLUB-PR 1/6 – Einbettung, Besitz und Aktivierungsgrenzen

Dieser Abschnitt ersetzt für den aktuellen Stand die historischen Aussagen zum Listenbesitz im Root und zum ansichtseigenen GoalsStore. Die sichtbare Sheet-Navigation bleibt erhalten; eine Club-Startseite oder vier neue Hauptbereiche werden erst in folgenden PRs eingeführt.

| Besitzer | Verantwortung |
|---|---|
| `ContentView` | Ein bisheriger Root-Stack, zentrale App-Präsentationen/Toolbar, Quickstart, Onboarding-Koordination, Push und bestehender App-Refresh. |
| `MovieLibraryView` | Ein Listenmodell, lokale Listenmodi, getrennte Such-/Sortierzustände, Personen-/persönlicher Filter, Ansichtsart; einbettbar ohne eigenen Stack/Router. |
| `MovieLibraryAction` | Typisierte Host-Aktionen für Suche, Mitglieder, Gruppen und bestehende Ratingrequests. |
| `ClubContextHeaderView` | Gemeinsame Kontextzeile unabhängig von Filmsteuerung; eine Activity-Projektion je Aktivierungs-ID, unverändertes `ContentContextBar`-Layout. |
| `ContentHeaderView` / `ContentMainAreaView` | Weiterhin genau eine Implementierung der Filmsteuerung und der Liste/des Grids, auch für bestehende isolierte UI-Fixtures. |
| `StatsView`, `TimelineView`, `GoalsView`, `MovieNightPlanningView`, `GroupActivityListView` | Inhalt, Titel und Feature-Toolbars im fremden Navigationskontext. |
| Entsprechende `*SheetView` | Dünne bestehende Modal-Einstiege: genau ein Stack und eine Schließen-Aktion; keine eigene Datenhaltung oder zusätzliche Refreshs. |
| `FilmfreaksLiveAppEnvironment.goalsStore` | App-weite Zieleinstanz, injiziert statt pro GoalsView erzeugt. |

Der Planungseinstieg ist `MovieNightPlanningView(initialSection: .calendar/.roulette)`; der Sheet-Wrapper bietet dieselbe explizite Auswahl. Kalenderdetails, Zu-/Absagen, Bearbeitung und Roulette verwenden dieselben bisherigen Unteransichten. Untergeordnete Modal-Flows dürfen weiterhin ihren eigenen Modal-Stack und ihre Abschlussaktionen besitzen. Titel und Toolbar-Aktionen werden nicht im Wrapper dupliziert. Suche bleibt für PR 2 unverändert.

`MovieRatingWriteContext` ist eine rein gelesene vorhandene Grenze: `groupId` **und** `activationID` gehören zu Snapshotinputs und Übernahme. Eine reaktivierte Gruppe A ist nach A→B→A eine neue Aktivierung. Statistik und Timeline zeigen nur Ergebnisse, deren angewendeter Kontext dem aktuell gelesenen MovieStore-Kontext entspricht. Das verhindert den Renderzeitraum vor dem nächsten onChange-/task-Callback. Buildgeneration/Abbruch und Live-Kontextprüfung verhindern verspätete Ergebnisübernahme. Zeitraumeinstellungen werden nicht durch einen Gruppenwechsel zurückgesetzt; gruppenspezifische Statistik-Orts-, Personen- und Drilldownauswahl wird verworfen. Mitglieder einer noch nicht umgeschalteten UserStore-Gruppe werden nicht für eine neue Statistik verwendet.

`StatsPersonDetailsModel` trennt die asynchrone Personenanfrage von der View. Anfrage-ID, Personen-ID und ursprünglicher Aktivierungskontext müssen beim Erfolg und Fehler weiter passen. Ein Clear oder neuer Request entwertet frühere Abschlüsse. Die Timeline navigiert über `TimelineMovieDestination` mit UUID/Gruppe/Aktivierung statt Arrayposition. Das Ziel liest und schreibt nur den weiter existierenden Film derselben Aktivierung.

GoalsStore-Aktivierung lädt beide bestehenden lokalen Speicherbereiche und erneuert eine sitzungsinterne Aktivierungsrevision. Der Live-Kontextprovider prüft zusätzlich die reale MovieStore-Aktivierung, auch bevor ein SwiftUI-Observer den GoalsStore umschaltet. Identische gleichzeitige Refresh-Aufrufe warten auf denselben Task; nach einem Wechsel kann ein neuer Task unabhängig starten. Jeder Abschluss prüft die erfasste Aktivierung und Revision. Separate Jahres-/Custom-Revisionen schützen neuere lokale Änderungen vor früher gestarteten Fetches. Jeder Save erfasst seinen Payload und ursprüngliche Gruppe vor dem Taskstart; weder ein späterer Abschluss noch ein alter Editor verwendet den dann sichtbaren neuen Kontext. Eine rein sitzungsinterne Write-Tail pro bestehendem Cloud-Record erhält die Reihenfolge akzeptierter Saves auch über Reaktivierungen; andere Gruppen bleiben unabhängig. Ein Refresh merkt sich zusätzlich den ausstehenden Schreibstand zu Beginn und prüft ihn bei Übernahme, damit ein bereits bestätigter früherer Write nicht nachträglich durch eine vor dessen Abschluss gelesene Baseline zurückgesetzt wird. Speicherformate und Migrationsbesitz bleiben unverändert. Es entsteht kein Retryjournal; bestehende Grenzen bei Offline-Sync und konkurrierenden Custom-Goal-Payloads bleiben bestehen.

`GoalsMetadataEnrichment` übernimmt asynchron geladene Matchingfelder nur für den ursprünglichen Aktivierungskontext und weiterhin passende Film-ID/TMDb-ID/Filmgruppe. Die Übernahme nutzt den neuesten Film, prüft jedes angefragte Metadatenfeld gegen den Ausgangswert und bewahrt neuere Änderungen. Bewertungen, Sehdatum und andere persönliche Felder werden nicht aus einem älteren Film-Snapshot zurückgeschrieben. Verschwundene Filme werden übersprungen. Genre- und Popularitäts-Caches bleiben neutrale Metadaten; keine neue Persistenzform.

Die neuen kontrolliert verzögerten Tests sind ohne Live-CloudKit/TMDb aufgebaut. Die vorhandene DEBUG-Rating-Fixture erzeugt weiterhin keine `FilmfreaksLiveAppEnvironment`. Neue Quellen liegen ausschließlich unter bereits synchronisierten App-/Testgruppen; Projektdatei, Deployment Target, Concurrency, Rating- und Draftverträge sind unverändert. In dieser Umgebung sind kein Swift-Compiler und kein Xcode vorhanden. Deshalb ersetzen statische Prüfungen keine lokale Debug-/Release-Kompilierung oder Unit-/UI-Abnahme; die konkrete Prüfliste liegt im Änderungspaket.

## Scope and Ground Rules

- Analysis target: uploaded iOS project root with `filmfreaks.xcodeproj`, app sources under `filmfreaks`, tests under `filmfreaksTests` and `filmfreaksUITests`.
- Priorities used: Sync, Storage, Model first; Entry Points and Navigation second; large Views and Services third; conventions and workflows fourth.
- No SwiftData, CoreData or `@Model` usage was found.
- Any item marked **UNKNOWN** is not asserted as fact and is collected in Open Questions.

## UX-PR-5-Buildfix 1 – Accessibility-Injektion

Die nativen Environment-Werte `accessibilityReduceMotion` und `accessibilityReduceTransparency` besitzen keinen öffentlichen Setter. Der anfängliche UX-PR-5-Stand versuchte, sie in der DEBUG-Fixture und im Hero-Hostingtest mit `.environment` zu setzen; das führte zum gemeldeten WritableKeyPath-Buildfehler.

`MovieDetailAccessibility` ist jetzt ein gemeinsamer DynamicProperty-Wrapper: Er liest die beiden nativen Werte und verwendet sie unverändert, solange kein eigener optionaler `movieDetailAccessibilityOverride` gesetzt ist. Dieser schreibbare Environment-Key trägt ausschließlich die beiden Bool-Werte in einem Sendable-Präsentationswert. Fixture und Hostingtest setzen nur diesen Key. Die sieben betroffenen Detail-/Rezensionsansichten lesen über den Wrapper, damit die isolierten Reduce-Motion-/Transparency-Testflags tatsächlich greifen. Live-Aufrufer erhalten weiterhin automatisch die aktuellen Systemeinstellungen; es werden keine Systempräferenzen geschrieben.

Der Fix verändert keine Inhalts-, Speicher-, Sync-, Entwurfs-, Navigations- oder Projektverträge. Alle ungültigen nativen Environment-Schreibzugriffe wurden in App und Tests entfernt. Prüfung hier ausschließlich statisch und über das Änderungspaket/den Installer; Swift/Xcode sind nicht vorhanden. Lokal Debug/Release und beide Testtargets einschließlich Hero-Hosting- und Detail-UI-Tests erneut ausführen.

## Adaptive movie details – TMC-UX-PR 5 (aktueller Detail-Darstellungsvertrag)

| Komponente | Verantwortung |
|---|---|
| `MovieDetailView+Content` / `SearchResultDetailView+Content` | Priorisierte Detailinhalte bei unverändertem Navigation-/Sheet-/Schreibbesitz der bestehenden Views. |
| `MovieMetadataHeroHeaderView` / `MovieMetadataHeroLayout` / `MovieMetadataHeroImages` | Natürliche Hero-Höhe, vollständiger Titel, korrektes Poster, stabile Bildlade-/Fallbackzustände und gut lesbarer Hintergrund. |
| `MovieMetadataHeroPresentation` | Reine Titel-/Metadaten-/Quellenpräsentation, keine künstliche Nullwertung bei fehlenden Daten. |
| `MovieDetailContentLayout` | Lesbare maximale Inhaltsbreite und adaptive Spalten nach verfügbarem Platz/Dynamic Type; leere Spalten verbrauchen keinen Raum. |
| `MovieDetailRatingAccessView` | Kompakte eigene/Gruppenaktionen und ausschließlich projizierter lokaler Entwurfsstatus. |
| `MovieDetailDisclosureSection` | Native, standardmäßig geschlossene reine UI-Expansion mit Reduce-Motion-Berücksichtigung. |
| `MovieMetadataCoreInfoSectionView` / `MovieMetadataCastSectionView` / `MovieMetadataKeywordsDisclosureView` | Gemeinsame kurze Kerninfos und separate vertiefende Abschnitte einschließlich vollständiger Personenaktionen. |
| `MovieMetadataAdditionalFactsPresentation` / `MovieMetadataAdditionalFactsSectionView` | Nicht doppelte Zusatzfakten: vorhandene reichere Werte behalten, fehlende Original-/Releaseangaben ergänzen; sichtbare Laufzeit nicht wiederholen. |
| `MovieMetadataTrailerView` | Eigener erkennbarer Trailerbereich; Artwork und erreichbare Wiedergabe-/Link-Aktionen sind getrennt. |
| `MovieDetailPresentationOverrides` | Optionale lokale Präsentationsabhängigkeiten für isolierte Tests/Previews; standardmäßig nil und bestehende Live-Ziele. |

Der gemeinsame Hero besitzt keinen festen Höhenrahmen und keine Titel-Zeilenbegrenzung. Sein Layout schlägt dem Text die tatsächlich verfügbare Breite und unbegrenzte natürliche Höhe vor. Bei knapper Breite oder Accessibility-Schrift stehen Poster und Text untereinander. Posterbreite und Höhe bleiben 2:3; dekorativer Backdrop oder Posterfallback liegen ausschließlich hinter dem Inhalt. Lade-/Fehlerbilder beeinflussen keine Aktionsgeometrie. Weiße Beschriftungen liegen über einer ausreichend dunklen Bildunterlage; „Transparenz reduzieren“ verwendet opakes Schwarz. Titel, Jahr und die getrennt benannten TMDb-/Gruppenwerte erscheinen nicht noch einmal unmittelbar darunter in einer großen Titelkarte. Beide Hero-Wrapper behalten ihre Schnittstellen und verwenden dieselbe Implementierung.

`MovieDetailReadableContent` begrenzt und zentriert den Inhalt auf maximal 1040 Punkte, übernimmt typografische Einstellungen und einheitliche Dichteabstände. `MovieDetailAdaptiveColumns` misst reale Vorschlagsbreiten, verwendet zwei Spalten erst ab ausreichendem Platz und fällt bei Accessibility-Schrift oder einem leeren Bereich auf volle einspaltige Breite zurück. Es gibt keine Gerätenamen-Heuristik und kein neues iPad-Navigationssystem. Die Lese-/Quellreihenfolge bleibt Hauptinformationen vor Zusatzinformationen.

Sammlung: Hero, kompakte eigene und Gruppen-Bewertungsaktionen, Tagline, kompakte Handlung, Streaming/persönliche Angaben sowie Kerninfos/Trailer, zusätzliche Fakten, Besetzung, Keywords, anschließend Filmreihen/Empfehlungen. Die frühere große Bewertungskarte am Ende wird nicht mehr verwendet. `rating.editor.open` und `rating.group.open` bleiben erhalten. Beide Requests führen unverändert über Film-ID und ursprünglichen Aktivierungskontext zur bestehenden Session; kein zweiter Editor entsteht. Die bestehende lesende Entwurfsprojektion zeigt Draft/Fehler am Kopf und wird weiter bei Kontextänderung/Sheetende aktualisiert. Backlog bleibt gesperrt, ein entfernter Film nicht verfügbar. Der Aufbau verändert weder PR-3-Annahme noch Submitrevision, Feedback oder Checkpoints.

Suche: Derselbe Hero mit anschließendem Mitgliedschafts-/Hinzufügenbereich, Tagline, Handlung/Streaming und Kerninfos/Trailer, dann dieselben vertiefenden Abschnitte und Entdeckungsbereiche. `isInWatched`/`isInBacklog`, bestehende Konvertierung und Add-Callbacks bleiben maßgeblich. Nicht hinzugefügte Suchergebnisse bekommen keinen schreibenden Ratingzugang. Originaltitel/-sprache und Veröffentlichungsinformationen werden in der gemeinsamen Faktenprojektion behalten; die Daten werden nicht aufgrund des Wegfalls der Titelkarte verworfen. Cast ist jetzt vollständig verfügbar statt auf zwölf Einträge begrenzt, bleibt aber hinter der nativen Besetzungs-Disclosure und einem Lazy-Grid. Regie ist bei vorhandener Personen-ID ebenfalls direkt erreichbar.

Aufklappen/Handlungsanzeige halten nur lokalen `@State`; sie rufen keinen Movie-/Rating-/Draftschreiber auf und lesen keine Entwurfsdateien. Filmbearbeitung, Metadatenanreicherung, „Als gesehen markieren“ und bestehende Lifecycle-Aktionen bleiben unverändert. Insbesondere bleibt das schon zuvor vorhandene automatische Sehdatum eines gesehenen Films ohne Datum beim Öffnen bestehen; dieser UI-Umbau führt keinen weiteren Öffnungs-Schreibpfad ein. Persönliche Angaben verwenden die bestehenden Bindings/Handler. Streaming-Land ist auch mit geladenen Anbietern erreichbar; Anbieter, externe Links und Länderwahl bleiben erhalten.

Handlungsanimationen und Disclosure-Transaktionen berücksichtigen Reduce Motion. Der Rezensionen-Reader behält seinen Navigationsstack, vollständigen Text und Rückweg; bei reduzierter Bewegung werden Zoomtransition und zugehörige Quelle nicht angebracht. Bei reduzierter Transparenz ersetzen opake Systemhintergründe die Materialflächen im Reader und Auszug. Detailkarten selbst verwenden opake adaptive Systemflächen; Aktionen liegen nicht in zusätzlichen dekorativen Glasebenen.

Die vorhandenen Detailinitialisierer nehmen optional einen Metadatenkoordinator entgegen; Live-Aufrufer erzeugen weiter denselben Standardkoordinator. Die isolierte DEBUG-Detail-Fixture injiziert lokale Repository-Abhängigkeiten, nil-Bilder sowie optionale Personen-/Trailer-Präsentationen und behandelt externe Links lokal. Ihre eigenen Defaults verhindern globale Länder-/Darstellungsänderungen. Ein inhaltlicher Checkpoint vergleicht Movie-, Rating- und bereits bekannte Entwurfswerte direkt, ohne zusätzlichen Editor oder Entwurfsdatei-Lesezugriff. Tests ergänzen echte View-Hostingmessungen, reine Fakten-/Hero-Präsentation und Interaktionen beider realer Detailansichten. Screenshots werden erst bei lokalen UI-Testläufen als Xcode-Testanhänge erstellt; hier erfolgte keine visuelle Simulatorabnahme.

Die folgenden UX-PR-1-bis-4- sowie Ratingverträge gelten weiter. Projekt, Deployment, Concurrency, gespeicherte DisplaySettings und produktive Persistenz-/Sync-/Entwurfspfade bleiben unverändert; neue Dateien verwenden bestehende synchronisierte Gruppen. Swift und Xcode sind in dieser Umgebung nicht vorhanden, daher keine Builds oder Swift-/UI-Testläufe. Konkrete lokale Build-/Test-/Warnungs- und visuelle Geräte-/Fensterabnahme ist in der Lieferung dokumentiert.

## Compact movie lists – TMC-UX-PR 4 (weiterhin gültiger Steuerungs-/Sortier-/Anzeigenvertrag)

| Komponente | Verantwortung |
|---|---|
| `ContentHeaderView` / `ContentContextBar` | Immer erreichbarer lokaler/Gruppenkontext, adaptive Auswahlaktionen, Listenwechsel und Ergebniszahl. |
| `ContentControlsBarView` / `ContentActiveFilterChips` | Native Filter-/Sortiersektionen, separater Ansichtsumschalter, einzeln entfernbare aktive Einschränkungen. |
| `ContentListCountPresentation` | Ungefilterte Gesamtzahl, eingeschränktes Ergebnis mit Nenner, neutraler Lade-/Nichtverfügbarkeitszustand. |
| `ContentView+Sorting` | Binding auf zwei unabhängige State-Werte für Gesehen und Backlog. |
| `ContentMovieSortRules` / `MovieSortOption.options(for:)` | Eine reine, modeabhängige Sortierdefinition mit optionalen Werten, numerischen Jahren und deterministischen Gleichständen. |
| `ContentMovieItemsInputSignature` / `ContentMovieItemsQuerySignature` | Vollständige Recheninvalidierung einschließlich addedAt/beider Sortierungen sowie leichter angewendeter Aktualitätsgate für Kopfzahlen. |
| `ContentRatingValuePresentation` / `ContentRatingValueView` | Gemeinsamer optionaler Zahlenwert mit tatsächlicher Quelle und adaptiver nativer Badge-Anzeige. |
| `ContentPosterGridCellView` / `ContentPosterGridMovieLink` | 2:3-Poster, getrennt darunter Titel/Jahr/Status/Zahl und vollständige zugängliche Navigation/Aktionen. |

`watchedSort` startet mit `.dateNewest`, `backlogSort` mit `.addedNewest`. Ein Listenwechsel ersetzt keinen der Werte; der aktive Binding wählt nur den passenden Zustand. Es gibt keine Migration von DisplaySettings oder `ContentView_ViewStyle`: „Cover-Grid“, „Details“ und „Liste (kompakt)“ bleiben unverändert. Die Sortierwahl ist weiterhin lokaler View-State, keine Movie- oder CloudKit-Eigenschaft.

Backlog-Hinzugefügt-Sortierung verwendet ausschließlich den optionalen gespeicherten `Movie.addedAt`-Wert. `nil` bleibt `nil`; weder Erscheinungsjahr noch Refreshzeitpunkt erzeugen Ersatzdaten. Beide Datumsrichtungen und beide Jahrrichtungen ordnen fehlende Werte ans Ende. Erscheinungsjahre werden aus getrimmten positiven Ganzzahlen gelesen; ungültiger Text bleibt fehlend. Jede Sortierung löst gleiche Primärwerte über Titel aufsteigend und UUID auf. Auch numerisch fehlende Ratings werden am Ende eingeordnet. Die konfigurierte Ratingquelle für die Sortierung bleibt der bisherige Gruppenwert mit optionalem TMDb-Fallback.

`movieItemsInputs` ist der zentrale Input-Snapshot im Content-View. Beide Sortierungen laufen durch Model, InputSignature und Builder; Lifecycle beobachtet beide State-Werte. Die Signatur berücksichtigt `addedAt`. Der Builder bleibt detached, die bestehende Taskabbruch-/Generationsprüfung verhindert alte angewendete Ergebnisse. Der QueryGate enthält ohne erneuten Movie-Scan Suchtexte, Personenfilter, beide Sortierungen, Ratingeinstellungen, persönlichen Kontext/Filter und Quellanzahlen. Die Kopfzahl wird erst für einen passenden angewendeten Query und ohne laufenden Build gezeigt. Persönliche Kennzeichnungen bleiben zusätzlich durch die UX-PR-3-Kontextprüfung geschützt.

Im Kopf bleiben Mitglieder-/Gruppenaktionen auch ohne benannte Gruppe verfügbar. Zwei sichtbare Namenszeilen begrenzen den Platzbedarf; vollständige Labels bleiben zugänglich. Flexible Zeilen/Spalten ersetzen überfüllte feste Steuerchips. Syncbehauptungen kommen weiterhin aus `ContentSyncStatusPresentation` und den bestehenden kombinierten Store-Zuständen. Zusätzliche ausstehende Anzahl und volle Fehlerdetails bleiben auch dann sichtbar, wenn die Hauptzeile Offline/Synchronisieren anzeigt. Fehler werden nicht durch Layoutverdichtung oder ein neues Disclosure versteckt.

Die Wertepräsentation berechnet keine neue Skala: Kriterienmodus verwendet `Movie.averageRating`; Fazitmodus verwendet zuerst `Movie.averageFazit`, andernfalls den Film-Kriterienwert mit ausdrücklicher Fallbackquelle. Erst ohne passenden Gruppenwert und bei aktivem TMDb-Fallback erscheint TMDb. `showRatings == false` blendet alle Zahlen und Quellen aus. Keine Zahl wird aus dem persönlichen Beitragsstatus abgeleitet. Eine reine Rezension kann „Von mir bewertet“ zeigen, ohne numerischen Gruppenwert. Badge-Stil, Farben und sonstige DisplaySettings bleiben unverändert. Bei knapper Breite wechselt Zahl/Quelle auf eine vertikale Anordnung.

Das Grid verwendet adaptive Mindestbreiten und Abstände aus den bestehenden Dichtemetriken, bei Accessibility-Schriften eine ausreichende Mindestbreite. Das Poster selbst hat unabhängig von der Zahl der Spalten Verhältnis 2:3; Bildinhalt wird zugeschnitten. Titel, Jahr, persönlicher Status und Zahl/Quelle liegen darunter, ohne überlagerte Bedienelemente. Die vollständige Accessibility-Beschriftung nennt Titel/Jahr/Status/Quelle. Kontextmenü und eigene Accessibility-Aktion öffnen denselben oberhalb der Zellen präsentierten RatingHost. Karten-/Listenaktionen bleiben Geschwister der NavigationLinks, bei Accessibility-Größen untereinander. Bestätigungen erfassen Film-IDs und entfernen nach Filterung/Neusortierung ausschließlich diese IDs.

Tests erweitern die reine Sortier-/Quellen-/Zähllogik und die vorhandene isolierte UI-Fixture. Ein ausdrücklicher `-rating-ui-compact-lists`-Start verwendet produktiven Header und MainArea mit isolierten Stores, separaten Defaults und ohne echte Cloud-/TMDb-Anfragen. Kontrollierte schmale Breite und große Schrift prüfen Bedienbarkeit und Aktionsabgrenzung. Frühere Entwurfs-, persönlicher-Filter- und Rating-Tests bleiben verfügbar; Menüzugriffe wurden konsistent angepasst. Die folgenden UX-PR-1-bis-3- und Ratingverträge gelten weiterhin. Kein Projekt-/Deployment-/Concurrency-/Persistenz-/Syncformat geändert. In dieser Linux-Umgebung fehlen Swift/Xcode; keine Builds oder Swift-/UI-Tests ausgeführt. Lokale Xcode-Abnahme und tatsächlich ausgeführte Prüfungen stehen in der Lieferung.

## Personal contribution projection – TMC-UX-PR 3 (weiterhin gültiger Beitrags-/Filtervertrag)

| Komponente | Verantwortung |
|---|---|
| `OwnMovieRatingResolver.resolution` | Gemeinsame reine Reviewer-Zuordnung mit Ergebnissen Rating/fehlend/mehrdeutig/nicht verfügbar; bestehende Aufrufer behalten `rating`-Wrapper. |
| `ContentPersonalRatingContext` | Vollständiger aktueller Gruppen-/Profil-/Mitglieder-/Aktivierungssnapshot, Validierung über `RatingDraftContextResolver`, optionale bereits bekannte Baseline-IDs. |
| `ContentOwnRatingStatus` / `ContentPersonalRatingFilter` | Reine Statuswerte und Filterwahl „Alle“/„Meine Bewertung fehlt“; keine Persistenz- oder Synczustände. |
| `ContentMovieFilterRules` | Eine Personenregel für View-Kompatibilitätshelfer und SnapshotBuilder; persönlicher Filter nur für Gesehen, UND-Verknüpfung mit Suche/Person. |
| `ContentMovieItemsInputSignature` | Relevant vollständige Profil-, Mitglieder-, Aktivierungs- und Movie-/Rating-Werte; enthält Rating-ID und Kommentar. |
| `ContentMovieItemsModel` / Builder | Detached Snapshot mit Abbruch/Generation und angewendetem Kontextgate; gemeinsame Leerzustände und projizierte persönliche Statuswerte. |
| `ContentView+PersonalRatings` | Aktueller Kontext, aktueller Anzeigename des Personenfilters und Lesegates vor Lifecycle-Aktualisierung. |
| `ContentOwnRatingStatusView` / `ContentActiveFilterChips` / `ContentMovieItemsEmptyView` | Einheitliche textlich zugängliche Darstellung und gezielte Rücksetzaktionen in allen Stilen. |

Vorhandensein wird ausschließlich aus ausdrücklich gespeicherten, zuordenbaren `Rating`-Beiträgen im projizierten MovieStore bestimmt. Ein leerer Legacy-Beitrag, reine Rezension oder ein reines Fazit zählen unabhängig von Durchschnitt/Kriterien. Ein noch nicht abgegebener Entwurf verändert den Status nicht; auch die Bearbeitung eines schon gespeicherten Beitrags bleibt abgegeben. Upserts und Deletes ändern nach der bestehenden lokalen PR-3-Annahme unmittelbar die MovieStore-Projektion. Die Liste interpretiert keine eigenen Sync-Journale. Lokaler Fehler ändert den bisherigen Status nicht, pending Sync ist lokal angenommen.

Der persönliche Kontext verlangt dieselbe gültige Gruppe/Aktivierung und Mitgliedsauswahl wie der Editor. Ohne gültige aktuelle Auswahl ist Status nicht verfügbar; bei aktivem persönlichem Filter hat „Mitglied auswählen“ Vorrang vor einer vermeintlich vollständig fehlenden Sammlung. Stabile Reviewer-ID gewinnt vor Legacy-Auflösung. Bekannte Baseline-Rating-IDs können ohne Dateizugriff als Kontextwerte übergeben werden; die reguläre Liste liest keine Entwurfsdateien. Namensfallback ist nur mit tatsächlichen, eindeutigen Mitgliedern und genau einem passenden nil-ID-Beitrag zulässig. Bekannte fremde IDs bleiben fremd. Unbekannte frühere Namen werden nicht geraten. Mehrdeutigkeit ist ein neutraler eigener Status und wird nicht als sicher fehlend klassifiziert. Die leere persönliche Ansicht erläutert dieses Verhalten; die ungefilterte Liste zeigt „Eigene Zuordnung unklar“.

Der Filter ist UI-State im bestehenden Content-View, kein Rating-Feld. In Gesehen gilt er zusätzlich zu Freitextsuche und Personenfilter als UND. Backlog ignoriert ihn und behält „Vorgeschlagen von“; die Wahl bleibt beim Hin-/Zurückwechsel erhalten. Mitgliedswechsel in derselben Gruppe behält die Wahl und projiziert neu. Jede neue `MovieRatingWriteContext`-Aktivierung setzt sie auf „Alle“ zurück. Suchtext, Person und persönlicher Filter sind sichtbar und jeweils separat löschbar. Personenfilter-Namen werden anhand der aktuellen ID aktualisiert, ohne die explizite Einschränkung zu entfernen.

Inputs, Signatur und Builder erhalten den gesamten persönlichen Kontext einschließlich Gruppenaktivierung. Die Signatur berücksichtigt zusätzlich Rating-ID und Kommentar sowie Namen/IDs/Mitglieder. Ein Profilwechsel ohne veränderte Movies löst deshalb genauso eine neue Berechnung aus wie lokale Rating-Annahme oder Löschung. Alle Ergebnisberechnungen bleiben außerhalb des Renderpfads. Taskabbruch plus Buildgeneration verhindern die Anwendung alter Ergebnisse. Der Modell-Lesegate prüft den **angewendeten** Kontext und Filter, nicht nur den zuletzt angeforderten. Content blendet alte persönliche Zeilen/Labels bereits vor dem onChange-Callback aus; während des Wechsels erscheint ein gemeinsamer Ladezustand. Ein langsamer Snapshot aus altem Profil oder alter Gruppenaktivierung kann den aktuellen nicht ersetzen.

Content erfasst geänderte Movie-Arrays nach ihrer Veröffentlichung über onChange. `updateMovieItemsModel` ist der einzige Input-Updatepfad, damit kein alternativer Aufrufer auf `.unavailable`/`.all` zurückfällt. Nur die entfernte Berechnung liegt im Modell; die separate bestehende Activity-Refreshkoordination bleibt bestehen. `ContentView+Filtering` delegiert Personenregeln an `ContentMovieFilterRules`, anstatt eine zweite „von mir“-Definition zu behalten.

Jedes `ContentMovieItem` trägt die fertige Statusprojektion. Karten, kompakte Liste und Grid verwenden dieselbe Beschriftung getrennt vom Gruppenwert; ohne persönlichen Kontext wird keine falsche Kennzeichnung gezeigt. Gemeinsame Leerzustände gelten für alle Stile. Der zentrale `ContentRoute.movieRating`-Host wird weiterhin oberhalb der Zeilen/Zellen präsentiert. Eine erfolgreiche Abgabe im persönlichen Filter entfernt nur die Ergebniszeile. Editor, Speichertask, revisionsgeprüfte Bereinigung und sichtbares Feedback bleiben bestehen; kein automatisches Weiterschalten.

Tests ergänzen reine Status-/Filterfälle, Profile-/Namens-/Mitglieder-/Aktivierungswechsel ohne Movieänderung und künstlich angehaltene alte Snapshot-Builds. Integration verwendet den echten PR-3-Store und gemeinsamen Flow für Offline-Abgabe/Löschung, lokale Fehler und Entwurfstrennung. Die DEBUG-UI-Fixture verwendet die produktiven Modell-/Filter-/Anzeige-Komponenten mit isolierten Stores, ohne echte Cloud-/TMDb-Zugriffe. Bestehende Berechnungs-, RatingDraft-, RatingSync- und UI-Tests bleiben erhalten. Keine Änderung an `.xcodeproj`, Deployment, Concurrency, Ratingformaten oder produktiven Sync-/Entwurfsschreibpfaden. Swift/Xcode fehlen hier; keine Builds oder Swift-Tests ausgeführt. Konkrete lokale Prüfung in `LOCAL_CHECKLIST.md`, tatsächlich ausgeführte Prüfungen in `VALIDATION.md` der Lieferung.

## Compact rating editor – TMC-UX-PR 2 (aktueller Darstellungs-/Auswahlvertrag)

| Komponente | Verantwortung |
|---|---|
| `MovieRatingsSheetView` | Ein Navigationsstack mit eigenem/Gruppenbereich gemäß Request-Einstieg und unverändert vollständiger Rezensionsnavigation. |
| `MovieRatingCompactHeaderView` | Kleines Poster, Titel und Jahr statt wiederholtem großem Filmkopf. |
| `MovieDetailRatingInputSection` | Fazit vor Kommentar vor optional aufgeklappten Kriterien; ausschließlich bestehende Inhaltsbindings. |
| `MovieRatingCriteriaSectionView` | Sieben Kriterien und „X von 7 bewertet“, separat in injizierten UserDefaults gemerkte Darstellung. |
| `MovieRatingMemberSelectionView` | Natives Menü und sichtbarer Checkpoint-/Fehlerzustand; schreibt selbst keine UserStore-Auswahl. |
| `MovieRatingFlowSession+MemberSelection` | Expliziter Profilwechsel: vorheriger Flush, erneute Kontext-/Revisions-/Mitgliedsprüfung, danach bestehende UserStore-Auswahl und Editoraktivierung. |
| `MovieRatingSaveBar` | Root-/Bereichsabhängiger Keyboard-Safe-Area-Speicherbereich mit bestehenden Editorzulässigkeiten und sichtbarem Ergebnis. |
| `MovieRatingReviewDestinationView` | Vollständiger Reader im selben Stack; ohne Speicherleiste und ohne Entwurfsstatus über dem Reader. |

Die Rating-Flow-Session bleibt alleinige Besitzerin genau eines `RatingDraftEditor`. Request, Store-ID-Auflösung, `beginSubmission`, PR-3-`upsertRating` und revisionsgeprüfter `completeSubmission` sind unverändert maßgeblich. Der UI-Umbau erzeugt keinen alternativen Speicherpfad und keine andere Berechnung. Das Formular hat keinen eigenen Inhalts-Snapshot. Eingeklappte Kriterien werden aus dem Editorinhalt gelesen; Änderungen an Fazit/Kommentar setzen sie nicht neu auf und entfernen sie nicht aus dem Submit-Payload.

`MovieRatingCriteriaExpanded` ist ein Bool in lokalem UserDefaults, standardmäßig false. Nur die Disclosure-Bindung schreibt diese Präferenz. Sie gehört weder zum `RatingDraft`, Rating-Journal noch zu CloudKit und ruft keine Edit-/Submit-Methoden auf. `uiDefaults` wird über Host und optionalen Detailinitializer injiziert; die UI-Fixture nutzt ihre bestehende getrennte Defaults-Suite. Alle Kriterien bleiben 0 bis 3 (0 fehlt); Fazit-UI-0 bleibt `nil`, vergeben 1 bis 10.

Die Speicherleiste wird am Root-Inhalt über `safeAreaInset(edge: .bottom)` angebracht. Bei „Gruppe“ oder einem aktiven Readerpfad wird sie nicht gerendert. Der Scrollbereich respektiert den verkleinerten Tastatur-/Leistenbereich und nutzt interaktives Tastaturschließen. Es gibt kein `ignoresSafeArea(.keyboard)`. Präsentation erfolgt direkt in `.large`, der Inhalt ist auf 660 Punkte begrenzt und zentriert. Rückmeldungstexte der Leiste sind auf drei Zeilen begrenzt; Accessibility behält den vollständigen Text, der Entwurfsstatus zeigt vollständige Editorfehler. Das ersetzt den alten Button am langen Formularende.

Die Leiste prüft weiterhin `canSubmit`/`isSaving` und Kontextgültigkeit. Das Formular prüft `canEdit` und wird **nicht** allein wegen `isSaving` deaktiviert. Damit können während eines suspendierten Speicherabschlusses neue Entwurfsrevisionen entstehen. Der vorhandene Abschluss entfernt nur die erfasste Revision; eine neuere Fassung bleibt bearbeitbarer Entwurf ohne altes Erfolgsfeedback. Nach angenommener Abgabe bleibt das Sheet offen und zeigt `.saved` beziehungsweise `.savedPendingSync`. Entwurfs-Verwerfen/Konfliktaktionen werden während der Abgabe gezielt gesperrt, nicht das gesamte Formular.

Ein vom Profilmenü ausgelöster Wechsel hat eine zusätzliche UI-Transaktionsgrenze. `selectMember` prüft aktuelle Gruppe/Aktivierung und Ziel-ID, erfasst bisherigen Auswahl-/Editorkontext und setzt `isSelectingMember`. Es wartet auf den bestehenden Lebenszyklus-Checkpoint, bevor es `UserStore.selectedUser` verändert. `draftRevision` ist ein neuer rein lesender Editorzugriff: Wenn während des Flushs noch eine Eingabe ankommt, wird auch diese Revision vor Auswahländerung gesichert. Nach Suspension werden ursprünglicher Kontext und Mitgliedsbestand erneut geprüft. Ein fehlgeschlagener Flush lässt alte Auswahl, alten Kontext und Inhalt bestehen; Fehler bleiben sichtbar und erneut versuchbar. Ein entfernter Zielnutzer oder ein zwischenzeitlich fremder Profilwechsel wird nicht überschrieben. Eine neue Gruppenaktivierung invalidiert weiterhin den alten Ablauf. Der gültige neue Nutzer wird nach dem Flush aus dem aktuellen Mitgliederbestand aufgelöst; danach übernimmt die vorhandene Aktivierung dessen Entwurf. Ohne Anfangsauswahl funktioniert derselbe Pfad.

Nur während dieses ausdrücklich angeforderten Profilcheckpoints sind Eingabe, Save und Schließen kurz gesperrt. Der bisherige Host behandelt externe Profil-/Gruppenänderungen weiter mit seinen Lebenszyklusgarantien. Es wurden keine JSON-/CloudKit-Formate, Rating-Skalen, Berechnungsregeln, Deployment-/Concurrency-Einstellungen oder Xcode-Dateien geändert. Die folgenden UX-PR-1- und Rating-PR-Verträge gelten weiterhin; frühere Angaben zum linearen Formular und zum Gruppen-Scrollziel sind durch die zwei Bereiche ersetzt.

Tests: Neue isolierte Session-/Persistenztests unter `filmfreaksTests/MovieDetail` decken Checkpointreihenfolge einschließlich letzter Eingabe, Fehlversuche, abgebrochene/stale Wechsel, Kriterienerhalt und spätes Save-Cleanup mit neuen Eingaben ab. Die DEBUG-UI-Fixture erweitert ihre injizierten Dateien um kontrollierte Schreib-/Bereinigungsverzögerung und Fehler. Dreizehn neue UI-Tests verwenden produktive Form-/Auswahl-/Save-Komponenten, isolierte Defaults und lokale Daten. Der alte Close-/Reopen-/Relaunch-Test bleibt unverändert erhalten; die bestehenden RatingDraft-/RatingSync-/Berechnungstests bleiben verfügbar. Swift und Xcode fehlen hier: keine Builds oder Swift-/UI-Testläufe. Konkrete lokale Prüfung in `LOCAL_CHECKLIST.md`, tatsächlich ausgeführte Paket-/Installerprüfungen in `VALIDATION.md` der Lieferung.

## Shared rating flow – TMC-UX-PR 1 (aktueller UI-Vertrag)

| Modul | Verantwortung |
|---|---|
| `MovieRatingFlowRequest` | Unveränderliche Präsentationsabsicht: Movie-ID, ursprüngliche Gruppe/Aktivierung und eigener oder Gruppen-Einstieg. Keine schreibbare Movie-Kopie. |
| `MovieRatingFlowSession` | Genau ein Editor, Kontextauflösung, Verfügbarkeitsprüfung, Aktivierung und Namensaktualisierung. |
| `MovieRatingFlowSession+Submission` | Unveränderliches Submission-Token, bestehender PR-3-Speicheraufruf, revisionsgeprüfter PR-4-Abschluss und Feedback. |
| `MovieRatingFlowHost` / `MovieRatingFlowUnavailableView` | Sichtbare Präsentation, Store-/Scene-Beobachtung, vorhandenes Formular/Rezensionsnavigation, fehlender Film und Lebenszyklus-Checkpoints. |
| `MovieRatingDraftStatusProjection` | Ausschließlich lesender Entwurfsstatus für Detail; keine Editierrechte und keine Abfrage pro Listenzeile. |
| `OwnMovieRatingResolver` | Reine gemeinsame Auflösung gespeicherter eigener Beiträge, einschließlich Text/Fazit und eindeutiger Legacy-Zuordnung. |
| `ContentRoute.movieRating` / Content-Aktionen | Root-Präsentation oberhalb von Zeilen/Zellen, getrennte Navigations- und Bewertungsaktionen sowie Swipe/Kontextmenü/Accessibility. |

Die Session ist an den ursprünglichen `MovieRatingWriteContext` gebunden. Jede Store-Auflösung und jeder Speicherversuch prüft diese Aktivierung; auch A→B→A kann einen alten Ablauf nicht reaktivieren. Ein Wechsel der User-Gruppe schließt ebenfalls den alten Ablauf. Ein Profilwechsel innerhalb derselben Gruppe aktiviert denselben Editor für den neuen stabilen Schlüssel und schließt vorher vorgemerkte Eingaben ab. Kontextgleichheit ignoriert Anzeigenamen; Umbenennung aktualisiert nur den Namen und bewahrt Entwurfsrevision/Inhalt.

Die neue Präsentation enthält den bisherigen Editorvertrag vollständig: `RatingDraftContextResolver`, nach der Ladung nochmals anhand `baselineRatingID` aufgelöster Legacy-Beitrag, Backlog-/Verfügbarkeitsprüfung, `beginSubmission`, `MovieStore.upsertRating`, `completeSubmission`, Fehler-/Konfliktstatus, vollständige Rezensionsnavigation und Checkpoints bei explizitem/interaktivem Schließen, Navigation, Kontext- und Szenenwechsel. Die bisher im Detail liegende Submission-Implementierung ist ersetzt. Es existiert kein alternativer Rating-Schreibpfad. Die vom Benutzer gestartete Speichertask hält ihre Session bis zum Abschluss, damit Entfernen/Filtern der Ausgangszeile die ursprüngliche Bereinigung nicht abbricht.

Content verwendet seinen vorhandenen zentralen Sheet-Router für den gemeinsamen Host. Der Host ist weder an eine Listenzeile noch an eine Grid-Zelle gekoppelt. Das echte Filmobjekt wird immer über die erfasste ID aus dem aktuellen Store gelesen; Entfernung erzeugt die Nichtverfügbarkeitsansicht bei erhaltener Session und erhaltener Entwurfsdatei. Die normale Detailnavigation bleibt ein eigener NavigationLink. Die separaten Bewertungsbuttons sind dessen Geschwister. Direkte Einstiege erzeugen keinen versteckten Detail-View und lösen keine Detail-`onAppear`-/Metadatenwirkungen aus.

Detail besitzt keinen bearbeitbaren Editor mehr. Die Statusprojektion liest ausschließlich den gewählten Entwurfskontext, schützt überlappende Reads durch Generationen und wird nach Sheet-Dismiss gezielt erneuert. Baseline-ID und Kennzeichen gelten nur für den aktuellen Kontext. Listen nutzen ausschließlich gespeicherte Rating-Beiträge für ihre Beschriftungen und lesen keine Entwurfsdateien. Der optionale `draftStore` wird von Content bzw. der isolierten Fixture bis Detail/Host durchgereicht.

Eigene Beitragsauflösung priorisiert stabile Reviewer-IDs. Ein im Entwurf erfasster nil-ID-Baseline-Datensatz darf nach Umbenennung über seine Rating-ID wiedergefunden werden. Sonst muss der normalisierte Name genau einem Mitglied mit der ausgewählten ID und genau einem Beitrag ohne bekannte Reviewer-ID entsprechen. Bekannte fremde IDs und mehrdeutige Namen werden nicht übernommen. Zahlenwerte sind keine Voraussetzung für einen vorhandenen Beitrag. Die gleiche reine Hilfslogik steuert Aktionsbeschriftung sowie die Kennzeichnung eigener Gruppenbeiträge und steht für UX-PR 3 bereit.

Die folgenden PR-4-/PR-3-/PR-1-Verträge für Persistenz, Sync, Entwurf und Berechnung bleiben unverändert gültig. Ihre historischen Verweise auf die UI-Verantwortung von `MovieDetailView+RatingDrafts` sind durch diese Session-/Host-Anbindung ersetzt. Formularaufbau, Club-Startseite und Hauptnavigation wurden in diesem PR nicht neu gestaltet.

Neue Tests unter `filmfreaksTests/MovieDetail` prüfen Identität, Aktivierungen, Profil-/Gruppenwechsel, Legacy-Fortsetzung, Statusprojektion, entfernten Film, Sortierung/Refresh sowie lokalen Fehler und pending Erfolg. Die erweiterte DEBUG-Fixture nutzt produktive Zeilen/Grid/Host mit isoliertem Entwurfsstore und Fake-Transport. Neue UI-Tests ergänzen den vorhandenen Neustarttest. Swift/Xcode fehlen hier; diese Swift-Tests wurden nicht ausgeführt. Lokale Abnahme ist in `LOCAL_CHECKLIST.md` der Lieferung beschrieben; tatsächlich ausgeführte Prüfungen in `VALIDATION.md`.

## Rating drafts – TMC-RATINGS-PR 4 (aktueller Editorvertrag)

Entwürfe sind lokale, ausdrücklich noch nicht abgegebene Eingaben. Sie ergänzen den anschließenden weiterhin gültigen PR-3-Speichervertrag und werden weder als MovieRating synchronisiert noch in abgegebene Beiträge oder Auswertungen eingerechnet.

### Komponenten und Identität

| Modul | Verantwortung |
|---|---|
| `RatingDraftKey` / `RatingDraft` / `RatingDraftContent` | Kanonischer Gruppenkontext, Movie-ID, stabile Reviewer-ID; versionierter vollständiger Rohentwurf mit Änderungszeit, Ausgangsbewertung, Entwurfs- und Revisions-ID. |
| `RatingDraftContextResolver` / `RatingDraftEditorContext` | Ausgewähltes Mitglied der passenden Gruppe prüfen; unveränderlichen PR-3-Schreibkontext erfassen; bestehende Reviewer-/Legacy-Zuordnung erhalten. |
| `RatingDraftBaseline` | Inhalt und Vorhandensein einer abgegebenen Bewertung vergleichen, ohne Konflikte allein durch Namen, Record-ID, Identitätsnachfüllung oder Cloud-Zeitstempel zu erzeugen. |
| `RatingDraftStore` | Auf dem MainActor angenommene Eingaben pro Schlüssel, zusammengefasste Writes, Fehlerzustand, expliziter Flush und revisionsgeprüfte Entfernung. |
| `RatingDraftDiskStorage` / `RatingDraftFileAccess` | Injizierbarer Dateizugriff, JSON-Arbeit auf serieller Utility-Queue, atomarer Austausch und Generationenschutz für Writes/Deletes. |
| `RatingDraftEditor` / `RatingDraftSubmission` | Sichtbare Aktivierung, Roh-Bindings, Restore-/Konfliktzustand und erfasster ausdrücklicher Speichervorgang mit generationstreuem Abschluss. |
| `MovieRatingFlowSession` / `MovieRatingFlowHost` / `RatingDraftLifecycleCheckpoint` | Gemeinsame Kontext-/Verfügbarkeitsanbindung, Checkpoints bei Navigation/Szenenwechsel und kurze Hintergrundzeit für den Abschluss. |
| `MovieRatingDraftStatusView` / `MovieRatingsSheetView` | Dezentes Entwurfskennzeichen, verständliche Konfliktwahl, Verwerfen, Fehler und kontrolliertes Schließen im vorhandenen Bewertungs-Sheet. |

Der dauerhafte Schlüssel ist `(canonicalGroupId?, movieId, reviewerId)`. Leerzeichen um Gruppenwerte werden entfernt; leer und `nil` bezeichnen die Standardgruppe, UUID-Gruppen werden kanonisch kleingeschrieben. Namen sind keine Entwurfsidentität. `RatingDraftContextResolver` verlangt ein tatsächlich ausgewähltes Mitglied im aktuellen Mitgliederbestand und übereinstimmende Movie-/User-/Schreibgruppen. Eine fremde oder während eines Gruppenwechsels noch alte Auswahl liefert keinen Editor-Schlüssel. Vorhandene stabile Reviewer-ID hat bei der Bewertungssuche Vorrang. Ein Entwurf darf die Rating-ID seiner Legacy-Ausgangsbewertung zum Wiederfinden nach einer Umbenennung verwenden; der Namensfallback gilt nur für eindeutig passende Beiträge ohne bekannte Reviewer-ID.

### Dateiformat und Schreibgarantien

Schema 1 enthält vollständige Kriterienwerte, optionales Fazit, unbearbeiteten Kommentar einschließlich Leerzeichen/Absätzen, Änderungszeit, vollständige optionale Ausgangsbewertung sowie Entwurfs-ID und bei jeder Benutzeränderung neue Revision. Die Ausgangsbewertung kann ausdrücklich fehlen; das ist nicht dasselbe wie eine inzwischen entstandene Bewertung. Fehlende Kriterien werden im Inhaltsvergleich wie der vorhandene Wert 0 behandelt; tatsächliche Text- und Fazitänderungen bleiben erkennbar.

Unter `GroupScopedStorage.applicationSupportRootURL()` liegen die Dateien getrennt von Movie-Caches und Sync-Journalen:

```text
groups/<safeGroupFolderName>/rating_drafts/local/<movie-uuid>/<reviewer-uuid>.json
groups/<safeGroupFolderName>/rating_drafts/group/<movie-uuid>/<reviewer-uuid>.json
```

`local` gilt nur für den echten Standardkontext `nil`; `group` gilt für benannte Gruppen. Damit kollidiert die historische gemeinsame Gruppenordnerbezeichnung `default` nicht mit einer ausdrücklich so benannten Legacy-Gruppe. Der Pfad verändert kein CloudKit-Routing.

`RatingDraftStore.stage` setzt eine erfolgreiche vorherige Ladung voraus und hält jede Benutzereingabe sofort unter ihrem bestehenden Schlüssel vor. JSON-Encoding und Datei-I/O laufen auf einer eigenen seriellen Queue außerhalb des MainActor. Der Standard-Debounce beträgt 0,3 Sekunden; injizierbare Uhr und Dateigrenze ermöglichen kurze deterministische Tests. Ein Flush erfasst die bei seinem Aufruf vorgemerkten Snapshots; zwischenzeitlich neuere Eingaben behalten ihren eigenen Schreibauftrag. Versions-, Zuordnungs-, Decode- und Schreibfehler bleiben sichtbar. Beschädigte oder fremde zukünftige Versionen werden auch nach einem früher erfolgreichen Read nicht stillschweigend überschrieben oder entfernt.

Alle Writes/Deletes besitzen pro Schlüssel Generationen. Ältere Abschlüsse dürfen weder neuere Pending-Eingaben löschen noch nach einem Verwerfen wieder eine Datei herstellen. `remove(key:matchingRevision:)` entfernt ausschließlich die erfasste Revision; ein Fehler erhält den Entwurf und seine Wiederholungsmöglichkeit. Entwürfe werden nicht in `PersistenceManager`, Movie-Diffs oder Rating-Cloud-Journale eingeschleust.

### Editor, Wechsel und Lebenszyklus

Programmgesteuertes Laden setzt keinen Bearbeitungszustand. Ohne Entwurf öffnet der Editor die zuletzt abgegebene Bewertung; bloßes Öffnen legt keine Datei an. Ausschließlich die Benutzersetter für Kriterien, Fazit und Kommentar erzeugen eine neue Entwurfsrevision. Alle sieben Kriterien und die vorhandene Fazit-Skala bleiben in den bestehenden Eingabekomponenten. Normalisierung des Kommentaraußenraums erfolgt erst beim ausdrücklichen `beginSubmission`; der Rohentwurf wird dafür nicht umgeschrieben.

Jede Änderung wird bereits synchron unter dem bisherigen Schlüssel vorgemerkt. Eine neue Aktivierung schließt ausstehende Writes ab, bevor sie den passenden neuen Entwurf lädt. Aktivierungsgeneration und erfasster Kontext verhindern, dass verspätete Ladungen oder Speicherabschlüsse Eingaben nach Profil-/Gruppen-/Filmwechsel ersetzen. Umbenennung aktualisiert nur den Anzeigenamen. Detail-Verlassen, Sheet-Dismiss und inaktive/Hintergrund-Szenen lösen explizite Checkpoints aus, deren Task den View überlebt; eine kurze iOS-Hintergrundzeit beginnt noch im Lebenszyklusaufruf. Der Schließen-Button wartet auf den Flush und bleibt bei Fehler im Sheet. Ein App-Beenden-Callback ist nicht Teil der Sicherungsstrategie.

Bei inhaltlich veränderter oder inzwischen gelöschter Ausgangsbewertung sind Bearbeiten und Abgeben bis zur Wahl gesperrt. „Entwurf fortsetzen“ bezieht den erhaltenen Rohentwurf ausdrücklich auf den aktuellen abgegebenen Stand. „Aktuelle Bewertung laden“ erläutert das Verwerfen des Entwurfs und stellt den aktuellen Stand her. „Entwurf verwerfen“ verwendet ebenfalls die Revisionsprüfung und ändert keine abgegebene Bewertung. Fehlt der Movie inzwischen, bleibt der Entwurf lokal erhalten, die Oberfläche zeigt dessen fehlende Verfügbarkeit und ein Save darf den Film nicht wiederherstellen. Die Backlog-Sperre gilt unverändert.

### Anschluss an PR 3 und verspätete Abschlüsse

`RatingDraftSubmission` erfasst vor dem Speichertask Gruppe/Aktivierung, Film, Reviewer, Entwurfslinie, Revision, Rohinhalt, Ausgangsbewertung und den ausdrücklich abzugebenden normalisierten Rating-Payload. Ein zweiter Save derselben sichtbaren Aktivierung läuft nicht parallel. Der PR-3-Vertrag bleibt maßgeblich: `.saved` und `.savedPendingSync` sind dauerhaft lokal angenommen; ausstehender Cloud-Sync ist kein lokaler Speicherfehler.

Bei beiden Erfolgsfällen entfernt der Abschluss ausschließlich die übergebene Entwurfsrevision unter dem ursprünglichen Schlüssel, auch wenn die Ansicht inzwischen gewechselt hat. Neuere Eingaben bleiben roh und ungespeichert erhalten; stammen sie weiter aus derselben Entwurfslinie und Ausgangsfassung, werden sie auf den angenommenen Rating-Stand bezogen, ohne ihre Revision als gespeichert zu markieren. Lokaler Annahmefehler oder fachliche Ablehnung erhält den Entwurf. Fehler bei der anschließenden Entwurfsbereinigung werden gesondert angezeigt und setzen die bereits angenommene Bewertung nicht zurück; der verbliebene Entwurf darf nicht als erfolgreich bereinigt gelten. Sichtbare Erfolgsrückmeldungen gelten nur für die noch passende Aktivierung und Eingaberevision.

Entwürfe ändern keine `Movie.ratings`, Durchschnitte, Beitragszahlen, Statistiken, Aktivitäts-Snapshots oder Benachrichtigungen. Erst der ausdrückliche PR-3-Aufruf gibt einen Rating-Beitrag ab. Der bestehende Rating-Sync einschließlich Offline-Annahme und Wiederherstellung ist unabhängig von der lokalen Entwurfsdatei.

### Tests und lokale Abnahme

`filmfreaksTests/RatingDrafts` verwendet temporäre Persistenz, kontrollierte Zeit, injizierte Schreib-/Löschfehler und angehaltene Fortsetzungen. Abgedeckt werden Close-/Restart-Restore, alle Schlüsselachsen einschließlich Standard-/Legacy-default-Gruppe, Umbenennung, offene Writes beim Wechsel, bloßes Öffnen, Konfliktwahl, Verwerfen, beschädigte Dateien und Revisionsrennen. Integrationstests verbinden den echten Editor mit PR-3-MovieStore und Fake-Cloud für pending/offline Erfolg, lokalen Speicherfehler, weitere Eingaben, verspätete Ergebnisse und fehlende Auswirkungen auf Ratings/Auswertungen.

`RatingDraftUITests.testWriteCloseReopenAndContinueDraftAfterRelaunch` nutzt den echten Detail-/Sheet-Editor mit einem festen lokalen Mitglied, separatem Application-Support-Verzeichnis und isolierten Defaults. Der ausdrückliche DEBUG-Startparameter `-rating-draft-ui-test` aktiviert diese Fixture; eine Session-ID ermöglicht Neustartwiederherstellung. Es entstehen keine echten iCloud-/TMDb-Anfragen oder abgegebenen Testbewertungen. `FilmfreaksAppState` bewahrt außerhalb dieses Testpfads die gemeinsame App-weite Besitzstruktur der Live-Stores; `FilmfreaksLiveAppRoot` enthält deren bisherigen UI-/Refresh-Lebenszyklus.

Hier fehlen Swift und Xcode: kein iOS-Build, Unit-Test oder UI-Test wurde ausgeführt. Lokal sind Debug-/Release-Build, die vollständigen bestehenden und neuen Unit-Tests und der neue UI-Test erforderlich. Manuell zusätzlich Rohtext mit Absätzen, Profil-/Gruppenwechsel während Eingabe, Sheet-Swipe, Zurücknavigation, Hintergrund, spätere Wiederöffnung, Konfliktwahl, Verwerfen, Offline-Abgabe mit pending Sync sowie simulierten lokalen Speicherfehler prüfen. Projektdatei, Deployment Target, Concurrency-Einstellungen und DEBUG-/Release-Push-Aktivierung sind unverändert; neue Quellen verwenden vorhandene `PBXFileSystemSynchronizedRootGroup`-Strukturen.

## Rating sync integration – TMC-RATINGS-PR 3 (weiterhin gültiger Speichervertrag)

Die folgenden Garantien beschreiben die produktive Anbindung. Der anschließende PR-2-Abschnitt dokumentiert den historischen Grundlagenstand; dessen damaliger Anschlussplan ist mit diesem Abschnitt umgesetzt und ersetzt.

### Module und Schnittstellen

| Modul | Verantwortung |
|---|---|
| `MovieStoreDependencies` | Injizierbare Persistenz, UserDefaults, Rating-Journal, Transport, Uhr, Netzwerkzustand und Cloud-Lader; Tests können automatische Beobachter und Cloud-Starts ausschalten. |
| `MovieStore+RatingMutations` | Fachliche Zulässigkeit, unveränderlicher Zielkontext, neue Bearbeitungszeit, dauerhafte Annahme und lokale Aktualisierung ohne Movie-Cloud-Diff. |
| `MovieStore+RatingSync` | Ein Coordinator, Journal-Erkennung und Wiederherstellung aller Gruppen, Ereignisse, Wiederaufnahme und kontrollierte Konfliktauflösung. |
| `MovieStore+RatingCheckpoint` | Dauerhafter maßgeblicher Rating-Stand vor ACK, Initialmigration und generationstreue Bereinigung verwaister Aufträge. |
| `PersistenceFileAccess` / `PersistenceWriteCoordinator` | Injizierbare atomare Dateigrenze; serialisierte verzögerte Writes, unmittelbare Checkpoints und strikte Reads des neuesten lokalen Standes. |
| `MovieStoreCloudLoading` / `LiveMovieStoreCloudLoader` | Injizierbare Full-/Delta-Abfragen, Initialupload, Routing und erst nach dauerhaftem Merge bestätigte Zone-Tokens. |
| `MovieRatingCloudMerge` | Rating-Baseline, Remote-Änderungen und Löschungen sowie identitätsbasierte lokale Overlays; erzeugt niemals einen fehlenden Movie. |
| `MovieRatingRefreshState` / `MoviePresenceRefreshState` | Gezielte sitzungsinterne Revisionen für Änderungen seit Beginn einer Abfrage, unabhängig von inzwischen erfolgten Journal-ACKs. |
| `MovieRatingSaveResult` / `RatingDraftSubmission` | Eindeutige lokale Speicherergebnisse; die seit PR 4 produktive Entwurfsanbindung ordnet Abschlüsse Gruppe, Aktivierung, Film, Profil und Entwurfsrevision zu. |
| `CloudSyncStatusSummary` | Gemeinsame Content-/Settings-Darstellung der Movie/Ratings-Summe plus unabhängigem Mitgliederstatus ohne doppelte Zählung. |

`MovieStore.upsertRating(for:rating:context:)` und beide `deleteRating`-Varianten liefern `MovieRatingSaveResult`. `.saved` und `.savedPendingSync` sind dauerhaft lokal angenommen. `.localFailure(message:)` bezeichnet eine fehlgeschlagene Annahme als abgegebene Bewertung; ein vorhandener lokaler Entwurf bleibt dabei erhalten. `.notAllowed(message:)` bezeichnet insbesondere Backlog, fehlenden Film oder einen überholten Gruppenkontext. `ratingWriteContext` liefert Gruppe plus Aktivierungs-ID. Die Methoden verändern den Zielkontext nach einem Gruppenwechsel nicht; der Editor erfasst zusätzlich Movie-ID und Profil vor dem Start seines Tasks.

### Dauerhafte lokale Annahme und Bestätigung

Cloud-Speichern hat ohne Suspension folgende Reihenfolge: lesbaren Cache sicherstellen, bisherigen Movie-Stand unmittelbar atomar sichern, vollständige neue Mutation dauerhaft ins Journal schreiben, dann vorbereiteten Payload lokal anzeigen. Der vorherige Movie-Snapshot und das Journal bilden gemeinsam den wiederherstellbaren Stand. Ein Journal-Schreibfehler lässt weder einen Erfolg noch einen Cloud-Versand zu. Eine nach Annahme ausstehende Cache-Aktualisierung ist durch Baseline plus Journal abgesichert. Bei `useCloud: false` wird stattdessen der neue Movie-Snapshot unmittelbar geschrieben; es gibt keinen Rating-Cloud-Auftrag.

Vor Entfernung der aktuellen Journalgeneration ruft der Coordinator den werfenden `beforeAcknowledgement`-Hook auf. Dieser schreibt den maßgeblichen Rating-Payload beziehungsweise die Löschung in die eigenen Watched-/Backlog-Caches der Mutation. Erst erfolgreicher Checkpoint erlaubt die Journalbereinigung. Ein Fehler hält den Auftrag mit `journalFailure` fest. Der spätere Offline-Neustart benötigt daher auch nach erfolgreichem Upload und leerem Journal keinen Cloud-Fetch für den bestätigten Stand. Für inaktive Gruppen werden deren Caches strikt gelesen; diese Reads schreiben zuerst eventuell neuere verzögerte Snapshots aus. Bereits laufende ältere Writes werden auf derselben seriellen Queue abgeschlossen und können einen unmittelbaren Checkpoint nicht nachträglich überschreiben.

`loadMoviesStrict` / `loadBacklogMoviesStrict` behandeln eine fehlende Datei als leer, melden aber beschädigte oder unlesbare Dateien als Fehler. MovieStore merkt diesen Fehler pro Gruppe und überschreibt ihn beim Rating-Speichern, ACK oder Refresh nicht mit einer vermeintlich leeren Bibliothek. Journale werden ebenfalls niemals automatisch zurückgesetzt. `storedGroupIDs()` entdeckt Journale auch außerhalb der aktuellen Liste bekannter Gruppen; beschädigte Einzeljournale bleiben unabhängige Restore-Kandidaten. Der Standardkontext ist weiterhin echtes `nil`, auch in späten Rückmeldungen nach einem Gruppenwechsel.

### Refresh, Lebenszyklus und Filmabwesenheit

Startup und Gruppenaktivierung laden Movie-Cache, vorhandenes Movie-Journal und Rating-Journal vor dem ersten Cloud-Abgleich. Vordergrund, Wiederverbindung und nachträglich verfügbarer GroupContext stoßen die zuständigen gespeicherten Absichten erneut an. Andere Gruppen behalten ihren ursprünglichen Kontext; ihre ACKs verwenden niemals die gerade sichtbaren Arrays. Eine Aktivierungs-ID verhindert auch das Anwenden einer alten A-Abfrage nach einem A→B→A-Wechsel.

Ein Refresh erfasst Rating- und Movie-Presence-Revision vor seiner ersten Suspension. Aktuelle Pending-Upserts/-Deletes überlagern die Cloud-Baseline immer. Zusätzlich schützen Revisionen nach Abfragestart lokale Änderungen und Löschungen auch dann, wenn ihr Upload inzwischen bereits bestätigt und das Journal bereinigt wurde. Die nächste neu gestartete Abfrage darf anschließend den maßgeblichen Serverstand übernehmen. Full-Abfragen aus Legacy/Public und initialen Zone-Reads sind autoritativ; fehlende Ratings bedeuten tatsächliche Remote-Löschung. Deltas wenden gezielte Delete-Keys über den bestehenden `RatingDeleteKeyIndex` an. Einzelrecord-, Seiten-, Decode- oder Persistenzfehler werden nicht als Vollerfolg behandelt.

Die Live-Abfragen liefern neue Zone-Tokens zunächst nur als vorgemerkten Checkpoint. MovieStore bestätigt diese erst nach dauerhaftem Speichern beider gemergter Listen. Fehler oder verworfene Gruppenaktivierungen verwerfen diese Vormerkung und invalidieren die Baseline. Damit kann ein Prozessabbruch vor dem Cache-Checkpoint keine noch nicht gespeicherten Änderungen hinter einem bereits fortgeschrittenen Token verlieren.

Initialupload ist nur für eine noch nicht bekannte leere Cloud-Baseline zulässig. Ein schon vor PR 3 vorhandenes Movie-`lastSyncAt` übernimmt diese Baseline-Kenntnis einmalig. Der Upload verwendet nach einer Suspension den aktuellen lokalen Stand, entfernt Ratings aus Movie-Cloud-Payloads und migriert eingebettete Beiträge durch dieselbe Rating-Queue. Ein schon vorhandener Schlüssel, insbesondere eine vorgemerkte Löschung, wird nicht neu angelegt. Eine spätere leere Vollabfrage ist echte Remote-Abwesenheit. Movie-Journal und Presence-Revision schützen lokale Film-Löschungen; Rating-Overlays ändern ausschließlich vorhandene Filme. Erst nachdem Filmabwesenheit dauerhaft gespeichert ist, werden verbleibende Rating-Aufträge generationstreu verworfen. Auch ein verspäteter Uploadabschluss kann dadurch keinen Movie wiederherstellen.

### Wiederholung, Konflikte und Status

Die PR-2-Regel mit höchstens drei parallelen Übertragungen und maximal fünf gespeicherten Versuchen bleibt bestehen. Normale Wiederverbindung umgeht keinen Backoff. GroupContext- und Journalfehler werden gezielt wieder freigegeben; Berechtigungs-/Konfigurationsfehler und ausgeschöpftes Budget benötigen den ausdrücklichen Wiederholungsaufruf aus den Einstellungen. Unabhängige Aufträge laufen weiter. `retryPendingRatings(groupId:)` verwirft keine Konflikte.

Ein Konflikt mit einem nach `Rating.updatedAt` eindeutig neueren Server-Payload wird durch den Store automatisch über den dauerhaften ACK-Checkpoint übernommen. Gleiche oder unbekannte Zeitpunkte bleiben mit Server-Payload blockiert. `acceptServerRating(key:matchingMutationID:)` erlaubt eine ausdrücklich generationstreue Serverübernahme; eine neue lokale Bearbeitung erzeugt eine neue Mutation. Weder alte Upload-Ergebnisse noch pauschales Retry dürfen die neuere Absicht entfernen. Die in PR 2 dokumentierte CloudKit-Compare-and-Delete-Grenze bleibt unverändert.

`pendingCloudChangesCount` ist bereits die Summe von Movie- und Rating-Aufträgen. `pendingRatingChangesCount` ist nur der Rating-Anteil und darf nicht zusätzlich addiert werden. `lastCloudSyncError` enthält Movie- und Rating-Fehler; `lastRatingSyncError` liefert den Rating-Anteil. Ein erfolgreicher Movie-Fetch beseitigt keinen offenen Rating-Fehler. Content und Einstellungen addieren über `CloudSyncStatusSummary` ausschließlich den separaten Mitgliederstatus. Textbeiträge bleiben unabhängig von vorhandenen Zahlenwerten vollständige Beiträge; die PR-1-Berechnungsgewichtung bleibt unverändert.

Der Editor meldet „Bewertung gespeichert“ beziehungsweise „Bewertung gespeichert – Synchronisierung ausstehend“. Jede Eingabe erneuert ihre Entwurfsrevision, auch bei einer Änderung zurück auf einen früheren Wert. Ein später Abschluss darf nur den exakt passenden Entwurf als gespeichert markieren; Fehler erhalten die Eingaben und ein Gruppen-/Profilwechsel unterdrückt überholte Rückmeldungen.

### Validierungsgrenze und lokale Abnahme

Neue Integrationstests verwenden temporäre Verzeichnisse, Fake-Transport/-Lader, injizierte Dateifehler, künstliche Zeit und kontrollierte Fortsetzungen. Sie betreffen Offline-Annahme und Neustart, ACK-Checkpoint, Delete-Overlays, veraltete Refreshs und Uploads, Gruppenwechsel, Full-/Delta-Remote-Löschungen, nachgelieferten GroupContext, Initialmigration, beschädigte Caches/Journale und Status-/Editorverträge. Vorhandene PR-1-/PR-2-, Routing-, Persistenz- und Delete-Key-Tests bleiben erhalten.

Diese Linux-Umgebung enthält keinen Swift-Compiler und kein Xcode. Es wurden hier kein iOS-Build und keine Swift-Tests ausgeführt. Lokal sind Debug- und Release-Build, die vollständige `filmfreaksTests`-Suite sowie Offline-Speichern/Löschen mit erzwungenem Neustart und Wiederverbindung zu prüfen. Reale Geräteprüfungen müssen zusätzlich Private-/Shared-Routing, Share-Berechtigungen, verspäteten GroupContext, Account-/Netzwechsel und konkurrierende Bearbeitung auf zwei Geräten abdecken. Projektdatei, Deployment Target, Concurrency-Einstellungen und Push-Aktivierung sind unverändert; neue Dateien werden von den vorhandenen `PBXFileSystemSynchronizedRootGroup`-Strukturen aufgenommen.

### PR-3-Buildfix 1: fehlende Payload-Fehlerdeklaration

`CloudKitMovieStore+Schema.swift` deklariert `nonisolated enum CloudKitMoviePayloadError: Error` mit `malformedRecord`. Die drei bereits vorhandenen Verwendungen in Routing/Legacy-Abfrage und Zone-Changes lösen damit denselben zentralen Fehlertyp auf. Die Deklaration fehlte im ursprünglichen PR-3-Paket. Unvollständige Movie-Abfragen brechen weiterhin ab und dürfen keine lokalen Daten als vermeintlich remote gelöscht ersetzen. Die Korrektur ändert weder Projekteinstellungen noch Sync-Verhalten oder persistierte Daten. Prüfung hier ausschließlich statisch und über Paket-/Installer-Checks; kein Swift-/Xcode-Build ausgeführt.

## Rating sync foundation – TMC-RATINGS-PR 2 (historischer Grundlagenstand)

### Komponenten und Verantwortungen

| Komponente | Vertrag |
|---|---|
| `RatingMutationKey` / `RatingCloudMutation` | Normalisierte Gruppe, Movie-ID, stabile Reviewer-ID; eindeutige Mutations-ID, Operation, vollständiger Upsert-Payload und lokaler Auftragszeitpunkt. Löschungen benötigen keinen Rating-Payload. |
| `RatingMutationFactory` | Übernimmt vorhandene Reviewer-ID und `Rating.id`; löst fehlende Legacy-ID einmalig über `StableID` auf; ergänzt ausschließlich fehlendes `updatedAt`. Der Rückgabepayload enthält die aufgelöste Identität. |
| `RatingCloudDirtyJournal` / `RatingJournalFileSystem` | Injizierbarer, synchroner MainActor-Read-Modify-Write; versioniertes JSON, atomarer Dateiaustausch und Fehlerweitergabe. Keine Suspension zwischen den Generationen und kein stilles Leeren fehlerhafter Dateien. |
| `RatingMutationQueue` | Reine Projektion der dauerhaft angenommenen Aufträge; neueste lokale Absicht pro Schlüssel, generationstreue Entfernung und Auswahl fälliger, nicht blockierter Einträge. |
| `RatingCloudSyncCoordinator` | Durable enqueue, Wiederherstellung, gespeicherte Versandversuche, begrenzte Parallelität, Flush-Zusammenfassung, tokengeprüfte Bestätigung und auswertbare Ereignisse. |
| `RatingSyncTiming` / `RatingRetryPolicy` | Injizierbare Uhr und abbrechbares Warten; begrenzter exponentieller Backoff, CloudKit-Mindestwartezeiten, getrennte Blockgründe. |
| `RatingCloudTransport` / `CloudKitRatingTransport` | Einzelmutation hinein; `applied(serverRating:)`, `deleted` oder `conflict(serverRating:)` heraus. Infrastrukturfehler werden geworfen. |
| `RatingCloudRecordAccess` / Codec | Injizierbares Routing sowie Record-Fetch/Save/Delete; echtes CloudKit nur in der Live-Implementierung. Bestehendes Schema, Record-ID-Format und Parent-Zuordnung. |

Eine Coordinator-/Journal-Instanz besitzt den Schreibzugriff auf einen Application-Support-Root innerhalb eines Prozesses. Mehrere unabhängige Coordinatoren dürfen denselben Root nicht gleichzeitig beschreiben. Kleine Journaldateien werden hier bewusst synchron auf dem MainActor atomar ersetzt, damit Annahme und In-Memory-Projektion ohne asynchrone Reentranz übereinstimmen. Dieses PR stellt keinen allgemeinen prozessübergreifenden Dateidienst bereit.

### Dauerhafte Daten und Bestätigungen

JSON-Schema Version 1 enthält die optionale echte `groupId` und `RatingJournalEntry` mit Mutation, Anzahl der Versuche, frühestem Folgetermin, Blockgrund, letzter Fehlerbeschreibung und gegebenenfalls maßgeblichem Server-Payload. Dateien:

- Benannte Gruppe: `FilmFreaks/groups/<safeGroupFolderName>/rating_cloud_dirty_journal.json`.
- Standardkontext: `FilmFreaks/groups/default/rating_cloud_dirty_journal.default.json`.

`nil`, leere und ausschließlich aus Leerzeichen bestehende Gruppen-IDs bezeichnen denselben Standardkontext. Der zusätzliche Dateiname verhindert die bestehende Ordnerkollision mit einer tatsächlich `default` genannten Legacy-Gruppe. `__default__` ist nur der Legacy-Identitätsseed; er wird nicht als künstliche Cloud-Gruppe versendet. Cloud-Record-Namen verwenden für den Standardkontext weiterhin das bestehende Präfix `nogroup`.

Jeder neue Auftrag wird zunächst vollständig gespeichert; erst danach darf der Coordinator ihn im Speicher annehmen und einen Flush auslösen. Auch der jeweilige Versandversuch wird vor dem Cloud-Aufruf gespeichert. `upsert` ersetzt die Absicht für denselben Schlüssel einschließlich des Retry-Zustands. Upsert→Upsert, Upsert→Delete, Delete→Upsert und Delete→Delete sind abgedeckt.

`remove(key:matchingMutationID:)` bestätigt nur die aktuelle Generation. Eine erfolgreiche alte Übertragung entfernt niemals einen neueren lokalen Auftrag. Nicht bestätigte, fehlgeschlagene und nicht aufgelöste Aufträge bleiben erhalten. Bestätigungen schreiben auch eine leere Journalliste atomar. Ein ACK-Schreibfehler hält den Auftrag auf der Platte und blockiert ihn im Speicher mit `journalFailure`; dieser Block kann bei defektem Dateisystem selbst nicht verlässlich mitgespeichert werden. Nach Neustart bleibt deshalb ein erneuter idempotenter Übertragungsversuch möglich.

Beschädigte Dateien, falsche Gruppen, unbekannte Versionen, doppelte Schlüssel/aktive Mutationskennungen und ungültige Payloads werfen Fehler. Es gibt keinen automatischen Datenreset. Diagnose und gegebenenfalls manuelle Reparatur gehören in PR 3; ein fehlerhafter Gruppenbestand darf andere Gruppen weiterhin unabhängig laden lassen.

### Versand, Wiederholung und Konflikte

Standardmäßig höchstens drei gleichzeitige Einzelübertragungen; ein Schlüssel ist nie zweimal gleichzeitig aktiv. Flush-Auslöser werden zusammengefasst, ohne einen bereits früher geplanten Lauf ständig nach hinten zu verschieben. Temporäre Fehler erhalten exponentiellen Backoff mit maximal fünf gespeicherten Sendeversuchen. Ein CloudKit-Retry-Hinweis ist eine Mindestwartezeit und kann über dem lokalen Backoff-Limit liegen. Ein manueller `flushNow()` umgeht einen gespeicherten Folgetermin nicht. Nach einem Neustart zählen bereits begonnene Versuche weiterhin zum Limit.

Fehlender GroupContext, dauerhafte Berechtigungs-/Konfigurationsfehler, ausgeschöpftes Retry-Budget, ungelöste Konflikte und Journalfehler werden getrennt blockiert. Es läuft dafür kein automatischer Timer weiter. Bei Offline-Zustand bleiben Aufträge liegen; PR 3 muss nach wiederhergestelltem Netz `requestFlush()` auslösen. Für Kontext-/Berechtigungswiederherstellung dient die ausdrücklich generationstreue Methode `retryBlocked`. Unabhängige Einträge werden nach einem Einzelfehler weiter verarbeitet.

Konfliktregel für Upserts: Der Record wird zuerst gelesen. Gleicher Payload und korrekter Parent gelten als bereits angewendet. Eine fehlende/falsche Parent-Referenz wird über denselben versionsgeprüften Schreibpfad repariert. Nur ein nach Zeitstempelregel älterer Server-Payload darf überschrieben werden. Neuerer Serverstand, gleicher Zeitstempel mit anderem Payload oder unbekannter Serverzeitpunkt liefern einen Konflikt. Als Serverzeitpunkt gilt das Record-Feld `updatedAt`, ersatzweise der Payload-Zeitstempel oder `modificationDate`. Zeitstempel sind keine globale Versionsuhr; die Regel löst keine Geräte-Uhrabweichungen auf. Der eigentliche Save verwendet zusätzlich `.ifServerRecordUnchanged`. Eine zwischen Fetch und Save auftretende Änderung wird als maßgeblicher Serverstand zurückgegeben und nicht blind erneut überschrieben.

Löschungen prüfen ebenfalls den Serverstand gegen den unveränderlichen lokalen Auftragszeitpunkt. Ein bereits fehlender Record sowie `unknownItem` während der Löschung gelten als Erfolg. **SDK-Grenze:** CloudKit-Löschungen akzeptieren nur Record-IDs, keine Change-Tag-Vorbedingung. Die Vorprüfung verhindert eine Löschung bereits erkennbar neuerer Daten, bietet aber keine atomare Compare-and-Delete-Garantie für eine gleichzeitige Änderung zwischen Fetch und Delete. Eine stärkere Garantie würde ein gesondertes Tombstone-/Versionsprotokoll erfordern; dieses PR ändert das bestehende Record-Protokoll dafür nicht.

Die bestehende Batch-Komfortmethode verarbeitet Elemente einzeln und meldet erfolgreiche Indizes sowie Fehler je Element in `RatingCloudBatchError`. Damit werden Teilerfolge eindeutig ausgewertet und unabhängige Elemente weiter versucht. Gegenüber dem bisherigen 200-Record-Batch entstehen bei Migration/Initial-Upload mehr Einzelanfragen; dies ist die bewusste Abwägung zugunsten versionsgeprüfter, einzeln bestätigter Schreibpfade. Der neue Coordinator begrenzt die parallelen Einzelanfragen separat.

### Historischer Anschlussplan für PR 3 (durch obigen aktuellen Vertrag umgesetzt)

1. Genau einen Coordinator mit Live-Transport, Journal-Root, Netzwerkstatus und Ereignisbehandlung für den Store anlegen. Hier in PR 2 wird er noch nicht von der App instanziiert.
2. Bei einer neuen Bearbeitung `Rating.updatedAt` einmal auf den Bearbeitungszeitpunkt setzen. `queueUpsert(rating:movieId:groupId:)` aufrufen und erst nach dessen Erfolg die zurückgegebene vorbereitete `mutation.rating` in den lokalen Store übernehmen. Dadurch bleibt auch eine einmalig aufgelöste Legacy-Reviewer-ID bei Umbenennung erhalten. Für neue Löschabsichten `queueDelete(movieId:groupId:reviewerId:)` verwenden. Fehlende Identitäten für Legacy-Löschungen zuvor über dieselbe vorhandene Auflösung klären.
3. Für Startup und Gruppenwechsel `restore(groupId:)` pro relevanter Gruppe aufrufen, einschließlich `nil`. Ein Restore-Fehler darf weder die Journaldatei noch den lokalen Beitrag löschen. Nie beim Retry erneut Factory oder Enqueue für dieselbe Absicht aufrufen.
4. `pendingEntries(groupId:)` liefert vollständige lokale Absichten samt Block-/Retryzustand. PR 3 muss sie beim Refresh über Cloud-Ergebnisse legen, damit pending Upserts erhalten und pending Deletes nicht wieder eingeblendet werden. Diese Merge-Anbindung ist noch nicht implementiert.
5. `RatingSyncEvent.completed` liefert Mutation, Ergebnis und `isCurrent`; verspätete Ereignisse mit `false` dürfen den neueren lokalen Stand nicht ersetzen. Zusätzlich Gruppenbezug und Mutations-ID beim Anwenden beachten; `isCurrent` bezeichnet die aktuelle Absicht für diesen Schlüssel, nicht die gerade geöffnete UI-Gruppe. `pendingChanged`, `failed` und `persistenceFailed` sind getrennt auswertbar. Die numerische Beitragsanzeige aus PR 1 bleibt hiervon unabhängig.
6. Bei `.conflict(serverRating:)` bleibt der Auftrag blockiert und dauerhaft erhalten. Den Serverstand kontrolliert anwenden und erst anschließend `acceptServer(key:matchingMutationID:)` bestätigen. Eine neue bewusste lokale Bearbeitung wird als neue Mutation mit neuem Bearbeitungszeitpunkt angenommen. Ein älteres Ergebnis darf keinen aktuellen Konflikt lösen.
7. Nach Kontext-/Account-/Berechtigungsänderungen den passenden blockierten Auftrag ausdrücklich über `retryBlocked(key:matchingMutationID:)` freigeben; Konflikte werden damit nicht pauschal verworfen. Für normale Netzwerk-/Refresh-Auslöser `requestFlush()` verwenden, für einen angeforderten sofortigen Lauf `await flushNow()`. Beim Beenden eines Besitzers `cancelScheduledFlush()` aufrufen.

Tests liegen unter `filmfreaksTests/RatingSync`. Sie verwenden temporäre Verzeichnisse, injizierte Dateifehler, Fake-Cloud-Zugriffe, kontrollierte Continuations und künstliche Zeit. Routingtests erzeugen lokale CloudKit-Werte, führen aber keine iCloud-Netzwerkoperationen aus. Builds und Swift-Tests wurden hier mangels Xcode/Swift nicht ausgeführt; die Lieferung enthält eine konkrete lokale Prüfliste.

## Rating calculation contract – TMC-RATINGS-PR 1 (unverändert gültig)

Die Hinweise dieses Abschnitts wurden am aktuellen Code geprüft. Zentrale reine Arithmetik liegt in `filmfreaks/Ratings/RatingCalculation.swift` (`nonisolated`). Ein Kriterium mit 0 ist nicht vergeben. Ohne positive Kriterien liefern beide berechneten Rating-Eigenschaften `nil`. Gespeicherte Fazitwerte werden wie bisher über ihre optionale Anwesenheit berücksichtigt; dieser PR validiert oder verändert keine gespeicherten Werte.

| Auswertung | Einheit und Gewichtung | Verhalten ohne Zahl |
|---|---|---|
| Personen-Kriterienwert | Mittel der positiven Kriterien einer Person, normalisiert von 3 auf 10 | `nil` |
| Film-Kriterienwert und Gruppenübersicht | Mittel der vorhandenen Personen-Kriterienwerte; jede Person zählt einmal | Beiträge ohne Kriterien bleiben im Beitragszähler, fehlen im numerischen Nenner |
| Film-Fazitwert | Mittel der vorhandenen Fazitwerte | `nil`; Fazit-Anzeigemodus fällt dann auf Film-Kriterienwert zurück |
| Listen, Timeline und Ziele | Film-Gruppenwert nach Anzeigemodus | TMDb nur über den bestehenden einstellbaren Anzeigepfad; ohne Wert leere Anzeige |
| Statistik-Gesamtschnitt, Monatstrend und Mitgliederschnitt | Je vorhandener numerischer Beitrag; im Fazitmodus pro Beitrag Fazit, sonst Kriterien-Fallback | Kein numerischer Stichprobenwert; Beitrag, Film und aktive Person bleiben zählbar |
| Top-Filme, Vorschlagsqualität und TMDb-Abstand | Je Film ein Gruppenwert nach Anzeigemodus | Film ohne Gruppenwert entfällt in dieser numerischen Auswertung; TMDb ersetzt ihn dort nicht |
| Pick-Insights und Streuung/Kontroverse | Vorhandene einzelne Personenwerte nach Anzeigemodus und dessen individuellem Fazit-Fallback | Kein künstlicher Nullwert und keine zusätzliche Streuung |
| Kriterien-Dimensionen | Je vergebenes Kriterium eine Beobachtung, auf ursprünglicher Sternskala | Fehlende/0-Kriterien entfallen; keine Änderung zu einem Gesamtmittel aller Kriterien |
| Geschmacksvergleiche | Je Film und Reviewer der zeitlich maßgebliche Beitrag; nur vergleichbare numerische Paare | Neuerer Textbeitrag reaktiviert keine ältere Zahlenwertung desselben Reviewers |
| Aktivitäten und Vorschau | Einzelbeitrag nach Anzeigemodus, Fazit-Fallback auf eigene Kriterien | Ereignis bleibt vorhanden, `ratingValue` ist `nil` |
| Benachrichtigungstext | Wie bisher eigenes Fazit bevorzugt, sonst gerundete Kriterienwertung | Text ohne Wertungszusatz; Push-Verarbeitung bleibt unverändert unter ihren Build-Bedingungen |
| Discovery-Seeds | Film-Fazitwert bevorzugt, sonst Film-Kriterienwert, kein TMDb-Ersatz | Kein numerischer Seed-Rang; jüngste Filme dürfen weiterhin Textbeiträge enthalten |

Die Unterschiede zwischen Gruppen-Fazit-Fallback (erst auf Filmebene) und individuellem Fazit-Fallback in Statistiken/Aktivitäten sind beabsichtigt und durch Regressionstests geschützt. Beispielsweise ergibt eine Personen-Kriterienwertung von 10 plus ein zusätzlicher reiner Textbeitrag weiterhin einen Film-Kriterienwert von 10.

`MovieRatingGroupSummary.ratingsCount`, `StatsSnapshot.totalRatingsCount` und `StatsUserStats.ratingsCount` zählen Beiträge. `criteriaRatingsCount`, `fazitRatingsCount` und die modusabhängigen `numericRatingsCount` zählen die tatsächlich einbezogenen Zahlenwerte. Diese abgeleiteten Werte werden nicht persistiert.

Der PR ändert keine Codable-Felder, IDs, Kommentare, JSON-/CloudKit-Payloads, Sync-Routen, Backlog-Schreibsperren oder Projekteinstellungen. Neue Dateien werden über die vorhandenen synchronisierten App-/Testgruppen aufgenommen; `project.pbxproj` bleibt bytegleich.

Validierung: statische Aufruferprüfung und Installer-Prüfungen in dieser Umgebung; kein Xcode-/Swift-Build oder Testlauf, weil beide Werkzeuge fehlen. Lokal sind Debug- und Release-Build, die vollständigen Unit-Tests einschließlich neuer Rating-Regressionen und die Anzeigeprüfungen aus der beiliegenden Prüfliste erforderlich.

## Big Files List: Top 15 by Lines (historische Ausgangsanalyse vor PR 3)

Diese Größenrangliste und die daraus abgeleiteten allgemeinen Refactor-Ideen sind eine historische Ausgangsanalyse. Die aktuellen Rating-/Refresh-Module und ihre Garantien stehen im PR-3-Vertrag oben; die damaligen Zeilenzahlen sind keine neu erhobene Messung.

| Rank | Lines | Path | Grober Zweck | Warum riskant |
|---:|---:|---|---|---|
| 1 | 648 | `filmfreaks/MovieNights/MovieNightCloudSyncCoordinator.swift` | Debounced CloudKit writer for MovieNight events, responses, activity and presets | One MainActor class owns queue state, journal restore, batching, routing readiness, pending counts and retry. High change risk and hard to reason about partial failures. |
| 2 | 432 | `filmfreaks/Settings/GroupSettingsSections.swift` | UI sections for group settings | Large SwiftUI surface with many conditional sections. Risk is maintenance and view invalidation when EnvironmentObjects change. |
| 3 | 414 | `filmfreaks/MovieStore/MovieStore+CloudSync.swift` | Movie and rating CloudKit refresh, initial upload, diff enqueue, group context retry | Central sync path. Mixes routing guards, fetch modes, rating merge, local persistence, cast migration trigger and UI sync state. |
| 4 | 413 | `filmfreaks/Stats/StatsSnapshotBuilder+TasteDynamics.swift` | Taste and dynamics aggregation for stats | CPU-heavy aggregation and sorting. Pure builder is testable, but still likely expensive on large libraries. |
| 5 | 405 | `filmfreaks/Stats/StatsSnapshotBuilder.swift` | Base stats snapshot aggregation | Many passes over movies, users and ratings. Off-main through `StatsViewModel`, but invalidation currently compares full inputs. |
| 6 | 375 | `filmfreaks/Settings/GroupSettingsView.swift` | Create, select, share, delete and leave CloudKit groups | Multiple Tasks and CloudKit calls directly triggered from a large View. Hard to test, cancellation and error presentation are scattered. |
| 7 | 372 | `filmfreaks/MovieNights/MovieNightCloudDirtyJournal.swift` | Durable journal for MovieNight cloud writes | Broad payload surface for four record types. Restore scans group dirs and is tightly coupled to coordinator shape. |
| 8 | 369 | `filmfreaks/ViewingCustomGoal.swift` | Custom goal types, rules, Codable migration, presentation helpers | Domain, persistence compatibility and UI labels in one file. High accidental-breakage risk during schema evolution. |
| 9 | 366 | `filmfreaks/Movie.swift` | Movie, Rating, CastMember, sample data and Codable migration | Core model with embedded migration and sample data. Any change affects persistence, CloudKit payloads, stats and tests. |
| 10 | 355 | `filmfreaks/Stats/StatsView+Cards.Leaderboards.swift` | SwiftUI leaderboard cards | Large card file. Risk is maintainability and expensive body recomputation if input is not already precomputed. |
| 11 | 341 | `filmfreaks/MovieDetail/MovieDetailView.swift` | Movie detail UI and sheet orchestration | Large stateful View with metadata loading and ratings flows. Risk is view invalidation and task lifecycle coupling. |
| 12 | 335 | `filmfreaks/CloudKitUserStore.swift` | CloudKit GroupMember fetch, migration, upsert and delete | Querying, legacy migration, record name policy and batch APIs are combined. Easy to diverge from UserStore behavior. |
| 13 | 332 | `filmfreaks/CloudKitMovieStore/CloudKitMovieStore+Modify.swift` | Movie CloudKit save, batch modify, delete and conflicts | Complex route bucketing and conflict fallback. Partial failure can degrade to individual saves. |
| 14 | 327 | `filmfreaks/Stats/StatsSnapshotBuilder+RatingDimensions.swift` | Rating dimension stats | CPU-heavy rating aggregation. Risk grows with number of ratings per movie and users. |
| 15 | 326 | `filmfreaks/MovieNights/Roulette/MovieRouletteViewModel.swift` | Roulette state, candidate selection and spin animation state | MainActor view model with multiple published properties and tasks. Animation tasks need careful cancellation. |

Near-misses worth watching: `filmfreaks/Content/ContentMainAreaView.swift` with 319 lines, `filmfreaks/MovieStore/MovieStore+Mutations.swift` with 318 lines, `filmfreaks/PersistenceManager.swift` with 314 lines, and `filmfreaks/MovieSearch/MovieSearchView/MovieSearchView.swift` with 314 lines.

## Hot Path Analyse

### Rendering and Scrolling

#### Content list and grid

Files:

- `filmfreaks/Content/ContentView.swift`
- `filmfreaks/Content/ContentView+Lifecycle.swift`
- `filmfreaks/Content/ContentMovieItemsModel.swift`
- `filmfreaks/Content/ContentMainAreaView.swift`
- `filmfreaks/Content/MovieSearchIndexCache.swift`

Positive:

- Filtering, searching, sorting and item building are not done directly in `ContentView.body`.
- `ContentMovieItemsModel` cancels stale work and builds snapshots in a detached task.
- `MovieSearchIndexCache` avoids rebuilding normalized haystack strings on every search.

Hotspot reason:

- `ContentMovieItemsInputSignature` maps full watched and backlog arrays on the MainActor and includes fields such as ratings, cast, directors, genres and keywords. This is O(n) per input refresh before detached computation begins.
- `ContentView+Lifecycle.swift` schedules refreshes on many triggers: movies, backlog, search text, filter, sort, rating mode, TMDb display setting and group change. The computation is off render path, but the trigger/signature work still scales with library size.
- `ContentActivityPreviewModel.Inputs.isEquivalent` compares entire movie arrays and activity arrays before scheduling. This avoids unnecessary detached work but can still be O(n) on the MainActor.

Refactor lever:

- Introduce store-level revisions, for example `moviesRevision`, `backlogRevision`, `ratingsRevision`, `activityRevision`.
- Make input signatures revision-based plus search/filter/sort settings.
- Keep `MovieSearchIndexCache`, but invalidate by per-movie revision rather than recomputing a full fingerprint from many fields each time.

#### Stats

Files:

- `filmfreaks/Stats/StatsViewModel.swift`
- `filmfreaks/Stats/StatsSnapshotBuilder.swift`
- `filmfreaks/Stats/StatsSnapshotBuilder+TasteDynamics.swift`
- `filmfreaks/Stats/StatsSnapshotBuilder+RatingDimensions.swift`
- `filmfreaks/Stats/StatsSnapshotBuilder+SuggestionQuality.swift`

Positive:

- `StatsViewModel` debounces updates by 200 ms.
- Snapshot building runs in a detached task.
- Actor popularity is preloaded outside the snapshot builder, then actor sorting runs detached.

Hotspot reason:

- `StatsViewModel.Inputs` is `Equatable` and contains full `[Movie]` and `[User]`. `shouldScheduleUpdate` compares entire arrays on the MainActor.
- Snapshot builders perform many aggregations and sorts. This is fine for small libraries, but stats is the largest pure computation area.
- `PersonPopularityStore.shared.preloadPopularity` plus actor sorting can add secondary work after the base snapshot.

Refactor lever:

- Use revision-based invalidation.
- Split stats into smaller snapshots by tab/card group and compute only visible sections.
- Cache stable sub-aggregates keyed by groupId, selected range, location filter and movie revision.

#### Movie detail

Files:

- `filmfreaks/MovieDetail/MovieDetailView.swift`
- `filmfreaks/MovieDetail/MovieDetailLoadCoordinator.swift`
- `filmfreaks/MovieDetail/MovieDetailView+RatingDrafts.swift`
- `filmfreaks/RatingDrafts/RatingDraftEditor.swift`
- `filmfreaks/SearchResultDetail/SearchResultDetailView.swift`

Hotspot reason:

- `MovieDetailView.swift` is a large stateful View that coordinates metadata loading and ratings UI.
- The detail loader can trigger TMDb network fetches and then patch `MovieStore` via `applyLoadedMoviePatch` in `MovieStore+Mutations.swift`.
- PR 4 separates unsubmitted rating state and lifecycle checkpoints into `RatingDraftEditor` and the draft persistence modules; metadata loading and submitted-rating sync remain independent.
- **UNKNOWN**: Exact body recomputation profile was not measured. Risk is based on file size, stateful View orchestration and metadata tasks.

Refactor lever:

- Preserve `MovieDetailLoadCoordinator` and `RatingDraftEditor` as separate responsibilities when considering any further detail state extraction.
- Keep subviews stateless and pass precomputed presentation models.

#### Movie roulette

Files:

- `filmfreaks/MovieNights/Roulette/MovieRouletteViewModel.swift`
- `filmfreaks/MovieNights/Roulette/MovieRouletteBacklogIndex.swift`
- `filmfreaks/MovieNights/Roulette/MovieRouletteSpinStripView.swift`

Positive:

- `MovieRouletteBacklogIndex` builds a group-filtered snapshot and dictionary once per update.
- `MovieRouletteViewModel` cancels spin tasks when resetting.

Hotspot reason:

- Spin state is represented by several `@Published` properties: candidates, displayCandidates, active index, winner and spinning state. Each change can invalidate dependent views.
- Animation uses delayed tasks in `spin()` and is sensitive to cancellation.

Refactor lever:

- Collapse spin state into one published `State` struct to reduce multiple invalidations.
- Keep candidate indexing separate from animation state.

### Sync and Storage

#### Local persistence

Files:

- `filmfreaks/PersistenceManager.swift`
- `filmfreaks/GroupScopedStorage.swift`
- `filmfreaks/MovieNights/MovieNightLocalPersistence.swift`

Positive:

- Large arrays moved out of UserDefaults into Application Support JSON.
- Writes are atomic and debounced.
- Group-scoped file paths are centralized.

Hotspot reason:

- `MovieStore+Persistence.swift` does `oldValue == movies` and diff enqueue on MainActor in `didSet`.
- For big arrays, equality, dictionary construction and filtering are MainActor CPU work.
- MovieNight local persistence writes an all-groups snapshot. A change in one group writes the whole MovieNight snapshot.

Refactor lever:

- Use explicit mutation APIs that know the changed item and avoid full-array old/new diffs.
- Move persistence encoding to actors or services with immutable payload snapshots.
- Consider per-group MovieNight files instead of one global snapshot.

#### CloudKit routing

Files:

- `filmfreaks/CloudKitRouting.swift`
- `filmfreaks/GroupContext.swift`
- `filmfreaks/CloudKitGroupStore/CloudKitGroupStore.swift`

Positive:

- UUID-like group IDs are protected from unsafe public DB fallback.
- `GroupContextStore` decouples route lookup from group list UI.

Hotspot reason:

- Many stores independently need GroupContext readiness and retry behavior.
- GroupContext arrival triggers flush and refresh in MovieStore and MovieNightStore.

Refactor lever:

- Add a small `CloudRouteResolver` service with typed route result and readiness status.
- Centralize retry/backoff for `groupContextNotReady`.

#### Movie sync

Files:

- `filmfreaks/MovieStore/MovieStore+CloudSync.swift`
- `filmfreaks/MovieCloudSyncCoordinator.swift`
- `filmfreaks/MovieCloudDirtyJournal.swift`
- `filmfreaks/CloudKitMovieStore/CloudKitMovieStore+Modify.swift`
- `filmfreaks/CloudKitMovieStore/CloudKitMovieStore+ZoneChanges.swift`
- `filmfreaks/CloudKitRatingStore/CloudKitRatingStore+ZoneChanges.swift`

Positive:

- Dirty journal preserves pending movie changes across launches.
- Batched movie modifications use 200-record chunks.
- Zone groups use `CKFetchRecordZoneChangesOperation` with token recovery.
- Ratings are separated from Movie payloads in CloudKit.

Hotspot reason:

- Zone-change apply loops through changed movies and calls `removeAll` on watched and backlog for each entry. This is O(k*n) when many changed records arrive.
- `enqueueCloudSync` builds dictionaries and filters full arrays on MainActor for each list mutation.
- PR 3 separates refresh, rating merge/checkpoints and injected cloud loading into small modules. Existing Movie diff work still runs on the MainActor.
- `CloudKitMovieStore+Modify.swift` has complex partial-failure and conflict behavior. Some conflicts fall back to individual `save(movie:isBacklog:)` calls.

Refactor lever:

- Apply changes through dictionaries keyed by movie ID, then rebuild sorted arrays once.
- Introduce `MovieCloudDiffEngine` and `MovieCloudMergeEngine` as pure, testable helpers.
- Keep CloudKit operations in service types and have `MovieStore` apply final snapshots only.

#### Rating sync

Files:

- `filmfreaks/MovieStore/MovieStore+Mutations.swift`
- `filmfreaks/CloudKitRatingStore/CloudKitRatingStore+Modify.swift`
- `filmfreaks/CloudKitRatingStore/CloudKitRatingStore+Query.swift`

Positive:

- Rating records are keyed by stable reviewer identity.
- Rating deletes can be reconstructed from encoded record names during zone changes.
- Local UI updates happen before CloudKit writes.
- Productive upserts/deletes use the durable rating journal; the current PR 3 contract above specifies admission, acknowledgements, stale-refresh protection and offline recovery.
- Single and batch rating writes both set or repair the group-root parent through the same checked record path.

Hotspot reason:

- `CloudKitRatingStore+Query.swift` chunks by 100 movie IDs and queries all pages into memory. This is acceptable for moderate libraries but should be watched.
- Timestamp conflict decisions still depend on device clocks, and CloudKit deletes have no atomic change-tag precondition; see the retained PR 2 conflict limitation.

Refactor lever:

- Preserve separate MovieRating mutations and generation-checked acknowledgements when changing the Store.
- Keep parent/routing tests and validate private/shared behavior on real devices.

#### User sync

Files:

- `filmfreaks/Users+Store/UserStore+CloudRefresh.swift`
- `filmfreaks/Users+Store/UserStore+Mutations.swift`
- `filmfreaks/CloudKitUserStore.swift`

Positive:

- `CloudKitUserStore` has batch upsert support and legacy memberId migration.
- Local users are persisted to group-scoped JSON.

Hotspot reason:

- Initial seeding in `UserStore+CloudRefresh.swift` loops over local users and calls `upsertMember` once per user, although `upsertMembersBatch` exists.
- Member mutations already use `MemberCloudDirtyJournal` and `UserCloudSyncCoordinator`; preserve their existing retry and status behavior.

Refactor lever:

- Use `upsertMembersBatch` for bootstrap.
- Reuse the existing member mutation queue for add, rename and delete.
- Split `CloudKitUserStore.swift` into schema, query, modify and legacy migration files.

#### Goals sync

Files:

- `filmfreaks/Goals/GoalsStore.swift`
- `filmfreaks/CloudKitGoalStore.swift`
- `filmfreaks/ViewingCustomGoal.swift`

Positive:

- Custom Goals use a versioned payload, which allows new goal types without CloudKit schema churn.
- Legacy yearly goal migration exists.

Hotspot reason:

- Custom Goals are one payload record per group. Concurrent edits from two devices can overwrite each other unless merge is added above the payload level.
- `syncFromCloud` overwrites local goals with remote values.
- Goal writes are direct Tasks with no durable retry journal found.

Refactor lever:

- Add `updatedAt` or per-goal logical clocks inside `ViewingCustomGoalsPayload` and merge per goal.
- Add sync conflict tests for concurrent custom-goal edits.

#### MovieNight sync

Files:

- `filmfreaks/MovieNights/MovieNightCloudSyncCoordinator.swift`
- `filmfreaks/MovieNights/MovieNightCloudDirtyJournal.swift`
- `filmfreaks/MovieNights/MovieNightStore/MovieNightStore+CloudRefresh.swift`
- `filmfreaks/CloudKitMovieNightStore/CloudKitMovieNightStore+Modify.swift`

Positive:

- Local writes are journaled and debounced.
- Multiple record types are batched through `MovieNightCloudKitModificationBatcher`.
- Routing readiness prevents UUID groups from falling back to Public DB.
- Activity is capped to 200 entries in merge.

Hotspot reason:

- The coordinator is 648 lines and handles eight pending dictionaries plus restore, batching, routing, retries and pending counts.
- `publishPendingCount` filters all pending dictionaries by group each time. This is fine for small queues, but grows with offline usage.
- `MovieNightLocalPersistence` writes a single all-groups snapshot.
- `CloudKitGroupStore+Sharing.swift` share hierarchy repair does not include `MovieNightEvent`, `MovieNightResponse`, `MovieNightActivity` or `MovieRoulettePreset`, although current modify code sets parent for new records.

Refactor lever:

- Split queue state, journal restore, flush planning and CloudKit execution.
- Maintain pending counts incrementally by group.
- Add MovieNight record types to one-time share hierarchy repair if existing records may lack parents.

#### Push and subscriptions

Files:

- `filmfreaks/CloudKit/CloudKitActivitySubscriptionManager.swift`
- `filmfreaks/CloudKit/CloudKitActivityPushFetchCoordinator.swift`
- `filmfreaks/CloudKitShareAppDelegate.swift`
- `filmfreaks/Notifications/PushDeepLinkRouter.swift`

Positive:

- Subscriptions are deterministic per group and record kind.
- Push taps route to `ContentView+DeepLink.swift`, switch group and open activity.

Hotspot reason:

- `CloudKitActivityPushFetchCoordinator.fetchAndHandle` is guarded by `#if DEBUG`; in non-debug builds it returns false. Production local notification enrichment and fetch handling may not run.
- Entitlement has `aps-environment = development`. Production push readiness is **UNKNOWN**.

Refactor lever:

- Decide production push behavior explicitly.
- Move only verbose debug logging behind `#if DEBUG`, not the entire fetch-and-handle path, if the feature should ship.

### Concurrency

#### MainActor isolation

Files:

- `filmfreaks.xcodeproj/project.pbxproj`
- `filmfreaks/MovieStore/MovieStore.swift`
- `filmfreaks/MovieNights/MovieNightStore/MovieNightStore.swift`
- `filmfreaks/Users+Store/UserStore.swift`
- `filmfreaks/Goals/GoalsStore.swift`

Hotspot reason:

- Project default actor isolation is `MainActor`.
- Most stores are `@MainActor`, which simplifies UI state but can concentrate CPU work on the UI actor.
- Equality checks, diffing, signature creation and some sorting happen before detached tasks.

Refactor lever:

- Keep UI state mutation on MainActor.
- Move pure diffing, merging and snapshot preparation into nonisolated structs or actors.
- Apply only final result arrays on MainActor.

#### Task lifetimes

Files:

- `filmfreaks/AppRefreshCoordinator.swift`
- `filmfreaks/MovieSearch/MovieSearchView/MovieSearchViewModel+Search.swift`
- `filmfreaks/MovieNights/Roulette/MovieRouletteViewModel.swift`
- `filmfreaks/MovieStore/MovieStore+Mutations.swift`
- `filmfreaks/Settings/GroupSettingsView.swift`

Positive:

- `AppRefreshCoordinator` coalesces app-active refreshes and prevents parallel cascades.
- Movie search cancels search and pagination tasks with tokens.
- Roulette cancels spin tasks on reset.

Hotspot reason:

- `MovieStore+Mutations.migrateCastDataIfNeeded` uses an unbounded `withTaskGroup` over all target movies. This can create many concurrent TMDb requests.
- Several UI actions in `GroupSettingsView.swift` start `Task` directly from the View. Long CloudKit tasks may outlive the visible UI if the sheet is dismissed.
- Store initializers start Tasks, for example MovieStore cast migration and cloud load, UserStore initial refresh and MovieNight initial local load.

Refactor lever:

- Add bounded concurrency helpers.
- Centralize view-launched async actions in ViewModels or stores with explicit cancellation.
- Track long-running Task handles where the lifetime matters.

## Refactor Map

### Concrete Splits

#### `filmfreaks/MovieNights/MovieNightCloudSyncCoordinator.swift`

Split into:

- `MovieNightPendingQueue.swift`
  - Owns pending saves/deletes by record type.
  - Maintains counts by group incrementally.
- `MovieNightJournalRestorer.swift`
  - Converts `MovieNightCloudDirtyJournal.Entry` to pending queue operations.
- `MovieNightFlushPlanner.swift`
  - Produces per-group flush snapshots and batches.
- `MovieNightCloudFlushExecutor.swift`
  - Calls `CloudKitMovieNightStore.modifyBatch` and handles batch result.
- `MovieNightSyncCoordinator.swift`
  - Keeps debounce, network check, routing readiness and callbacks.

Expected benefit:

- Easier tests for each failure mode.
- Less chance of corrupting pending state during partial failure.
- Smaller MainActor surface.

#### `filmfreaks/MovieStore/MovieStore+CloudSync.swift`

Partly implemented in PR 3 through `MovieStore+CloudRefresh`, `MovieStoreCloudLoading`, `MovieRatingCloudMerge` and the rating checkpoint/sync modules. Further optional splits for the existing Movie path:

- `MovieCloudRefreshService.swift`
  - Chooses zone changes versus public snapshot.
- `MovieCloudMergeEngine.swift`
  - Applies changed and deleted movies using dictionaries.
- `MovieRatingMergeEngine.swift`
  - Already covered by `MovieRatingCloudMerge`, pending overlays and the refresh revision ledger; preserve their full/delta deletion contract.
- `MovieInitialUploadService.swift`
  - Handles empty cloud bootstrap.
- `MovieCloudDiffEngine.swift`
  - Calculates save and delete intents from old and new snapshots.

Expected benefit:

- Smaller store extension.
- Pure functions for merge and diff tests.
- Less MainActor CPU work.

#### `filmfreaks/MovieStore/MovieStore+Mutations.swift`

PR 3 moved productive rating mutations into `MovieStore+RatingMutations.swift`; further optional splits:

- `MovieRatingMutations.swift`
  - Implemented as `MovieStore+RatingMutations.swift` with separate sync and checkpoint modules.
- `MoviePatchMutations.swift`
- `MovieCastMigrationService.swift`

Expected benefit:

- Rating sync reliability can be changed without touching cast migration.
- Cast migration can get bounded concurrency and retry policy.

#### `filmfreaks/CloudKitUserStore.swift`

Split into:

- `CloudKitUserStore+Schema.swift`
- `CloudKitUserStore+Query.swift`
- `CloudKitUserStore+Modify.swift`
- `CloudKitUserStore+LegacyMigration.swift`

Expected benefit:

- Mirrors existing Movie and Rating store style.
- Easier to add batch bootstrap and tests.

#### `filmfreaks/Movie.swift`

Split into:

- `Movie.swift`
- `Rating.swift`
- `CastMember.swift`
- `MovieCodableMigration.swift`
- `SampleMovies.swift`

Expected benefit:

- Model evolution is safer.
- Test fixtures and sample data stop bloating the core model file.

#### `filmfreaks/ViewingCustomGoal.swift`

Split into:

- `ViewingCustomGoalType.swift`
- `ViewingCustomGoalRule.swift`
- `ViewingCustomGoal.swift`
- `ViewingCustomGoal+Codable.swift`
- `ViewingCustomGoal+Presentation.swift`
- `ViewingCustomGoal+LegacyCompatibility.swift`

Expected benefit:

- Custom goal schema changes are less risky.
- Presentation text changes do not touch persistence code.

#### Stats files

Split and standardize:

- Keep `StatsSnapshotBuilder.swift` as coordinator.
- Move each domain into small builders: ratings, genres, people, timeline, suggestions, taste dynamics.
- Ensure each builder has narrow tests and uses immutable input snapshots.

#### Settings group UI

Files:

- `filmfreaks/Settings/GroupSettingsView.swift`
- `filmfreaks/Settings/GroupSettingsSections.swift`

Split into:

- `GroupSettingsViewModel.swift`
- `GroupSettingsOwnedSection.swift`
- `GroupSettingsSharedSection.swift`
- `GroupSettingsActiveGroupCard.swift`
- `GroupSettingsDangerZone.swift`

Expected benefit:

- Fewer Tasks directly inside the View.
- Better error and loading-state testing.

### Cache and Index Ideas

- **Movie revision keys**
  - Store `moviesRevision`, `backlogRevision`, `ratingsRevision`, `metadataRevision` in `MovieStore`.
  - Key Content and Stats invalidation by revisions instead of full arrays.
- **Movie dictionaries**
  - Maintain transient `[UUID: Movie]` for watched and backlog during sync merge.
  - Use this for zone-change apply and detail patching.
- **Rating index**
  - Maintain `[movieId: [reviewerKey: Rating]]` during rating merges to avoid repeated linear scans.
- **MovieNight response index**
  - Add `[eventId: [userId: MovieNightResponse]]` inside merge helpers or snapshots.
- **Stats sub-cache**
  - Key by groupId, selected range, location filter, moviesRevision and ratingDisplayMode.
  - Cache people, genre and rating-dimension sub-aggregates separately.
- **CloudKit route cache**
  - Cache successful route resolution per groupId and invalidate on `groupContextDidUpsert` and `groupContextDidRemove`.
- **Actor popularity cache TTL**
  - `PersonPopularityStore` already acts as a cache. Document TTL and invalidation policy.
- **Recommendations cache key**
  - Include groupId and watched/backlog revision. Current cache is max-age based.
- **Search index cache**
  - Keep `MovieSearchIndexCache`, but feed it a per-movie search revision instead of hashing many fields each time.

### Vereinheitlichungen

- Define a common `SyncStatus` model across MovieStore, MovieNightStore, UserStore and GoalsStore.
- Define a `CloudWriteQueue` protocol for queue, flush, pending count and journal restore.
- Use one `CloudKitOperationBatcher` pattern for Movie, Rating, User, Goal and MovieNight writes.
- Standardize CloudKit error presentation through a small formatter, similar to existing UserStore sync status tests.
- Replace scattered `print` with `Logger(subsystem: "filmfreaks", category: ...)`.
- Use dependency injection for CloudKit stores in production stores where tests need to simulate errors.
- Keep all group-routing checks in `CloudKitRouting` or a resolver. Avoid local duplicate heuristics like separate UUID checks in multiple stores.

## Risiken & Edge Cases

### Data Loss and Sync Conflicts

- Ratings:
  - Durable admission, retries and pending/error feedback are implemented by PR 3. Corrupt files and unresolved conflicts remain retained and visible rather than silently dropped.
  - Timestamp ordering cannot resolve arbitrary device-clock skew; a concurrent change between delete preflight and CloudKit deletion has no atomic compare-and-delete guarantee.
- Custom Goals:
  - One payload record per group can lose concurrent edits. Last writer wins at record level.
- Users:
  - Member mutations have their own durable journal/coordinator. Their pending/error state is combined independently with Movie/Rating status.
- Movie changes:
  - Dirty journal protects offline writes, but MainActor diffing could be expensive during bulk changes.
- MovieNight changes:
  - Durable journal exists, but coordinator complexity increases partial-failure risk.
- Group switch mid-flight:
  - MovieStore guards against applying fetched movies to the wrong active group.
  - Equivalent guards in every store and every view-launched Task should be audited.

### CloudKit Sharing

- `CloudKitGroupStore+Sharing.swift` repair list excludes MovieNight record types.
- `CloudKitRatingStore+Modify.swift` single and batch paths both attach or repair the group-root parent; old shared data still needs real-device verification.
- Shared database write permissions can fail for participants, especially for migration or repair operations.
- Existing records without parent may be invisible to CKShare participants.

### Legacy and Migration

- `PersistenceManager` migrates legacy UserDefaults to files and intentionally leaves old keys.
- `Movie` decodes legacy cast strings to negative person IDs and later migrates through TMDb credits.
- `CloudKitUserStore` migrates legacy member records missing `memberId` best-effort.
- `MovieNightLocalPersistence` decodes old snapshot shapes and multiple date formats.
- `CloudKitTokenRecovery` handles stale zone tokens, but token corruption and partial state should remain covered by tests.

### Offline and Multi-Device

- Movies, Ratings, Users and MovieNights have queued retry. Rating persistence, conflicts and explicit retry are specified by the current PR 3 contract.
- Goals still need an explicit policy: durable retry, manual retry, or clear local-only status.
- Goals need clear conflict semantics on multi-device edits; rating timestamp and CloudKit-delete limitations remain documented above.
- Public legacy groups and zone-based groups behave differently. Bugs can hide if only one route is tested.

### Secrets and Configuration

- `filmfreaks/Secrets.xcconfig` in the uploaded project contains a concrete TMDb key.
- Client-side API keys are extractable from the app bundle. The immediate risk is source/archive leakage, not absolute secrecy.
- Production push readiness is **UNKNOWN** because entitlements show development APNs.

### Push and Notifications

- `CloudKitActivityPushFetchCoordinator.swift` only fetches and handles records under `#if DEBUG`.
- CloudKit visible notifications may still appear due to subscription notificationInfo, but local notification enrichment and background result will not run in non-debug.
- Tapping CloudKit notification can still parse subscriptionID through `PushDeepLinkRouter`, but payload shape should be tested in production.

### Performance at Scale

- Full-array equality in `StatsViewModel`, `ContentActivityPreviewModel` and `MovieStore+Persistence` is the main MainActor CPU risk.
- Zone-change apply using repeated `removeAll` is inefficient for many changes.
- Unbounded cast migration can create too many TMDb requests.
- Stats builders are pure and off-main but still heavy.

## Observability and Debuggability

### Existing

- `PersistenceManager` uses `os.Logger` with subsystem `filmfreaks`, category `Persistence`.
- Many CloudKit paths use `print`.
- Sync state is exposed in stores, for example pending counts, last sync date and last error.
- `CloudKitRemoteNotificationDebugger` exists for push logs.
- Tests cover routing, token recovery, dirty journals, local persistence, content builders, stats builders, movie-night merge and user-store error formatting.

### Recommended

- Add `Logger` categories:
  - `Sync.Movie`
  - `Sync.Rating`
  - `Sync.User`
  - `Sync.Goals`
  - `Sync.MovieNight`
  - `CloudKit.Routing`
  - `CloudKit.Push`
- Log sync events with groupId, route scope, zone name, operation count, changed count, deleted count, token reset and elapsed time.
- Add a hidden debug screen for:
  - Current group context.
  - Database scope and zone.
  - Pending journal counts by record type.
  - Last CloudKit error by store.
  - Zone token presence by namespace.
- Add reproducible sync fixtures:
  - Empty cloud bootstrap.
  - Offline movie edit then reconnect.
  - Rating write failure then app restart.
  - Shared group record without parent.
  - Stale zone token recovery.
  - Concurrent custom-goal edits.
- Add performance signposts around:
  - Content item snapshot build.
  - Stats snapshot build.
  - MovieStore diff enqueue.
  - Zone-change apply.
  - MovieNight journal restore and flush.

## Open Questions

- **UNKNOWN**: Is iOS 26.0 the intended minimum deployment target for users?
- **UNKNOWN**: Are public legacy groups still a supported product feature, or only migration compatibility?
- **UNKNOWN**: What exact offline guarantee is expected for goals? Rating guarantees are specified in the PR 3 contract; members already have a durable queue.
- **UNKNOWN**: Are CloudKit Dashboard indexes configured for all queried fields?
- **UNKNOWN**: Does production use APNs production entitlement, and should push fetch handling run outside DEBUG?
- **UNKNOWN**: Should MovieNight records created before parent-root assignment be repaired for existing shared groups?
- **UNKNOWN**: What is the expected maximum library size, rating count and group count?
- **UNKNOWN**: Should custom goals merge per goal or remain last-writer-wins by payload?
- **UNKNOWN**: Which conflict policy should other record types use? The Rating timestamp/CAS policy and its limits are specified above.
- **UNKNOWN**: How are CloudKit schema migrations managed between development and production containers?
- **UNKNOWN**: Are TMDb rate limits a practical concern for cast migration on large local libraries?

## First 3 Refactors I would do

### P0.1: Move Movie diff and merge off the MainActor

- Ziel:
  - Reduce UI stalls from full-array diffing and zone-change apply.
  - Make Movie/Ratings merge behavior testable as pure logic.
- Betroffene Dateien:
  - `filmfreaks/MovieStore/MovieStore+CloudSync.swift`
  - `filmfreaks/MovieStore/MovieStore+Persistence.swift`
  - `filmfreaks/MovieStore/MovieStore+Mutations.swift`
  - New: `MovieCloudDiffEngine.swift`, `MovieCloudMergeEngine.swift`, `MovieRatingMergeEngine.swift`
- Risiko:
  - Medium. This touches core sync and persistence behavior. Needs tests for watched to backlog moves, deletes, rating preservation, group switch mid-flight and initial upload.
- Erwarteter Nutzen:
  - Less MainActor contention.
  - Faster large-library sync.
  - Smaller `MovieStore+CloudSync.swift`.
  - Safer future changes to rating and movie merge rules.

### P0.2: Split MovieNightCloudSyncCoordinator into queue, journal restore and flush executor

- Ziel:
  - Make MovieNight offline sync reliable and maintainable before more record types or conflict rules are added.
- Betroffene Dateien:
  - `filmfreaks/MovieNights/MovieNightCloudSyncCoordinator.swift`
  - `filmfreaks/MovieNights/MovieNightCloudDirtyJournal.swift`
  - `filmfreaks/MovieNights/MovieNightStore/MovieNightStore+CloudFlush.swift`
  - New: `MovieNightPendingQueue.swift`, `MovieNightJournalRestorer.swift`, `MovieNightFlushPlanner.swift`, `MovieNightCloudFlushExecutor.swift`
- Risiko:
  - Medium to high. The code is central to offline MovieNight writes. Migration must keep existing journal files readable.
- Erwarteter Nutzen:
  - Easier partial-failure testing.
  - Cleaner retry behavior.
  - Lower chance of pending-count drift.
  - Smaller files and more targeted responsibilities.

### P0.3: Close CloudKit reliability gaps for ratings, users, goals and sharing parents

Historical recommendation, partly completed: Ratings now have the PR-2/PR-3 queue, checked parent assignment and explicit status; members already have their own journal/coordinator. Remaining work concerns goals and any required MovieNight share-hierarchy repair, plus real-device validation of the existing paths.

- Ziel:
  - Make sync guarantees explicit and prevent records from being local-only or invisible in shared zones.
- Betroffene Dateien:
  - `filmfreaks/MovieStore/MovieStore+Mutations.swift`
  - `filmfreaks/CloudKitRatingStore/CloudKitRatingStore+Modify.swift`
  - `filmfreaks/Users+Store/UserStore+CloudRefresh.swift`
  - `filmfreaks/Users+Store/UserStore+Mutations.swift`
  - `filmfreaks/Goals/GoalsStore.swift`
  - `filmfreaks/CloudKitGroupStore/CloudKitGroupStore+Sharing.swift`
- Risiko:
  - Medium. Adding retry queues changes user-visible sync status and can duplicate writes if record IDs are not deterministic. Parent repair needs careful CloudKit testing.
- Erwarteter Nutzen:
  - Fewer silent sync failures.
  - Better multi-device consistency.
  - Clear offline semantics.
  - Existing shared groups have a path to repair invisible records.
