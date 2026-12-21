# TMC-EXPORT-PR05/08 · Vorschau und Datei im Ursprungsfenster

20.12.2026 · App, Target und Scheme `filmfreaks` · [Vertrag](../Contracts/COLLECTION_EXPORT_CONTRACT.md#fensterauftrag)

## Produktive Anschlüsse

1. Das vorhandene `AppShellState` besitzt bei Bedarf `collectionExport`. PR06 ruft nach Eintritt in das Einstellungsziel einmal `begin` mit den bestehenden Stores, dem erwarteten Kontext und der Uhr auf. Der Fensterbesitzer hält die Öffnung. Wiederholte Darstellung liest das bestehende Objekt. Ein zweiter Start im selben Ziel wird abgewehrt. Es gibt noch keinen Menüpunkt, neuen Routentyp oder Systemdialog.
2. Der Aufrufer erfasst für Bedienelemente die angezeigte `generation`. Änderungen laufen über `configure`. Erst `prepare` erfasst Zeitpunkt und Quelle. Es gibt keine automatische Arbeit beim Öffnen, beim Zurückkehren oder bei einer Store-Veröffentlichung.
3. Die Ansicht liest `state`, `options`, `format`, `localGroupName` und `preview`. Die Vorschau enthält nur Werte für die Prüfung. `confirm` und `file` verlangen die Generation der geprüften Vorschau. PR07 muss beim tatsächlichen Abruf erneut `file(generation:)` aufrufen. Ein Rückruf darf nur die alte Generation und einen schwachen Verweis festhalten. Keine Bytes im Navigationspfad.
4. `cancel` beendet eine Berechnung, `discard` verwirft ein Ergebnis und `reset` prüft eine vorübergehend verlorene Berechtigung nach ausdrücklicher Aktion neu. Das Fenster schließt mit `end(id:)` nur seine eigene Öffnung. Tab, Einstellungspfad, Präsentation und Kontext werden unabhängig vom Lebenszyklus einer View beobachtet.

## Entscheidungen

- Die erste Wahl lautet JSON, beide Listen und nur Filme. Die Einwilligung für Namen, Kommentare, Orte und verborgene Backlog-Bewertungen folgt weiterhin den PR02-Regeln. Die Sichtprüfung kommt ohne Textbeispiele aus. So müssen keine ausgewählten Kommentare, Namen oder Filmtitel zusätzlich vorgehalten werden.
- Die Öffnung hält einen kleinen PR01-Nachweis. `CollectionExportSource.matches` vergleicht den Nachweis der einmal erfassten Quelle mit dem ursprünglich bestätigten Stand. Die Listen werden beim Lesen des Zustands weder verglichen noch ausgewertet.
- Bei einem Store-Signal werden Generation, Datei, Wahl und Bestätigung sofort entwertet. Eine Sperre bis zum nächsten MainActor-Durchlauf verhindert eine Wiederaufnahme aus einem synchronen `willSet`-Rückruf. Im neuen Durchlauf wird nur die Sperre aufgehoben. Es startet keine Arbeit.
- `CollectionExportAccess.check` bewertet auch das eingehende Discovery-Ergebnis mit den PR01-Regeln. Für eine lokale Gruppe ohne ID entfällt diese Beobachtung. Die ursprünglichen Sitzungen, das vollständige Ticket und aktuelle Lesefehler werden an den Grenzen erneut geprüft.
- Die private Warteschlange jeder Öffnung hat genau einen Rechenplatz und einen ersetzbaren Folgeauftrag. Sie wartet auch auf einen bereits abgebrochenen, noch angehaltenen Schreiber. Der Abbruch erreicht den abgetrennten Task. Die Arbeitsstufen prüfen zusätzlich vor der Veröffentlichung, dass die ursprüngliche Generation noch gültig ist.
- Der Schreiber sieht ausschließlich das ausgewählte Dokument, die konkrete Formatwahl und das Budget. Das CSV-Trennzeichen und die Zahl der echten Textmarkierungen liegen als lokale Ausgabedaten vor. Es wird keine zweite Datei erstellt, eingelesen oder in einen vollständigen Text umgewandelt.

## Nachweise im Simulator

| Suite mit Präfix CollectionExport | Methoden | Ausführungen | Schwerpunkt |
| --- | ---: | ---: | --- |
| ConsentTests | 4 | 4 | Backlogentscheidung, Profil, erneute Freigabe, ungültige zweite Liste, Gruppenbezeichnung und geänderte Felder |
| WindowTests | 2 | 5 | Zwei echte Fensterzustände mit gemeinsamen Stores, Tab, Pfad, Präsentation, Aktivierung und freigegebenes Fensterobjekt |
| OpeningAccessTests | 6 | 9 | Konto, Rootrecht, fremder Teilfehler, Routing, drei nicht publizierte Sitzungen und echtes lokales Ziel |
| OpeningStoreTests | 6 | 10 | Gruppe und Profil A → B → A, Mitglieder, Korrekturen beider Listen, vier kurze Lesesperren, synchroner Rückruf |
| OpeningLifetimeTests | 4 | 5 | Neue Öffnung, Wahl vor dem ersten Start, Sitzungswechsel während des Schreibens und spätes Ergebnis |
| RaceTests | 4 | 6 | Uhr, Doppeltipp, exakte Schreibzahl, Abbruch, 36 schnelle Folgeaufträge, Feldänderung mit verworfenem Nachrücker |
| RaceLifetimeTests | 3 | 3 | Bewusster neuer Versuch, unabhängige Fenster, schwacher Nachweis der Freigabe von Öffnung und Ergebnis |
| PreparedHistoryTests | 1 | 3 | Bestätigte Originalbytes und vollständige handgeschriebene Referenz für JSON und beide CSV-Dialekte |
| PreparedErrorTests | 3 | 5 | Ein Byte unter der tatsächlichen Größe, problematischer CSV-Text, falsches Format und überschrittenes Budget |
| PreviewEmptyTests | 3 | 3 | Null Filme, kein eigener Beitrag, bewusste Reduktion und unklare Zuordnung |
| PreviewScopeTests | 2 | 2 | Neun echte Markierungen bei zwei Zeilen, unveränderte Bytes trotz Änderungen an abgewählten Inhalten |
| Gesamt | 38 | 55 | Im vollständigen Unit-Lauf |

`CollectionExportPausedWriter` hält die erste echte Datei vor der Rückgabe an. Der Test gibt den Auftrag gezielt mit Erfolg oder Fehler frei. Die Prüfungen verwenden keine Wartezeiten oder Abfrageschleifen. Der Lebensdauernachweis hält das Ergebnis ausschließlich schwach. Die reale Historie stammt direkt aus `YearInReviewHistory.watched` mit `members` und `now` in UTC. Erwartet sind zehn Filme, davon neun mit 19 Beiträgen, und 20 logische CSV-Datenzeilen. Die aus den tatsächlich abgerufenen Bytes rekonstruierten Beziehungen müssen vollständig dem unabhängigen PR03-Soll entsprechen.

## Offene Prüfungen und Folgearbeit

Die [Serienabnahme](../SERIES_ACCEPTANCE.md) führt die benannten Regressionen und die Sollzahlen. Der native Build, Laufzeitisolation, Testbaum, Warnungsdifferenz, Beobachtung und Log sind erst nach einem isolierten iPhone-Simulatorlauf belegbar. Es gibt keinen zusätzlichen UI-Lauf für PR05. Messungen und Full bleiben zurückgestellt.

PR06 ergänzt die Einstellungen und die Bedienung der Wahl. PR07 ergänzt die bewusste Systemübergabe und die Bereinigung des dafür nötigen flüchtigen Zustands. PR08 prüft den vollständigen Ablauf. Bestehende Abnahmen, die Backlog-Sperre im Filmdetail und die Datenformate bleiben erhalten.
