# TMC-PLANUNG – PR 01/12 und integrierte Vorgängerserie

## Abschluss TMC-PLANUNG-PR 01/12

Stand: 23.10.2026. Der aktuelle Quellstand enthält die neue Revisions-/Antwortbasis,
bestätigte typisierte Storewrites, Wiederaufnahme auf vorhandener Persistenz/Queue
und die lesenden Anschlüsse von Home, Kalender und Details. Kein Bearbeitungsdialog,
keine manuelle Festlegung und keine Abstimmungsmodelle aus späteren PRs.

- Fachliche Abnahme: Legacy ohne Write, neue explizite Bindungen, Zu-/Absagen nach
  Verschieben/Rückverschieben offen, Film/Notiz ohne Entwertung, No-op ohne Write,
  alte Changed-Keys-Antworten, gleiche wirksame Zahlen und automatische Einstimmigkeit.
- Persistenz-/Syncabnahme: strikter Write/Read-back, originale Annahmebelege,
  ältere Snapshots, IO-/Journalfehler, Neustart/Reparatur, geordnete schnelle Patches,
  Präfixretry, alte Event-/Antwort-ACKs und bedingte Cloudbaselinekonflikte.
- Rechtegrenzen: ursprüngliche volle Aktivierung und Mitgliedschaft, A → B → A,
  Profil-/Account-/Routingwechsel, Quellenrundlauf, keine mutierende Rückfallrolle,
  gleichzeitig laufender/angenommener Abschluss und unlesbare Abschlussabsicht.
- Datenerhalt: bestehende Abschlussstrings und fremde Cloudfelder, nil-Sichtungsdaten,
  vollständige Movie-/Rating-/Draftdateien und ihre bisherigen Queues bleiben erhalten.

Für diese Grenzen sind neue isolierte native Tests unter MovieNights/Planning
ergänzt. Bestehende Tests bleiben bytegleich. Hier ausgeführt: Swift-Grammatikvergleich
mit dem Originalstand, Quell-/Konfigurationsintegrität und Paket-/Installerprüfungen
wie im gelieferten VALIDATION.md ausgewiesen. Swift, Xcode und Simulator fehlen;
es wird kein nativer Build oder Testlauf behauptet.

Nachtrag zur lokalen Rückmeldung: App- und Testbuild sind laut Nutzer jetzt erfolgreich;
der Testlauf meldete in `confirmedChangesSurviveOldSnapshotsOmissionsRestartAndIdempotentRetry`
eine verlorene Legacy-Antwort. Der Snapshotschutz ist um die fehlende Antwortgeschichte
des geschützten Events ergänzt; die bestehende Assertion und ihre Testdatei bleiben
unverändert. Fünf zusätzliche isolierte Testmethoden mit acht Fällen prüfen beide
Entscheidungen, fehlende/leere Gruppen, ACKs, Neustart/Retry, gebundene/opaque Antworten,
vollständigen Abschluss, Gruppen-/Eventgrenzen, aktuelle Snapshots und Write-/Read-back-
Fehler. Statische und Paketprüfungen stehen im Nachtragspaket; dessen nativer Testlauf
bleibt hier mangels Xcode/Swift offen. Kein zusätzlicher CloudKit-Schritt.

Lokal offen: Debug/Release mit unverändertem Scheme, gezielte MovieNights/Planning-
Tests und komplette bisherige Unit-/UI-Suite; tatsächliche Antwortwege über Home,
Kalender und Details, Neustart/pending Sync, zwei Geräte/Fenster und Cloudkonkurrenz;
schmales iPhone, iPad/Split View, Accessibility XXXL, VoiceOver, Hell/Dunkel und
Reduce Motion. Die zwei optionalen CloudKit-Stringfelder sind manuell zuerst in
Development, danach geprüft in Production bereitzustellen. Details und Grenzen
älterer Clients: MOVIE_NIGHT_PLANNING_CONTRACT.md. Keine Schemaaktion wurde ausgeführt.

## Integrierte Vorgängerserie TMC-CLUB-ALLTAG – PR 1 bis PR 8

Stand: 23.10.2026. Alle acht PRs sind im gelieferten Quellstand integriert.
Hier fehlen Swift, Xcode und Simulator. Es wird kein bestandener nativer Build,
Testlauf, VoiceOverlauf oder Performancegewinn behauptet.

## Serienprüfung

| Nutzerergebnis | Geprüfter Quellpfad / vorhandene Regression | Tatsächliche Prüfung hier / lokal offen |
|---|---|---|
| Unbekanntes Sichtungsdatum bleibt beim Öffnen unbekannt | MovieDetailPersonalInfoEditor, MovieDetailView+Lifecycle, WATCHED_DATE_CONTRACT, MovieWatchedDate-Tests | Quellgrenze erhalten; bestehende Tests bytegleich. Native Lifecycle-/UI-Abnahme offen. |
| Abend bleibt nach seinem Beginn sichtbar | ClubHomeMovieNightFocus, zentrale Home-Zeitprojektion, MovieNight-Lifecycle-Tests | Fokusfenster und reine Zeitprojektion erhalten. Native Mitternacht-/DST-/Kalenderabnahme offen. |
| Abschluss ist nach Unterbrechung fortsetzbar | CompletionWorkflow mit accepted/movieCommitted/finished, Journal/Recovery-/Presentationtests | Vorhandener Ablauf und seine echten Persistenzgrenzen erhalten. Neustart an jeder Grenze nativ offen. |
| Film erscheint genau einmal in Gesehen | MovieStore+CompletionTransfer, stabiler Movie-Savetoken und Workflow-Idempotenztests | Transferquelle unverändert; keine neue Moviewarteschlange oder Kopie. Native Integration offen. |
| Entwurf ist aus Home fortsetzbar | RatingDraftCatalogModel, ClubRatingDraftActionResolver und vorhandener Ratinghost | Derselbe Katalog-/Draftbesitzer; Metadaten-/Admissionprüfungen erhalten. Native Home-/Neustartabnahme offen. |
| Mehrere Bewertungen können bewusst nacheinander abgegeben werden | MovieRatingContinuationModel, gemeinsamer Submissionpfad, Receipt und tatsächliche Sheet-onDismiss-Grenze | Neue Grammatik-/Quellprüfung und Paket-/Installerprüfung ausgeführt; neue Unit-/Integration-/UI-Tests geschrieben, native Ausführung offen. |

Die tatsächlich ausgeführten Prüfungen mit Ergebnissen stehen im Lieferpaket in
VALIDATION.md. Die originalen Unit-/UI-Testdateien, alle Projekt-/Scheme-/Signing-
und Concurrencyeinstellungen sowie die Domain-/Syncmodule der früheren PRs bleiben
bytegleich, soweit VALIDATION.md keine ausdrücklich genannte Präsentationsgrenze
als PR-8-Änderung ausweist. Kalender-/Roulette-, Discovery-, Statistik-, Push- und
Datenisolationsregressionen werden weiterhin vollständig ausgeführt, nicht ersetzt.

## Endgültige Nutzerabläufe

1. Unbekanntes Datum wird nur durch eine ausdrückliche Datumsauswahl geändert.
   Ein erreichter Filmabendbeginn bestätigt keine Durchführung.
2. Abend abschließen öffnet das vorhandene Formular. Erst bewusstes Bestätigen
   übernimmt einen Backlogfilm unter derselben UUID; bereits gesehene Filme behalten
   ihre Angaben. Ein angenommener unterbrochener Ablauf wird mit Fortsetzen wiederholt.
3. Film bewerten nach Abschluss öffnet den vorhandenen Ratinghost. Bewertung
   fortsetzen auf Home lädt den ursprünglichen lokalen Entwurf samt Konfliktwahl.
4. Alle fehlenden Bewertungen bleibt der Filterzugang nach Gesehen. Der zusätzliche
   Button Fehlende nacheinander bewerten beginnt einen endlichen Durchlauf der
   jetzt fehlenden eigenen Bewertungen in derselben Reihenfolge wie Home.
5. Bewertung speichern gibt nur die sichtbare Bewertung ab und lässt den Editor
   offen. Speichern & weiter kann auch im Editor einen Durchlauf beginnen. Es
   wechselt erst nach lokalem Erfolg, sauberem ursprünglichem Draftabschluss,
   letztem Checkpoint und tatsächlichem Schließen zum nächsten noch passenden Film.
6. Neuere Eingaben, lokale Fehler, Cleanupfehler oder Konflikte verhindern das
   Weitergehen. Profil-/Gruppenwechsel oder neuere globale Navigation beenden
   die alten Weiterrechte. Beim letzten Film bestätigt Speichern & abschließen
   den Abschluss über denselben Closepfad. Erfolg und Fehler schließen nicht per Timer.

## Verbleibende native Abnahme

- Mit unverändertem Scheme filmfreaks Debug und Release bauen. Die neuen
  RatingContinuation-Tests gezielt ausführen, danach die gesamte vorhandene
  Unit-/UI-Suite einschließlich Runtime-/Datenisolations- und Kalenderregressionen.
- Den obigen Serienablauf auf isolierten Testdaten durchspielen: unbekanntes
  Datum, Beginn/Mitternacht, Unterbrechung und Neustart des Abschlusses, genau eine
  Gesehen-UUID, Homeentwurf und drei ausdrückliche Abgaben inklusive Textbeitrag.
- Lokal offline/pending Sync, Schreib-/Cleanup-/Checkpointfehler, neue Eingabe
  während Save und identisch erneuerten Wert, Doppeltap, entferntes/anderweitig
  bewertetes Folgeziel, Profil-/Gruppenrundlauf und Push während Save prüfen.
  Zwei iPadfenster öffnen; globale Navigation muss beide realen Sheetenden abwarten.
- Tastatur, schmale Hochformatbreite, Accessibility XXXL, VoiceOver-Aktionsreihenfolge,
  vollständigen Gruppenreader sowie Reduce Motion/Transparency auf Gerät prüfen.
  Den identischen installierten Build über Xcode und anschließend vom Homescreen starten.
- PR 8 ergänzt keine CloudKit-Felder. Für den bereits vorhandenen Filmabendabschluss
  muss MovieNightEvent.completionPayload als optionaler String zuerst in Development
  geprüft und anschließend gezielt nach Production deployt sein. Die verbindlichen
  Einzelschritte stehen in MOVIE_NIGHT_COMPLETION_CONTRACT.md. Keine Umgebung wurde
  hier automatisch geändert. Native Prüfungen verwenden ausschließlich isolierte
  Ressourcen und lokale kontrollierte Transporte; Produktivdaten bleiben unberührt.
