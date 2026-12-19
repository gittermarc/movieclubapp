# TMC-RUECKBLICK-PR 06/09 · Festlegen, welche Inhalte auf die Karte dürfen

19.12.2026 · Roadmappunkt 8 · `filmfreaks` · Karteninhalt Version 1

## Ergebnis und Grenzen

„Karte zusammenstellen“ führt nach der Clubübersicht oder der eigenen
Aktivität zur lokalen Auswahl. Die vollständige Textfassung zeigt genau
die aktuell gewählten Inhalte in fester Reihenfolge. Die Zeilen der
Textfassung bilden zusammen auch die VoiceOver-Beschreibung. Der sichtbare
Titelvorschlag mit Warnhinweis ist davon getrennt. Zurück oder die
VoiceOver-Escape-Geste beendet den Auftrag. Eine neue Öffnung muss Titel
und Durchschnitt wieder einzeln anfordern.

Alle 196 Dateien und Referenzen aus PR05 entsprechen der Eingabe.
Die beiden abgenommenen UI-Ergebnisse und der Unit-Nachlauf sind in
[SERIES_ACCEPTANCE.md](../SERIES_ACCEPTANCE.md) bestätigt. PR03-FIX01
und FIX02, der Profilbesitz aus PR04 und beide Zugänge aus PR05 bleiben
erhalten. Gruppeneinladungen über `GroupShareSheetView`,
`CloudSharingControllerView` und `CloudKitShareCoordinator` wurden geprüft
und bleiben unverändert. PR06 erzeugt kein Bild und öffnet keine Freigabe.
Bildgestaltung folgt in PR07, die eigentliche Übergabe in PR08.

## Produktionsweg und fachliche Entscheidungen

1. `YearInReviewClubCalculator` verwendet die bereits bereinigten
   Beiträge aus PR01. `YearInReviewFilmEvidence` meldet im laufenden
   Durchgang auch, ob eine individuelle Zahl vorliegt. Die Mitgliedsmenge
   lebt nur während der Rechnung. `YearInReviewClubReport.numericMemberCount`
   ist unabhängig von der Anzahl textlich aktiver Mitglieder und der schon
   vorhandenen Anzahl verschiedener Zahlenfilme. Keine zusätzliche Quelle.
2. `YearInReviewCardProjector` nimmt die geprüften Berichte zur Auswahl.
   `YearInReviewCardFacts` wählt je Perspektive die belegten Kandidaten.
   Den Spitzenfilm bestimmt die vollständige Anzahl Führender, auch bei
   mehr Gleichständen als Beispielen. Das Genre kommt aus dem Katalog.
   `YearInReviewCardTitle` lässt nur unveränderte, lesbare einzeilige
   Quelldaten zu. Die sichtbare Darstellung darf beliebig umbrechen.
3. `YearInReviewCardEditor` kapselt die Auswahl. Monat und Genre beginnen
   nur bei eindeutiger Führung eingeschaltet. Eine vierte Auswahl bleibt
   wirkungslos. Eine bewusste Abwahl darf eine Basiskarte ohne Highlights
   ergeben. Durchschnitt und Titel bleiben bis zur jeweiligen Wahl aus.
4. `YearInReviewCardContent`, `YearInReviewCardCutoff` und
   `YearInReviewCardHighlight` sind die unveränderlichen erlaubten Werte.
   `YearInReviewCardText` setzt daraus den Schriftzug und die deutschen
   Zeilen zusammen. Es gibt keine nachträgliche Auflösung über interne
   Schlüssel. Diagnosebeschreibungen von Auswahl, Inhalt und Highlight
   geben nur den jeweiligen Typnamen aus.
5. `YearInReviewCardSession` ist Teil des bestehenden `YearInReviewModel`
   pro Fenster. Modellgeneration und eigene Auftrags-ID verhindern
   veraltete Eingaben und eine verspätete Rückkehr aus einer früheren
   Auswahl. Die Liveprüfung beim Anzeigen und vor jeder Aktion beachtet
   auch Lesefehler ohne eigene Veröffentlichung. Ein erkannter Verlust
   löscht die Wahl. Das Wiederherstellen der Lesbarkeit holt sie nicht zurück.
6. `YearInReviewDestination` wechselt den Inhalt innerhalb der bestehenden
   Statistikroute. `YearInReviewCardEntry` in der Club- und Profilansicht
   öffnet `YearInReviewCardEditorView`. `YearInReviewCardEditorChoice`
   zeigt Verfügbarkeit, Auswahl, Warnung und die Dreiergrenze. Nur die
   erlaubte Ausgabe erreicht die gesonderte Textansicht im Editor.
   `AppShellState` beendet den Kartenauftrag beim Verlassen der Statistik
   und vor einer anderen Präsentation. Andere Fenster, Rückblickjahr,
   Perspektive und laufende Profilrechnungen bleiben erhalten.

Die [Positivliste](../Contracts/YEAR_IN_REVIEW_CONTRACT.md) gilt auch für
spätere Bilder, Dateinamen und Systemvorschauen. Die Wahl eines Titels
kann persönliche Rückschlüsse ermöglichen. Es gibt keine Zusage der
Anonymität und keine Speicherung einer Auswahl für spätere Aufträge.

## Kontrollrechnung

Unveränderte PR01-Historie am 30.09.2026 um 12 Uhr UTC. „Licht“ zählt
im Club. „Nebel“ zählt mit dem zuletzt maßgeblichen Text für A.
„Brücke“, „Hafen“ und „Nebel“ tragen Thriller. „Flut“ trägt Drama.

| Prüfung | Unser Jahr | Mein Jahr für A |
| --- | --- | --- |
| Basis | 5 Filme im Club | 4 Filme mit meinem Beitrag |
| Standard | März mit 3 Filmen, Thriller bei 3 Filmen | März mit 3 Filmen, Thriller bei 3 Filmen |
| Durchschnitt bei Wahl | (8 + 10 + 6 + 8 + 10 + 9 + 9 + 9) / 8 = 8,625. 3 Profile, 3 Zahlenfilme | (8 + 6 + 9) / 3 = 7,667 gerundet. 3 eigene Zahlenfilme |
| Titel bei Wahl | „Flut“ nach drei Fazitstimmen | „Flut“ nach drei eigenen Zahlenfilmen |

Die Karte enthält bei Titelwahl ausschließlich den Titel des Spitzenfilms.
Die Zahlen aus der Begründung seiner Platzierung bleiben intern. Um Titel
und Durchschnitt zusammen zu wählen, muss eines der beiden anfänglichen
Highlights entfallen. Für „Mein Jahr“ kann das dann so aussehen.

```text
The Movie Club
Mein Jahr 2026
Stand 30. September 2026
Filme mit meinem Beitrag · 4
Stärkster Monat · März mit 3 Filmen
Mein Durchschnitt · 7,667 von 10 aus 3 eigenen Noten zu 3 Filmen
Spitzenfilm · Flut
```

Ein eigener Datenschutzdatensatz trennt die Spitzenfilme. Der Club hat
55/9 = 6,111 gerundet und „Winter“ als Sieger. A hat 21/3 = 7 und „Sommer“
als Sieger. Alle 15 zulässigen Teilmengen je Perspektive werden mit einer
unabhängigen Erwartung verglichen, einschließlich leerer Auswahl und
umgekehrter Betätigungsreihenfolge.

## Testzuordnung

| Suite | Methoden | Nachweis |
| --- | ---: | --- |
| `YearInReviewCardEligibilityTests` | 8 | Leerer Bestand, reiner Text, kleine Gruppen, numerische Profile und Filme getrennt, ersetzte Zahl, Gleichstände und unpassende Berichte |
| `YearInReviewCardPrivacyTests` | 3 | Alle Felder und Zeilen, gesperrte Werte im Ausgangsmaterial, 30 Kombinationen, Standard und vollständiges früheres Jahr |
| `YearInReviewCardTitleTests` | 5 | Verwendete Stimmen, persönliche Mindestbasis, Steuerzeichen, lange mehrsprachige Titel und Diagnosegrenzen |
| `YearInReviewCardLifecycleTests` | 4 | Rückkehr, erneute Wahl, verspätete Aktionen, Jahreswechsel, wartende persönliche Rechnung und fehlende Basis |
| `YearInReviewCardStoreTests` | 4 | Profilwechsel mit Rückkehr, Mitgliedschaft, Daten- und Titelwechsel, Backlogkollision, gesperrter Lesezugang |
| `YearInReviewCardWindowTests` | 4 | Stichtag, Zeitzone, Gruppe, Tabwechsel, Präsentation, Ersetzung und zwei Fenster |
| `YearInReviewCardLayoutTests` | 3 | Beide Perspektiven auf 280, 320, 768 und 1.024 Punkten, normale und maximale Schrift, Hell/Dunkel, Kontrast, reduzierte Bewegung und Transparenz, lange Titel und fehlende Optionen |
| `YearInReviewCardUITests` | 4 je Gerät | Erreichbare Auswahl und Abwahl, gesperrte vierte Wahl, konkrete Titelwarnung, vollständiger Text, größte Schrift, Profil- und Datenwechsel, Abbruch und Neuöffnung |

Die Unit-Auswahl übernimmt 215 Kennungen aus PR05 und ergänzt fünf Tests
aus `DataSafetyLiveServiceGuardTests` und `DataSafetyUIFixtureSelectionTests`
sowie die 31 neuen Methoden. Die UI-Auswahl behält alle PR05-Kennungen
und fügt pro Gerät die vier Editorabläufe hinzu. Die bestehende Auswahl
in `Tools/TMCSimulator` bleibt unverändert.

## Offene Prüfungen

Debug-Build und Warnungsvergleich, Unit einschließlich Hosting, iPhone-UI,
iPad-UI und die manuelle Beurteilung von VoiceOver und Lesbarkeit sind
offen. Nur isolierte iOS-Simulatoren mit lokalen Abhängigkeiten verwenden.
Die Lieferbeilagen enthalten das Prüfprotokoll, die exakten Befehle,
erwarteten Ergebnisse und Hinweise zur Rücknahme.
