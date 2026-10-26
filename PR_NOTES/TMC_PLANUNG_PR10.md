# TMC-PLANUNG-PR 10/12 – Genre und Laufzeit lokal filtern

Stand: 26.10.2026. Grundlage ist das beigefügte Projekt nach PR 01–09
einschließlich der darin integrierten Testnachträge.

## Umsetzung

Gemeinsame kleine Candidate-Facts-Projektion, reine Filterengine und flüchtige
Sitzung ergänzen die vorhandenen Planungspicker und das klassische Roulette.
Die native Filterauswahl bietet mehrere Genres, eine inklusive Maximaldauer
(unbegrenzt/90/120/150 oder genauer Wert) und das ausdrückliche Einbeziehen
ungeprüfter Filme. Vollständige Gründe und vorhandene Cachefrische sind lesbar;
Filter zurücksetzen ist direkt erreichbar. Verdeckte ausgewählte Filme bleiben
ausgewählt und werden erklärt.

Eine Quelle allein wählt für eine neue Abstimmung keine Filme aus. Die frühere
automatische Vorwahl aller zulässigen Presetfilme entfällt gezielt: Der gewählte
UUID-Satz startet leer, Filme kommen erst durch ausdrückliche Auswahl hinzu.
Nur die betroffene bisherige Testerwartung wird entsprechend angepasst; die
Quellen-/Kandidatenprüfungen bleiben erhalten.

Der Filter liest nur vorhandene Movie-Genrewerte und bekannte movieDetails-
Cacheschlüssel. Positive Laufzeit kommt aus TMDbMovieDetails.runtime; Movie
erhält kein Laufzeitfeld. Fehlende/fehlerhafte/zu alte Daten werden nicht als
negative Antwort oder leerer Erfolg ausgegeben. Keine neuen TMDb-Requests,
Anbieterabfragen oder Hintergrundauffüllung. PR 11/12 bleiben eigene Schritte.
Ohne aktive Kriterien startet kein Detailread. Vollständig lokal bekannte
Genreangaben erfordern auch bei reinem Genrefilter keinen Detailcache.

Geänderte Roulettepools entwerten alte Spins und Gewinner; die vorhandene
Gewinner-entfernen-Aktion bleibt lokal. Eine spätere Filterwahl ändert keine
veröffentlichten Abstimmungskandidaten, Stimmen oder Presets. Der Abschluss-/
Gesehen-Filmpicker und sämtliche Sichtungs-/Rating-/Entwurfswrites bleiben bei
ihren bisherigen ausdrücklich beauftragten Abläufen.

Verbindliche Semantik, exakte Genrezuordnung, Cachelesegrenzen und Anschlüsse:
Contracts/MOVIE_NIGHT_SELECTION_FILTER_CONTRACT.md.

## Einbau

1. Xcode schließen und das Patch-ZIP vollständig entpacken.
2. Den enthaltenen macOS-Installer per Doppelklick starten und die vorhandene
   Projektwurzel wählen. Er prüft Ausgangsdateien und erstellt vor Änderungen
   ein Backup. Bei abweichenden Dateien oder Teilinstallation zunächst die
   ausgegebene Ursache klären; keine Dateien darüberkopieren.
3. Das bestehende Projekt öffnen. Debug/Release und Build for Testing ausführen,
   anschließend die gezielten SelectionFilters-/Roulette-Tests sowie die
   vorhandenen FilmPollUI-, Preset-, Planning-/Completion-Regressionen starten.
4. Bei Bedarf den beigefügten Rollback mit dem erzeugten Backup verwenden.
   Geänderte installierte Dateien werden nicht ungeprüft ersetzt oder gelöscht.

Projektdatei/.xcodeproj, Scheme, Deployment, Signing, Entitlements, Sprachen und
Concurrencykonfiguration bleiben unverändert. Synchronisierte Quellordner binden
die neuen kleinen Dateien ein. Keine Appdaten löschen oder zurücksetzen.

## Kurzer manueller Abnahmeweg

1. In einer größeren Gruppe Roulette öffnen. Ohne aktive Filter bleibt die
   vorhandene zulässige Auswahl erhalten. Genre Action und Komödie wählen:
   beide gelten alternativ. Bis 120 Minuten hinzufügen: 120 bleibt, 121 fällt
   heraus. Unbekannte Laufzeiten erscheinen separat; Ungeprüfte einbeziehen
   erweitert den Pool nur ausdrücklich und wird benannt.
2. Ungeprüfte und Lokale Prüfergebnisse öffnen. Gründe unterscheiden fehlende
   TMDb-ID, fehlenden Cache, Lesefehler und alte Daten. Vorhandener Cachezeitpunkt
   wird als lokaler Stand erklärt. Keine passende Auswahl und Noch nicht genug
   Daten prüfen; bei leerem Pool bleibt Starten gesperrt. Zurücksetzen öffnet
   wieder die vollständige zulässige Quelle.
3. Drehen und danach den Filter oder die Quelle ändern. Der alte Gewinner darf
   nicht als Vorschlag übernommen werden. Gewinner entfernen und weiterdrehen
   darf weder Backlog noch gespeicherte Auswahl verändern.
4. Neue Filmabstimmung aus Backlog sowie gespeicherter Auswahl erstellen.
   Prüfen, dass die Quelle zunächst keine Filme auswählt. Filme wählen, durch
   Suche/Filter verbergen und die sichtbare Erklärung samt
   Abwahlweg prüfen. Die Auswahl bleibt erhalten. Zwei bis zwanzig ausdrücklich
   gewählte Kandidaten vor Veröffentlichung prüfen; danach Filter/Presets ändern
   und die unveränderten veröffentlichten Optionen und Stimmen kontrollieren.
5. Gespeicherte Auswahl bearbeiten sowie Filmabend vorschlagen/bearbeiten.
   Filme filtern öffnet die vollständige Auswahl mit derselben Semantik. Abbruch
   schreibt keine Änderungen. Gruppe und Profil A → B → A wechseln: alte
   Filter-/Spinaktionen dürfen nicht wieder gültig werden. Zwei Fenster mit
   unterschiedlichen Filterwerten bleiben unabhängig.
6. Schmale iPhones, iPad/Split View, große Accessibility-Schrift, VoiceOver,
   Hell/Dunkel und Reduce Motion prüfen. Zusammenfassung und primäre Aktionen
   müssen erreichbar und Zustände ohne Farberkennung verständlich bleiben.

Die Prüfung funktioniert mit vorhandenen lokalen Metadaten auch ohne Netz.
Keine neuen Daten werden absichtlich heruntergeladen; ein unbekannter Film
bleibt bis zu einer anderen ausdrücklich bestehenden Metadatenaktion ungeprüft.

## CloudKit und Prüfung

Für PR 10 gibt es keine manuellen CloudKit-Schritte in Development oder
Production: keine neuen Felder, Typen, Indizes, Parents, Routingwege oder Rechte.
Die bereits erforderlichen Voraussetzungen aus PR 01–09 bleiben bestehen.
Hier wurde kein Schema bereitgestellt, kein Commit/Push/Deployment ausgeführt
und kein produktiver Datenbestand verändert.

Tatsächlich ausgeführte Prüfungen stehen im Lieferpaket VALIDATION.md. In dieser
Umgebung fehlen Swift, Xcode und Simulator; native Typprüfung, Builds, Testläufe
und Geräte-/Accessibilityabnahme bleiben offen. Kein gemessener Performancegewinn.

Committext: `TMC-PLANUNG PR10: Genre- und Laufzeitfilter aus lokalen Caches integrieren`
