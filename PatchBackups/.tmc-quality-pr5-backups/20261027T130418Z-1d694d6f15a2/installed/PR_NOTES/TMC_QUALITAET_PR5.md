# TMC-QUALITAET – PR 5/7: inkrementelle Bildcachewartung

## Änderung

ImageCacheStore bleibt der einzige Actor für Raw-Daten, DataFlights und
BitmapFlights. Sein flüchtiger ImageCacheDiskInventory hält Dateipfad, logische
Dateibytes und letzten Diskzugriff. ImageCacheDiskAccess ist eine kleine
synchrone, injizierbare Dateigrenze; die Liveimplementierung verwendet dieselben
SHA256-Dateinamen mit .img im bisherigen Cacheverzeichnis. Keine Indexdatei,
Migration, zweite Pipeline oder Originalkopie je Pixelvariante entsteht.

## Arbeit und Reihenfolge

- Erst ein zulässiger Write oder Diskhit benötigt die vollständige Inventur.
  Sie wird höchstens einmal je Instanz/Epoch versucht. Erfasst werden reguläre,
  nicht versteckte Dateien unmittelbar im Bildcache; Symlinks und Unterordner
  sind keine Wartungskandidaten. Ein Fehler macht die Inventur unverfügbar und
  sperrt weitere Diskwrites bis zur nächsten Epoch. RAM/Netz bleiben nutzbar.
- Erfolgreiche atomare Writes ersetzen den bekannten Bytewert exakt. Diskhits
  übernehmen ihre gelesene Größe und aktualisieren Recency. Der RAMhit allein
  verursacht keinen Dateizugriff. Recency verwendet max(bisheriges Datum, Uhr),
  damit eine rückwärts laufende Uhr den Eintrag nicht künstlich altern lässt.
  Das Dateidatum wird best effort gespeichert; der In-Memory-Wert gilt auch
  dann, wenn das Setzen dieses Attributs scheitert.
- Nur bei bekanntem Budgetdruck wird nach Datum aufsteigend sortiert. Bei
  gleichem Datum entscheidet der lexikografisch kleinere Dateiname zuerst.
  Die Sortierung liest keine Attribute. Jeder Kandidat wird höchstens einmal
  pro Anlass versucht, bis das Budget eingehalten ist oder die Liste endet.
- Erst eine bestätigte Löschung entlastet den Index. Nach Fehldelete oder
  fehlgeschlagenem Read eines bekannten Pfades wird höchstens dieser eine Pfad
  frisch geprüft, einschließlich Verwerfen gecachter URL-Ressourcenwerte.
  Bestätigte Abwesenheit entfernt ihn; tatsächlich gelesene Größen korrigieren
  ihn. Unbekannte Fehler behalten den Bestand. Es gibt keine erneute Inventur,
  Hintergrundschleife oder automatische Wiederholung. Fremde neue Dateien
  nach der Initialinventur sind ohne Zugriff nicht beobachtbar; ein Clear
  eröffnet die nächste vollständige Inventur.

Das Standardbudget bleibt 250 MiB; kleinere Budgets bleiben injizierbar.
Null Budget und ein einzelnes Bild größer als das Budget überspringen Write,
Inventur und Ausdünnung für diesen Download. Andere vorhandene Bilder bleiben
dabei erhalten. Die Daten erreichen RAM und Verbraucher regulär. Fehlgeschlagene
Writes verändern den bekannten Bytewert nicht und lösen keine Ausdünnung aus.
Ein nicht löschbarer Bestand kann das Budget best effort überschreiten; es wird
kein freier Platz erfunden und kein erfolgreicher Load zum Diskfehler gemacht.

## Epoch und Serialisierung

Es gibt keinen asynchron ausgelagerten Scan oder Wartungsauftrag. Inventur,
Indexänderung und tatsächliche Dateimutation laufen ohne Suspension im
ImageCacheStore. Nach Rückkehr der Quelle wird zuerst die bestehende Epoch und
DataFlight-ID geprüft; bis einschließlich Write und Trim folgt kein await.
removeAll erhöht die Epoch, beendet und entfernt beide Flightarten, leert beide
RAM-Ebenen und entfernt das Diskverzeichnis best effort. Indexreset und erneute
Verzeichnisanlage liegen im selben unterbrechungsfreien Actorabschnitt.

Damit kann kein alter Scan nach einem Clear eine neue gleichnamige Datei
löschen. Eine gehaltene alte Quelle wird vor der nächsten möglichen Wartung
abgewiesen. Ihre alten Flight-IDs dürfen weder neue Raw- noch Bitmapflights
entfernen. Schlägt das physische Clear fehl, gilt kein erfundener leerer
Diskbestand: die nächste Epoch inventarisiert die verbliebenen Dateien erneut.
Die bestehende best-effort-Semantik von removeAll wird nicht zur atomaren
Löschzusage erweitert.

## Nachweise und Abnahme

Neue isolierte Tests arbeiten mit echten temporären Dateien, injizierter Uhr,
gezielt fehlschlagender Dateigrenze und kontrollierten Quellen. Sie prüfen
Arbeitszähler und tatsächliche Dateien statt Timing: viele zulässige Downloads
benötigen eine Inventur, weitere Unterbudgetwrites keine; Kaltbestand wird
einmal aufgenommen, Druck löscht alte Dateien, Gleichstände sind eindeutig.
Ersetzung, Readrecency, Fehler, externe Entfernung, Null-/Überbudgetfälle und
Clear mit altem gehaltenem Ergebnis sind eigenständige Regressionen.
Eine zusätzliche Fixture hält die synchrone Inventur tatsächlich an, während
ein anderer Task Clear anfordert. Die aufgezeichnete Reihenfolge muss zeigen:
Inventurende und alter Write, Clear, danach zweite Inventur und neuer Write
unter demselben Hashnamen. Clear kann den gehaltenen Actorabschnitt nicht
überholen. Insgesamt sind 19 Testfunktionen mit 20 Fällen ergänzt.

PreparedImageCacheTests, PosterImageAdmissionTests,
PosterImageRequestCompatibilityTests, ClubHomeImageLayoutTransitionTests und
MemberAvatarImageCacheTests bleiben bytegleich. Das gilt insbesondere für
Requestsharing, Verbraucherabbruch, mehrere Größen, Downsampling und verspätete
Raw-/Prepared-Ergebnisse. Der Livezugriff bleibt vor sämtlichen RAM-/Diskpfaden
gesperrt, auch bei injiziertem Verzeichnis.

Native Abnahme mit dem unveränderten Scheme filmfreaks: neue
ImageCacheDisk-Tests und obige fünf Suiten ausführen, anschließend vollständige
Unit-/UI-Suite sowie Debug-/Release-Build und Warnungen prüfen. Auf einem Gerät
Poster/Avatare und Größenwechsel laden, Settingsbereinigung auslösen und erneut
laden. PR4 misst weiterhin tatsächliche Dateien unabhängig vom Index.

In dieser Umgebung fehlen Swift und Xcode. Die Swift-Tests sind ergänzt,
aber hier nicht nativ ausgeführt; keine grüne Suite oder gemessene native
Beschleunigung wird behauptet. Die Zählerassertionen definieren den
reproduzierbaren Nachweis der reduzierten Dateisystemarbeit. Tatsächlich
ausgeführte Paket-/Integritäts-/Installerprüfungen stehen in VALIDATION.md.

## Committext

perf(images): maintain disk cache inventory incrementally
