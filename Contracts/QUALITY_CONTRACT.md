# TMC-QUALITAET – verbindliche Darstellungsregeln

## Gültigkeit ab PR 1/7

Dieser Vertrag ergänzt die bestehenden Fach-, Runtime- und Bewertungsverträge.
PR 1 betrifft ausschließlich lesende Bewertungsübersichten und ihre direkten
Hosts. Weitere Qualitäts-PRs werden hierdurch nicht vorweggenommen.

## Platzangebot und Schrift

- Maßgeblich ist die tatsächlich angebotene Containerbreite, einschließlich
  Sheets, Split View und Mehrfensterbetrieb. Gerätemodell und UIScreen sind keine
  Layoutgrundlage.
- Kriterien stehen bei allen Accessibility-Schriftgrößen immer untereinander.
  Sonst sind höchstens zwei gleich breite Spalten zulässig: erst ab zweimal
  160 Punkten, mit der Caption-Schriftgröße skaliert, zuzüglich des gemeinsamen
  Zwischenraums. Kennzahlkarten verwenden dieselbe Regel mit 180 Punkten.
- Alle sieben Kriterien bleiben in ihrer bestehenden Reihenfolge vorhanden,
  auch ohne Zahlenwert. Das kleine Grid misst alle Inhalte unmittelbar; es
  besitzt keine Lade-, Scroll-, Geometriezustands- oder Persistenzaufträge.
- Kriterientitel, Namen, Kennzahlen und Beitragszahlen haben natürliche
  Zeilenumbrüche und mitwachsende Höhen. Keine einzeilige Begrenzung,
  feste Texthöhe oder Verkleinerung zur erzwungenen Einpassung.
- Mitgliedsname, Du-Kennzeichnung, Aktualisierung und Zahlenwert bleiben
  vollständig sichtbar. Ein nicht passender Mitgliederkopf stapelt sich;
  Accessibility-Schrift stapelt zusätzlich Avatar und Identität. Bestehende
  Leseaktionen können umbrechen und bleiben mindestens 44 Punkte hoch.
- Bewertungsinhalte benötigen keine horizontale Navigation. Der vorhandene
  vertikale Scrollbereich und der vollständige Rezensionenreader bleiben bestehen.

## Gemeinsame Darstellung und Accessibility

Abstände, Rundungen und Schriftentwurf kommen aus DisplaySettings; Tints aus
dem bereits übergebenen Darstellungskontext beziehungsweise der Fazitskala.
MovieRatingCardStyle teilt die vorhandene Reader-Regel: Material wird bei
reduzierter Transparenz durch secondarySystemBackground ersetzt. Erhöhter
Kontrast verstärkt Umrisse und inaktive Kriterienmarkierungen. Maßgeblich ist
MovieDetailAccessibility, einschließlich seines lokalen Test-Overrides.
Es gibt keine zweite unabhängige Reader-Oberflächenlogik.

Jede Kriterienkachel ist ein zusammenhängendes VoiceOver-Element mit Name und
tatsächlichem Wert auf der bestehenden Dreierskala, bei Gruppenmitteln außerdem
mit Beitragszahl. Fehlende Zahlen heißen Nicht bewertet beziehungsweise Kein
Zahlenwert vergeben; sie sind keine Nullwertung. Kennzahlen enthalten ihren
Titel, Wert und die zugehörige Anzahl numerischer Wertungen. Dekorative
Markierungen, Icons und bereits durch den Namen erklärte Avatare sind verborgen.

## Erhaltene fachliche und technische Grenzen

MovieRatingGroupSummary, Mitgliedergleichgewicht, Reihenfolge, Kriterien- und
Fazitskala sowie die Unterscheidung von Beiträgen und Zahlenwerten bleiben
unverändert. Reine Textbeiträge sind weiterhin vollständige Beiträge und über
denselben vorhandenen Rezensionslink vollständig lesbar. Die begrenzte Vorschau
ersetzt den vollständigen Reader nicht.

Fünf Tabs, dauerhafte Stores, View-/Navigationsidentitäten, Ratinghosts,
Entwürfe, Speichern & weiter, Checkpoints, tatsächliches Sheetende und
Mehrfenstergrenzen gelten unverändert. Keine neuen Bewertungsaktionen oder
Navigationswege, keine CloudKit-/Persistenz-/Sichtungs-/Syncänderungen und keine
Projekt-, Scheme-, Sprach-, Signing-, Deployment- oder Concurrencyänderungen.
Die beiden TMC-WARNUNGEN-83-PRs bleiben erhalten; keine Warnungsunterdrückung
oder pauschale Sendable-Ausnahme.

## Prüfung und Nachweis

Bestehende GroupSummary-, ReviewPresentation-, ScorePresentation- und
MemberSelection-Tests werden unverändert erhalten. Neue Hostingtests prüfen
280/320/768/1024 Punkte, normale und größte Accessibility-Schrift, alle sieben
Gridkinder, lange Namen einschließlich Du, Oberflächenwechsel und reine
Textbeiträge. Die Labeltests prüfen die tatsächlich von den Views verwendeten
semantischen Helfer; sie behaupten keine ausgelesene VoiceOver-Hierarchie.

Locale, Dynamic Type, Accessibility und Bildquellen werden lokal injiziert.
Eigene Testdefaults dürfen ausschließlich testbezogene Werte enthalten.
Keine persistenten AppleLanguages-/AppleLocale-Werte, Prozess-/Gerätesprache,
Systemeinstellungen, produktiven Dateien, Defaults oder Netzabfragen.

Native Typprüfung, Builds, Hostingtests, vollständige bestehende Suite und
VoiceOver-/Geräteabnahme werden nur nach tatsächlicher Ausführung bestätigt.
Die Lieferung benennt ausgeführte Checks und offene native Prüfungen getrennt.

## Erweiterung ab PR 2/7: Timelinekarten

Die folgenden Regeln ergänzen ausschließlich die Timelinepräsentation. Sämtliche
PR-1-Regeln sowie WATCHED_DATE_CONTRACT, RATING_CONTINUATION_CONTRACT und
RUNTIME_ISOLATION_CONTRACT gelten weiter.

### Lesbare Komposition

- Die tatsächliche Kartenbreite und eine native Messung der vollständigen
  Information bestimmen die Anordnung. Bildschirmmodell und Gerätekategorie
  sind keine Entscheidungsgrundlage. Die Messfläche enthält weder Bilder noch
  Aktionen, Scrollkoordinaten oder zugängliche Inhalte.
- Bei normaler Schrift bleibt die vertraute Überlagerung erhalten, sofern die
  Karte mindestens 300 Punkte breit ist und die vollständige Information in
  höchstens 36 Prozent der Posterhöhe beziehungsweise 150 × Schriftfaktor Punkte
  passt. Es wird nichts gekürzt, um dieses Kriterium zu erfüllen.
- Ab xxLarge oder bei schmaler angebotener Breite stehen die Informationen
  unter dem Poster, sofern keine ausreichend breite Anordnung nebeneinander
  möglich ist. Auf breiten Containern darf die Anordnung
  nebeneinander stehen, wenn mindestens 240 + 320 × Schriftfaktor + zweimal
  Padding + Zwischenraum Punkte verfügbar sind. Accessibility-Schrift erzwingt
  unabhängig von der Breite eine vertikale Anordnung.
- Die Informationshöhe wächst natürlich. Vollständiger Titel, Datum, Ort und
  Jahr haben weder feste Zeilenzahl noch erzwungene Verkleinerung. Datum und Ort
  können umbrechen und untereinander stehen. Poster sind in vertikalen
  Informationskarten höchstens 360, nebeneinander höchstens 280 Punkte breit.
- Abstände, Rundungen und Schriftentwurf stammen aus DisplaySettings. Die
  zusätzliche Informationsfläche ist opak und verwendet secondarySystemBackground;
  erhöhter Kontrast verwendet die bestehende gemeinsame Umrisshilfe. Keine neue
  Ansichtseinstellung und kein neuer Blur-/Filmlook. Die dunkle Informationsbasis
  auf dem Poster wird bei reduzierter Transparenz oder erhöhtem Kontrast opak.

### Projektion, Bewegung und Navigation

TimelineCardPresentation liefert dieselben tatsächlichen Inhalte für Text und
VoiceOver: Titel, Jahr, Datum, vorhandener Ort und optionaler angezeigter Wert.
showRatings, showTMDbRatingsInLists und ratingDisplayMode gelten gemeinsam für
beide Ausgaben. Verborgene Werte sind auch aus der Beschreibung ausgeschlossen;
Gruppen-/TMDb-Auswahl und Bewertungsberechnung bleiben bei den bestehenden
Funktionen. Poster, Messfläche und dekorative Elemente werden nicht zusätzlich
vorgelesen. Die Karte bleibt ein einziges vorhandenes Navigationsziel.

nil beim Sichtungsdatum bedeutet Datum unbekannt; es wird kein Datum erfunden
oder gespeichert. Der unveränderte TimelineSnapshotBuilder schließt undatierte
Filme weiterhin aus seinen Datumsgruppen aus. Fehlender/blanker Ort wird wie
bisher weggelassen; nichtleere Werte werden nur gelesen. Fehlendes oder nicht
ladbares Poster behält den Filmicon-Fallback.

MovieDetailAccessibility bestimmt die Bewegungspräferenz einschließlich lokaler
Testinjektion. Bei reduceMotion ist der statische Posterzweig maßgeblich: nur
Größenmessung, keine Scrollkoordinate, kein Offset und kein Überhang. Nur der
normale Zweig liest die bestehende Scrollkoordinate und verwendet die subtile
begrenzte Parallaxbewegung mit ausreichendem Überhang. Beide Zweige verwenden
die tatsächliche Viewportgröße und korrekten Bildzuschnitt.

TimelineRowView behält genau seinen bisherigen NavigationLink.
TimelineMovieDestination und TimelineMovieDetailDestinationView behalten
Film-UUID, Gruppe, activationID, aktuelle Auflösung im bestehenden MovieStore
und Ablehnung alter Ziele einschließlich A → B → A. Keine unabhängige Detailroute,
kein zusätzliches Sheet und kein neuer Navigations- oder Domainbesitzer.
Filter, Monatsordnung, Statistik, Ratinghosts, Entwürfe, Checkpoints, Handoffs,
Push, Syncqueues, Datenformate und CloudKit bleiben unverändert.

### Nachweis PR 2

Neue native Layoutprüfungen umfassen schmale/breite Container, größte Schrift,
lange Titel/Orte, unbekanntes Datum und fehlendes Poster. Die reine Layoutregel,
statischer/bewegter Posterpfad und die gemeinsame zugängliche Projektion mit
ein-/ausgeblendeten Bewertungen werden gezielt geprüft. Gemountete Karten müssen
nach den Geometriecallbacks beurteilt werden; eine erste synchrone Größenmessung
allein belegt keine endgültige Komposition. Labeltests ersetzen keine native
VoiceOver-Abnahme. Die bestehenden Timeline- und PR-1-Tests bleiben unverändert.
Alle Daten, Defaults und Bildquellen sind isoliert; Locale, Schrift und
Accessibility bleiben lokale Injektionen. Keine Sprach- oder Systemänderung.

## Erweiterung ab PR 3/7: kurze Startpräsentation

### Besitz, Beginn und tatsächliches Ende

FilmfreaksLiveAppEnvironment besitzt prozessweit genau eine kleine
AppStartupPresentation mit visible, fading und released. Sie besitzt keine
Domain-, Cloud-, Metadaten- oder Nutzerdatenbereitschaft. Die bestehende Shell
bleibt dauerhaft unter der Deckfläche montiert. Erst ihr onLocalSetup am Ende
von appear nach bind/register/activate darf die Präsentation beginnen.

Der normale Prozessstart verwendet ohne Mindesthaltezeit ausschließlich eine
einfache Opacity-Ausblendung von ungefähr 200 Millisekunden. SplashView ist
statische Marke; keine Klappen-, Skalierungs-, Bounce- oder Haltefolge bleibt.
Die Livegrenze verwendet SwiftUIs withAnimation mit completionCriteria removed.
Ein bereits gesetztes Opacityziel null ist ausdrücklich keine Freigabe:
isReady ist ausschließlich bei released wahr. Das tatsächliche Animationsende
entfernt die Deckfläche in einer nicht animierten Transaktion mit identity-
Transition; es bleibt kein abdeckender Entfernungsübergang unter wahrer Readiness.
Bis dahin sind Shell-Hit-Testing und -Accessibility ebenfalls gesperrt.

### Reduce Motion und Fensterlebenszeit

Bei Reduce Motion wird nach lokalem Shellaufbau ohne Animation und ohne
künstliche Wartezeit freigegeben. Ein Wechsel während des Fades beendet die
Deckflächen ebenfalls ohne Animation und entwertet alle alten Änderungen und
Completions. Die Systemeinstellung wird ausschließlich gelesen. Eine lokale
Testinjektion darf sie ersetzen; es gibt keine neue Nutzereinstellung.

Mehrere Fenster teilen denselben Besitzer und starten höchstens eine
Animationsgrenze. Ein verschwundenes nichtpräsentierendes Fenster gibt die
gehaltene Grenze nicht frei. Verschwindet der Presenter vor seinem Abschluss,
entfernt die nicht animierte Freigabe alle übrigen Deckflächen unmittelbar.
Ein späteres Fenster ist somit sofort nutzbar; es hängt nicht von der Completion
eines verschwundenen Hosts ab. Tabwechsel, erneute Aktivierung, Remount oder
weitere Fenster setzen released nie zurück. Die Freigabe ist idempotent und
generationgeschützt. Callbackkörper erfassen ihren Besitzer schwach; keine
unbegrenzte Task, Retain-Cycle oder nicht abbrechbare Deadline hält ihn fest.

### Erhaltene Start- und Fachgrenzen

AppShell, Domainstores und fensterbezogene Navigationszustände behalten ihre
strukturelle Identität. Keine bedingte Shell, id-Neukonstruktion, zweiter
Bootstrap oder zusätzlicher Refresh gehört zur Präsentation. Der vorhandene
AppRefresh läuft unabhängig. CloudKit, Discovery, Castmigration und
Personendaten verlängern die Präsentation nicht. Die Verkürzung betrifft die
Startpräsentation und behauptet keine Beschleunigung synchroner Arbeit vor
der Rootmontage. APP_REFRESH_CONTRACT bleibt unverändert maßgeblich.

Quickstart wird erst nach Startfreigabe beansprucht; Push benötigt weiterhin
hasAppeared, isReady, bestätigtes Quickstartende, freien Quickstartowner und die
bestehenden Inbox-/Handoffzulassungen. Tatsächliches Sheetende und
Bewertungscheckpoints bleiben beim bestehenden Shell-/Ratingbesitzer.
Es gibt keinen neuen Navigationseinstieg und keine automatische Abgabe.
Runtimeerkennung, Test-/Previewisolation, produktive Ressourcen und Projekt-,
Scheme-, Deployment-, Signing-, Entitlement-, Sprach- und Concurrencyeinstellungen
bleiben unverändert. PR 1–2 und ihre Tests werden vollständig erhalten.

### Nachweis PR 3

Eine injizierte Abschlussgrenze hält in isolierten Tests die tatsächliche
Animationcompletion, während die Opacityänderung bereits ausgeführt ist.
Solange sie gehalten wird, bleibt die Startfreigabe falsch. Tests prüfen
doppelte/späte Completion, alte Änderungen, zwei Fenster, Presenter-/sonstigen
Fensterverlust, spätere Fenster, Reduce Motion vor/nach Mount sowie
Reaktivierungsremount und schwache Lebenszeit. Kein Sleep beweist ein Ende.

Der bestehende isolierte UI-Host verwendet denselben Präsentationshost mit
sofortiger deterministischer Grenze, nur per -shell-ui-hold-startup-completion
gehalten. -shell-ui-hold-ready und Clubvorbereitung bleiben unabhängige
UND-Bedingungen; reale Timer ersetzen sie nicht. Der frühe präzise Push bleibt
vor zulässiger Freigabe gepuffert; Quickstartowner und Inbox werden im echten
Sheet geprüft, danach dessen tatsächliches Ende und das genaue Navigationsziel.
Keine dieser Prüfungen initialisiert eine echte Liveumgebung. Bestehende
Quickstart-, Inbox-, Ratinghandoff- und Pushrecoverytests bleiben unverändert.
Native Testerfolge, Warnungsfreiheit oder Zeitmessungen werden ausschließlich
nach tatsächlicher Ausführung behauptet.

## Erweiterung ab PR 4/7: Bild-/Metadatencache messen

### Umfang und tatsächliche IO-Grenze

Die angezeigte Größe enthält ausschließlich logische Dateibytes regulärer,
nicht versteckter Dateien rekursiv unter ImageCacheStore und TMDbMetadata.
Sie beschreibt weder RAM noch die gesamte Appbelegung. Filme, Bewertungen,
Entwürfe, Journale, Avataroriginale und sonstige Benutzerdaten sind keine
Messziele. Fehlende Cacheverzeichnisse bedeuten null Bytes; die Messung legt
weder ihren Root noch ein Cacheverzeichnis an und repariert oder löscht nichts.

Enumeration und Dateiattributabfragen müssen tatsächlich außerhalb des
MainActor auf einer kleinen injizierbaren seriellen IO-Grenze laufen.
nonisolated oder ein gewöhnliches Task aus einer View ist hierfür allein
kein Nachweis. UI-Zustand und Formatierung verbleiben beim MainActor.
Sucheingaben, Resize und Bodyauswertung starten keine Inventuren. Es gibt kein
Polling. Laufende passende Messarbeit wird geteilt beziehungsweise serialisiert;
überholte Verbraucher werden beendet oder verlieren sicher ihre Ergebnisrechte.

### Vollständigkeit, Requests und Lebenszeit

Ein typisiertes Ergebnis unterscheidet vollständig, teilweise und
fehlgeschlagen. Tatsächliche Enumerations- und Attributfehler dürfen nicht als
erfolgreich gemessener leerer Cache erscheinen. Teilweise gelesene Bytes sind
ausdrücklich unvollständig; ohne verwendbare Messung bleibt die Größe unbekannt.
Die Oberfläche erklärt beide Fehlerfälle verständlich, auch nach Bereinigung.

Jeder Verbraucher besitzt eine eigene Lebenszeit und Requestkennung. Wert und
Loader dürfen nur gemeinsam innerhalb weiterhin gültiger Veröffentlichungsrechte
geändert werden. Ein alter Abschluss darf weder einen neuen Wert ersetzen noch
den Loader einer neueren Messung beenden. Verschwinden entwertet alle alten
Rechte; erneutes Öffnen erzeugt neue Rechte statt einer Wiederzulassung alter
Callbacks. Das Beenden eines Fensters beendet keine gemeinsam benötigte Arbeit
eines anderen Fensters.

### Bereinigung und mehrere Settingsfenster

Eine prozessweit geteilte Grenze sperrt doppelte Löschtaps und entwertet vor
der ersten Suspension alle zuvor begonnenen Messungen. Das gilt für sämtliche
Settingsfenster. Während des vorhandenen Löschablaufs entsteht kein neuer
veröffentlichbarer Größenread. Erst sein Abschluss gibt eine neue Messung frei.
Der Ablauf bleibt bei seinem bestehenden Besitzer bis zum Abschluss, auch wenn
die auslösende Ansicht inzwischen verschwindet. Ihre alten UI-Rückmeldungen
erhalten dadurch keine neuen Lebenszeitrechte.

Die bestehende Reihenfolge ImageCacheStore, MemberAvatarImageCache,
TMDbMetadataCacheFileStore und URLCache bleibt erhalten. MemberAvatarImageCache
entfernt ausschließlich vorbereitete RAM-Varianten; Avataroriginale bleiben
bytegleich. Es gibt keine nebenläufige Neuentwicklung sämtlicher Lösch-APIs.
Ihre Void-/best-effort-Ergebnisse begründen weder atomaren Erfolg noch einen
dauerhaft leeren Bestand. Die Abschlussmeldung bleibt neutral. Nach Bereinigung
wird niemals pauschal null gesetzt: die folgende tatsächliche Messung darf
legitim bereits wieder erzeugte Dateien enthalten. Ein Fehler dieser Messung
bleibt erkennbar und wird nicht vom Abschluss des Löschablaufs verdeckt.

### Nachweis PR 4 und erhaltene Grenzen

Bestehende SettingsCacheSizeCalculatorTests bleiben erhalten, einschließlich
12 + 8 = 20 Bytes und fehlender Verzeichnisse. Neue isolierte Prüfungen verwenden
ausschließlich temporäre Roots und injizierte Leser/Bereinigungen. Sie prüfen
die tatsächliche Off-Main-Dateiarbeit, Teilfehler, vollständiges Scheitern,
Lebenszeitwechsel und folgenden kontrollierten Ablauf: alter Read gehalten,
Bereinigung, neuer Read, alter Read endet zuletzt. Nur der neue Wert und sein
Loaderzustand dürfen wirksam sein. Zwei Settingsfenster, doppelte Löschtaps und
nach Bereinigung neu entstandene Cachedateien werden ausdrücklich geprüft.
Avataroriginale sowie Domain-/Draft-/Journaldateien bleiben exakt erhalten.

Die Settingsfactory prüft Isolation vor dem Zugriff auf Live-Singletons.
Isolierte Hosts erhalten ressourcenfreie injizierte Grenzen. Keine produktiven
Defaults, Live-Singletons, Netzaufrufe oder Änderungen von Sprache und System-
einstellungen gehören zu diesen Tests. PR 1–3, sämtliche Fachverträge und
Projekt-/Build-/Signing-/Sprach-/Concurrencyeinstellungen bleiben erhalten.
CloudKit, Sichtungsdaten, Domain-Stores, Rating, Navigation und Refresh werden
nicht geändert. Die Bildcachewartung bleibt PR 5 vorbehalten. Native Builds,
Warnungsfreiheit, Testläufe und Geräteabnahme gelten ausschließlich nach
tatsächlicher Ausführung als bestätigt.

## Erweiterung ab PR 5/7: inkrementelle Bildcachewartung

### Bestand, IO und Budget

ImageCacheStore bleibt einziger Besitzer der vorhandenen Bildpipeline und eines
kleinen flüchtigen Diskbestands. Ein zulässiger Write oder Diskhit darf einmal
je Instanz/Epoch eine vollständige bedarfsgesteuerte Inventur versuchen.
Gewöhnliche erfolgreiche Downloads unter Budget aktualisieren danach nur
ihren bekannten Eintrag. Keine erneute Vollinventur, persistierte Indexdatei,
Migration oder Originalkopie je Pixelvariante ist zulässig.

Der Bestand enthält Pfad, logische Bytes und Recency regulärer, nicht versteckter
Dateien direkt im Bildcache; Symlinks und Unterordner werden nicht ausgedünnt.
Erfolgreiche atomare Writes ersetzen die bekannte Größe exakt. Diskhits
übernehmen gelesene Bytes und max(bisheriges Datum, Uhr). Datumswrites sind
best effort. Budgetdruck nach zulässigem Write oder Diskhit sortiert bekannte
Metadaten aufsteigend nach Datum, dann lexikografisch nach Dateiname. Das Lesen
aller Dateiattribute ist dafür nicht erforderlich. Raw-RAM, Prepared-RAM und
deren Zuständigkeiten bleiben erhalten; 250 MiB bleiben das Standarddiskbudget.

Bei Nullbudget oder einem Einzelbild oberhalb des Budgets wird die Diskzulassung
einschließlich Inventur und Trim für diesen Download übersprungen. Vorhandene
andere Bilder bleiben erhalten. Netz-/RAMdaten werden regulär geliefert.
Diskfehler allein machen keinen erfolgreichen Load unbrauchbar. Scheitert die
Initialinventur, bleiben Diskwrites bis zur nächsten Epoch gesperrt; es gibt
keine wiederholte Inventur eines unlesbaren Bestands.

### Fehler und begrenzte Rekonsiliation

Fehlwrites entlasten den Bestand nicht. Erst bestätigte Deletes entlasten ihn.
Bei einem Readfehler eines bekannten Pfads oder einem Fehldelete ist höchstens
eine gezielte frische Attributprüfung dieses Pfads je Anlass zulässig; gecachte
URL-Ressourcenwerte werden verworfen. Bestätigte Abwesenheit entfernt den Eintrag,
tatsächliche Größen korrigieren ihn, unbekannte Fehler behalten seine Bytes.
Jeder Löschkandidat wird höchstens einmal je Wartungsanlass versucht. Es gibt
keine Fehler-/Wartungsschleife und keine periodischen Rescans. Nicht beobachtete
fremde Neuzugänge nach der Inventur werden in der nächsten Epoch aufgenommen.

### Epoch und erhaltene Pipeline

Inventur, Bestandsänderung und Dateimutationen laufen synchron ohne Suspension
im bestehenden Actor. Zwischen gültiger Epoch-/Flight-ID-Prüfung und tatsächlichem
Write/Trim gibt es kein await. Es gibt keinen ausgelagerten Scan mit späteren
Mutationsrechten. removeAll entwertet wie bisher Raw-/Bitmapflights und beide
RAM-Ebenen, entfernt den Diskbestand best effort und setzt den Index vor einer
neuen Epoch-Inventur zurück. Ein altes Ergebnis darf keine neue gleichnamige
Datei verändern und keine neue gleichnamige Flight entfernen. Ein fehlgeschlagenes
physisches Clear begründet keinen bestätigten leeren Dateibestand.

Hashkeys, Pfade, PreparedImageKey-Varianten, UUID-/Epochprüfungen, Requestsharing,
Downsampling und PreparedImageMemoryCache bleiben erhalten. Verbraucherabbruch
stoppt keinen noch benötigten geteilten Load. ImageDataSource.checkAccess bleibt
vor RAM-/Diskzugriff; ein injizierter Cachepfad erlaubt keine Livequelle.
Settings misst weiterhin unabhängig tatsächliche Dateibytes aus PR 4. Keine
Provider-, Movie-, Rating-, Pollsync-, Runtime- oder Projektkonfigurationsänderung.

### Nachweis PR 5

Deterministische Tests mit temporären Dateien, kontrollierten Quellen/Preparern,
Dateifehlern, Uhr und Arbeitszählern prüfen viele Unterbudgetdownloads mit einer
Inventur, einmaligen Kaltbestand, tatsächliche Löschung alter Dateien, Ersetzung,
Diskhitrecency, Zeitgleichstände, Fehlwrites/-deletes, externe Entfernung,
Nullbudget, übergroße Bilder und gehaltene alte Ergebnisse über removeAll hinweg.
Alte Wartungszulassung darf weder neue gleichnamige Dateien löschen noch neue
Flights entfernen. Die Wartung selbst suspendiert nicht und kann deshalb nicht
über Clear hinweg gehalten werden. Bestehende PreparedImageCacheTests sowie
Admission-, RequestCompatibility-, ClubHomeLayoutTransition- und Avatartests
bleiben unverändert. Arbeit wird anhand von Zählern geprüft, native Laufzeit-
oder Performancegewinne nur nach tatsächlicher Messung behauptet. Native Builds,
Warnungen und grüne Tests gelten nur nach tatsächlicher Ausführung als bestätigt.
