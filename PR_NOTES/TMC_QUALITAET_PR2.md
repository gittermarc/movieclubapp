# TMC-QUALITAET-PR 2/7 – Timeline

Quellstand: 27.10.2026.

## Ergebnis

Die Timeline behält ihre Posterkarte und den vorhandenen Filmzugang. Reicht der
Platz für die vollständige Information nicht, wächst die Informationsfläche
unter dem Poster mit. Breite Container nutzen Poster und Information
nebeneinander; Accessibility-Schrift bleibt vertikal. Postergrößen sind dabei
begrenzt. Titel und Orte werden vollständig umbrochen, Datum und Ort können sich
stapeln. DisplaySettings und die vorhandene Kontrasthilfe bleiben maßgeblich.

Reduzierte Bewegung wählt einen separaten statischen Posterpfad ohne
Scrollkoordinaten und Parallaxüberhang. Der normale Pfad behält die subtile
Bewegung und den korrekten Zuschnitt. Die gemeinsame Informationsprojektion
liefert das vollständige VoiceOver-Label und berücksichtigt dieselben
Bewertungsoptionen wie die sichtbare Karte.

Timelinefilter, Monatsordnung, Statistik, Berechnung und die bestehende Route
mit Film-UUID, Gruppe und activationID bleiben unverändert. Die Ergebnisse von
PR 1 sowie Ratinghosts, Entwürfe, Checkpoints, Handoffs, Push und Syncqueues
bleiben erhalten. Keine CloudKit-, Datenformat- oder Projektkonfigurationsänderung.

## Auf isolierten Daten abnehmen

1. Mit lokalem Testfilm und normaler Schrift die Timeline auf kleinem iPhone
   öffnen. Kurzer Titel und Metadaten bleiben auf dem Poster. Einen langen Titel
   und langen Ort verwenden: vollständige Texte bleiben lesbar, bei Platzmangel
   wächst die Informationsfläche unter dem Poster. Datum und Ort dürfen sich
   stapeln. Die ganze Karte öffnet weiter dasselbe Filmdetail.
2. Dasselbe auf breitem iPad und in schmalem Split View prüfen. Breite Container
   zeigen Poster und Information nebeneinander, ohne riesiges Hochformatposter.
   Beim Verkleinern und erneuten Vergrößern muss die passende Anordnung entstehen.
   Größte Accessibility-Schrift lokal in der Testoberfläche injizieren: auch auf
   breitem iPad vertikal, vollständige Texte und nur vertikales Scrollen nötig.
3. Fehlenden Posterpfad und lokal fehlgeschlagenes Bild prüfen: Filmicon bleibt,
   Texte und Kartengröße passen weiterhin. Eine isolierte Karte mit nil-Datum
   zeigt Datum unbekannt; das Modell bleibt nil. Fehlender/blanker Ort wird
   weggelassen. Undatierte Filme werden in der echten Timeline weiterhin nach
   dem bestehenden Snapshotvertrag ausgeschlossen.
4. Mit lokaler Accessibilityinjektion reduceMotion ein-/ausschalten und scrollen.
   Statisch entsteht keine Parallaxbewegung; normal bleibt sie subtil und
   begrenzt. Beim Größenwechsel dürfen keine Bildlücken entstehen. Hell/Dunkel,
   erhöhte Kontraste, reduzierte Transparenz sowie DisplaySettings für Dichte,
   Rundungen und Schriftentwurf prüfen.
5. Bewertungen sichtbar/verborgen, TMDb-Fallback erlaubt/verboten und beide
   ratingDisplayMode-Werte prüfen. Mit Gruppenwert, nur TMDb-Wert und reinem
   Textbeitrag vergleichen: sichtbare Werte folgen den bestehenden Funktionen.
   VoiceOver liest Titel, Jahr, tatsächliches Datum, vorhandenen Ort und nur den
   sichtbaren Bewertungswert. Keine doppelten Poster-/Iconansagen; ein einzelner
   Navigationslink bleibt bedienbar.
6. Film öffnen, Gruppe A → B → A wechseln beziehungsweise Film entfernen und
   altes Ziel erneut verwenden. Der bestehende Verfügbarkeitszustand und die
   alten Schreibsperren bleiben erhalten. Aus dem gültigen Detail eigenen
   Entwurf öffnen, sichern/fortsetzen und zurück zur Timeline; keine geänderten
   Handoff-, Checkpoint- oder Entwurfsabläufe.

Die automatische Abnahme verwendet ausschließlich isolierte Daten, eigene
Testdefaults, Bildbytes im Speicher und lokal injizierte Locale, Kalender,
Zeitzone, Schrift und Accessibility. Gerätesprache, AppleLanguages, AppleLocale
und Systemeinstellungen werden nicht verändert. Die manuellen Schrifttests
können ebenfalls über diese lokale Testinjektion erfolgen.

## Native Prüfungen

Neue Tests unter filmfreaksTests/Timeline/Quality ausführen. Gemountete Karten
nach ihren Größen-/Textmesscallbacks beurteilen; eine erste synchrone
sizeThatFits-Messung allein belegt nicht die endgültige Kartenanordnung.
Anschließend unveränderte TimelineSnapshotBuilderTests, TimelineViewModelTests,
TimelineContextTests einschließlich der A → B → A-/Navigationsregressionen sowie
die PR-1-Layout-/Accessibilitytests ausführen. Danach Debug/Release und die
vollständige bestehende Unit-/UI-Suite mit unverändertem Scheme filmfreaks.
VoiceOver auf dem Gerät gesondert prüfen; Labeltests lesen keine native
Accessibilityhierarchie aus.

## Integration und Prüfgrenze

Das ZIP vollständig entpacken und Install.command doppelklicken. Den Ordner
auswählen, der filmfreaks.xcodeproj und filmfreaks enthält. Der Installer prüft
alle Ausgangsdateien und Payloadprüfsummen vor dem Schreiben, erstellt ein
Backup und verweigert abweichende lokale Stände. Vollständige Dateiliste und
Rollback.command liegen im Paket; der Rollback überschreibt keine inzwischen
bearbeiteten Dateien. Xcode-Projekt, Scheme, Deployment, Signing, Entitlements,
Sprach- und Concurrencyeinstellungen bleiben erhalten.

Hier fehlen Swift, Xcode und Simulator. Native Typprüfung, Compilerwarnungen,
Builds, Testausführung, Finderdialog und Geräte-/VoiceOverabnahme sind offen.
Tatsächlich ausgeführte Quellintegritäts-, Syntax-, Installer-, Rollback- und
Paketprüfungen werden separat in VALIDATION.md im ZIP ausgewiesen. Aus dem
implementierten Quellstand wird kein erfolgreicher nativer Testlauf abgeleitet.

Committext: `fix(timeline): adapt cards for readability and reduced motion`
