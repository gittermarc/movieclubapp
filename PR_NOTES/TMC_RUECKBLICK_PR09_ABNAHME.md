# Rückblicke · Zuordnung der Nachweise zu PR01 bis PR09

20.12.2026 · [Handrechnung](TMC_RUECKBLICK_PR09.md) · [Praxischeck](TMC_RUECKBLICK_PR09_PRAXISCHECK.md)

## Aktueller Befund · 20.12.2026 · PR09 vor FIX01

Das Projektarchiv für FIX01 stimmt in allen 525 gebundenen Dateien mit dem ausgelieferten PR09-Stand überein. Für PR09 liegen folgende Nachweise vor.

| Nachweis | Auswertung |
| --- | --- |
| Unit · iPhone 17 Pro · iOS 26.5 | 2.876/2.876 Methoden im Protokoll und in der Zusammenfassung, darunter alle 380 ausgewählten Kennungen. 3.483 Ausführungen einschließlich 849 Varianten von 242 parametrisierten Methoden. Kein separater Unit-Testbaum mitgeliefert. |
| UI · iPhone 17 Pro · iOS 26.5 | 30/30 mit vollständigem Testbaum, darunter alle 20 Rückblickfälle. |
| UI · iPad Pro 13 Zoll M5 · iOS 26.5 | 33/33 mit vollständigem Testbaum, darunter dieselben 20 Rückblickfälle und alle 13 breitenabhängigen Fälle. |
| Umgebung | Keine Auslassung. Deutsch blieb bei allen drei Läufen vorn, null CFPreferences-Zugriffsfehler, kein Runnerneustart, kein Diagnosefehler 72. |

Die für PR09 weiter unten als offen geführten Unit- und UI-Methoden haben damit auf dem Stand vor FIX01 bestanden. In den beiden UI-Protokollen traten weder die Übergangsmeldungen noch der Symbolfehler auf. Der Unit-Lauf meldete 129 Übergänge zur Rückblickseite und 293 zum Karteneditor. Hinzu kamen 16 Meldungen anderer Tests, die auch vor PR09 vorhanden waren. Der Simulator fand das bisherige Symbol in sechs Layoutvarianten und zwei präsentierten Formularen nicht.

### FIX01 · Nachlauf offen

- Die drei Methoden von `YearInReviewHostingTests` bei 280, 320, 768 und 1.024 Punkten ausführen. Kein „Unbalanced calls to begin/end appearance transitions“ während der Suite oder mit Bezug zu einem Rückblick-Controller im gesamten Log. Andere Übergangsmeldungen gesondert ausweisen.
- In `MovieNightCompletionLayoutTests/realFieldsAndFeedbackGrowWithinTheOfferedWidth` müssen die sechs Kombinationen aus drei Breiten und zwei Schriftgrößen das verwendete Symbol auflösen. Alle drei Methoden von `MovieNightCompletionFormWindowTests` müssen weiterhin bestehen. Keine Meldung über das fehlende Symbol im Log.
- Der Unit-Lauf behält 2.876 Methoden. Die UI-Gruppen von PR09 bleiben separate frühere Belege. Ein optionaler UI-Einzelbeleg ist `MovieNightCompletionUITests/testExplicitNoMovieFinishesWithoutARatingAction`.
- Messprobe, Messreihe und regulärer Full-Lauf sind bis nach der Arbeit an den weiteren Roadmappunkten zurückgestellt. Die frühere Aufstellung unten beschreibt den damaligen Plan.

## Historischer Eingang · PR08

Die aktuelle Eingabe stimmt mit allen 317 durch das PR08-Paket gebundenen Dateien überein. Für die folgenden Zeilen bezeichnet „bestanden“ ausschließlich den Lauf auf PR08 vor Einbau von PR09. Alle neuen nativen Ausführungen sind offen.

| Stand und Nachweis | Tatsächlicher Befund |
| --- | --- |
| PR08 · Unit · iPhone 17 Pro, iOS 26.5 | 2.866/2.866 Methoden laut Summary. 2.865 Swift-Testing-Methoden und ein gehosteter XCTest im Protokoll, 313/313 ausgewählte Kennungen einschließlich 24 neuer. 3.464 Ausführungen durch 837 Varianten bei 239 parametrisierten Methoden. Kein separater Unit-Testbaum im gelieferten Satz. |
| PR08 · UI · iPhone 17 Pro, iOS 26.5 | 26/26 im vollständigen Baum, keine Auslassung. |
| PR08 · UI · iPad Pro 13 Zoll M5, iOS 26.5 | 20/20 im vollständigen Baum, keine Auslassung. |
| PR08 · Umgebung | Alle drei Beobachtungen Deutsch → Deutsch, jeweils null einschlägige CFPreferences-Zeilen. Kein Diagnosefehler 72, Runnerneustart oder Absturz. Keine gemeldete Laufzeitwarnung oder Compilerwarnung in den geänderten Dateien. |

Drei verweigerte Provider-Leseversuche im Unit-Protokoll mit NSItemProviderErrorDomain −1000 und darunter Cocoa 3072 gehören zu den Abbruchprüfungen. Zwei CA-Startmessmeldungen am iPad sowie vorhandene invalidDigitCount-Hinweise sind getrennte Diagnosebefunde. Daraus folgen keine Rückblickzeiten und keine Aussage über die native Systemfreigabe.

## Funktionsmatrix zum Einbau von PR09

Die genannten Methoden sind konkrete Belege. Die vollständige Identitätsliste der Lieferung steht in PR09_KENNUNGEN.json. Die Schreibweise lässt Parameterlisten weg.

| Funktion | Produktiver Anschluss | Methode | Befund |
| --- | --- | --- | --- |
| PR01 · Datum und Grenze | YearInReviewCalendar, YearInReviewSource | YearInReviewCalendarTests/sameInstantCanBelongToDifferentYears | PR08 bestanden |
| PR01 · ausstehende lokale Änderungen | MovieStore, YearInReviewSource | YearInReviewStoreTests/onlyAcceptedLocalWritesChangeContributions | PR08 bestanden |
| PR02 · Jahr, Monat, Nenner | YearInReviewClubCalculator | YearInReviewClubCalculatorTests/annualAndMonthlyTotalsWeightIndividualNumbersOnce | PR08 bestanden |
| PR03 · Jahreswahl im Fenster | YearInReviewOpening, YearInReviewModel | YearInReviewModelWindowTests/ownersSharePublicationsButKeepTheirOwnYearsAndReusableIndex | PR08 bestanden |
| PR03 · Statistik und Rückkehr | YearInReviewDestination | YearInReviewUITests/testReturnKeepsStatsFiltersAndDisclosure | PR08 beide Geräte bestanden |
| PR04 · eigene Filme und Noten | YearInReviewPersonalCalculator | YearInReviewPersonalCalculatorTests/personalHistoryKeepsContributionsAndNumericDenominatorsSeparate | PR08 bestanden |
| PR05 · gleicher Stichtag | YearInReviewComparisonCalculator | YearInReviewComparisonTests/clubUsesEightNumbersFromThreeFilmsAndSixFromThePriorThree | PR08 bestanden |
| PR05 · zweiter Einstieg | YearInReviewOpening, AppRatingHandoffCoordinator | YearInReviewClubHandoffTests/aFailedCheckpointKeepsTheEditorAndRetryStillWaitsForBothDismissals | PR08 bestanden |
| PR06 · Freigabe und Positivliste | YearInReviewCardProjector | YearInReviewCardPrivacyTests/unmodifiedHistoryDefaultsAndIndependentOptInsMatchTheEntireCard | PR08 bestanden |
| PR07 · tatsächlich dekodierte PNG | YearInReviewCardPNG, YearInReviewTicketDrawing | YearInReviewPreviewPNGTests/clubRendersBaseDefaultAndFullCardsForFiveFilms | PR08 bestanden |
| PR08 · zurückgehaltene Datenanfrage | YearInReviewShareItem, YearInReviewShareSession | YearInReviewShareItemTests/bothPerspectivesHaveOnePNGAndExactlyTheDisplayedBytesEvenOnDelayedRead | PR08 bestanden |
| PR08 · beide Perspektiven und größte Schrift | YearInReviewShareButton, YearInReviewShareSession | YearInReviewShareUITests/testClubSharesOnlyTheCheckedPreviewAtLargestText und YearInReviewShareUITests/testPersonalSharesOnlyTheCheckedPreviewAtLargestText | PR08 beide Geräte bestanden |
| PR09 · Jahreswechsel, Offlinezustand und Reinheit | MovieRatingFlowSession, MovieRatingContinuationModel, MovieDetailPersonalInfoEditor, YearInReviewOpening | YearInReviewJourneyTests/backlogCompletionDraftAndPendingRatingStayInTheirWatchedYearAcrossRestarts | Unit offen |
| PR09 · Club bis lokale Übergabe, erneut ab Statistik | YearInReviewDestination, YearInReviewShareSession | YearInReviewJourneyUITests/testClubToPersonalCardAndFreshStatisticsEntryUseTheSameHistory | iPhone und iPad offen |
| PR09 · Profil und spätes Rendern | YearInReviewPreviewSession | YearInReviewInterruptionTests/equalNamedProfilesCannotReplaceTheSharedPreviewWithALateRendering | Unit offen |
| PR09 · A → B → A mit zurückgehaltener Lieferung | YearInReviewShareSession | YearInReviewInterruptionTests/sameGroupAndProfileNamesCannotReopenAPendingPNGReadAfterReactivation | Unit offen |
| PR09 · konkurrierende Fenster | AppRatingHandoffCoordinator, YearInReviewOpening | YearInReviewInterruptionWindowTests/aHeldClubEntryCannotAdoptOrDismissTheOtherWindowsPersonalShare | Unit offen |
| PR09 · Berichte und leere Seite | YearInReviewContentView, YearInReviewComparisonView | YearInReviewHostingTests/reportsComparisonsEmptyAndUnavailablePagesScrollInBothPerspectives | Vier Breiten offen |
| PR09 · Editor und Fehler | YearInReviewCardEditorView | YearInReviewHostingTests/choicesCancellationRetryAndTitleCorrectionStayReachable | Vier Breiten offen |
| PR09 · Freigabe und Rückkehr | YearInReviewPreviewView, YearInReviewShareButton | YearInReviewHostingTests/approvedImageReadbackShareAndFailureRemainReachable | Vier Breiten offen |
| PR09 · Messmodus | YearReviewMeasurementCommand | YearInReviewMeasurementTests/receiptBindsEveryPhaseToOneRunSizeSessionAndSimulator und YearInReviewMeasurementTests/conflictingIncompleteOrMisroutedCommandsDoNotGrantAccess | Unit offen |
| PR09 · unveränderte Sammlung | PerformanceCollection, YearInReviewSource | YearInReviewMeasurementTests/smallCollectionHasOneYearAndNoMappableGenres | Unit offen |
| PR09 · Intervalle, Korrektur und Zähler | YearInReviewWork, MovieDetailPersonalInfoEditor, YearInReviewPreviewSession | YearReviewPerformanceUITests/testYearReviewMeasurement | Quick und Full getrennt offen |

[PR03 FIX01 und FIX02](TMC_RUECKBLICK_PR03.md) betrafen Dezimaldarstellung und Erreichbarkeit des Kinofilters. [PR07 FIX01 bis FIX03](TMC_RUECKBLICK_PR07.md) betrafen den Import im Testtarget, PNG-Aufbau, Lesefassung und das Scrollen zu Karteneinstieg und Filmzahl. Die 23/24 mit anschließendem gezieltem 1/1 auf dem iPhone bleiben zwei frühere Läufe. Der vollständige PR08-Nachweis liegt separat vor.

## Ursprüngliche Abnahmereihenfolge auf dem Mac

1. Debug und Unit im iOS-Simulator mit DataSafety. Erwartet sind 2.876 unterschiedliche Methoden, darunter alle 380 der gezielten Liste. Das sind 313 bisherige, 57 weitere Bestandsprüfungen sowie zehn neue Methoden. Parametrisierte Ausführungen separat zählen. Keine neue Compilerwarnung.
2. PRUEFEN.command mit iphone. Alle 20 Rückblickmethoden plus zehn Regressionen für Tabzustand, Kontext, Monatswechsel, Club und schmale Darstellung. 30/30 erforderlich.
3. PRUEFEN.command mit ipad. Dieselben 20 Rückblickmethoden plus alle 13 breitenabhängigen Methoden aus Navigation, Kontext, Einstellungen und Club. 33/33 erforderlich. iPad im Querformat, Fenster mindestens 900 und Dashboard mindestens 720 Punkte breit. Die schmalen Varianten haben ihren eigenen iPhone-Lauf. Die übrigen UI-Methoden folgen im Gesamtlauf. Der feste Standardmodus ui deckt diese Auswahl nicht ab.
4. [Rückblickmessung](../Tools/TMCYearInReview/README.md) mit 1/1 Sitzung bei 100, dann ausdrücklich 15/15 Sitzungen. Beide Ergebnis-ZIPs aufheben. Statische Vorprüfungen und 21 synthetische Werkzeugtests bestanden. Für die App sind noch keine Zeiten belegt.
5. Einmal regulär full auf dem iPhone, 2.876 Unit und 289 UI, insgesamt 3.165 Methoden. Nur exakt zugeordnete Breitenfälle dürfen dort ausgelassen sein. Bei allen 13 wären das 3.152 bestandene Methoden im Gesamtlauf und 13 eigenständige iPad-Belege. Auslassungen einzeln dokumentieren, keine Doppelsummen und kein Umdeuten in einen vollständig grünen Einzellauf.

Testbaum, Start- und Abbruchbefunde, Sprache vorher und nachher sowie CFPreferences getrennt bewerten. Eine gezielte Wiederholung der neuen UI-Reise ist als eigener Lauf mit reise gekennzeichnet. Bei Fehlern den ersten Stand behalten. Automatische Wiederholungen sind ausgeschlossen. Die Messmethode existiert nur in der Messkopie.

## Versionsgrenzen früherer Nachweise

[Abschluss PR5 bis FIX10](TMC_ABSCHLUSS_PR5_ABNAHME.md) und [Messnachtrag](TMC_ABSCHLUSS_PR5_MESSERGEBNIS.md) führen 60 Proben je damaligem Stand und getrennte Scrollprüfungen. [Empfehlungen PR11](TMC_EMPFEHLUNGEN_PR11_ABNAHME.md) führt 45 Entdecken-Proben auf FIX01 und Belege für 2.914 Methoden aus mehreren Läufen einschließlich FIX02. Davon sind 269 UI-Methoden. Der [damalige Praxischeck](TMC_EMPFEHLUNGEN_PR11_PRAXISCHECK.md) bleibt eigenständig. Keine dieser Messungen ist eine Basiszeit für PR09.
