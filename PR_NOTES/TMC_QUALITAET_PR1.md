# TMC-QUALITAET-PR 1/7 – Bewertungsansichten

## Ergebnis

Gruppenkennzahlen und Kriterienprofile passen sich an Containerbreite und
Dynamic Type an. Schmale Fenster und Accessibility-Schrift zeigen eine Spalte;
bei ausreichendem Platz erscheinen höchstens zwei. Titel und Zahlen bekommen
natürliche Höhen. Gruppen-Kriterienmittel zeigen ihre Beitragsanzahl als
verständlichen Text. Fehlende Zahlen bleiben fehlend.

Mitgliedernamen, Du, Aktualisierung und Werte werden bei Bedarf gestapelt.
Auch der vorhandene Rezensionenreader ordnet Poster, Filminformationen und
Kennzahlen adaptiv an. Die bisherige vollständige Rezension bleibt erreichbar.
DisplaySettings und MovieDetailAccessibility steuern die gemeinsame Darstellung.

## Auf isolierten Testdaten abnehmen

1. Film mit mehreren Beiträgen öffnen: Alle Bewertungen, Bereich Gruppe.
   Gruppenmittel, Fazitmittel, Beitragszahlen und alle sieben Kriterien prüfen.
   Kleines iPhone und schmales iPad-Splitfenster: Karten stapeln sich, Namen
   und Zahlen bleiben lesbar. Breites iPad: zwei Spalten bei normaler Schrift.
2. Größte Accessibility-Schrift verwenden: auch auf breitem iPad alle Kriterien
   einspaltig; lange Mitgliedernamen, Du, Datum und Werte vollständig sichtbar.
   Nur vertikales Scrollen erforderlich. Gruppen- und Mitgliederkarte vergleichen.
3. Reinen Textbeitrag ohne Zahlen ansehen: Beitrag bleibt in der Liste;
   Kriterien nicht bewertet, Fazit nicht vergeben, kein erfundener Nullwert.
   Ganze Rezension lesen öffnet denselben Reader, einschließlich aller Absätze
   und des vollständigen Kriterienprofils. Zurückweg bleibt gleich.
4. Hell/Dunkel, Dichte, Rundungen und Tint variieren. Reduzierte Transparenz:
   opake Reader-/Kartenflächen. Erhöhter Kontrast: klarere Umrisse. VoiceOver:
   Kriterium, tatsächlicher Wert und Gruppen-Beitragszahl zusammen; keine
   zusätzlich gesprochenen Balken, Schmuckicons oder doppelte Avatar-Namen.
5. Bestehenden eigenen Entwurf öffnen, in Gruppe/Reader wechseln und zurück;
   Eingaben bleiben erhalten. Speichern & weiter und zwei Fenster wie bisher
   prüfen. Dieser PR verändert keinen dieser Abläufe.

Tests: MovieRatingAdaptiveLayoutTests und MovieRatingAccessibilityTests;
danach MovieRatingGroupSummaryTests, MovieRatingReviewPresentationTests,
MovieRatingScorePresentationTests, beide MemberSelection-Suiten und die gesamte
bestehende Suite mit unverändertem Scheme filmfreaks. Debug und Release bauen.
Alle Tests bleiben mit isolierten Ressourcen und ohne Systemsprachenänderung.

## Prüfgrenze und Integration

Swift, Xcode und Simulator sind in der Lieferumgebung nicht vorhanden. Native
Typprüfung, Compilerwarnungen, Builds, Swift-/UI-Tests und VoiceOver sind daher
offen. Tatsächlich ausgeführte Quellintegritäts-, Installer-, Rollback- und
Paketchecks stehen in VALIDATION.md des ZIPs. Labeltests prüfen die gemeinsame
Beschriftungslogik, nicht eine extrahierte VoiceOver-Hierarchie.

ZIP vollständig entpacken, Installieren.command starten und den Projektordner
neben filmfreaks.xcodeproj wählen. Alle gelieferten Dateien werden gegen den
beigefügten Ausgangsstand geprüft; lokale Änderungen führen vor dem Schreiben
zum Abbruch. Backup/Rollback und vollständige Dateiliste liegen im Paket.
Keine Änderungen an Projektdatei, Scheme, Deployment, Signing, Entitlements,
Sprache, Concurrency, Persistenz, CloudKit oder Syncqueues.
