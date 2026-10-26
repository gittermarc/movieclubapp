# TMC-PLANUNG-PR 11/12 – Fehlende Metadaten kontrolliert nachladen

Stand: 26.10.2026. Grundlage ist das beigefügte Projekt nach PR 01–10.

Die vorhandenen Genre-/Laufzeitfilter können ausdrücklich fehlende oder alte
Fakten prüfen. Pro Start sind höchstens zwanzig unterschiedliche zulässige
TMDb-Filme enthalten; eine weitere Runde braucht einen neuen Tap. Der
prozessweit geteilte Planungsdienst begrenzt beide schmalen Endpunkte gemeinsam
auf drei laufende Netzrequests. Die bisherigen Detailansichten und QuickAdd
behalten ihre Besitzer und ihren Ablauf.

Der neue Facts-Key liegt im bestehenden Cache. Vollständige Details werden
wiederverwendet und durch schmale Ergebnisse nicht überschrieben. Netzwerk-
und Decodierfehler erzeugen keinen negativen Providerbeweis mehr. Alte negative
Einträge ohne Erfolgsherkunft bleiben für verbindliche Filter ungeprüft.
Die sichtbare Streamingauswahl folgt erst in PR 12.

## Kurzer manueller Abnahmeweg

1. Paket vollständig entpacken, Xcode schließen und Install_TMC_PLANUNG_PR11.command
   doppelklicken. Die Projektwurzel mit filmfreaks.xcodeproj auswählen. Bei
   abweichenden Dateien bricht die Installation vor dem ersten Write ab.
2. Projekt wie bisher in Xcode öffnen. Debug/Release, Build for Testing und die
   neuen MetadataEnrichment-/PlanningMetadata-/SelectionFilters-Tests sowie die
   bestehenden MovieMetadata-, QuickAdd- und Discoveryregressionen ausführen.
3. Roulette mit umfangreichem Backlog öffnen und Genre/Laufzeit wählen. Öffnen,
   Scrollen, Suche und Filterwechsel allein dürfen keine Netzprüfung starten.
   Fehlende Daten prüfen bewusst antippen: endlicher Fortschritt mit maximal
   zwanzig unterschiedlichen TMDb-Filmen, dann Stillstand. Erst Weitere 20 prüfen
   beginnt die nächste Runde. Die aktuelle Suche begrenzt die Priorität.
4. Dieselbe Quelle in zwei Fenstern prüfen. Gleiche laufende Anfragen teilen
   Arbeit; das Schließen eines Fensters darf die andere Prüfung nicht abbrechen.
   Während Nachladen keinen Spin starten; während Spin keine Nachprüfung starten.
   Nach tatsächlicher Pooländerung darf ein alter Gewinner nicht vorgeschlagen
   werden. Gefilterte und ausdrücklich ausgewählte IDs bleiben getrennt.
5. Während angehaltener/langsamer Prüfung Suche, Quelle, Gruppe und Profil wechseln
   und jeweils zurückkehren. Keine späte Fortschritts-/Fehler-/Auswahlübernahme in
   die neue Sitzung. Abbrechen/Schließen beendet unbegonnene Arbeit. Bereits
   erfolgreich gespeicherte gruppenunabhängige Fakten bleiben wiederverwendbar.
6. Offline prüfen: verständlicher Fehler, nutzbare Teilerfolge, endlicher Abschluss.
   Bewusst wiederholen; kein automatischer Dauerretry. 429 und fehlender API-Key
   sind zusätzlich deterministisch über die isolierten Transportsuiten prüfbar.
7. Neue Filmabstimmung, gespeicherte Auswahl und Vorschlag/Bearbeiten ebenfalls
   prüfen. Keine Änderung an Sichtungsdatum, Bewertungen, Entwürfen, Presets oder
   veröffentlichten Polloptionen durch Filtern/Nachladen.
8. Schmales iPhone und iPad/Split View, Accessibility-Schrift, VoiceOver,
   Hell/Dunkel und Reduce Motion prüfen. Fortschritt/Fehler verwenden Text und
   native Controls. Danach denselben installierten Build vom Homescreen starten.

## CloudKit und Kompatibilität

Für PR 11 sind weder in Development noch Production neue Felder, Recordtypen,
Indizes, Parents oder Rechte einzurichten. Bestehende PR-01–09-Voraussetzungen
bleiben bestehen. Hier wurde keine Schemaänderung vorgenommen.

Nur lokale Metadaten erhalten einen eigenen Facts-Payload Schema 1 sowie einen
optionalen Providerherkunftswert im bisherigen Cacheumschlag. Alte Detail- und
QuickAdd-Reads bleiben lesbar. Alte negative Caches werden nicht pauschal gelöscht.
Ältere Apps kennen keine verbindliche Herkunft; PR 12 muss diese stets prüfen.
Domain-Snapshot/-Journale, Sprach-/Build-/Concurrencyeinstellungen und
Projektdateien bleiben unverändert. Rollback stellt ausschließlich Quellfiles
wieder her und löscht keine Appdaten.

## Tatsächliche Prüfgrenze

Die hier verfügbaren Prüfungen sind im Lieferpaket VALIDATION.md einzeln
aufgeführt. Swift, Xcode, Apple-SDKs und Simulator fehlen in dieser Umgebung.
Die oben benannten nativen Builds, Testläufe und Geräteprüfungen sind deshalb
noch lokal auszuführen; ein erfolgreicher nativer Build oder gemessener
Performancegewinn wird nicht behauptet.

Commit: feat(planning): fehlende Filtermetadaten kontrolliert nachladen
