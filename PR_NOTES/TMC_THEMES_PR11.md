# TMC-THEMES-PR 11/12 · Einstellungen, Gruppen, Export und Nebenflächen

Stand 22.12.2026 · [Gestaltungsvertrag](../Contracts/APPEARANCE_CONTRACT.md) · [Bereiche und Ausnahmen](TMC_THEMES_ABDECKUNG.md)

## Ausgangspunkt

Grundlage ist das beigefügte Projekt nach [PR 10](TMC_THEMES_PR10.md). Die Paletten, sechs Profile, Speicherung, bisherigen Bereichsansichten und Fixes einschließlich der symbolischen Bewertungsaktion bleiben erhalten. Die drei Referenzseiten sind unverändert. PR 12 übernimmt die gemeinsame Abnahme.

## Was sich in der App ändert

- **Einstellungen** behalten den Fensterpfad und das bestehende Sheet. Die vorhandene Darstellung wird vererbt. Allein gehostete Seiten erhalten die Palette aus ihrer übergebenen Instanz. Listen und Formulare setzen Grund und Zeilen separat. Lange Werte dürfen unter die Beschriftung rücken. Die lokale Suche behält die direkten Wege zu Darstellung, Diagnose und Wiederherstellung.
- **Darstellung und Speicher** behalten die lokalen Farbschemata der Presetkarten und die echte Vorschau. Die Warnung über eine nicht verfügbare Datei und „Erneut versuchen“ sind separat erreichbar. Cachemessung und Bereinigung bleiben beim bisherigen Seitenmodell. Das Modell lässt sich für den Hostingtest mit einem lokalen Messdienst übergeben.
- **Streaming, Empfehlungen und Hilfe** verwenden gemeinsame Texte, Hinweise, Lade- und Fehlerzustände. Die ganze Zeile für Anbieter und Land ist antippbar. Die Attribution bleibt vollständig, Logos bleiben unverändert. Das Ersatzlogo und die Beschriftung dürfen mit der Schrift wachsen.
- **Gruppen und Mitglieder** verwenden den markierten aktiven Bereich, gestapelte lange Namen und erkennbare Statusmerkmale. Die schlichte Darstellung trennt weitere Gruppen mit Linien. Die Profilwahl zeigt „Aktiv“ und im Kinostil einen Haken. Fotos, Initialen, die Zuschnittfunktion und die native iCloud-Oberfläche bleiben erhalten. Die [Gruppenprüfung](../Contracts/GROUP_DISCOVERY_CONTRACT.md) entscheidet weiterhin über Zugriff und Wechsel. Es gibt keinen neuen Cloud-Aufruf.
- **Export** erhält eine eigene gestaltete Lesespalte mit vollständigen Beschriftungen, Auswahl, Vorschau, Bestätigung und Aktionen ab 48 pt. Der Export zeigt seine eigene Gruppe ohne zusätzlichen allgemeinen Header. Der bestehende Speicherdialog bleibt außen angebunden. Sitzung, Dokument, Freigabe, Datenfilter und beide Dateischreiber bleiben unverändert. Maßgeblich ist der [Exportvertrag](../Contracts/COLLECTION_EXPORT_CONTRACT.md).
- **Nebenflächen** umfassen QuickStart mit nativen Seiten, die manuelle Filmeingabe, Statusmeldungen, Aktivitäten und gemeinsam genutzte Fehlermeldungen für fehlende Filmziele. Die app-eigenen Toasts berücksichtigen die Einstellungen für Bewegung und Transparenz.

## Tests und Isolation

Die neuen Prüfungen verwenden lokale Ressourcen gemäß [Testisolation](../Contracts/RUNTIME_ISOLATION_CONTRACT.md). Die Schalter für die Einstellungen und den gesperrten Darstellungszugriff sind auf die isolierte Simulator-Shell begrenzt. Der Export verwendet eine getrennte Testbedienung und einen lokalen Empfänger. Im Cachetest liefert eine nur im Debug-Simulator verfügbare Initialisierung einen festen Verbindungsstatus ohne gestartete Netzwerkbeobachtung. Die produktive Verbindungserkennung bleibt unverändert.

| Tests | Prüfaussage |
|---|---|
| `SettingsThemeTests` | Bei offener Seite und reinem Flächenwechsel bleibt es bei einer Cachemessung ohne Gruppenabruf. Ein ausdrücklich angeforderter neuer Messlauf zählt als Gegenprobe. Der Dateizugriff scheitert lokal, gelingt nach Freigabe und erhält die Auswahl beim Neustart. Lange Werte und Toasts wachsen. |
| `GroupThemeTests` | Prüft Kontraste in beiden Schemata, Initialen, lange Gruppennamen mit 280 und 320 pt, maximale Schrift und unveränderte Zugriffsrechte bei offener Ansicht mit teilweiser Gruppenprüfung. |
| `CollectionExportThemeTests` | Prüft die offene Vorschau bei 280 pt, Aktionsmaße, unveränderte Generation und Abbruch einer laufenden Vorbereitung. Bei identischen Daten und festem Zeitpunkt müssen JSON sowie CSV mit Komma und Semikolon für Film Noir, Red Carpet und Drive-In bytegleich sein. |
| `SecondarySurfaceThemeTests` | Prüft die gemessene Seitenhöhe von QuickStart, vier Toastarten und Stilwechsel im offenen Formular ohne Filmanlage. Enthält auch Blockbuster. |
| `SettingsThemeUITests` und `GroupThemeUITests` | Prüfen die Fehlermeldung samt Wiederholung und aktiver Karte, leere Suche, Wiederherstellungsweg und Wechsel von der zuletzt bekannten zur bestätigten Gruppe. |
| `CollectionExportPhoneUITests` und `CollectionExportPadUITests` | Wechsel bei offener Vorschau, unveränderte Dateigröße, lokale Prüfung der Datei und abgebrochene Übergabe. Auf dem iPhone wird „Sichern“ geprüft, auf dem iPad „Teilen“. Es gibt keine reale Freigabe. |

Die UI-Tests behalten Vergleichsbilder mit dem Präfix `TMC-THEMES-PR11-` im lokalen Xcode-Ergebnis. Geplant sind Einstellungen, Speicherfehler, Gruppen und Export. Für die spätere Sichtprüfung sind auch Tastatur, Fotos, Dialoge, lange Namen, VoiceOver und die Fensterbreite des iPads relevant.

## Prüfstand

**Hier ausgeführt**

- Statische Swift-Syntaxprüfung der 66 neuen oder geänderten Swift-Dateien über Tree-sitter, Importvergleich je Target, Leerraumprüfung und [Restprüfung der Flächen](TMC_THEMES_ABDECKUNG.md). Die bisherigen 53 direkt gesetzten Accessibility-IDs im geänderten Produktivcode sind erhalten. Hinzu kommt `appearance.storageRetry`. Die bisherigen Sperren, destruktiven Rollen, Lebenszyklus- und Aktionsanschlüsse wurden im Quellvergleich geprüft.
- 98 Python-Tests aus TMCSimulator, TMCPerformance, TMCRecommendations und TMCYearInReview bestanden. Quellabgleich der Testmethoden einschließlich aller parametrisierten Varianten. Getrennte Prüfungen des Warnvergleichs und der Diagnosekategorien. 29 simulierte Fälle für Gerätewahl, Teststart und Ergebnisprüfung, darunter fehlende Varianten, falsches Ziel und fehlerhafte Ergebnisse.
- Paketprüfung auf Wegwerfkopien mit Vorprüfung, Sicherung, Installation, identischer Wiederholung und Konflikten vor und nach Installation. Zusätzliche Gegenproben mit fremdem Projekt, ungültigen Pfaden, Links, geänderter Lieferdatei und simuliertem Schreibfehler samt Rücknahme. Scheme, Targets, Testplan, Messwerkzeuge und Design-PDF bleiben bytegleich.

**Fehlgeschlagen**

Keine verbleibenden Fehler in den hier ausführbaren Prüfungen. Die absichtlich ausgelösten Konflikte und Abbrüche wurden als solche erkannt.

**Warnungen**

Der letzte Unit-Lauf aus PR 10 bestand mit 223/223 Methoden. Alle 94 Swift-Warnstellen lassen sich im Quellstand zuordnen. In den geänderten Dateien liegt eine bekannte Stelle in `MovieFeedbackCleanupStatus.swift`, bisher Zeile 24, jetzt Zeile 27. Die drei weiteren Logmarkierungen aus PR 10 bleiben ohne Rohprotokoll ungeklärt. Der neue Starter erfasst für solche Treffer zusätzlich Phase, Kategorie, Häufigkeit und gegebenenfalls den vorherigen Testmarker. Zeitliche Nähe belegt keine Ursache. Neue Swift-, UIKit- und Laufzeitwarnungen sind erst nach einem nativen Lauf beurteilbar.

**Auf dem Mac offen**

1. `PRUEFEN.command`, Wahl 1 auf dem iPhone. 331 Unit- und Hostingmethoden in 89 Suiten, mit Varianten 488 Ausführungen. Dazu gehören die Gruppenlayouts, Einstellungssuche, Export-Hosting und JSON- und CSV-Lesertests.
2. Wahl 2 auf dem iPhone mit 52 UI-Tests. Wahl 3 getrennt auf dem iPad mit 53 UI-Tests im Vollbild ab 900 pt Breite. Die adaptiven iPad-Tests laufen nur dort. Die UI-Läufe bleiben bis zum vorgesehenen Termin offen.
3. Pro Lauf die `Ergebnis.json` im jeweiligen Ergebnis-ZIP prüfen. Lokale Rohprotokolle und `Tests.xcresult` für die Sichtkontrolle aufbewahren. Der Starter verwendet `filmfreaks` in Debug, den seriellen Plan `TMC-Deutsch` und explizite Testkennungen. Die Simulatorsprache bleibt unverändert.

Hier stehen weder Xcode noch das Apple-SDK zur Verfügung. Die Prüfungen ergeben keine native Build- oder Sichtfreigabe.

## Commit

`feat(settings): finish theme coverage for groups, profiles and export controls`
