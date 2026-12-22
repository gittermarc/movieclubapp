# TMC-QUALITAET – verbindliche Darstellungsregeln

Für die sechs Presets führt die [Gerätematrix](../PR_NOTES/TMC_THEMES_PR12_MATRIX.md) den automatisierten Nachweis. Kontrastmessung, Sichtkontrolle mit echten Materialien, VoiceOver und Bedienung in zwei Fenstern haben getrennte Ergebnisse im [Praxischeck](../PR_NOTES/TMC_THEMES_PR12_PRAXISCHECK.md).

Der [Gestaltungsvertrag](APPEARANCE_CONTRACT.md) ergänzt die Regeln für Kontrastpaare, Flächenstile und rein dekorative Rollen. Bestehende Regeln für Bedienbarkeit, Zustandserkennung und reduzierte Bewegung gelten weiterhin.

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

Für den [Terminvergleich](MOVIE_NIGHT_POLL_CONTRACT.md#terminvergleich-ab-abstimmungen-pr-05) alle drei Entwurfsentscheidungen, Speicherfehler, offene Synchronisierung, wechselnde Berechtigung und erneute Prüfung mit gleicher und veränderter Stimmenzahl abdecken. Eine gleichrangige und die letzte künftige Karte über mindestens 44 pt große Ziele wählen. Mit VoiceOver Zeitpunkt, Rang, Gleichstand, Auswahl, gespeicherte Stimmen und Folgen prüfen. AX5, schmales iPhone, variable iPad-Breite, Themewechsel, hohen Kontrast, reduzierte Transparenz und Bewegung einbeziehen. Abbruch darf nichts schreiben. Bei Doppeltipp und Wiederaufnahme genau die reservierte Event-ID und getrennte Zusagen prüfen. [Testauswahl](../PR_NOTES/TMC_ABSTIMMUNGEN_PR05.md)

Für [Terminantworten](MOVIE_NIGHT_POLL_CONTRACT.md#terminantworten-ab-abstimmungen-pr-04) bei 320 pt, wechselnder iPad-Fensterbreite, AX5, hohem Kontrast sowie reduzierter Bewegung und Transparenz prüfen. Direkte Tasten mit mindestens 44 pt, Haken, vollständiger Zeit und Auswahlwert müssen mit VoiceOver bedienbar sein. Ein Tipp ändert die eigene Wahl. Ausklappen, Tabellenwechsel und Fremdstimmen ändern keine Eingabe. Den gespeicherten Stand vor und nach Annahme, Leerantwort, Sammelwahl mit Rücknahme, Konflikt, Speicherwiederholung und Sync-Bestätigung getrennt prüfen. [Prüfauswahl](../PR_NOTES/TMC_ABSTIMMUNGEN_PR04.md)

Für [Einladungen](MOVIE_NIGHT_POLL_CONTRACT.md#einladung-und-vorschau-ab-abstimmungen-pr-03) bleiben Feldnamen sichtbar, auch wenn bereits Text eingegeben wurde. Titel, mehrzeilige Notizen, Korrekturtexte, Ortszeiten und die untere Aktion müssen bis AX5 umbrechen können. Der Editor lässt sich ohne Tastatureingabe wieder verlassen. Tastatur und untere Aktion dürfen sich nicht verdecken. Auswahl und Fokus bleiben auch mit erhöhtem Kontrast und reduzierter Bewegung oder Transparenz erkennbar. Für VoiceOver zählt neben 44-pt-Zielen die Unterscheidung zwischen Abbrechen der Eingabe und Abbrechen der Abstimmung. Nach erfolgreicher Veröffentlichung müssen alle eigenen Optionen noch offen sein.

Die [Kalenderauswahl](MOVIE_NIGHT_POLL_CONTRACT.md#kalenderauswahl-ab-abstimmungen-pr-02) benötigt bei sieben Spalten mindestens 44 pt je Tag zuzüglich Zwischenräumen und Außenabständen. Bei 320 pt und ab den Accessibility-Schriftgrößen steht jeder Tag in der Monatsliste. VoiceOver benennt das volle Datum, Heute, die Anzahl und die mögliche Aktion. Zeitwahl und Auswahl der Tage benötigen keine Tastatur. Große Schrift verwendet native Menüs für Stunde und Minute. Eine gescheiterte Änderung bleibt am betroffenen Datum korrigierbar.

Die [Terminoptionen](MOVIE_NIGHT_POLL_CONTRACT.md#terminzeiten-ab-abstimmungen-pr-01) bleiben bei AX5 und schmaler Fensterbreite vollständig lesbar. Das gilt auch für „Bei dir“ mit eigenem Datum und für beide Zeitversätze einer doppelten Ortszeit. VoiceOver verbindet jede Antwort mit dem betreffenden Termin und ihrem Wert. Die beiden Vorkommen haben eigene Bedienziele mit mindestens 44 pt Höhe.

Abstände, Rundungen und Schriftentwurf kommen aus DisplaySettings. Tints folgen
dem übergebenen Darstellungskontext beziehungsweise der Fazitskala.
MovieRatingCardStyle behält für Standard und Aufrufer ohne Themenpalette das
angeforderte Material und ersetzt es bei reduzierter Transparenz durch
secondarySystemBackground. Bei explizit übergebenem Red Carpet oder Drive-In
nutzen Bewertungskarten und eingelassene Flächen stattdessen immer die deckenden
Rollen card und inset der [Palette](APPEARANCE_CONTRACT.md). Das gilt auch bei
reduzierter Transparenz. Erhöhter Kontrast verstärkt Umrisse und inaktive
Kriterienmarkierungen. Maßgeblich ist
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
  zusätzliche Informationsfläche bleibt opak. `standard` verwendet weiterhin
  `secondarySystemBackground`, Red Carpet und Drive-In verwenden ausschließlich
  hier als Alternative die opake Kartenfarbe der wirksamen Palette.
  Erhöhter Kontrast verwendet die bestehende gemeinsame Umrisshilfe. Keine neue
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

## Erweiterung ab PR 6/7: begrenzte optionale Filmmetadaten

### Pflichtread und Besitzer

Ein Moviepflichtrefresh benötigt weiterhin tatsächliche erfolgreiche Movie- und
Ratingsreads einschließlich dauerhafter Baselineübernahme und vorhandenem
Baselinecommit unter gültigen Originalrechten. Optionale Credits-/Detailsarbeit
ersetzt keinen fehlgeschlagenen Pflichtread und ist keine Voraussetzung für
refreshFromCloudResult, CloudRefreshCompletion, AppRefreshResult,
isRefreshingFromCloud, Splash oder die vorhandene Completion-/Poll-Recovery.
Die zentrale Environmentreihenfolge bleibt erhalten; ein erfolgreicher Read
plant den Castnachlauf nur ein und wartet ihn nicht ab.

MovieStore besitzt kleine Cast- und Goalsnachlaufbesitzer. Init und spätere
erfolgreiche Reads verwenden denselben Castbesitzer. Jeder Auftrag verarbeitet
einen endlichen Snapshot; passende gleichartige Trigger teilen Arbeit oder
ergänzen höchstens einen zusammengeführten wartenden Snapshot. Eigene
Metadatenwrites sind keine Trigger. Der alte gruppenübergreifende
isMigratingCast-Blocker entfällt. Es entsteht weder eine zweite Filmsammlung
noch eine neue Transport-/Cloudqueue, Pflichtdomain oder Refreshkaskade.

### Gemeinsame Transportgrenze

OptionalMovieMetadataService teilt die hier betroffenen Credits- und
Goalsdetailsrequests. Eine FIFO mit Datenjobs startet höchstens drei Worker und
damit insgesamt höchstens drei tatsächlich laufende Netzaufrufe. Eine Task je
Film vor einem Semaphore erfüllt diese Grenze nicht. Gleiche Endpoint-/TMDb-
Schlüssel teilen passende laufende Arbeit über Verbraucher hinweg. Das Beenden
eines Verbrauchers beendet keine noch von anderen benötigte Anfrage; unbegonnene
Arbeit ohne gültigen Verbraucher wird verworfen. Die eigenständige explizite
Planungsanreicherung und ihre 20er-Grenze begrenzen die vollständige Legacy-
Castmigration nicht.

### Originalrechte und Quellenrevisionen

Vor dem ersten Await werden vollständiger MovieRatingWriteContext samt
activationID, Runtime-ID, Routingrevision und optionale Reparaturgeneration
festgehalten. Nach jedem Await und unmittelbar vor Anwendung müssen diese
Originalrechte, aktuelle Servicezulassung und lesbarer Cache weiter gültig sein.
Gruppen-/Account-/Routingwechsel, Reparatur und Runtime-Sperre entwerten alte
Rechte, auch nach Rückkehr zu denselben sichtbaren Werten. Nicht abbrechbare
Antworten dürfen auslaufen, aber weder veröffentlichen noch Zustände einer
neueren Sitzung löschen. Lauf-IDs schützen den Besitzerabschluss.

Castübernahme verlangt erneut dieselbe Movie-UUID in der ursprünglichen Liste,
gleiche TMDb-/Gruppenzuordnung, ursprüngliche Castbaseline und unveränderte
relevante Quellen-/Castrevision. Quellenrevisionen werden auch bei Cloud- und
Cacheübernahmen an den vorhandenen didSets verfolgt. Entfernen/Wiedereinsetzen,
Listenwechsel und zwischenzeitliche Quellenrundläufe erteilen alten Patches
keine neuen Rechte. Neuere Castdaten gewinnen, auch wenn ein späterer Wert
wieder der alten Baseline ähnelt.

### Patches und bestehende Schreibgrenzen

Patches werden auf aktuelle vollständige Modelle angewendet. Cast ändert nur
Cast. Erfolgreich leere Credits löschen keine vorhandenen Legacynamen.
GoalsMetadataEnrichment bleibt die Anwendungsgrenze: ausschließlich angeforderte
Genre-/Keyword-/Regisseurfelder dürfen ergänzt werden, sofern ihr aktueller
Wert noch zur jeweiligen ursprünglichen Baseline passt. Ratings,
Sichtungsdatum/-ort, Herkunft und alle übrigen inzwischen geänderten Werte
bleiben erhalten. Zielberechnungen und deren Informationsbedarf bleiben gleich.

Ergebnisse werden je Liste beziehungsweise Goalsbatch gebündelt zugewiesen.
Die bestehenden didSet-, Dirty-Journal- und Persistenzgrenzen bleiben wirksam,
einschließlich Abweisung bei Journalfehlern. Optionale Metadaten dürfen diese
Grenzen weder mit isApplyingCloudUpdate noch mit einem vergleichbaren Flag
umgehen. Pflichtrefresh-Readreceipts werden nicht abgeschwächt.

### Belege, Wiederholung und Personenanschluss

Quellgebundene Beobachtungsbelege sind lokale Metadaten und keine
Domain-/Cloudqueue. Ein Fehler erlaubt einen erneuten automatischen
Transportversuch frühestens nach 15 Minuten. Erfolgreiche Antworten,
einschließlich leerer Credits und unvollständiger Details, werden für dieselbe
Quelle 24 Stunden wiederverwendet. Erst ein neuer äußerer endlicher Trigger
prüft den Ablauf; keine Timer, periodische Aufgaben oder automatische Retrykette.
Eine neue Quellenidentität entwertet den alten Beleg. Ein Journalfehler wird
dadurch nicht zum behaupteten Schreib- oder Clouderfolg.

Fehler, erfolgreich leere Credits und Details ohne sämtliche Goalsfelder müssen
ihre Untergrenze über Neustarts
behalten. Lokal persistiert werden ausschließlich Endpoint, TMDb-ID, stabile
Quellen-UUID, Ergebnisart, observedAt und retryAfter; keine vollständigen
Film-/Credits-/Details-/Personpayloads. Gruppen-/film-/listenbezogene Quellen-
UUIDs samt TMDb-/Gruppenzuordnung bleiben für dieselbe überlebende Quelle
ebenfalls lokal erhalten. Eine Aktivierung allein erneuert Veröffentlichungs-
rechte, aber nicht diese Cooldownidentität. Echte Quellen-/Listenwechsel und
Entfernen/Wiedereinsetzen erzeugen neue Tokens. Vollständige erfolgreiche
Antworten werden ausschließlich im RAM wiederverwendet. Rekonstruierte leere
Credits enthalten keine erfundenen Crew- oder Personseeds. Vollständig für Goals
leere Details werden nur als minimale erfolgreiche Antwort ohne Genre-,
Genre-ID-, Keyword-, Keyword-ID- und Regisseurpatch sowie ohne Seeds geladen.
Teilweise gefüllte erfolgreiche Details bleiben mit ihrem vollständigen Payload
ausschließlich im RAM. Injizierte Dienste
öffnen nur ausdrücklich übergebene isolierte ReceiptStorage; der Livedienst
prüft Runtimezulassung vor dem Defaults-Zugriff.

Credits-/Detailsseeds erfordern weiterhin keine zusätzlichen Personrequests.
observedAt enthält die tatsächliche Transportrückkehr und bleibt bei geteilter
Arbeit und Belegwiederverwendung erhalten. Die injizierbare Seedübergabe bekommt
diesen Originalzeitpunkt. PersonPopularityStore und seine bisherige TTL-/
Frischepolitik werden in PR 6 nicht geändert; deren Änderung gehört PR 7.

### Nachweis PR 6

Tests verwenden ausschließlich lokale Ressourcen, injizierte Transporte,
Zulassungen, Uhren und kontrollierte Gates. Mit gehaltenen Credits muss der
echte erfolgreiche Pflichtrefresh einschließlich passender Wartender enden.
Viele gemischte Ziele und parallele Trigger müssen das gemeinsame Dreierlimit
und Endpointsharing nachweisen. Originalkontext-/Runtime-/Routingrundläufe,
Reparatur, alter Abschluss nach neuer Sitzung, Listen-/Quellenwechsel,
Entfernen/Wiedereinsetzen, neuere Castdaten und vollständiger Erhalt
zwischenzeitlicher Benutzerdaten sind eigenständige Regressionen. Journalfehler,
leere Antworten und die exakten Retrygrenzen einschließlich Neustart sind zu
prüfen; vollständige positive Payloads dürfen dabei nicht persistiert werden.

CoordinatedRefresh-, CloudRefreshCompletion-, Ratingrefresh-, Presence-,
CacheRecovery-, Goals-, Completion- und Pollverträge bleiben erhalten. PR 1–5,
DataSafety und die jüngste Warnungsbereinigung bleiben bestehen. Keine
CloudKit-Schema-, Projekt-, Scheme-, Signing-, Deployment-, Sprach- oder
Concurrencyänderung. Native Ergebnisse gelten ausschließlich bei tatsächlicher
Ausführung; ohne Swift/Xcode bleiben Build, Warnungen und native Suite offen.

## Erweiterung ab PR 7/7: Personenfrische und Serienabschluss

### Lokale Fakten und tatsächliche Fristen

PersonPopularityStore bleibt ein gruppenunabhängiger lokaler Cache unter
FilmFreaks.personPopularity.v1. Ein endlicher nichtnegativer Wert für eine
positive Person-ID ist eine verwendbare last-known-Information, einschließlich
einer erfolgreich beobachteten echten Null. Der synchrone Snapshot enthält
auch alte verwendbare Werte; er bestätigt keine vollständige Anreicherung.
Erfolgsbeobachtung und letzter Fehlversuch werden getrennt persistiert. Ein
Fehler erhält den letzten Wert und dessen ursprüngliches Beobachtungsdatum.
Fehlt ein verwendbarer Wert, liefert der Snapshot keinen künstlichen Nulleintrag.

Erfolg ist ab exakt 30 Tagen abgelaufen, ein Fehler erlaubt ab exakt sechs
Stunden einen neuen Versuch. Nur aktuell angeforderte positive IDs werden bei
fehlenden/abgelaufenen Fakten außerhalb der Fehlersperre geladen. Frische
Erfolge benötigen keinen Request. Es gibt weder Startvollinventur noch Timer
oder Revalidierung aller gespeicherten Personen. Defaults, Uhr und Transport
sind lokal injizierbar; Tests greifen nicht auf den Live-Singleton zu.

Alte erfolgreiche Records übernehmen ihr belegtes lastUpdated als
Beobachtungsdatum. Alte isFailure-Records erhalten daraus ausschließlich die
Fehlerzeit; ein positiver Altwert darf als last known ohne Erfolgsdatum bleiben.
Die alte Fehlernull ist mehrdeutig und begründet keinen bekannten Nullwert.
Neue erfolgreiche Nullwerte bleiben dagegen ausdrücklich unterscheidbar.
Persistenzkey und vorhandene gültige Einträge werden weiterverwendet; keine
CloudKit-Personendomain oder allgemeine Filmdatenmigration entsteht.

### Seeds und Herkunft

Die neueste belegte Beobachtung gewinnt auch bei sinkender Popularity. Ältere
oder identisch datierte Wiederholungen ersetzen keine neueren Fakten. Ungültige
IDs, negative oder nichtendliche Werte werden vor der Übernahme verworfen.
Bulk-Seeds werden in einem lokalen Dictionary zusammengeführt und bei einer
Änderung genau einmal publiziert und einmal persistiert.

MovieMetadataRepositoryResult.detailsObservedAt transportiert die ursprüngliche
erfolgreiche Detailbeobachtung. Netzantwort und vollständiger Detailcache erhalten
denselben Zeitpunkt; Cachelesen verwendet dessen vorhandenes createdAt. Die
Coordinator-Seedgrenze nimmt diesen Zeitpunkt ausdrücklich entgegen. Die
PR-6-Nachläufe einschließlich Goals leiten ihr bereits erfasstes observedAt an
denselben Store weiter. Wiederholtes Anwenden eines alten Caches verlängert
keine Erfolgsfrist. Ohne belegte Herkunft darf ein Seed ausschließlich einen
fehlenden last-known-Wert ergänzen und erzeugt keine Erfolgszeit. Eine solche
Ergänzung verdrängt keine echte erfolgreiche Beobachtung eines laufenden Fetchs.

### Geteilte Arbeit und Veröffentlichungsrechte

Eine FIFO aus Person-IDs und abwartbare Consumer führen laufende gleiche IDs
zusammen. Über alle Aufrufer sind höchstens sechs Persontransporte tatsächlich
aktiv. Es gibt keine Task je Person vor einem Semaphore. Das Personenbudget ist
eigenständig; die optionalen Filmnachläufe und das Planungssystem behalten ihre
jeweiligen vorhandenen Dreiergrenzen. Verbraucherabbruch beendet ausschließlich
das eigene Warten und entzieht anderen keine gemeinsame Arbeit. Unbegonnene
Arbeit ohne Verbraucher wird verworfen; begonnene Arbeit darf den Cache füllen.

Flightkennung und Version je Person schützen die Übernahme: Ein während des
Fetchs angenommener neuer datierter Seed entzieht dem älteren Erfolg und Fehler
die Schreibrechte. Ein alter Fehler darf den Seed weder ersetzen noch als
fehlgeschlagen markieren. Die Cacheannahme erteilt keinem Statistikconsumer
neue Oberflächenrechte. StatsPopularityClient wartet gemeinsame Arbeit ab und
meldet nur frische erfolgreiche Fakten ohne offenen Fehler als vollständig.
Last-known-Sortierung und unvollständige Anreicherung bleiben verschieden.

StatsViewModel+Pipeline publiziert unverändert den lokalen Snapshot vor jedem
Personrequest. StatsActorsModel behält sichtbare Umordnungen über PendingOrder
zurück. Die Auswahl umfasst alle Personen am Häufigkeitsrang des 50. Platzes;
kein harter ID-Cut. Häufigkeit, Popularity, Namen und ID-Tiebreaker sowie alle
Gruppen-/Profil-/Jahres-/Generationsprüfungen bleiben erhalten, einschließlich
Rundläufen. Die vorhandenen Inkremental-, Interaktions- und Kontexttests werden
nicht abgeschwächt.

### Abnahme der sieben Qualitäts-PRs

Der Quellumfang PR 1–7 ist umgesetzt. Die gezielte Quellprüfung erfasst adaptive
Bewertungen/Timeline, Reduce Motion, tatsächliche Startfreigabe samt gepuffertem
Push/Quickstart, Cachemessung/Löschen, Bildcache-Epochschutz, Pflichtrefresh bei
gehaltener optionaler Filmantwort und lokale Statistik vor Personanreicherung.
Neue Tests prüfen Fristgrenzen, Fehler, Legacydaten, Herkunft, neuere Seeds,
Sharing, Verbraucherabbruch, Sechserlimit und gebündelte Publikation/Persistenz.
StatsActorEnrichmentRankingTests und die vorhandenen Serienregressionen bleiben
erhalten. Native Builds, Warnungsprüfung, vollständige Unit-/UI-Suite,
VoiceOver-/Geräte-/Mehrfensterabnahme und Performance sind ohne Ausführung
nicht bestätigt. Der konkrete offene Weg steht in SERIES_ACCEPTANCE.md und
PR_NOTES/TMC_QUALITAET_PR7.md; tatsächlich ausgeführte Checks in VALIDATION.md
des Lieferpakets. Keine Projekt-, Scheme-, Signing-, Deployment-, CloudKit-,
Sprach- oder Concurrencyänderungen, Warnungsunterdrückungen oder pauschalen
unchecked-Sendable-Ausnahmen gehören zu diesem Abschluss.

## TMC-FILMJAHR PR01 · Lesende Bildprobe · 21.12.2026

Für die lokale Szenenprobe gilt eine engere Regel als für den gewöhnlichen Diskhit aus PR 5. `ImageCacheStore.localPreparedImage` prüft das Zugriffsrecht vor dem Lesen und die Epoche bis nach der Aufbereitung. Nur angeforderte Varianten über die bestehenden URL-Schlüssel prüfen. Zugelassen sind der vorbereitete Treffer mit genau passenden Zielpixeln, kodierte RAM-Daten und die einzelne reguläre Cachedatei. Die Probe betritt keinen Flight, ruft keine Datenquelle zum Nachladen auf und löst keine Inventur, Zeitstempeländerung, Reparatur, Ablage oder Verdrängung auf Disk aus. Der bestehende Worker verarbeitet die Pixel. Abbruch und Epochenwechsel beenden auch die Suche nach Alternativen. Andere Verbraucher bleiben unverändert.

Der Rückblick kann über `readRetainingBytes` gezielt passende Filmdetails lesen. Nur verwendbare positive Einträge mit übereinstimmender Filmkennung und Erstellzeitpunkt bis zum Abfragezeitpunkt ergeben Darstellungskandidaten. Auch bei `stale` findet keine Revalidierung statt. Ein Pfad allein ist kein Bildtreffer. Die Regeln für optionale Metadatenarbeit, Personenfrische und Pflichtrefresh bleiben erhalten.

[Anwendung und Tests](../PR_NOTES/TMC_FILMJAHR_PR01.md)

## Filmjahr · PR02 · Rückblick bedienen · 21.12.2026

Der Einstieg steht direkt unter der bisherigen Filmzahl. Die im Messvertrag v1 benötigten Felder behalten ihre Reihenfolge. Die Kinotypografie gilt ausschließlich im Rückblick. Die aktuelle Fensterbreite bestimmt die Anordnung. Ab 720 pt stehen die Kapitel neben der Bühne, bei Bedienungshilfengrößen darunter. In schmalen Fenstern öffnet die Kapiteltaste eine eigene Ansicht auf derselben Ebene des Statistikpfads.

Es gibt keine Zeitvorgabe. Die horizontale Geste ist auf das nicht interaktive Szenenmotiv mit Abstand zum Systemrand begrenzt. Vertikales Scrollen und sichtbare Tasten bleiben verfügbar. VoiceOver benennt Inhalt und Kapitelposition, fokussiert die neue Überschrift und verlässt per Escape die aktuelle Ebene. Dekoration bleibt stumm. Reduzierte Bewegung unterdrückt die einmalige Einblendbewegung. Der [Hostingtest](../PR_NOTES/TMC_FILMJAHR_PR02.md) kontrolliert Rollenvollständigkeit, Mehrfachmontage, Mindestgrößen, Umbrüche im verfügbaren Bereich und tatsächliche Erreichbarkeit durch Scrollen.

## Filmjahr · PR03 · Darstellung und Bildbudget · 21.12.2026

Der Einstieg steht weiter unter der gemessenen Filmzahl. Die Übersicht verwendet einen kompakten Ausschnitt, der Vorspann eine große Jahreszahl mit einem bis fünf gestaffelten Motiven. Ein Film erhält ein eigenes Premieremotiv. Die kurze Bewegung ist nur zum bewussten Start oder Wiederholen vorgesehen. Reduzierte Bewegung zeigt sofort den Endzustand. Monat, Datum und vollständige Titel bleiben auch außerhalb des geneigten Filmstreifens lesbar. Die Tasten für Monate, Seiten und Abruf liegen außerhalb der horizontalen Blättergeste. Bedienelemente bleiben mindestens 44 pt groß. VoiceOver liest die Filme in derselben Tagesfolge und erhält nach einem Wechsel den neuen Monatskontext.

Die lokale PR01-Lesestrecke bleibt frei von automatischem Netzverkehr. Nach einer [ausdrücklichen Aktion](YEAR_IN_REVIEW_CONTRACT.md) darf der Liveadapter vorhandene Posterpfade über den bestehenden Bildclient laden und dessen normalen Bildcache nutzen. Pro Öffnung teilen sich lokale und ausdrücklich beauftragte Vorgänge zwei Arbeitsplätze. Auch abgebrochene Arbeit belegt ihren Platz bis zum Ende. Die Ansicht übergibt höchstens fünf Größenaufträge für die Montage oder drei für die Kalenderseite. PR03 bereitet keine Folgeseite vor. Feste Motivgrößen erhalten die Anordnung bei Fehler, fehlendem Bild und spätem Treffer. Die bisherige Invalidierung lokaler Caches und die Fristen für optionale Metadaten bleiben gültig.

## Filmjahr · PR04 · Sichtbare Unterschiede und Bewegungsgrenzen · 21.12.2026

Die drei Antworten haben gleich große Motive, gleichwertige Beschriftungen und dieselbe Bedienung. Alle Titel stehen auch außerhalb der Bilder. Bei großen Schriftgrößen oder langen Namen wechseln die Plakate in eine vertikale Anordnung. Die Bedienfelder des Rätsels bleiben von der horizontalen Blättergeste getrennt. Lesbare Texte ergänzen Farbe und Lorbeer. Beim Einzelpreis erhält die Schrift einen ruhigen Hintergrund. Hoher Kontrast, reduzierte Transparenz oder große Schrift begünstigen die separate Posterdarstellung.

Nur die offene Frage prüft nach lokaler oder ausdrücklich beauftragter Vorbereitung höchstens drei bereits dekodierte Motive auf optische Gleichheit. Die normalisierten sichtbaren Ausschnitte werden außerhalb des MainActors in einem der zwei bestehenden Arbeitsplätze verglichen. Bis zum Abschluss, bei nicht prüfbaren Bildern oder zu ähnlichen Motiven bleiben die Titelkarten sichtbar. Vergleichspixel werden anschließend verworfen. Die bestehende Obergrenze von fünf verschiedenen Posterpfaden je Tipp gilt auch bei mehrfach in der Collage verwendeten Filmen. Die Szenen reservieren ihre Motivflächen unabhängig vom Ladeergebnis.

Die App darf nach einer bewussten, erstmals angenommenen Antwort einmal kurz vibrieren. Wiederholte Darstellung, ein verspätetes Bild, eine direkte Ergebnisansicht und erneutes Betreten lösen keinen Impuls aus. Es gibt keine automatische Wiedergabe. Die [Hostingprüfung](../PR_NOTES/TMC_FILMJAHR_PR04.md) prüft zusätzlich die Größen der Antwortmotive, Lesereihenfolge und Erreichbarkeit von Auflösung sowie gleichrangigen Belegen.

## Filmjahr · PR 05/09 · Persönliche Fragen und Ergebnisse · 22.12.2026

Drei gleichwertige Antworttasten zeigen unterschiedliche ganze Zahlen von 1 bis 10. VoiceOver nennt jeweils den Wert und die Skala. Weder Reihenfolge noch Beschriftung markieren die richtige Antwort. Der vollständige Filmtitel und das Sichtungsdatum bleiben zugänglich, auch wenn ein Cover fehlt. „Überspringen“ lässt die Frage offen. „Auflösen“ zeigt das Ergebnis ohne Trefferwertung. „Noch einmal raten“ startet eine neue Runde. Nur die erstmalige bewusste Auflösung einer Runde darf einen Impuls auslösen.

Bei schmaler Breite und großer Schrift stehen die Tasten untereinander. Die geteilte Leinwand kann beide Werte samt Beschriftung untereinander zeigen. Der eigene Wert steht zuerst. Herkunft, Bezugsgröße, Richtung und Gleichstand bleiben unabhängig von Farbe und Bild verständlich. Die Filmrollen sind dekorativ. Bei reduzierter Bewegung bleiben alle Informationen und Aktionen erreichbar. Die gemeinsame Bühne für Auszeichnungen verwendet das persönliche Motiv und Mint für den eigenen Wert.

Zur Praxisabnahme gehören die tatsächliche Fokusfolge mit VoiceOver, maximale Schriftgröße, erhöhter Kontrast, reduzierte Bewegung und das schmale iPad-Fenster. Automatisierte Beschriftungs- und Geometrieprüfungen decken diese Abnahme nur teilweise ab.

## Filmjahr · PR 06/09 · Interaktiver Abspann · 22.12.2026

Auf dunklem Petrol kennzeichnen Größe und Mintkontur das gewählte Porträt. Bei einer einzigen Person steht das Motiv allein. Die Rollenwahl erscheint nur bei zwei belegten Rollen. Ein Häkchen kennzeichnet die Auswahl zusätzlich zur Farbe. Ein fehlendes Bild lässt das Monogramm und den vollen Namen sichtbar. Auswahl, Rolle, Anzahl der Filme mit eigenem Beitrag und Titel der zugehörigen Filme wechseln gemeinsam. Bei Gleichstand ist die Gesamtzahl erkennbar. Gleiche Namen sind über die Auswahl unterscheidbar.

Jede Seite zeigt höchstens drei Cover mit vollständigen Titeln. Weitere Seiten sind manuell erreichbar. Bei großer Schrift stehen Auswahl und Belege untereinander. Die Szene blättert nie automatisch. VoiceOver erhält ausgewählte Rolle und Person, Filmzahl, Titel und Seitenaktionen. Bildmotive und Schmuck erzeugen keine zweite Ansage. Der Ladehinweis bleibt auch bei fehlenden Bildern lesbar und nennt vor der Aktion die für fehlende Pfade benötigten Personen-IDs.

Zur Praxisabnahme gehören die tatsächliche Fokusfolge nach Auswahlwechsel, maximale Schriftgröße, reduzierter Bewegungsumfang, erhöhter Kontrast sowie schmale iPad-Fenster. Die synthetischen Testbilder prüfen Komposition und Wechsel. Die Ausschnitte realer Porträts müssen zusätzlich mit geeigneten Bildern kontrolliert werden.

## Filmjahr · PR 07/09 · Illustriertes Kinoticket · 22.12.2026

Ticketlayout 2 setzt die Filmzahl zwischen den Sternen auf die freie Kinoleinwand über der Skyline oder neben das leicht gedrehte, gerahmte Siegercover. Die Perspektiven tragen die Akzente Apricot und Mint sowie eine eindeutige Überschrift. Der helle Abriss enthält nur gewählte Angaben und bleibt auch ohne Highlights gestaltet. Die logische Reihenfolge der vollständigen Lesefassung gilt auch bei nebeneinander angeordneten Feldern.

Bei 1080 × 1350 Pixeln gelten seitlich mindestens 86 Pixel, oben mindestens 66 Pixel und für die Unterkante des Textes höchstens y = 1238. Schriftgrößen beginnen bei 32 Pixeln. Core Text misst die geformten Zeilen einschließlich Überhängen, Unterlängen und Ersatzschriften. Die Grenzen bleiben bei 4096 UTF-16-Einheiten je Wert und höchstens zwölf Zeilen. Verbundene Zeichen, Emoji und rechtsläufige wie linksläufige Schrift müssen vollständig erhalten bleiben. Fehlende sichtbare Glyphen und Kollisionen mit anderen Zeilen, Trennlinien, Motiv oder Abriss sperren die Ausgabe. Fünf Anordnungen stehen vor der bewussten Korrektur zur Verfügung. Kürzungen und stilles Entfernen von Werten sind unzulässig.

Die wesentlichen Texte benötigen mindestens 7:1 Kontrast zum jeweiligen tatsächlichen Hintergrund. Die Prüfung umfasst die erwarteten Schriftzüge, die Pixel beider Motive, zweidimensionale Abstände und die Lesereihenfolge. Eine reine Illustration und eine um den gewählten Filmnamen verkürzte Karte müssen als unvollständig erkannt werden.

Die Vorschau ist dekorativ. Die zugängliche vollständige Textfassung erscheint einmal. Schalter, Freigabezustand, Fehler und Korrektur bleiben bei größter Schrift erreichbar. Zur Praxisprüfung gehören VoiceOver, sichtbare Glyphen und Bildausschnitte auf iPhone und iPad, das schmale iPad-Fenster sowie die Übergabe am Gerät.

## Filmjahr · PR 08/09 · Hochformat und zugängliche Vorschau · 22.12.2026

Das Hochformat erhält eine eigene Aufteilung für Leinwand und Zahl beziehungsweise Strahlen und gerahmtes Poster. Die App setzt Kopf, Bühne, Abriss, Zeilen und Perforation direkt im angeforderten Raster. Die Ausgangsillustration behält ihr Seitenverhältnis. Auf 4:5 gelten die bisherigen Sicherheitsabstände.

Für die 1080 × 1920 Pixel große Story bleiben seitlich je 86, oben 240 und unten 260 Pixel von wesentlichen Angaben frei. Die Textflächen und der gedrehte Posterrahmen liegen innerhalb von x = 86 bis 994 und y = 240 bis 1660. Diese interne Gestaltungsentscheidung lässt Platz für mögliche Bedienelemente der Empfänger. Sie garantiert keine unverdeckte Anzeige in jeder Ziel-App. Schmuck darf bis an den Rand reichen. Die Anforderungen an vollständige Glyphen, Umbrüche, Kollisionsfreiheit, mindestens 32 Pixel Schriftgröße und 7:1 Kontrast bleiben bestehen.

Die Formatwahl vermittelt das Verhältnis über Miniaturrahmen und ausgeschriebene Auswahl. Häkchen und VoiceOver-Auswahlstatus ergänzen die farbliche Kennzeichnung. Bei großer Schrift stehen beide Tasten untereinander. Die Vorschau zeigt Format und Motiv vor dem dekorativen Bild. Sie verwendet das gewählte Seitenverhältnis mit höchstens 540 Punkten Breite und bleibt in einem einzigen Scrollbereich erreichbar. Eine einzige Vorschaugruppe enthält genau eine vollständige Lesefassung. Bei Änderung der Fenstergröße bleibt dasselbe geprüfte Ergebnis erhalten.

Zur Praxisabnahme gehören zwei iPad-Fenster, Drehung und schmale Ansicht, die Verankerung des echten Teilen-Dialogs, VoiceOver mit maximaler Schrift und die Kontrolle der tatsächlich erhaltenen Datei in beiden Formaten.

## Filmjahr · PR 08 FIX01 · Gleichbleibende Kalenderbreite · 22.12.2026

Bei gleicher Fensterbreite, Schriftstufe und Perspektive behalten Filmkalender und Monatsauswahl ihre horizontalen Grenzen beim Monatswechsel. Der ausgeschriebene Monatsname und der farbige Punkt passen gemeinsam in die Spalte. Die typografische Überschrift bleibt einzeilig, die zugängliche Monatsangabe bleibt Teil der gemeinsamen Ansage. Datum, Filmtitel und Bedientexte dürfen in die Höhe wachsen. Der dekorative Rand des schrägen Filmstreifens darf bis zum Bühnenrand laufen.

Der Vergleich umfasst alle zwölf deutschen Monatsnamen in beiden Perspektiven bei Standardschrift und AX5. Die schmale UI-Abnahme vergleicht die Kanten mit Mai und kontrolliert die vollständige Ausgabe einschließlich September.

## Filmjahr · PR 09/09 · Abnahme beider Perspektiven · 22.12.2026

Die Vorschau- und Hostingprüfungen bleiben auch bei durchgehenden Abläufen verbindlich. Für die Vollfarben der Bühne und ihrer Schaltflächen gilt im neuen Farbtest ein Mindestkontrast von 4,5 zu 1. Der bestehende Rastertest der Karten behält 7 zu 1. Fotobereiche, Verläufe, Fokusfolge, Escape, Gesten am Systemrand, Haptik und die native Zielauswahl benötigen die zusätzliche Sicht- und Geräteprüfung.

Pro Gerät werden vollständige Durchläufe und ausdrücklich angeforderte Einzelfälle getrennt geführt. Ein übersprungener iPad-Fall im regulären iPhone-Lauf benötigt seinen eigenen Nachweis derselben Kennung im iPad-Lauf. Die [Abnahmematrix](../PR_NOTES/TMC_FILMJAHR_PR09_ABNAHME.md) trennt ausgewählte Methoden, Parametrisierungen, Auslassungen, Diagnosen und offene Geräteprüfungen.
