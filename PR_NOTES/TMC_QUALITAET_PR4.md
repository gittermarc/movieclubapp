# TMC-QUALITAET – PR 4/7

## Ergebnis und Umfang

Die Settings messen ausschließlich reguläre, nicht versteckte Dateibytes in
ImageCacheStore und TMDbMetadata. SettingsCacheSizeWorker führt die synchrone
Enumeration auf einer seriellen Utility-DispatchQueue aus. Ein nonisolated-
Rechner oder eine Viewtask allein begründen diesen Executorwechsel nicht.
Die Messung legt keine Verzeichnisse an und verändert keine Datei.

SettingsCacheMeasurement trennt complete, partial und failed. Fehlende
Verzeichnisse sind vollständig gemessene null Bytes. Nicht lesbare Verzeichnisse,
Enumerations- und Attributfehler bleiben als Fehler sichtbar. Teilwerte heißen
Mindestens; eine fehlgeschlagene Messung heißt Nicht verfügbar. Eine ausdrückliche
Wiederholung ist möglich. Formatierung und UI-Zustand bleiben MainActor-isoliert.

SettingsCacheService teilt laufende Reads pro Prozess. beginMeasurement vergibt
vor einer Suspension einen Request mit Task, UUID und Generation. Jede Ansicht
besitzt zusätzlich eigene Lifecycle- und Requestkennungen im
SettingsCacheViewModel. Alte Abschlüsse dürfen weder Wert noch Loader ändern.
Verschwindet das letzte Fenster, wird seine alte Messung entwertet; ein verbleibendes
Fenster behält seine gemeinsam benötigte Arbeit. Unbegonnene entwertete Queuejobs
werden übersprungen. Bereits laufende synchrone Reads dürfen fertiglaufen, ihr
Ergebnis verliert aber die Veröffentlichungsrechte. Es gibt kein Polling und
keine Messung durch Suche, Resize oder Bodyauswertung.

Bereinigungsannahme, Doppeltapsperre und prozessweite Messentwertung erfolgen
synchron vor dem ersten Await. Der Service führt die vorhandene Reihenfolge
ImageCacheStore, MemberAvatarImageCache, TMDbMetadataCacheFileStore und URLCache
zu Ende, auch nach Schließen des auslösenden Fensters. Erst danach folgt eine
neue gemeinsame Messung. Der Bestand wird niemals pauschal null gesetzt.
Bereinigung ausgeführt meldet nur den durchlaufenen best-effort-Ablauf;
Void-APIs bestätigen weder atomaren Erfolg noch einen dauerhaft leeren Cache.
Die Messung ist ebenfalls eine zeitlich veränderliche Momentaufnahme.

Der Liveadapter prüft die Runtime vor der Live-Singletoninitialisierung, vor
neuen Reads und erneut innerhalb der tatsächlichen Queuearbeit. Isolierte Hosts
verwenden einen konstant fehlgeschlagenen Leser und eine ressourcenfreie Aktion.
Die Runtimepolicy selbst bleibt unverändert. Bereits begonnene Betriebssystem-
Dateizugriffe können bei späterer Isolation nicht rückwirkend aufgehoben werden.

## Regressionen und erhaltene Grenzen

22 neue native Tests ergänzen unveränderte bestehende Tests:

- 8 Messstatus-/Dateiumfangstests einschließlich Teilfehler, echter ungültiger
  Cachepfade, fehlender Roots, Overflow, Hiddenfiles und bytegleicher Originale.
- 3 Workertests für echte Off-Main-Enumeration ab MainActor, verfügbarem
  MainActor während eines gehaltenen Reads und verworfene Queue-/Laufaufträge.
- 3 Servicetests für gehaltene alte Reads, Bereinigung, neue Reads, alten
  Abschluss zuletzt beziehungsweise während eines neueren Reads und Doppeltaps.
- 7 Viewmodeltests für Lifecyclewechsel, Wert und Loader, zwei Fenster,
  geteilte Reads, Fensterverlust, fortgesetzte Bereinigung und Fehlerdarstellung.
- 1 Dateisystemintegration mit den tatsächlichen lokalen Lösch-APIs: 20 alte
  Bytes werden bereinigt, ein injizierter lokaler Download erzeugt 23 neue Bytes,
  die folgende Messung zeigt 23. Avataroriginale, Filme, Ratings, Entwürfe und
  Journale behalten exakt ihre Bytes. URLCache und alle Instanzen sind lokal.

Die zwei bestehenden SettingsCacheSizeCalculatorTests einschließlich
12 + 8 = 20 Bytes und fehlender Verzeichnisse bleiben bytegleich. Neue Tests
benutzen ausschließlich temporäre Roots und injizierte Leser/Aktionen. Sie
verwenden weder Live-Singletons noch produktive Defaults oder Netzaufrufe.
Keine Sprach-, Locale- oder Systemeinstellungen werden geschrieben.

PR 1–3, sämtliche übrigen Quell-/Testdateien, Projekt-/Build-/Signing-/Sprach-/
Concurrencyeinstellungen und Fachverträge bleiben erhalten. CloudKit,
Sichtungsdaten, Domain-Stores, Ratings, Navigation und Refresh ändern sich nicht.
Bildcachewartung und Lösch-API-Neuentwicklung gehören nicht zu diesem PR.

## Native Abnahme – noch auszuführen

1. Patchprüfung und Installation gemäß README im ZIP durchführen; den
   ausgegebenen Backupordner für einen möglichen Rollback aufbewahren.
2. Vorhandenes filmfreaks-Scheme in Xcode unverändert verwenden. Debug und
   Release bauen, Warnungen prüfen. Alle fünf neuen Settings-Testsuiten und
   SettingsCacheSizeCalculatorTests ausführen; anschließend die vollständige
   bestehende Unit-/UI-Suite. Es wurden keine Tests deaktiviert oder abgeschwächt.
3. Einstellungen mit kleinem und großem Cache öffnen, sofort scrollen und
   suchen. Der Größenloader darf die Bedienung nicht blockieren. Die Anzeige
   muss ihren Umfang als Bild-/Metadatencache erklären; VoiceOver liest den
   aktuellen Zustand. Kleine Breite und große Accessibility-Schrift prüfen.
4. Während einer gehaltenen Messung Settings schließen und wieder öffnen.
   Den alten Abschluss vor und nach dem neueren Read freigeben: Nur die neue
   Messung und deren Loader dürfen wirksam sein. Die injizierten Tests bilden
   diese Reihenfolgen ohne Sleeps nach.
5. Zwei Settingsfenster öffnen. In einem Fenster bereinigen und die Aktion
   dort sowie im zweiten Fenster erneut versuchen: genau eine Aktion, beide
   alten Werte entwertet. Das auslösende Fenster währenddessen schließen;
   das andere Fenster muss nach Abschluss neu messen können.
6. Nach Bereinigung sofort Filmcover nachladen. Ein gemessener Nichtnullwert
   ist zulässig. Teil-/Lesefehler in isolierter Fixture prüfen: verständlicher
   Hinweis und Wiederholung, kein vermeintlich erfolgreich leerer Cache.
7. Avataroriginale, Filme, Bewertungen, Entwürfe und Journale vor/nach dem
   temporären Integrationstest bytegleich prüfen. Bestehende Bewertungs- und
   Navigationsabläufe sowie PR-1–3-Abnahmen unverändert beibehalten.

Hier fehlen Swift, Xcode, Apple-SDK und Simulator. Native Typprüfung, Builds,
Warnungsfreiheit, sämtliche Swift-/UI-Tests und Geräte-/VoiceOverabnahme sind
deshalb ausdrücklich nicht als ausgeführt bestätigt. Die tatsächlich
ausgeführten Prüfungen stehen in VALIDATION.md im Lieferpaket.

## Committext

fix(settings): measure cache size off main with lifecycle-safe invalidation
