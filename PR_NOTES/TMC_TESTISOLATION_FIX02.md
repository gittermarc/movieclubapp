# TMC-TESTISOLATION-FIX02 · filmfreaks

## Einordnung

Die Jahresanzeige blieb ausgeschaltet. Zunächst lieferte iOS den Prüfwert
des vorigen Starts. Beim späteren Sprachwechsel stand Englisch in der
Sprachliste des iPhones an erster Stelle. Gleichzeitig traten die
Zugriffsfehler wieder auf und der Prüfwert stimmte nicht mehr.

Der vorliegende Testplan verlangte Deutsch und Deutschland. Die einzige
Fundstelle von `-AppleLanguages` in den Swift-Dateien gehört zu einer
synthetischen Eingabe in `DataSafetyRuntimeClassificationTests`. Dort wird
kein Prozess gestartet. Es gibt keinen gefundenen Schreibpfad, der die
Sprachliste des Geräts auf Englisch umstellt. Die Reihenfolge der beobachteten
Symptome allein belegt keine Ursache.

## Bestehendes iPhone

1. Automatisierte Tests am persönlichen Gerät pausieren. Die App installiert
   lassen. Unter **Settings → General → Language & Region** Deutsch wieder an
   die erste Stelle setzen, Änderung bestätigen und das Gerät neu starten.
2. Entsperren, ohne neue Installation die App vom Homescreen öffnen und
   unter **Einstellungen → Darstellung** nachsehen. Die erste Prüfung kann
   noch auf einen während der Störung verlorenen Wert treffen. Nach kurzem
   Wechsel in den Hintergrund vollständig beenden und erneut öffnen.
3. Schalter, Prüfwert und Sprachreihenfolge getrennt vergleichen.
   Falls Englisch erneut nach vorn rückt, Zeitpunkt, iOS- und Xcode-Build
   sowie das zuletzt verwendete Testtarget festhalten. Über Apple Feedback
   Assistant einen Bericht senden, falls möglich direkt vom betroffenen
   Gerät. Kein absichtliches erneutes Auslösen auf dem persönlichen iPhone.
   Der Installer sichert Projektdateien auf dem Mac. Gerätedaten und
   Apple-Diagnosearchive bleiben beim Nutzer.

## Simulatorlauf

Nach Installation im Projektordner **Tools/TMCSimulator/TEST.command**
doppelklicken. Vorzugsweise einen eigenen, bereits deutschsprachigen
iPhone-Simulator wählen. Der Starter prüft das Ziel in den verfügbaren
iOS-Simulatoren und den Zielen des Schemes. Die normale Xcode-Zielauswahl
und der separate Performance-Runner erlauben weiterhin echte Geräte.

| Modus | Umfang |
|---|---|
| `quick` | `TransientDisplaySettingsTests`, `GroupSettingsHeaderLayoutTests`, `OptionalTailAppRefreshTests`, `DisplaySettingsArchiveTests`, `DefaultsLaunchProbeTests`, `PerformanceDefaultsCheckTests`, `DataSafetyIsolationTests` und `DisplaySettingsRelaunchUITests` |
| `unit` | Das gesamte gehostete Target `filmfreaksTests` |
| `full` | Beide Targets einschließlich der UI- und Performance-Tests |

Erst nach unauffälligem Kurzlauf zu `unit` und anschließend bei Bedarf zu
`full` wechseln. Der Starter deaktiviert die parallele Xcode-Verteilung.
Asynchrone Arbeit innerhalb eines Tests bleibt möglich. Die SwiftUI-Fixtures
erhalten deutsche Formatierung lokal. Von iOS gelieferte Beschriftungen
können von der Sprache des Simulators abhängen.

Unter `~/TMC-Simulatortests` entsteht pro Lauf ein eigener Ordner.
Für die erste Einordnung genügen **observation.json** und **summary.json**,
sofern Xcode ein lesbares Ergebnis erzeugt hat. `Tests.xcresult` und
`xcodebuild.log` für die lokale Fehlersuche aufbewahren. Bei einem
Buildfehler genügt zunächst die erste relevante Fehlermeldung. Vor der
Weitergabe Protokolle auf private Inhalte und Zugangsdaten prüfen.

- `primaryBefore` und `primaryAfter` unterscheiden de, en und andere.
  `languageOrderChanged` vergleicht die gesamte lesbare Reihenfolge an den
  beiden Zeitpunkten. Ein Wechsel während des Laufs mit anschließender
  Rückkehr kann unentdeckt bleiben. `null` bedeutet offen.
- `preferencesErrorLines` zählt nur Zeilen mit beiden Merkmalen
  `CFPrefsPlistSource` und `Path not accessible` im Buildlog. Das ist
  kein vollständiges Geräteprotokoll. Ein Wert von null Fehlerzeilen sagt
  nichts über fehlende Konsolenausgaben aus.
- Bei erfolgreicher Xcode-Abnahme bedeutet Exitcode 2 einen auffälligen
  Befund, 3 einen fehlenden Sprachvergleich. Build- und Testfehler haben
  Vorrang. Ein grüner Simulatorlauf bestätigt keine Reparatur des iPhones.

## Weniger Systemzugriffe

Die beiden großen Layouthelfer für Bewertungen und Timeline sowie weitere
reine Darstellungstests benötigen keine persistenten Domänen. Bei einmaliger
Ausführung aller zugehörigen Parameter und Schleifen entfallen rechnerisch
212 Anforderungen über den Bewertungshelfer, 34 über Timeline, 62 aus
Club-Layouts und 44 aus Statistik- und Filmabendtests. Die Summe von 352
ist eine Quelltextzählung. Sie beschreibt weder gleichzeitig offene Dateien
noch nachgewiesene Schreibvorgänge des iOS-Dienstes.

Die Laufzeitisolation, Testressourcen für echte Stores, UUID-Trennung,
Wiederanlaufprüfungen, Gruppenwahl, Anzeigeablage und der separate
PR-4-Messweg bleiben bestehen. Die Ursachenklärung auf Apple-Plattformen
bleibt offen. Die durchgeführten Offline-Prüfungen stehen im Prüfprotokoll.
