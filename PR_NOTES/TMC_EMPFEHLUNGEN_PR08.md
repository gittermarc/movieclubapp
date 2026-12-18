# Empfehlungen 08/11 · Vorschläge ausblenden und wieder einblenden

Stand 18.12.2026 · The Movie Club · App, Target und Scheme `filmfreaks`

Marc hat die ausgeführten PR07-Prüfungen als bestanden gemeldet.
Alle 861 Eingangshashes stimmen überein. Das persönliche Xcode-Fenster
bleibt im Zustand des gelieferten Projekts. Die vorherigen Korrekturen,
Messmatrix und Testzeitgrenzen bleiben erhalten.

## Bedienung

In der ersten Empfehlungsreihe das Kartenmenü öffnen und „Für mich
ausblenden“ wählen. Das gilt im aktuellen Profil der Gruppe auf diesem
Gerät, auch für Abwechslung und „Mehr wie dieser Film“. In beiden
Detailansichten gibt es dafür ein eigenes Vorschlagsmenü. Die normale
Suche, andere Reihen und bewusst aufgenommene Filme bleiben zugänglich.

Die direkte Rücknahme bleibt über der Suchliste oder unter dem
Detailinhalt stehen. Auch bei der letzten Karte gilt keine Zeitgrenze.
Sie gehört zur zuletzt bestätigten Aktion dieses Hosts und der
ursprünglichen Ansicht. Nach einem Wechsel oder Neustart führt der
Weg über Einstellungen → Ausgeblendete Empfehlungen. Dort lassen sich
einzelne Titel auch offline wieder einblenden.

## Betroffene Typen und Tests

| Anschluss | Prüfungen im Simulator |
| --- | --- |
| `MovieFeedbackSnapshot`, `MovieFeedbackVisibility`, `MovieFeedbackStore`, `MovieFeedbackActions` und `MovieFeedbackStatusView` | `MovieFeedbackActionsTests` und die PR07-Suiten prüfen zwei Fenster, gehaltene Bestätigung, fehlendes Readback, Retry, Änderungs-ID, Perspektiv- und Profilwechsel sowie die letzte Rücknahme. |
| `MovieDiscoveryStoredResponse`, `MovieDiscoveryResultFilter` und der bestehende `MovieRecommendationPool` | `MovieDiscoveryResultFilterTests` prüft Ausblendung, Dubletten, Mitgliedschaft und Nachrücken vor dem Limit. `MovieRecommendationRanker` und Formel bleiben unverändert. |
| `MovieSearchDiscoveryBinding`, `MovieSearchClubProjection`, `MovieSearchClubJob` und `MovieSearchViewModel` | `MovieSearchViewModelProgressRaceTests` mit beiden Feedback-Erweiterungen hält Ranking und echte Dateibestätigung an. Prüft alte, neue, teilweise und Ersatzantworten, zwei Fenster, andere Person, Lesefehler, letzte Karte, beide Modi und Perspektiven ohne neue öffentliche Anfrage. |
| `MovieSearchView`, `MovieSearchDiscoveryItem`, `MovieSearchClubCards`, `MovieSearchCardActionsView` und `MovieFeedbackHideMenuItem` | `MovieSearchActionContextTests` samt Erweiterung prüft überholte Menüs, geöffnete Details, Gruppenrückkehr sowie direkte Suche und Aufnahme trotz Ausblendung. Nach Rücknahme bleibt die normale Backlogprüfung wirksam. |
| `MovieDetailView`, `SearchResultDetailView`, `MovieDetailRecommendationFeed`, `MovieRecommendationsPresentation`, `MovieRecommendationsSectionView` und `MovieRecommendationCardView` | `MovieRecommendationsPresentationTests` und `SearchResultDetailContextTests` prüfen beide Quellen, vollständige Seite, Filmreihen, letzte Karte, Quellenwechsel, Profilverlust, Aufnahme und ersetztes Detail. `MovieWatchedDateLifecycleTests` und `MovieWatchedDateMetadataLifecycleTests` bleiben Regressionen. |
| `SettingsView`, `SettingsSections`, `SettingsSearchSection`, `SettingsDestination` und `SettingsHiddenRecommendationsView` | `SettingsSearchSectionTests`, `SettingsHiddenRecommendationsTests` und `SettingsCacheClearFilesystemTests` prüfen Schlagwörter, lokale Bezeichnungen, leere Datei nach Neustart, alte Zeile, Fehler, einzeln wiederholen und bytegleichen Erhalt beim Cacheleeren. |

Die lokale `MovieSearchFeedbackWindow` verwendet die bestehende
synthetische Clubhistorie und die PR07-Datei im Testverzeichnis.
Die beiden neuen `MovieFeedbackUITests` verwenden die echte Shell,
die lokalen PR05-Seiten und die vorhandene DataSafety-Sitzung.
Der Schalter `-shell-ui-recommendations-feedback` aktiviert einen
lesenden DEBUG-Nachweis. `missing`, `saved-1` und `saved-0` kommen aus
dem Store. Weder bei der ersten Ausblendung noch nach einem Neustart
wird die Liste vorgegeben. Die separate Bewertungsfixture und der
native Detailhost verwenden ihre eigenen isolierten Wurzeln.

## Offene Mac-Prüfung

1. Nach der Installation `Tools/TMCSimulator/TEST.command` im Projekt
   starten, `unit` und einen dedizierten iOS-Simulator wählen. Das umfasst
   die genannten Unit-Tests, PR07 und die bisherigen Referenzsuiten.
2. `SUCHE.command` im Lieferordner doppelklicken, den aktualisierten
   Projektordner und einen dedizierten iPhone-Simulator wählen. Erwartet
   werden 19 von 19 UI-Fällen. Für eine gezielte Wiederholung startet
   `./SUCHE.command --ausblenden` nur die zwei neuen Fälle.
3. Im ersten Fall „Blaue Stunde“ ausblenden. Die ID 951013 rückt nach,
   „Rückgängig“ stellt die ursprünglichen zwölf Filme her. Erwartet sind
   eine Subscription, drei Quellenabrufe und ein leerer Backlog.
4. Im zweiten Fall dieselbe Testsitzung neu starten. „Blaue Stunde“
   fehlt in den Empfehlungen, bleibt in „Beliebt“ sichtbar und wird
   über die Einstellungssuche wieder eingeblendet. Beim zweiten
   Neustart bleibt `saved-0` erhalten. Ein alter Rücknahmeknopf darf
   nach einem Neustart nicht erscheinen.
5. Zusätzlich in der isolierten Shell beide Details, letzte Karte,
   schmale Breite, große Schrift, VoiceOver und den Einstellungsweg im
   Sheet prüfen. Der Rücknahmeknopf muss vollständig erreichbar sein.
   Danach das Profil wechseln und prüfen, dass die alte Aktion nicht
   mehr ausgeführt werden kann.

Nur Debug, `TMC-Deutsch`, DataSafety und lokale Abhängigkeiten verwenden.
Kein physisches Gerät, kein Live-Start, keine produktiven Dateien,
Defaults oder Webdienste. Keine globale Sprachänderung. Bei einem
offenen Umgebungsvergleich die Beobachtung getrennt vom Testbaum
auswerten. Bei Fehlern `TMC-UI-Ergebnis.zip` oder `summary.json`,
`tests.json`, `observation.json` und `xcodebuild.log` zurückgeben.

[Fachlicher Vertrag](../Contracts/MOVIE_RECOMMENDATIONS_CONTRACT.md)
