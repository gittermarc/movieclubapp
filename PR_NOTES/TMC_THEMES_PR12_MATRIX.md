# TMC-Themes · Abnahmematrix für PR 12

Stand 22.12.2026 · [Änderungen und Prüfergebnisse](TMC_THEMES_PR12.md) · [Praxischeck](TMC_THEMES_PR12_PRAXISCHECK.md)

## Auswahl nach Gerät

Alle Angaben zur Ausführung sind Sollwerte für den gelieferten Stand. Ausführung, Warnungen und Sichtbefunde für PR 12 stehen auf allen Apple-Zielen aus.

| Wahl im Prüfstarter | Ziel | Soll | Ist |
|---|---|---|---|
| 1 · `unit` | iPhone, geeigneter iOS-26-Simulator | Gesamtes Target, 829 Suiten, 3.380 Methoden, 4.171 Ausführungen mit Varianten | offen |
| 1 · `unit` | iPad, ergänzender Hostingvergleich | Gleiche vollständige Auswahl, besonders beide Fensterbreiten und Kontrast | offen |
| 2 · `ui-iphone` | iPhone im Hochformat | 20 gemeinsame und 2 gerätespezifische Methoden, zusammen 22 | offen |
| 3 · `ui-ipad` | iPad im Vollbild ab 900 pt Breite, bei Bedarf quer | 20 gemeinsame und 4 gerätespezifische Methoden, zusammen 24. Breitenwechsel in der lokalen Testszene | offen |
| 4 · `build-debug` | iOS-Simulator | `filmfreaks` in Debug, Exit 0 und Warnvergleich | offen |
| 5 · `build-release` | iOS-Simulator | `filmfreaks` in Release, Exit 0 und Warnvergleich | offen |
| Praxis | iPhone und iPad getrennt | 16 Vergleichsbilder und 2 Neustartbilder je Gerät prüfen, VoiceOver und Material am Gerät beurteilen | offen |
| Zwei Szenen | iPad | Zwei echte Fenster mit verschiedenen Zielen, Spalten- und Fokuswechsel | offen |

Die Wahl 1 nutzt `-only-testing:filmfreaksTests`. Die 3.055 nicht parametrisierten Methoden und die 1.116 Varianten der übrigen 325 Methoden ergeben 4.171 Ausführungen. Der Starter prüft das normale Debug-Simulatorziel mit dem vorhandenen Plan `TMC-Deutsch`. Ein gesonderter Messbuild mit `TMC_FILMJAHR_VISUAL` gehört nicht dazu. Die beiden Build-Modi führen nur `build` aus.

Die Dateiprüfung berücksichtigt 1.066 Swift-Quellen des Unit-Targets und `filmfreaks/RatingDisplayMode.swift` für die Fallzahl. `Pruefung/Unit.json` im Lieferordner enthält sämtliche Methoden, Variantenanzahlen und Quellprüfsummen. Syntaxbaum und unabhängige Deklarationssuche ergaben dieselbe Auswahl. Der Starter prüft die Quellstände vor dem Lauf. Xcode muss die tatsächliche Ausführung noch bestätigen.

## Unit und Hosting

Auszug aus der vollständigen Auswahl. Der Dateipfad ist relativ zum Ordner mit `filmfreaks.xcodeproj`. Alle folgenden Fälle sind für PR 12 nativ offen.

| Methode | Datei | Ausführungen |
|---|---|---:|
| `ThemeArchiveJourneyTests/legacyDefaultsAndAllSixDesignsKeepIndependentValuesUntilCompleteReset` | `filmfreaksTests/Settings/Appearance/ThemeArchiveJourneyTests.swift` | 1 |
| `ThemeWindowTests/sharedDisplayKeepsBothDestinationsAndOnlyTheOwningWindowCanRevokeExport` | `filmfreaksTests/Settings/Appearance/ThemeWindowTests.swift` | 1 |
| `ClubHomeThemeTests/establishedNightActionFollowsVisibleReadingOrder` | `filmfreaksTests/ClubHome/ClubHomeThemeTests.swift` | 2 |
| `AppearancePresetRatingModeTests/everyPresetPreservesBothRatingModesAndIsRecognizedAfterReload` | `filmfreaksTests/Settings/AppearancePresetRatingModeTests.swift` | 1 |
| `AppearanceContrastTests/allManualAccentPreferencesRemainReadableWithoutChangingTheChoice` | `filmfreaksTests/Settings/Appearance/AppearanceContrastTests.swift` | 1 |
| `AppearanceContrastTests/manualAccentRetainsPassingColorsAndRepairsBothExtremes` | `filmfreaksTests/Settings/Appearance/AppearanceContrastTests.swift` | 1 |
| `AppearanceContrastTests/primaryButtonsHaveTheExpectedContrastAndWhiteOnGoldWouldFail` | `filmfreaksTests/Settings/Appearance/AppearanceContrastTests.swift` | 1 |
| `AppearanceContrastTests/solidSurfacesAndCompositedSeparatorsMeetTheirRoleThresholds` | `filmfreaksTests/Settings/Appearance/AppearanceContrastTests.swift` | 1 |
| `ContentActivitySourceBindingTests/coalescedAppearanceChangesDoNotRebuildActivityButRatingModeDoes` | `filmfreaksTests/Content/ContentActivitySourceBindingTests.swift` | 1 |
| `MovieSearchThemeDiscoveryTests/bothPerspectivesKeepTheFreshReadAndAnchorsAcrossAppearanceWrites` | `filmfreaksTests/MovieSearch/Discovery/MovieSearchThemeDiscoveryTests.swift` | 1 |
| `MovieSearchThemeDiscoveryTests/providerRegionAndForceStillReachTheBoundLoaderOnceEach` | `filmfreaksTests/MovieSearch/Discovery/MovieSearchThemeDiscoveryTests.swift` | 1 |
| `CollectionExportHostingTests/choicesStatusAndPreparedFilesRemainReachable` | `filmfreaksTests/CollectionExport/CollectionExportHostingTests.swift` | 5 |
| `YearInReviewStoryContrastTests/textAndButtonColorsRemainDistinctOnTheSolidStageSurfaces` | `filmfreaksTests/YearInReview/Acceptance/YearInReviewStoryContrastTests.swift` | 1 |
| `DataSafetyHostedXCTestTests/testHostWasIsolatedBeforeConstructingTheApplication` | `filmfreaksTests/Persistence/DataSafetyHostedXCTestTests.swift` | 1 |

Der Farbtest löst Hell und Dunkel bei normalem und höherem Kontrast sowie mit und ohne reduzierte Transparenz auf. Halbtransparente Trennlinien werden auf ihrem Hintergrund berechnet. Text braucht mindestens 4,5 zu 1, informative Konturen mindestens 3 zu 1. Für die Originaltasten gelten rund 13,49 zu 1 und 8,27 zu 1. Das Filmjahr hat eine eigene Messung. Fotos, Verläufe und tatsächliche Systemmaterialien bleiben Teil der Sichtprüfung.

## UI-Kennungen

Für jede Tabellenzeile setzt der Starter `-only-testing:filmfreaksUITests/` vor die angegebene Kennung. Jede der 26 verschiedenen Methoden wurde im Quellstand genau einmal gefunden. Ausschlüsse der jeweils anderen Gerätefamilie werden im Ergebnis separat vermerkt. Alle Methoden sind nativ offen.

### Beide Geräte · 20

| Kennung | Datei |
|---|---|
| `ThemeJourneyUITests/testBothCinemaPresetsAcrossAllTabsInOneSession` | `filmfreaksUITests/ThemeJourneyUITests.swift` |
| `DisplaySettingsRelaunchUITests/testRedCarpetSurvivesRelaunch` | `filmfreaksUITests/DisplaySettingsRelaunchUITests.swift` |
| `DisplaySettingsRelaunchUITests/testDriveInReopensSelectedAtLargeTypeAndHighContrast` | `filmfreaksUITests/DisplaySettingsRelaunchUITests.swift` |
| `DisplaySettingsRelaunchUITests/testIndividualDriveInRestoresSurfaceAndFazitDespiteStaleYear` | `filmfreaksUITests/DisplaySettingsRelaunchUITests+Series.swift` |
| `DisplaySettingsRelaunchUITests/testEveryLegacyDesignDropsCinemaSurfaceAndResetRestoresAverage` | `filmfreaksUITests/DisplaySettingsRelaunchUITests+Series.swift` |
| `DisplaySettingsRelaunchUITests/testIsolatedPreferencesReturnThePreviousProcessMarker` | `filmfreaksUITests/DisplaySettingsRelaunchUITests.swift` |
| `ClubHomeThemeUITests/testPresetRoundTripKeepsNightTaskAndDashboardIdentity` | `filmfreaksUITests/ClubHomeThemeUITests.swift` |
| `ClubHomeThemeUITests/testAccessibleProposalWithCorruptPosterKeepsCalendarAndNightActions` | `filmfreaksUITests/ClubHomeThemeUITests.swift` |
| `ClubHomeThemeUITests/testMissingPosterBegunNightAndNoFilmRemainOperable` | `filmfreaksUITests/ClubHomeThemeUITests.swift` |
| `MovieLibraryThemeUITests/testBothCollectionsKeepAllLayoutsAcrossThemeChanges` | `filmfreaksUITests/MovieLibraryThemeUITests.swift` |
| `MovieLibraryThemeUITests/testNarrowAccessibleLibraryWithLongTitleAndEmptyBacklog` | `filmfreaksUITests/MovieLibraryThemeUITests.swift` |
| `MovieNightThemeUITests/testInterruptedCompletionRetainsLockedInputsAndHandsOffOneEditor` | `filmfreaksUITests/MovieNightThemeUITests.swift` |
| `MovieSearchThemeUITests/testFocusedFieldKeepsSortedResultsWithoutAnotherRequest` | `filmfreaksUITests/MovieSearchThemeUITests.swift` |
| `MovieSearchThemeUITests/testPaginationAndVisibleResultAnchorSurviveBothThemes` | `filmfreaksUITests/MovieSearchThemeUITests.swift` |
| `MovieDetailThemeUITests/testSameMovieWithoutBackdropInBothHosts` | `filmfreaksUITests/MovieDetailThemeUITests.swift` |
| `RatingEditorThemeUITests/testThemeRoundTripKeepsFocusedUnsavedReviewAndMember` | `filmfreaksUITests/RatingEditorThemeUITests.swift` |
| `StatsThemeUITests/testStyleChangeKeepsFilterAndOpensTimelineDetail` | `filmfreaksUITests/StatsThemeUITests.swift` |
| `YearInReviewAcceptanceUITests/testRedCarpetClubAndDriveInPersonalCardJourneys` | `filmfreaksUITests/YearInReviewAcceptanceUITests+Themes.swift` |
| `SettingsThemeUITests/testDisplayStorageFailurePreservesTheCurrentChoice` | `filmfreaksUITests/SettingsThemeUITests.swift` |
| `GroupThemeUITests/testBothCinemaThemesKeepGroupRightsAndSwitchOnlyToVerifiedProfiles` | `filmfreaksUITests/GroupThemeUITests.swift` |

### Nur iPhone · 2

| Kennung | Datei |
|---|---|
| `CollectionExportPhoneUITests/testPreviewAndLocalCancellationAcrossThemes` | `filmfreaksUITests/CollectionExportPhoneUITests.swift` |
| `AppShellContextVisibilityUITests/testAllFivePortraitTabsKeepContextAndTheirFirstControlsSeparatedAndOperable` | `filmfreaksUITests/AppShellContextVisibilityUITests.swift` |

### Nur iPad · 4

| Kennung | Datei |
|---|---|
| `CollectionExportPadUITests/testPreviewAndLocalCancellationAcrossThemes` | `filmfreaksUITests/CollectionExportPadUITests.swift` |
| `MovieLibraryThemeUITests/testThemedSplitRetainsSelectionAndQueryAcrossWidthChanges` | `filmfreaksUITests/MovieLibraryThemeUITests+Split.swift` |
| `ClubHomeThemeUITests/testWideNarrowWidePreservesThemedClubSlotsAndMovieSplitSelection` | `filmfreaksUITests/ClubHomeThemeUITests+Navigation.swift` |
| `AppShellSettingsAdaptiveUITests/testMaximumAccessibilityTextKeepsSettingsTabReachableInNarrowAndWideIPadWindows` | `filmfreaksUITests/AppShellSettingsAdaptiveUITests.swift` |

## Ergebnis je Lauf

Pro Gerät und Lauf das ZIP mit `Ergebnis.json` aufbewahren. Gerätetyp, Systemversion, Modus, Quellstand, Soll und Ist zusammen dokumentieren. Eine fremde Gerätefamilie, eine abweichende Simulator-ID, nicht erfolgreiche Tests oder ein unvollständiger Baum schließen ein positives Testergebnis aus.

| Befund | Feld unter `selection` | Aktueller PR-12-Nachweis |
|---|---|---|
| Fehlende Methoden | `missing` | offen |
| Übersprungen oder fehlgeschlagen | `skipped`, `failed`, `failedOrSkippedOtherNodes` | offen |
| Doppelt oder wiederholt | `duplicate`, `repeated` | offen |
| Unerwartete Ausführungen oder unbekannte Tests | `unexpectedRuns`, `unknownCount` | offen |
| Varianten und Vollständigkeit | `expectedExecutions`, `observedExecutions`, `complete` | offen |

Bei fehlendem Testbaum kennzeichnet `unavailable` die fehlende Evidenz. Kein fehlender Nachweis zählt als Nullbefund. Warnungen über `patchWarnings`, `otherSwiftWarnings`, `warningSitesOutsideUnitPR11`, `warningSitesOutsideAllBaselines` und `runtimeWarnings` prüfen. Laufzeit-, UIKit- und Umgebungsbefunde bleiben von `testsPassed` und `buildPassed` getrennt. Bei `reviewNeeded` die Fundstellen und das lokale Protokoll prüfen. Ungeklärte Wiederholungen, Abbrüche oder Warnungen vor der Freigabe auflösen und den betroffenen Lauf vollständig wiederholen.
