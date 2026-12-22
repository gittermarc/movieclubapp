# TMC-PLANUNG – PR 01–12 und integrierte Vorgängerserie

## Abstimmungen · PR 05/13 · 22.12.2026

Der eingereichte PR04-Lauf deckt alle 338 Methoden in 84 Suiten mit 387 Ausführungen ab. Die 2.861 Swift-Dateien der Eingabe zu PR 05 stimmen damit überein. Alle 94 Swift-Warnstellen waren bereits bekannt. Der einzelne UIKit-Hinweis aus PR 03 trat im PR04-Lauf nicht erneut auf.

Für PR 05 mit Wahl 1 in `PRUEFEN.command` beginnen. 359 Unit- und Hosting-Methoden in 86 Suiten ergeben 408 erwartete Ausführungen. Die zurückgestellten UI-Läufe prüfen später je 24 Methoden auf iPhone und iPad mit Wahl 2 und 3. Je Lauf Ziel, vollständige Auswahl, Varianten, Überspringen, Warnstellen, Laufzeitmeldungen und Simulatorzustand abgleichen. Die native Abnahme von PR 05 steht aus.

[Prüfbericht](PR_NOTES/TMC_ABSTIMMUNGEN_PR05.md) · [Gestaltung, Seiten 2, 6 und 7](PR_NOTES/TMC_ABSTIMMUNGEN_DESIGN/TMC-Abstimmungen.pdf)

## Abstimmungen · PR 04/13 · 22.12.2026

Der eingereichte PR03-Unit-Lauf ist bestanden. Alle 323 Methoden in 83 Suiten mit 372 Ausführungen liefen auf dem iPhone 17 Pro unter iOS 26.5. Die Swift-Quellen stimmen mit der Eingabe zu PR 04 überein. Alle 60 Swift-Warnstellen waren bereits bekannt. Eine einzelne UIKit-Meldung zum Erscheinungsübergang des HostingControllers bleibt zu beobachten. Die zeitliche Nähe zu Testmarkern belegt keine Ursache.

Für PR 04 zuerst `PRUEFEN.command` mit Wahl 1 verwenden. Erwartet werden 338 Methoden in 84 Suiten mit 387 Ausführungen einschließlich Varianten. Die zurückgestellten UI-Läufe prüfen später je 18 Fälle über Wahl 2 auf dem iPhone und Wahl 3 auf dem iPad. Im Ergebnis Methoden, Varianten, Warnstellen, UIKit-Kontext und Simulatorzustand getrennt prüfen. Unit und Hosting sind auf dem iPhone 17 Pro unter iOS 26.5 vollständig bestanden. Beide UI-Läufe stehen aus.

[Prüfbericht und Auswahl](PR_NOTES/TMC_ABSTIMMUNGEN_PR04.md) · [Entwurf, Seiten 2 und 7](PR_NOTES/TMC_ABSTIMMUNGEN_DESIGN/TMC-Abstimmungen.pdf)

## Abstimmungen · PR 03/13 · 22.12.2026

Der eingereichte Lauf nach PR 02 FIX01 hat 229 Methoden mit allen 253 Ausführungen auf dem iPhone 17 Pro unter iOS 26.5 bestanden. 60 Swift-Warnstellen waren bereits in PR 02 vorhanden. Die Swift-Quellen des Ausgangsprojekts passen zu diesem Ergebnis. Die UI-Läufe blieben zurückgestellt.

Für PR 03 beginnt die native Prüfung mit `PRUEFEN.command`, Wahl 1. Vorgesehen sind 323 Methoden in 83 Suiten mit 372 Ausführungen. Wahl 2 und 3 prüfen später je 15 UI-Methoden auf iPhone und iPad. Getrennt bewerten, ob alle Fälle liefen, welche Warnungen hinzugekommen sind und ob die manuellen Geräteprüfungen abgeschlossen sind. Die Unit- und Hosting-Auswahl wurde vollständig bestanden. Die beiden UI-Läufe wurden zurückgestellt.

[Prüfbericht und konkrete Auswahl](PR_NOTES/TMC_ABSTIMMUNGEN_PR03.md) · [Gestaltung, Seiten 6, 1, 3 und 7](PR_NOTES/TMC_ABSTIMMUNGEN_DESIGN/TMC-Abstimmungen.pdf)

## Abstimmungen · PR 02/13 · 22.12.2026

[Prüfbericht, Auswahl und offene Geräteprüfungen](PR_NOTES/TMC_ABSTIMMUNGEN_PR02.md) · [Gestaltung, Seiten 1, 6 und 7](PR_NOTES/TMC_ABSTIMMUNGEN_DESIGN/TMC-Abstimmungen.pdf)

Für den Ausgangsstand PR 01 bestätigt der eingereichte Unit-Lauf 212 von 212 Methoden in 231 Ausführungen. Die dort vertagten UI-Läufe bleiben offen. PR 02 migriert die Erstellung auf Kalendertipps und native Zeitwahl. Die Tests für Uhr, Antwort, Festlegung und Auswertung bleiben Bestandteil der Prüfung. Die Fortsetzung verwendet die festen UTC-Fälle von 1970, die Freitage 8., 15. und 22. Januar 2027, beide Zeitwechsel 2027 und den Schalttag 2028. Der bestehende UI-Testhost beginnt am 18.10.2030. Die passenden UI-Fälle verwenden deshalb den 27.10.2030, drei Freitage im Januar 2031 und den 30.03.2031.

Im Paket für PR 02 `PRUEFEN.command` getrennt für Unit und Hosting, iPhone sowie iPad starten. Die Auswahl umfasst 229 Methoden in 53 Suiten mit 253 Ausführungen und je zehn UI-Methoden pro Gerätefamilie. Die Unit-Prüfung wurde nach FIX01 bestanden. Beide UI-Läufe bleiben offen. Zusätzlich die beiden Referenzpresets, VoiceOver, 320 pt, AX5, Fensterbreiten und Übergaben mit ungespeicherten Eingaben prüfen.

## Darstellung · PR 12/12 · 22.12.2026

[Abschlussstand](PR_NOTES/TMC_THEMES_PR12.md) mit 3.380 Unit- und Hostingmethoden in 829 Suiten, 4.171 geplanten Ausführungen mit Varianten sowie 22 iPhone- und 24 iPad-Methoden. Debug, Release, native Tests, Warnvergleich und [Praxischeck](PR_NOTES/TMC_THEMES_PR12_PRAXISCHECK.md) stehen aus. Keine Serienfreigabe. Die [Matrix](PR_NOTES/TMC_THEMES_PR12_MATRIX.md) nennt die tatsächlichen Auswahlen.

## Darstellung · PR 11/12 · 22.12.2026

[PR 11](PR_NOTES/TMC_THEMES_PR11.md) hat 331/331 Methoden in 89 Suiten auf dem iPhone 17 Pro mit iOS 26.5 bestanden, mit Varianten 488 Ausführungen. Alle 94 Swift-Warnstellen waren bekannt. Die gesonderten UI-Auswahlen mit 52 iPhone- und 53 iPad-Tests und die Sichtkontrolle der [Bereiche und Ausnahmen](PR_NOTES/TMC_THEMES_ABDECKUNG.md) bleiben offen.

## Darstellung · PR 10/12 · 22.12.2026

[PR 10](PR_NOTES/TMC_THEMES_PR10.md) hat 223/223 Unit- und Hostingmethoden in 53 Suiten auf dem iPhone 17 Pro mit iOS 26.5 bestanden. Alle 94 Swift-Warnstellen waren bekannt. Drei weitere Logmarkierungen sind ohne Rohprotokoll ungeklärt. Die UI-Läufe mit 18 iPhone- und 19 iPad-Tests bleiben vertagt.

## Darstellung · PR 09/12 · 22.12.2026

[PR 09](PR_NOTES/TMC_THEMES_PR09.md) hat 214/214 Unit- und Hostingmethoden in 47 Suiten auf dem iPhone 17 Pro mit iOS 26.5 bestanden. Alle 95 zuordenbaren Swift-Warnstellen waren bekannt. Die UI-Läufe mit je 41 Methoden auf iPhone und iPad und die bisherigen Sichtprüfungen bleiben vertagt.

## Darstellung · PR 08/12 · 22.12.2026

PR 07 hat 168/168 Unit- und Hostingmethoden bestanden. Vor FIX01 bestanden in PR 08 auf dem iPhone 17 Pro mit iOS 26.5 genau 121 von 123 Methoden. Die beiden Filmtests meldeten einen Timeout bei der ersten Bereitschaftsprüfung. Alle 71 Swift-Warnstellen waren bekannt. Vier Meldungen zu UIKit-Übergängen werden gesondert geprüft.

[FIX01](PR_NOTES/TMC_THEMES_PR08_FIX01.md) hat auf dem iPhone 17 Pro mit iOS 26.5 alle 126 Methoden in 35 Suiten bestanden, einschließlich Varianten 152 Ausführungen. Drei bekannte Swift-Warnstellen, keine neuen, keine unausgeglichenen UIKit-Übergänge. Die [UI-Läufe und Bildvergleiche](PR_NOTES/TMC_THEMES_PR08.md) mit je 18 Methoden auf iPhone und iPad bleiben vertagt.

## Darstellung · PR 07/12 · 22.12.2026

PR 06 hat 121/121 Unit- und Hostingmethoden bestanden. Der Lauf liefert 86 Swift-Warnstellen als Vergleich. Für PR 07 sind 168 Methoden in 33 Suiten und je 21 UI-Fälle auf iPhone und iPad vorbereitet. Native Prüfungen, Warnvergleich und Sichtkontrolle bleiben offen. Frühere UI-Läufe sind vertagt. [Prüfstand und Bildnamen](PR_NOTES/TMC_THEMES_PR07.md)

## Darstellung · PR 06/12 · 22.12.2026

PR 05 hat 111/111 Unit- und Hostingmethoden bestanden. Die 97 bekannten Swift-Warnstellen dienen als Vergleich. Für PR 06 sind 121 Methoden in 34 Suites sowie je 24 UI-Fälle auf iPhone und iPad vorbereitet. Native Ausführung, Warnvergleich und Sichtkontrolle sind offen. Die früheren UI-Läufe bleiben vertagt. [Prüfstand und Bildnamen](PR_NOTES/TMC_THEMES_PR06.md)

## Darstellung · PR 05/12 · 22.12.2026

PR 04 hat 74/74 Unit- und Hostingmethoden bestanden. Keine neue Swift-Warnstelle, keine der 16 früheren UIKit-Übergangsmeldungen. Vier nicht zugeordnete Logmarker bleiben ohne Originalprotokoll offen. PR 05 bietet getrennt 111 Methoden in 21 Suites sowie 22 iPhone- und 29 iPad-Fälle. Native Läufe, Bildschirmvergleich und die vertagten früheren UI-Prüfungen sind offen. [Prüfstand und Bildnamen](PR_NOTES/TMC_THEMES_PR05.md)

## Darstellung · PR 04/12 · 22.12.2026

PR 03 FIX01 hat 43/43 Unit- und Hostingmethoden bestanden. Die UI-Läufe bleiben vertagt. PR 04 enthält auch die Fensterkorrektur aus PR 03 FIX02. Nativ offen sind 74 Methoden in 25 Suites, danach separat 18 iPhone- und 28 iPad-Fälle. Für den Vergleich beider Club-Ansichten bleiben die Aufnahmen im lokalen Xcode-Ergebnis erhalten. [Prüfstand und Sichtkontrolle](PR_NOTES/TMC_THEMES_PR04.md)

## Darstellung · PR 03/12 · 22.12.2026

PR 02 hat 32/32 Unit- und Hostingmethoden bestanden. Die UI-Läufe aus PR 01 und 02 wurden vertagt. PR 03 enthält die Korrektur der zusätzlichen Warnstelle aus PR 02. Nativ offen sind 43 Methoden in 14 Suites und danach getrennt zehn iPhone- bzw. neun iPad-Fälle. Beide UI-Auswahlen enthalten die Neustarts mit Red Carpet und Drive-In. [Prüfstand und Sichtkontrolle](PR_NOTES/TMC_THEMES_PR03.md)

## Darstellung · PR 02/12 · 22.12.2026

PR 01 hat auf dem iPhone-17-Pro-Simulator mit iOS 26.5 alle 21 ausgewählten Methoden bestanden. Die UI-Prüfung wurde vertagt. Für PR 02 sind 32 Unit- und Hostingmethoden sowie getrennt sechs UI-Fälle vorgesehen. Die UI-Auswahl schließt die drei vertagten Fälle ein und prüft sie auf dem neuen Stand. Die native Abnahme von PR 02 steht aus. [Prüfstand und Reihenfolge](PR_NOTES/TMC_THEMES_PR02.md)

## Darstellung · PR 01/12 · 22.12.2026

Native Prüfung offen. Zuerst Paletten, Kontrast, Hosting, DisplaySettings und Filmjahr-Kontrast prüfen, danach getrennt die bestehende Darstellungs-UI. Die Auswahl und Ergebnisse stehen im [Prüfstand](PR_NOTES/TMC_THEMES_PR01.md). Foto-, Material- und Verlaufssichtprüfung gemäß [Gestaltungsvertrag](Contracts/APPEARANCE_CONTRACT.md) separat führen.

## Filmjahr · PR 09/09 · Abnahme vorbereitet · 22.12.2026

**Noch keine Serienfreigabe.** Die gezielte Debug-Auswahl umfasst 831 Methoden mit 1.082 Ausführungen. Die iPhone-Auswahl enthält 90 UI-Fälle, die iPad-Auswahl 94. Beide schließen den früheren Rückblick, die neuen Reisen und den Sammlungsexport ein. Auf die v1-Probe folgen nur nach bewusster Wahl die große v1-Messung, die visuelle Messung, der reguläre Gesamtlauf und der separate Release-Build. [Abnahmematrix](PR_NOTES/TMC_FILMJAHR_PR09_ABNAHME.md) · [Praxischeck](PR_NOTES/TMC_FILMJAHR_PR09_PRAXISCHECK.md)

**Nachtrag PR08 FIX01.** iPhone 17 Pro, iOS 26.5, Plan TMC-Deutsch. Kurzprüfung 4/4 Methoden in 8 Ausführungen, 98 bereits bekannte Swift-Warnstellen, keine im Fix. Vollständige damalige Unit-Auswahl 626/626 in 733 Ausführungen, ohne Warnung in diesem Lauf. Keine Auslassung oder Wiederholung. Der korrigierte Formattest und die 240 Kalenderlayouts waren grün. Die damaligen iPhone- und iPad-UI-Läufe wurden zurückgestellt.

## Filmjahr · PR 08 FIX01 · 22.12.2026

**Eingesandter PR08-Unit-Lauf.** Auf dem iPhone 17 Pro mit iOS 26.5 wurden alle 728 geplanten Ausführungen erfasst. 624 von 625 Methoden bestanden. Zwei Meldungen in derselben Methode betreffen die Seitenverhältnisse. Alle 64 Swift-Warnungen waren aus PR07 bekannt, keine betraf die PR08-Lieferung. Ein separater Diagnosehinweis mit Code 72 blieb im Protokoll.

**FIX01 ist nativ offen.** Mit dem zugehörigen Prüfstarter zuerst 4 für Kartenformate und Filmkalender, dann 1 für alle 154 Unit-Suiten mit 626 Methoden und 733 geplanten Ausführungen. Die zusätzlichen 240 Monatslayouts laufen innerhalb von fünf parametrisierten Ausführungen. 2 und 3 prüfen später je 64 UI-Methoden auf iPhone und iPad mit je 54 lokalen Aufnahmen. Der frühere AX5-Einzeltest bleibt in beiden UI-Auswahlen. [Prüfplan und Sichtkontrolle](PR_NOTES/TMC_FILMJAHR_PR08_FIX01.md)

## Filmjahr · PR 08/09 · 22.12.2026

**Implementiert, native Abnahme offen.** Die konkrete Auswahl für PR08 sieht 153 Unit-Suiten, 625 Methoden und 728 Ausführungen vor. Enthalten sind die Matrix aus 88 PNG-Varianten beider Formate, die bisherigen Prüfungen für 4:5 und die verspätete Datenabholung nach einem Kontextwechsel. Die neun parametrisierten Hostingmethoden planen 5.632 Layoutprüfungen. Auf iPhone und iPad sind jeweils 63 UI-Methoden in 13 Suiten und 52 lokale Aufnahmen vorgesehen.

In PRUEFEN.command zuerst 1 Unit auf dem iPhone, anschließend 2 UI auf dem iPhone und 3 UI auf dem iPad ausführen. Die UI-Auswahl enthält die noch offenen Fälle aus PR06 und PR07. Der frühere Einzeltest unter 4 ist bereits in 2 und 3 enthalten. [Sichtkontrolle, VoiceOver und tatsächliche Systemübergabe](PR_NOTES/TMC_FILMJAHR_PR08.md)

**Nachtrag zu PR07.** Der eingesandte Unit-Lauf auf dem iPhone 17 Pro mit iOS 26.5 bestand alle 605 Methoden mit 705 Ausführungen in 151 Suiten. Kein fehlender, wiederholter oder übersprungener Fall. Alle 71 Swift-Warnungen lagen außerhalb der PR07-Lieferung. Die sieben gegenüber PR06 zusätzlich gemeldeten Stellen betreffen unveränderte Dateien. Die strenge automatische Abnahme blieb wegen der Warnungen aus. Separate UI-Ergebnisse für PR07 stehen aus.

## Filmjahr · PR 07/09 · 22.12.2026

**Implementiert, native Abnahme offen.** Die Prüfauswahl umfasst 151 Unit-Suiten, 605 Methoden und 705 geplante Ausführungen. Die neun parametrisierten Hostingmethoden planen 4.608 Layoutprüfungen. Die Kartenmatrix umfasst je Perspektive 15 Kinokarten und sieben ausdrücklich gewählte Covervarianten. Je Gerät sind 59 UI-Methoden in 13 Suiten und 44 lokale Aufnahmen vorgesehen. Die fünf neuen Aufnahmen und die manuelle Abnahme sind in den [PR-Notizen](PR_NOTES/TMC_FILMJAHR_PR07.md) beschrieben.

In PRUEFEN.command zuerst 1 Unit auf dem iPhone, dann 2 UI auf dem iPhone und 3 UI auf dem iPad starten. Der gezielte frühere AX5-Fall unter 4 ist bereits in den vollständigen UI-Läufen enthalten. In beiden UI-Auswahlen sind auch die fünf noch offenen PR06-Fälle enthalten. Der Test der Systemfreigabe an einem echten Gerät bleibt getrennt.

**Nachtrag zu PR06.** Das eingesandte Unit-Ergebnis vom iPhone 17 Pro mit iOS 26.5 bestätigt 146 Suiten, 590 Methoden und 683 Ausführungen ohne fehlende oder fehlgeschlagene Fälle. Dieselben 64 Swift-Warnungen wie in PR05, keine aus den gelieferten Dateien. Die strenge automatische Freigabe blieb aufgrund dieser Warnungen aus. Für PR06 liegen noch keine separaten UI-Ergebnisse vor.

## Filmjahr · PR 06/09 · 22.12.2026

**Implementiert, native Abnahme offen.** Die aus den Quellen ermittelte Auswahl umfasst 146 Unit-Suiten mit 590 Methoden und 683 geplanten Ausführungen. Die neun parametrisierten Hostingmethoden planen 4.352 Layoutprüfungen, davon 384 neu für den Abspann. Je Gerät sind 54 UI-Tests in zwölf Suiten und 39 lokale Bilder vorgesehen. Die Zahlen beschreiben den Prüfumfang.

PRUEFEN.command in der Reihenfolge 1 Unit auf dem iPhone, 2 UI auf dem iPhone und 3 UI auf dem iPad starten. Das iPad kann später folgen. Die Einzelprüfung 4 aus PR04-FIX01 steckt bereits in beiden vollständigen UI-Auswahlen. Für die Abnahme zusätzlich die sechs neuen Motive, VoiceOver und ein schmales iPad-Fenster prüfen. [Ablauf und offene Nachweise](PR_NOTES/TMC_FILMJAHR_PR06.md)

**Nachtrag zum Vorgänger PR05.** In den zurückgegebenen PR05-Ergebnissen bestanden die Unit- und iPhone-Tests. Die bekannten Swift-Warnungen verhinderten die strenge automatische Freigabe. Es gab keine neue Warnung aus der Lieferung. Die damalige iPad-Prüfung bleibt offen. Diese Ergebnisse beziehen sich ausschließlich auf PR05.

## Filmjahr · PR 05/09 · 22.12.2026

**Implementiert, native Prüfung offen.** Geplant sind 138 Unit-Suiten, 557 Methoden und 641 Ausführungen. Die acht parametrisierten Hostingmethoden ergeben 32 Ausführungen mit insgesamt 3.968 Layoutprüfungen. Je Gerät sind 49 UI-Tests in elf Suiten mit 33 benannten lokalen Aufnahmen vorgesehen. Reihenfolge in PRUEFEN.command ist 1 Unit auf dem iPhone, 2 UI auf dem iPhone und 3 UI auf dem iPad. Der iPad-Lauf kann nachgeholt werden. Die frühere Einzelprüfung steckt bereits in beiden vollständigen UI-Auswahlen.

[Abnahmewerte, lokale Werkzeugprüfungen und offene Praxisprüfung](PR_NOTES/TMC_FILMJAHR_PR05.md)

### Nachtrag zu PR04 einschließlich FIX01

Die eingereichten Ergebnisdateien zu FIX01 bestätigen den AX5-Einzeltest, 614 Unit-Ausführungen in 133 Suiten mit 534 Methoden sowie 40 iPhone-UI-Tests in zehn Suiten mit allen 25 Bildnamen. Xcode und Beobachtung endeten jeweils mit Code 0. Die Warnung in YearInReviewHostingClubGeometry.swift ist entfallen. Die strikte Gesamtwertung blieb in allen drei Läufen wegen 98 Swift-Warnungen offen. Davon betraf keine die FIX01-Lieferung. Die tatsächliche Darstellung der lokalen Aufnahmen und der iPad-Lauf bleiben gesondert zu prüfen. Diese Angaben gelten ausschließlich für PR04-FIX01.

## Filmjahr · PR 04/09 · 21.12.2026

**Implementiert, native Prüfung offen.** Die PR04-Auswahl enthält 133 Unit-Suiten, 534 Methoden und 614 geplante Ausführungen. Die Hostingprüfung umfasst darin 28 parametrisierte Ausführungen mit insgesamt 3.328 Layoutprüfungen. Für iPhone und iPad sind jeweils 40 UI-Methoden in zehn Suiten mit 25 benannten Aufnahmen vorgesehen. [Prüfwege und offene Praxisabnahme](PR_NOTES/TMC_FILMJAHR_PR04.md).

### Nachtrag zu den Ergebnissen von PR03

Die beiden eingereichten Läufe im Simulator iPhone 17 Pro mit iOS 26.5 bestätigen die vollständigen Testbäume. Unit umfasste 119 Suiten mit 464 Methoden und 535 Ausführungen. Die neun UI-Suiten lieferten 28 bestandene Methoden und alle 17 Bildnamen. Beide Xcode- und Beobachtungsläufe endeten mit Code 0. Die Sprachreihenfolge blieb erhalten. Es gab keine übersprungenen, fehlenden oder wiederholten Fälle.

Die Warnung in YearInReviewHostingProbe.swift entfiel in beiden Läufen. Gegenüber PR02 kam keine neue Warnung hinzu. Die strikte Gesamtwertung blieb wegen 87 vorhandener Swift-Warnungen bei Unit und 98 bei UI offen. Auf PR03-Dateien entfiel keine davon. Der iPad-Nachlauf und die visuelle Prüfung der lokalen Aufnahmen bleiben offen. Diese Ergebnisse betreffen ausschließlich den PR03-Stand.

## Filmjahr · PR 03/09 · 21.12.2026

**Implementiert, native Prüfung offen.** Geplant sind 119 Unit-Suiten mit 464 Methoden und 535 Ausführungen. Dazu gehören die 24 parametrisierten Ausführungen der Hostingprüfung mit insgesamt 2.624 Layoutprüfungen. Für iPhone und iPad sind jeweils 28 UI-Methoden in neun Suiten und 17 benannte Aufnahmen vorgesehen. Die Werte stammen aus der PR03-Auswahl. [Ablauf, lokale Prüfungen und offene Praxisabnahme](PR_NOTES/TMC_FILMJAHR_PR03.md).

### Nachtrag zu den eingereichten Ergebnissen von PR02

Die Debug-Läufe auf dem iPhone 17 Pro mit iOS 26.5 lieferten Xcode-Code 0 und vollständige Testbäume. Unit umfasste 96 Suiten, 384 Methoden und 441 Ausführungen. UI umfasste acht Suiten mit 24 Methoden und neun erfassten Aufnahmen. Es gab keine fehlenden, übersprungenen oder wiederholten Fälle. Die Sprachreihenfolge blieb erhalten. Der iPad-Lauf wurde zurückgestellt.

Die strikte Gesamtwertung blieb wegen Swift-Warnungen offen. Von 88 Warnungen bei Unit und 99 bei UI entfiel jeweils eine auf eine ausgelieferte Datei. Die Konversion in YearInReviewHostingProbe.swift wurde in PR03 durch einen typisierten MainActor-Empfänger ersetzt. Für die Bestätigung zählt der neue Build. Die übrigen Warnungen betreffen gegenüber dem PR02-Eingang unveränderte Dateien.

## Filmjahr · PR 02/09 · 21.12.2026

**Implementiert, native Prüfung offen.** Die Sollauswahl umfasst 96 Unit-Suiten, 384 Methoden und 441 Ausführungen. Auf iPhone und iPad sind jeweils 24 UI-Methoden in acht Rückblick-Suiten einschließlich vier neuer Szenentests und neun benannter Aufnahmen vorgesehen. Die frühere Messreihe v1 bleibt unverändert. Kein neuer Messwert wird aus der Testauswahl abgeleitet. [Ablauf, Werkzeugprüfungen und offene Abnahme](PR_NOTES/TMC_FILMJAHR_PR02.md).

### Nachtrag zum eingereichten Lauf PR01 FIX01

Das Ergebnis vom iPhone 17 Pro mit iOS 26.5 bestätigt Xcode-Code 0, die vollständigen 59 Suiten mit 231 Methoden und 245 Ausführungen, keine Auslassungen, keine Swift-Fehler und unveränderte deutsche Sprachreihenfolge. Alle 72 gemeldeten Swift-Warnungen betreffen 51 gegenüber dem PR01-Eingang unveränderte Dateien. Der Testbaum ist bestanden. Wegen dieser Warnungen blieb die strikte Gesamtwertung offen. Dieser Befund betrifft ausschließlich PR01 FIX01. Der frühere Release-Nachweis bleibt getrennt.

## Filmjahr · PR 01/09 FIX01 · 21.12.2026

**Erster Prüfversuch vor FIX01** · Buildabbruch mit Xcode-Code 65 wegen einer doppelten lokalen Deklaration. Keine Unit-Methode ausgeführt. Der alte Prüfstarter meldete danach einen Folgefehler beim Auslesen des leeren Berichts. Die Sprachreihenfolge blieb unverändert. Die [Korrektur](PR_NOTES/TMC_FILMJAHR_PR01.md) erhält die 59 Suiten, 231 Methoden und 245 vorgesehenen Ausführungen. Die native Abnahme von FIX01 steht aus.

## Filmjahr · PR 01/09 · 21.12.2026

**Implementiert, native Prüfung offen.** Die gezielte Debug-Auswahl für den deutschen iPhone-Simulator enthält 59 Suiten mit 231 Methoden und 245 vorgesehenen Ausführungen. Davon sind 12 Suiten mit 38 Methoden und 42 Ausführungen neu. Das sind Sollzahlen aus den Quellen. Index-, Fixture-, Race-, Unterbrechungs-, DataSafety- und Bildcachetests gehören zur Auswahl. Die historischen Ergebnisse der Rückblick- und Exportserie behalten ihren ursprünglichen Stand.

Die statischen Prüfungen, die lokalen Python-Werkzeugtests und die Simulation des Paketablaufs sind [getrennt dokumentiert](PR_NOTES/TMC_FILMJAHR_PR01.md). Auf dem Mac zuerst installieren, dann den beigefügten Prüfstarter mit der konkreten Unit-Auswahl ausführen. Debug-Build, echte Hostressourcen und iOS-Tests bleiben bis zum Lauf offen. Release separat prüfen. PR01 ändert keine sichtbare Ansicht und benötigt keinen UI- oder Messlauf. Der feste Modus `ui` ist keine Rückblickauswahl.

## Export PR08 FIX01 · Direkte Ablage · 21.12.2026

**Roadmap 11 bleibt offen.** Die drei PR08-Berichte, ihre Testbäume und Protokolle bestätigen den vorherigen Stand. Auf einem echten iPhone öffnete sich das Teilen-Menü. Nach „In Dateien sichern“ verschwand der graue Folgedialog wieder. Die automatisierten Empfänger können dieses Verhalten nicht nachstellen.

| Stand | Unit auf iPhone | UI auf iPhone | UI auf iPad |
| --- | --- | --- | --- |
| PR08 vor FIX01, bestanden | 3.054 Methoden und 3.787 Ausführungen | 25 | 19 |
| PR08 FIX01, noch zu prüfen | 3.059 Methoden und 3.792 Ausführungen | 25 | 19 |

Im PR08-Stand gab es keine neue Warnung gegenüber der hinterlegten Vergleichsliste. Alle 16 bekannten UIKit-Hinweise aus dem Unit-Lauf betreffen bestehende Poster- und Timeline-Hosts. Es gab keine fehlenden, übersprungenen oder wiederholten Fälle. Die fünf zusätzlichen Methoden in `CollectionExportSaveTests` und die erweiterten UI-Reisen gehören erst zu FIX01. Beide Geräte prüfen je drei weitere lokale Übergaben über die neue Taste.

[Prüfkatalog für FIX01](PR_NOTES/TMC_EXPORT_PR08_ABNAHME.md) · [Ablage und erneutes Öffnen](PR_NOTES/TMC_EXPORT_PR08_PRAXISCHECK.md) · [Vertrag](Contracts/COLLECTION_EXPORT_CONTRACT.md)

## Export PR08/08 · Abschlussprüfung · 21.12.2026

**Historischer Lieferstand vor Eingang der drei Laufberichte.** Der [Prüfkatalog](PR_NOTES/TMC_EXPORT_PR08_ABNAHME.md) ordnet jede Anforderung den Tests und Sollwerten zu. Die [Formatbeschreibung](PR_NOTES/TMC_EXPORT_V1.md) und der [Praxischeck](PR_NOTES/TMC_EXPORT_PR08_PRAXISCHECK.md) ergänzen die automatisierte Abnahme.

| Stand | Unit auf iPhone | UI auf iPhone | UI auf iPad |
| --- | --- | --- | --- |
| PR07, eingereichte Ergebnisse | 3.042 Methoden und 3.745 Ausführungen bestanden, Prüfbericht unvollständig | 20 bestanden | 16 bestanden |
| PR08, statisches Soll | 3.054 Methoden und 3.787 Ausführungen | 25 | 19 |

Das frühere Unit-Werkzeug setzte `complete` wegen 16 UIKit-Übergängen auf `false`. PR06 und PR07 zeigen dieselben fünf Controllertypen mit derselben Verteilung. PR08 erfasst diese Hinweise separat und verlangt eine Prüfung aller Abweichungen sowie aller Export-, Rückblick- und Symbolmeldungen. Die frühere Bewertung bleibt unverändert. Die Laufberichte belegen weder ein PR08-Ergebnis noch eine Ablage beim Systemziel.

Für den Abschluss sind der isolierte Unit-Lauf und beide gezielten UI-Läufe mit vollständiger Kennungs-, Parameter- und Geräteprüfung sowie die separate praktische Kontrolle nötig. Keine Messkampagne und kein Full-Lauf. Abschluss-FIX10 und PR5-Messnachtrag, Empfehlungen-PR11 mit FIX02 und Abnahmepaket sowie Rückblick-PR09 mit FIX01 gelten weiterhin in ihrem dokumentierten Umfang.

## Export PR07/08 · Geprüfte Datei übergeben · 21.12.2026

**Implementiert, native Abnahme offen.** Die vorher eingereichten Ergebnisse für PR06 betreffen 3.021 bestandene Unit-Methoden, 8 bestandene iPad-Fälle und nach UI-FIX01 10 bestandene iPhone-Fälle. Beim wiederholten iPhone-Lauf erreichte auch die Prüfung ohne Profil die Vorschau. Die iPad-Prüfung stammt aus dem Stand vor der Rundungskorrektur. Diese Ergebnisse bleiben dem damaligen Code zugeordnet.

| Debug im iOS-Simulator · TMC-Deutsch | Methoden | Ausführungen |
| --- | ---: | ---: |
| Alle bisherigen CollectionExport-Suiten inklusive PR04 FIX01 | 141 | 212 |
| Neue CollectionExportShare-Suiten | 21 | 37 |
| Fünf bestehende YearInReviewShare-Suiten | 24 | 24 |
| AppRatingHandoffCoordinatorTests und AppWindowRatingHandoffsTests | 15 | 15 |
| DataSafetyLiveServiceGuardTests | 2 | 2 |
| Weitere Settings- und Isolationsprüfungen | 21 | 41 |
| Gezielte Teilmenge im vollständigen Unit-Lauf | 224 | 331 |
| Unit insgesamt | 3.042 | 3.745 |

Die 287 parametrisierten Methoden ergeben 990 Varianten. Die übrigen 2.755 Methoden laufen einzeln. Für die zwölf Export-UI-Fälle je Ziel kommen auf dem iPhone sechs Einstellungsprüfungen und zwei PNG-Prüfungen hinzu, auf dem iPad zwei adaptive Einstellungsprüfungen und zwei PNG-Prüfungen. Das Soll beträgt **20 auf dem iPhone und 16 auf dem iPad**. Querformat ab 900 pt für die iPad-Exportfälle. Die UI-Empfänger bleiben lokal.

Das Paket enthält die vollständigen Kennungen, die Argumentkombinationen und ein Prüfmenü. Die Unit-Auswahl ruft das Projektwerkzeug auf. Für beide UI-Ziele gelten explizite Methodenlisten. Zusammenfassung, Geräteklasse, Simulator-ID, vollständigen Baum, Parameter und Log vergleichen. Keine fehlenden, zusätzlichen, ausgefallenen, übersprungenen oder mehrfach ausgeführten Kennungen. Keine Laufzeitwarnungen, Neustarts, Diagnosefehler oder neuen Compilerwarnungen. Sprachreihenfolge und CFPreferences getrennt bewerten.

Offen sind die native Kompilierung, die drei Simulatorläufe, der Warnungsvergleich und die manuelle iOS-Freigabe mit synthetischen Daten einschließlich tatsächlicher Endung, Öffnen und Sichtkontrolle. [Zuordnung und Grenzen](PR_NOTES/TMC_EXPORT_PR07.md). Serienabschluss, Messungen und Full bleiben zurückgestellt.

## Export PR06/08 · Auswahl und Dateikontrolle · 21.12.2026

**Implementiert, native Abnahme offen.** Das statische Soll für `filmfreaksTests` im Debug-Simulator umfasst 3.021 Methoden. 2.738 einfache Methoden und 970 Varianten aus 283 parametrisierten Methoden ergeben 3.708 Ausführungen. Die folgenden Kontrollen gehören in denselben vollständigen Unit-Lauf.

| Gruppe | Methoden | Ausführungen |
| --- | ---: | ---: |
| Export PR01 bis PR04 einschließlich FIX01 | 97 | 139 |
| Export PR05 | 38 | 55 |
| Export PR06 einschließlich aller neuen Settings-Tests | 10 | 31 |
| Vorhandene SettingsSearchSectionTests | 7 | 18 |
| Vorhandene AppSettingsNavigationTests | 4 | 4 |
| YearInReviewInterruptionTests, YearInReviewInterruptionWindowTests und YearInReviewShareStoreTests | 12 | 12 |
| RatingCalculationTests | 7 | 7 |
| DataSafetyHostedXCTestTests und DataSafetyIsolationTests | 6 | 6 |
| Gezielte Auswahl im Unit-Lauf | 181 | 272 |

Die fünf Hostingfälle umfassen zusammen 800 Layouts. Keine zusätzlichen Testausführungen dafür zählen. Im Log die früheren 422 UIKit-Meldungen zu nicht ausgeglichenen Ansichtsübergängen ausdrücklich ausschließen. Der U+FEFF-Rückvergleich für beide Trennzeichen und die drei BOM-Tests bleiben Pflicht.

Separat mit der Paketbeilage `PRUEFEN.command` und dem unveränderten Plan `TMC-Deutsch` sechs Exportfälle plus vier Settings-Regressionen auf dem iPhone und sechs plus zwei auf dem iPad ausführen. iPad quer ab 900 pt einschließlich der 540-pt-Fixture. [Auswahl, Prüfwerte und offene Nachweise](PR_NOTES/TMC_EXPORT_PR06.md)

Je Lauf Zusammenfassung, vollständigen Baum, Geräte-ID, Geräteklasse und Log abgleichen. Keine Fehler, fehlenden, zusätzlichen, ausgefallenen oder doppelten Fälle, keine Neustarts oder neuen Warnungen. Sprachreihenfolge und CFPreferences getrennt beurteilen. Xcode, Simulator, VoiceOver und Warnungsvergleich stehen aus. Frühere Abnahmen bleiben unverändert. Messungen und Full bleiben zurückgestellt.

## Export PR05/08 · Fensterauftrag und Vorschau · 20.12.2026

**Implementiert, native Abnahme offen.** Das statische Soll für den vollständigen Debug-Unit-Lauf im iOS-Simulator beträgt 3.011 Methoden. Aus 2.733 einfachen Methoden und 944 Varianten der 278 parametrisierten Methoden ergeben sich 3.677 Einzelausführungen.

| Kontrolle im selben Lauf | Methoden | Einzelausführungen |
| --- | ---: | ---: |
| Export PR01 bis PR04 einschließlich FIX01 | 97 | 139 |
| Export PR05 | 38 | 55 |
| YearInReviewInterruptionTests und YearInReviewInterruptionWindowTests | 3 | 3 |
| YearInReviewShareStoreTests | 9 | 9 |
| AppSettingsNavigationTests | 4 | 4 |
| RatingCalculationTests | 7 | 7 |
| DataSafetyHostedXCTestTests und DataSafetyIsolationTests | 6 | 6 |
| Gezielte Auswahl insgesamt | 164 | 223 |

Für dieselben zehn gesehenen Filme sind 19 Beiträge, neun Filme mit Beiträgen und ein Film ohne Beitrag zu erwarten. Beide CSV-Dialekte liefern je 20 logische Datenzeilen und eine Kopfzeile. Bestätigte Datei, Vorschau und unabhängig rekonstruierte Inhalte müssen übereinstimmen. [Zuordnung der elf neuen Suiten](PR_NOTES/TMC_EXPORT_PR05.md)

Offen sind der native Build, die Warnungsdifferenz, die Laufzeitisolation, alle Kennungen und Varianten im vollständigen Testbaum sowie Log und Beobachtung. Keine stillen Wiederholungen, Auslassungen oder Neustarts zulassen. Sprachreihenfolge und CFPreferences gesondert beurteilen. Für PR05 genügt ein isolierter Unit-Lauf. UI, Messung und Full bleiben zurückgestellt. Es liegt kein neuer nativer Ergebnisnachweis für den vorangegangenen FIX01 vor.

## Export PR04/08 · FIX01 · U+FEFF im JSON-Rückvergleich · 20.12.2026

Im ersten PR04-Lauf auf dem iPhone-17-Pro-Simulator mit iOS 26.5 bestanden 2.969 von 2.970 Methoden und 3.617 von 3.619 Einzelausführungen. Die beiden Fehler betreffen dieselbe Methode für Komma und Semikolon. Beim JSON-Rückvergleich fehlte das erste U+FEFF. Die Prüfungen der CSV-Zellen und des rekonstruierten CSV-Dokuments bestanden.

FIX01 ändert ausschließlich Testcode und Dokumentation. Die drei zusätzlichen Methoden in `CollectionExportJSONBOMTests` prüfen die Rohbytes, die Unterscheidung von Unicode und wörtlichen Escape-Folgen sowie Listen für JSON und beide Trennzeichen. Der bisherige Formeltest bleibt unverändert.

**Native Abnahme von FIX01 offen.** Statisches Soll im isolierten Debug-Unit-Lauf sind 2.973 Methoden und 3.622 Einzelausführungen. Die 268 parametrisierten Methoden mit 917 Varianten bleiben erhalten. Die gezielte Auswahl umfasst 110 Methoden und 152 Einzelausführungen einschließlich RatingCalculation und DataSafety. [Befund und Prüfkriterien](PR_NOTES/TMC_EXPORT_PR04_FIX01.md)

## Export PR04/08 · Beide CSV-Dialekte · 20.12.2026

**Implementiert, native Abnahme offen.** Für den Debug-Unit-Lauf auf einem geprüften iPhone-Simulator ergeben sich aus dem Quellstand 2.970 Methoden. Die 2.702 einfachen Methoden und 917 Varianten aus 268 parametrisierten Methoden ergeben 3.619 Einzelausführungen.

| Kontrolle im selben Lauf | Methoden | Einzelausführungen |
| --- | ---: | ---: |
| PR01 · Quelle und Zugriff | 28 | 34 |
| PR02 · Auswahl und Zuordnung | 26 | 38 |
| PR03 · JSON und Dateigrenze | 21 | 30 |
| PR04 · CSV und unabhängiges Rücklesen | 19 | 34 |
| RatingCalculationTests | 7 | 7 |
| DataSafetyHostedXCTestTests und DataSafetyIsolationTests | 6 | 6 |
| Gezielte Auswahl insgesamt | 107 | 149 |

Alle 22 Export-Suites sind in der Auswahl enthalten. Bei beiden Trennzeichen gelten 35 Spalten und jeweils eine Kopfzeile. Für zehn gesehene Filme sind 20 Datenzeilen erforderlich. Bei beiden Listen ergeben sich 22 Datenzeilen für alle 20 Beiträge samt zwei Filmzeilen oder zwölf reine Filmzeilen bei ausgeschalteten Bewertungen. Die Rückleseseite muss dieselben Einzelfelder und Beziehungen wie JSON ergeben. [Einzelfälle, Bytegrenzen und Rückleseprüfung](PR_NOTES/TMC_EXPORT_PR04.md)

Offen sind der native Build, die Warnungsdifferenz, der vollständige Testbaum mit allen Parametern, der Laufzeitschutz sowie die Kontrolle von Fehlern, Auslassungen, unerwarteten Wiederholungen und Neustarts. Sprachreihenfolge und CFPreferences gesondert bewerten. Kein Gerätestart oder Tabellenprogramm. Kein zusätzlicher UI-Lauf erforderlich. Messungen und Full bleiben zurückgestellt. Frühere Abnahmen gelten für ihren damaligen Stand.

## Export PR03/08 · JSON v1 · 20.12.2026

**Implementiert, native Abnahme offen.** Das statische Soll umfasst 2.951 Methoden im vollständigen Debug-Unit-Lauf. Aus 2.698 einfachen Methoden und 887 Varianten von 253 parametrisierten Methoden ergeben sich 3.585 Einzelausführungen.

| Kontrolle im selben Lauf | Methoden | Einzelausführungen |
| --- | ---: | ---: |
| PR01 · Quelle und Zugriff | 28 | 34 |
| PR02 · Auswahl und Zuordnung | 26 | 38 |
| PR03 · JSON, Leseseite und Bytebudget | 21 | 30 |
| MovieWatchedDateContextTests, RatingCalculationTests und MovieRatingCloudMergeTests | 19 | 20 |
| DataSafetyHostedXCTestTests und DataSafetyIsolationTests | 6 | 6 |
| Gezielte Auswahl insgesamt | 100 | 128 |

Die 17 Export-Suites sind vollständig enthalten. Gefordert sind die bytegleiche 712-Byte-Referenz, der unabhängige Vergleich aller 19 Beiträge, 216 Auswahlkombinationen, unveränderte Stores und Cachedateien sowie das exakte Verhalten an der Bytegrenze und bei Abbruch. [Belege je Suite](PR_NOTES/TMC_EXPORT_PR03.md)

Offen sind der isolierte iPhone-Simulatorlauf, der Build mit Warnungsdifferenz, der vollständige Testbaum einschließlich Parameter und die gesonderte Prüfung von Auslassungen, Wiederholungen, Fehlern, Neustarts, Sprachreihenfolge und CFPreferences. Kein Gerätetest. UI ist für diesen Schritt nicht erforderlich. Messungen und Full bleiben zurückgestellt. Sämtliche früheren Abnahmen beziehen sich auf ihren jeweiligen Versionsstand.

## Export PR02/08 · Abnahme von Auswahl und Einzelbeiträgen · 20.12.2026

**Implementiert, native Abnahme offen.** Der neue Stand ergänzt 26 Methoden mit 38 Ausführungen. Das statische Soll für den vollständigen Debug-Unit-Lauf auf einem geprüften iPhone-Simulator beträgt 2.930 Methoden. Die 2.679 einfachen Methoden und 876 Varianten aus 251 parametrisierten Methoden ergeben 3.555 Einzelausführungen.

| Kontrolle im selben Lauf | Methoden | Einzelausführungen |
| --- | ---: | ---: |
| Bestand und Zugriff aus PR01 | 28 | 34 |
| Auswahl, Zuordnung, Felder und Speicherfälle aus PR02 | 26 | 38 |
| Sechs geforderte Regressionen und Store-Sperre | 34 | 35 |
| DataSafety-Host und Isolation | 6 | 6 |
| Gezielte Kontrolle insgesamt | 94 | 113 |

Die Auswahl umfasst alle Exporttests. Zu prüfen sind insbesondere die 19 Einzelbeiträge bei zehn gesehenen Filmen sowie 20, 19, 0 und 9 Beiträge bei den vier Varianten für zwölf Filme. Ausgelassene Backlog-Beiträge dürfen die Prüfinformation nicht beeinflussen. [Zuordnung und Einzelfälle](PR_NOTES/TMC_EXPORT_PR02.md)

Erst nach Prüfung von Build, Warnungsdifferenz, Summary, vollständigem Testbaum, einzelnen Parametern, Auslassungen, Wiederholungen, Abbrüchen und Neustarts freigeben. Sprachreihenfolge und CFPreferences gesondert bewerten. Kein Gerätestart oder zusätzlicher UI-Lauf. Messungen und Full bleiben zurückgestellt. Frühere Abnahmestände gelten jeweils für ihren damaligen Umfang.

## Export PR01/08 · Abnahme des Gruppenbestands · 20.12.2026

**Implementiert, native Abnahme offen.** Aus den Quellen ergeben sich 2.876 bisherige und 28 neue Unit-Methoden. Soll für einen isolierten Debug-Lauf auf einem geprüften iPhone-Simulator sind 2.904 Methoden mit insgesamt 3.517 Einzelausführungen. Die 246 parametrisierten Methoden enthalten 859 Varianten. Die Varianten sind in den 3.517 enthalten.

| Gezielte Kontrolle innerhalb desselben Unit-Laufs | Methoden | Einzelausführungen |
| --- | ---: | ---: |
| Sechs neue Export-Suites | 28 | 34 |
| Acht vorhandene Regressionen | 42 | 43 |
| DataSafety-Host und Isolation | 6 | 6 |
| Insgesamt | 76 | 83 |

Erst nach Prüfung von Summary, vollständigem Testbaum, einzelnen Parametern, Compilerwarnungen, Abbrüchen und Neustarts freigeben. Sprachreihenfolge und CFPreferences separat aus Beobachtung und Log bewerten. Keine ausgelassenen oder unerwartet mehrfach ausgeführten Fälle. Datenbestand und Detail-Sperre müssen unverändert bleiben. Geräte, UI, Messungen und Full gehören nicht zu diesem Lauf. [Zuordnung und Grenzen](PR_NOTES/TMC_EXPORT_PR01.md)

Die früheren Nachweise zu Abschluss-FIX10 und PR5-Messnachtrag, Empfehlungen-PR11 einschließlich FIX02 und Abnahmepaket sowie Rückblick-PR09 einschließlich FIX01 bleiben ihrem jeweiligen Stand zugeordnet.

## Rückblicke PR09 · FIX01 · 20.12.2026

**Vor der Korrektur** bestätigten Zusammenfassung und Protokoll 2.876/2.876 Unit-Methoden einschließlich der 380 ausgewählten Kennungen. Die beiden UI-Testbäume bestätigen 30/30 auf dem iPhone und 33/33 auf dem iPad. Alle drei Läufe meldeten unveränderte Sprachreihenfolge und null einschlägige CFPreferences-Zeilen. Die vollständige Aufstellung steht im [Abnahmenachweis](PR_NOTES/TMC_RUECKBLICK_PR09_ABNAHME.md).

**Früherer Nachlauf nach FIX01.** Der vorangegangene Ergebnisnachweis bestätigte 2.876/2.876 Unit-Methoden, 380/380 in der Auswahl, null Rückblick-Übergangsmeldungen und null Symbolfehler. 16 übrige Übergangsmeldungen blieben separat bestehen. Diese Werte betreffen den Eingang vor Export-PR01. Messungen und Full-Lauf bleiben bis nach den weiteren Roadmappunkten zurückgestellt. Die bisherigen Nachweise bleiben unverändert zugeordnet.

## Rückblicke 09/09 · 20.12.2026

**Bestätigter Eingang PR08** umfasst alle 317 gebundenen Projektdateien. Der Unit-Lauf meldet 2.866/2.866 Methoden. Das Protokoll enthält 313/313 ausgewählte Kennungen. Beide UI-Testbäume bestätigen 26/26 am iPhone und 20/20 am iPad einschließlich der Übergaben an den lokalen Empfänger. In allen drei Beobachtungen blieb Deutsch vorn, ohne CFPreferences-Fehlerzeilen.

**PR09 ist implementiert. Die native Abnahme steht aus.** Die [Abnahmematrix](PR_NOTES/TMC_RUECKBLICK_PR09_ABNAHME.md) nennt die erwarteten 2.876 Unit- und 289 UI-Methoden sowie die getrennten Auswahlgruppen. Erst Unit, dann iPhone und iPad, dann [Messprobe und eigene Messreihe](Tools/TMCYearInReview/README.md), schließlich einmal Full. Breitenabhängige Auslassungen werden einzeln mit dem getrennten iPad-Befund ausgewiesen. Nachläufe bleiben eigene Ergebnisse. [Praxis, VoiceOver, Fenster, Release und Instruments](PR_NOTES/TMC_RUECKBLICK_PR09_PRAXISCHECK.md) sind gesondert offen.

Frühere Abnahmen bis Abschluss-FIX10 mit PR5-Messnachtrag sowie Empfehlungen-PR11 einschließlich FIX02 und Abnahmepaket behalten ihren damaligen Stand. Keine historischen Zeiten auf PR09 übertragen.

## Rückblicke 08/09 · Freigabe · 20.12.2026

**Eingang PR07.** Alle 267 durch FIX03 gebundenen Projektdateien stimmen
überein. Nach dem früheren iPhone-Ergebnis 23/24 wurde die offene Methode
`YearInReviewCardUITests/testLargestTextKeepsChoicesAndReturnReachable`
mit FIX03 auf dem iPhone 17 Pro unter iOS 26.5 einzeln bestanden (1/1).
Sprachreihenfolge unverändert, null CFPreferences-Fehler, kein unerwarteter
Neustart und keine Diagnose 72. Das ist ein gezielter Nachweis.
Ein neuer Gesamtlauf mit 24/24 ist damit nicht belegt. Die getrennten
FIX02-Nachweise für Unit und iPad bleiben erhalten.

**Soll für PR08, nativ offen.** Debug-Build und Warnungsvergleich,
2.866 Unit-Methoden einschließlich 313 expliziter Kennungen, iPhone 26,
iPad 20. Je Ziel einen vollständigen erfolgreichen Testbaum ohne fehlende,
zusätzliche oder wiederholte Methoden der UI-Auswahl verlangen.
Laufzeitwarnungen, Neustarts, Diagnose 72, Sprachreihenfolge und
CFPreferences getrennt prüfen. Automatisierte Freigabetests enden beim
isolierten lokalen Empfänger. Ein reales Systemblatt auf dem iPhone, das
iPad-Popover und lokales Sichern unter „In Dateien sichern“ sind drei
gesonderte manuelle Prüfungen mit synthetischen Karten. Bildkontrolle
und VoiceOver für beide Perspektiven bleiben separat offen.

Abschluss-FIX10 und PR5-Messnachtrag sowie Empfehlungen PR11 mit FIX02
und Abnahmepaket behalten ihren bisherigen Nachweisstand. Die übergreifende
Rückblickabnahme folgt in PR09.

[Zuordnung der Prüfungen](PR_NOTES/TMC_RUECKBLICK_PR08.md)

## Rückblicke 07/09 · FIX03 · 20.12.2026

Nach FIX02 bestanden 2.842/2.842 Unit-Methoden einschließlich aller
278 gezielten Kennungen. Das Unit-Log und die Zusammenfassung stimmen
überein. Das iPad bestand 18/18 UI-Fälle, das iPhone 23/24. Beide
Vorschautests bestanden auf beiden Simulatoren. In allen drei Läufen
blieb die Sprachreihenfolge unverändert und die Zahl der
CFPreferences-Fehler bei null.

Offen ist die Filmzahl nach dem Schließen des Editors bei maximaler
Schrift auf dem iPhone. FIX03 ändert ausschließlich die Scrollhilfe
im UI-Testtarget und die Dokumentation. Der gezielte Nachweis umfasst
eine Methode. Ein vollständiger neuer iPhone-Lauf umfasst weiterhin
24 Methoden. Beide Nachweise getrennt ausweisen. Die manuelle Kontrolle
von Bild und Sprachausgabe bleibt separat.

[Befund und Testzuordnung](PR_NOTES/TMC_RUECKBLICK_PR07.md)

## Rückblicke 07/09 · FIX02 · 20.12.2026

FIX01 beseitigte den Importfehler der Unit-Tests. Der erste vollständige
Lauf danach ist nicht abgenommen. Unit 2.835/2.840, iPhone 21/24,
iPad 16/18. Fünf PNG-Prüfungen, die Bildabfrage in vier UI-Fällen
und der iPhone-Einstieg bei maximaler Schrift blieben offen.

FIX02 begrenzt die PNG-Blöcke, prüft die zugängliche Inhaltsgruppe der
Vorschau und verwendet für den Karteneinstieg die vorhandene Randgeste.
Die Prüfzahlen für den nächsten Durchgang sind 2.842/2.842 Unit-Methoden
mit 278 gezielten Kennungen, 24/24 auf dem iPhone und 18/18 auf dem iPad.
Zusätzlich Debug-Build, Warnungsvergleich, Testbaum, Sprache, CFPreferences,
Runnerneustarts, Diagnose 72, Bildkontrolle und VoiceOver einzeln prüfen.
Keine Freigabe für PR08 aus den fehlgeschlagenen Läufen ableiten.

[Befund und Testzuordnung](PR_NOTES/TMC_RUECKBLICK_PR07.md)

## Rückblicke 07/09 · Bildvorschau · 19.12.2026

**PR06 als Eingang bestätigt.** Die 236 Bindungen des PR06-Manifests
und der Vergleich aller 2.408 Projektdateien stimmen überein. Das
Unit-Ergebnis vom 19.12.2026 (180321) belegt 2.818/2.818 Methoden
und 3.416 Ausführungen. Der Logabgleich bestätigt alle 251 gezielten
Kennungen einschließlich der 31 Kartenmethoden genau einmal. Die
vollständigen UI-Bäume und Protokolle enthalten am iPhone 17 Pro
(184802) 22/22 und am iPad Pro 13 Zoll M5 (191730) 16/16 auf iOS 26.5.
Keine Auslassung, zusätzliche UI-Methode, Wiederholung, Laufzeitwarnung,
neue Compilerwarnstelle, kein unerwarteter Neustart oder Diagnosefehler 72.
In allen drei Beobachtungen blieb Deutsch vorn, die Reihenfolge gleich
und der CFPreferences-Fehlerzähler null. Die bekannte Xcode-Meldung
zur Buildnummer blieb ohne Einfluss. Manuelles VoiceOver ist durch die
Protokolle nicht belegt.

**PR07 geliefert, native Abnahme offen**

| Nachweis | Soll |
| --- | --- |
| Debug-Build | App und beide Testtargets im isolierten Simulator, keine neuen Compilerwarnungen |
| Unit | 2.840/2.840 Methoden, davon 276 gezielt. Alle bisherigen Kennungen, drei zusätzliche Scroll-Regressionen und 22 neue Methoden |
| PNG und Hosting | Beide Perspektiven, vollständige Geometrie, deckendes sRGB, Abgrenzung gegen leeres Bild, Titelgrenzen, Abbruch, Neuversuch, Wechsel und zwei Fenster |
| iPhone-UI | 24/24 mit allen 22 bisherigen und beiden neuen Vorschauabläufen |
| iPad-UI | 18/18 mit allen 16 bisherigen und beiden neuen Vorschauabläufen, breiter Vollbildsimulator mit Rotation |
| Laufbeobachtung | Je Lauf vollständige Auswahl, keine Auslassung oder Wiederholung, keine Laufzeitwarnung, kein Runnerneustart, keine Diagnose 72, unveränderte Sprachreihenfolge und null CFPreferences-Fehler |
| Sichtkontrolle am Mac | Club und Profil jeweils ohne und mit drei Highlights, Titel, Schrift, Kontrast, Korrektur, Rückkehr und einmalige VoiceOver-Lesung |

Nur die isolierten Simulatoren, DataSafety und lokale Testabhängigkeiten
verwenden. Der feste UI-Modus bleibt unverändert. `PRUEFEN.command` ist
eine Beilage für die beiden gezielten UI-Läufe. Der nächste Schritt ist
die ausdrückliche Übergabe in PR08. Ältere Abnahmen einschließlich Abschluss-
FIX10, PR5-Messnachtrag sowie Empfehlungen-PR11 mit FIX02 und Abnahmepaket
gelten fort.

[Testzuordnung und Handprüfung](PR_NOTES/TMC_RUECKBLICK_PR07.md)

## Rückblicke 06/09 · Karteninhalt · 19.12.2026

**PR05 als Eingang bestätigt.** Die 196 Projektdateien und Referenzen des
abgenommenen Pakets stimmen mit dem Eingang überein. Der erste Unit-Lauf
bestand alle Tests. Zwei Schreibfehler in derselben isolierten Testdomäne
für Filmabendabschlüsse ließen die Simulatorbeobachtung offen. Nach dem
Neustart des iPhone-Simulators bestätigte der separate Unit-Nachlauf
2.787/2.787 Methoden mit 3.378 Ausführungen. Alle 215 gezielten Methoden
sind im Protokoll genau einmal erfolgreich belegt.

Die beiden gewerteten UI-Läufe blieben gültig. Auf dem iPhone 17 Pro
bestanden 18/18 und auf dem iPad Pro 13 Zoll (M5) 12/12 einschließlich
Rotation. Beide vollständigen Ergebnisbäume stimmen mit der Auswahl
überein. In allen drei gewerteten Läufen auf iOS 26.5 blieben Deutsch
und die Sprachreihenfolge erhalten. Null CFPreferences-Schreibfehler,
keine übersprungenen Tests, Laufzeitwarnungen, Runnerneustarts oder
Diagnosefehler 72. Die bisherigen Xcode-Diagnosen zur Betriebssystemversion
blieben ohne Auswirkung auf das Testergebnis.

**PR06 geliefert, nativ noch offen**

| Nachweis | Soll |
| --- | --- |
| Debug-Build | App und beide Testtargets kompilieren, keine neuen Warnungen |
| Unit im isolierten Simulator | 2.818 Methoden, davon 251 gezielt geprüft. Die 31 neuen Methoden umfassen die Positivliste, Auswahl, Lebensdauer und die Hostingtests |
| iPhone-UI | 22/22 einschließlich aller 18 PR05-Kennungen und der vier Kartenabläufe |
| iPad-UI | 16/16 einschließlich aller 12 PR05-Kennungen und derselben vier Kartenabläufe im großen Vollbildfenster |
| Umgebung | Ergebnismengen, Testbaum, Laufzeitmeldungen, unveränderte Sprachreihenfolge und null CFPreferences-Schreibfehler für jeden Lauf separat |
| Manuell | Umbruch, Fokus, vollständige VoiceOver-Ausgabe, Titelhinweis, Auswahlgrenze und sichere Rückkehr bei größter Schrift |

Der [PR06-Nachweis](PR_NOTES/TMC_RUECKBLICK_PR06.md) beschreibt die
Handrechnung und die Grenzen der lokalen Prüfungen. Die bisherigen
Abnahmen einschließlich Abschluss-FIX10, PR5-Messnachtrag sowie
Empfehlungen-PR11 mit FIX02 und Abnahmepaket bleiben bestehen.
Bildgestaltung und Übergabe sind spätere Schritte.

## Rückblicke 05/09 · Vergleich und Einstieg aus dem Club · 19.12.2026

**PR04 als Ausgangsstand bestätigt.** Alle 134 Dateien und Referenzen
des PR04-Manifests stimmen mit dem Eingang überein. Im vorliegenden
Unit-Ergebnis sind 2.753 von 2.753 Methoden erfolgreich, davon alle 152
gezielten Kennungen. 3.334 Ausführungen schließen die Parameterfälle ein.
Die UI-Auswahl auf dem iPhone 17 Pro bestand 10/10. Auf dem iPad Pro
13 Zoll (M5) brach der erste Lauf nach vier Erfolgen mit längeren
Unterbrechungen, einem Timeout beim Tabnachweis und Verbindungsverlust
ab. Dieses Ergebnis bleibt verworfen. Der eigenständige Lauf nach dem
Simulatorneustart bestätigt 7/7. In den gewerteten Läufen auf iOS 26.5
blieben die Sprachreihenfolge unverändert und die CFPreferences-Fehlerzahl
bei null. Kein übersprungener Test, Runnerneustart oder Diagnosefehler 72
in diesen Erfolgsbelegen. Frühere Warnungen in Bestandsdateien sind
dadurch nicht allgemein bereinigt.

**PR05 geliefert, native Abnahme offen.** Getrennt nachweisen

1. Debug-Build und Swift-Typprüfung von App und Tests ohne neue Warnungen.
2. Isolierter Unit-Lauf mit 2.787 Methoden. Gezielte 215 Methoden laut
   `UNIT_AUSWAHL.txt` einschließlich 34 neuer Methoden und Hostingtests.
3. Isolierte UI-Auswahl auf iPhone mit 18 und auf großem iPad mit 12
   Methoden. Je Gerät vollständiger Testbaum, echte Rotation, Rückkehr zur
   Statistik, neue Cluböffnung und Auswertung der Simulatorumgebung.
4. Sichtprüfung von Umbrüchen und VoiceOver für beide Perspektiven und
   den Clubzugang. Die Messung im Hosting ersetzt diese Prüfung nicht.

Nur lokale Testabhängigkeiten und iOS-Simulatoren verwenden. Geänderte
Sprache, CFPreferences, Testfehler und Runnerprobleme getrennt ausweisen.
Die bisherigen Abnahmen einschließlich Abschluss-FIX10, Messnachtrag
zu PR5 und Empfehlungen bis PR11 mit FIX02 und Abnahmepaket gelten fort.
Die [PR05-Notiz](PR_NOTES/TMC_RUECKBLICK_PR05.md) trennt die Auswahl von
den bisherigen Nachweisen.

## Rückblicke 04/09 · Mein Jahr · 19.12.2026

**Ausgangsstand PR03 einschließlich FIX02 bestätigt.** Beim erneuten
Unit-Lauf nach Simulatorneustart bestanden 2.717 von 2.717 Methoden,
darunter alle 100 gezielt geprüften. Auf dem iPhone 17 Pro bestanden
11 von 11 UI-Methoden einschließlich der Ortsauswahl „Kino“. Für das
iPad Pro 13 Zoll (M5) gelten die 4 von 4 Methoden aus FIX01 weiter.
FIX02 berührte nur den iPhone-Statistiktest und Dokumentation.
Unter iOS 26.5 blieben Deutsch und die Sprachreihenfolge erhalten.
Die herangezogenen Läufe zeigen keine übersprungenen Tests, keine
CFPreferences-Fehlerzeilen, keinen Runnerneustart und keinen Diagnosefehler 72.
Alle 97 in FIX02 gebundenen Projektdateien stimmen mit dem Eingang überein.

**PR04 ist umgesetzt. Die native Abnahme steht aus.** Die folgenden
Sollzahlen sind unabhängig von der Bestätigung des Vorgängers.

| Prüfung | Soll und offene Prüfung |
| --- | --- |
| Xcode | Debug, App, Unit- und UI-Target mit `filmfreaks` und `TMC-Deutsch` kompilieren. Neue Warnungen ausschließen |
| Unit | 2.753 Methoden, davon 152 gezielt. Persönliche Handwerte, Identität, verspätete Ergebnisse, Fenster, Layout und bisherige Regressionen |
| iPhone-Simulator | 10 Methoden. Vier Clubabläufe, drei persönliche Abläufe, drei bestehende AppShell-Zustandsprüfungen |
| iPad-Simulator | 7 Methoden. Sämtliche Club- und Profilabläufe mit der bestehenden Größenänderung |
| Umgebung | Je Lauf vollständige Auswahl, keine Auslassungen oder Wiederholungen, keine Laufzeitwarnung. Sprachreihenfolge, CFPreferences, Neustarts und Diagnose getrennt prüfen |
| Bedienung | Schmale Breite, große Schrift, VoiceOver und „Bewegung reduzieren“ im Simulator prüfen |

[Details und spätere Anschlüsse](PR_NOTES/TMC_RUECKBLICK_PR04.md).
Die Abnahmen bis Abschluss-FIX10, der PR5-Messnachtrag, Empfehlungen-PR11
mit FIX02 und Abnahmepaket sowie Rückblicke PR01 bis PR03 bleiben erhalten.

## Rückblicke 03/09 · FIX02 · Statistiktest für den Ort Kino · 19.12.2026

**FIX01 bestätigt die Rückblickanzeige.** Auf dem iPhone 17 Pro und dem
iPad Pro 13 Zoll (M5) unter iOS 26.5 bestanden jeweils alle vier
Rückblickmethoden. Die UI-Läufe bestätigen beide Jahresmittel, Tabwechsel,
Größenwechsel und die Rückkehr ins aktuelle Jahr nach Datumskorrektur.
Deutsch blieb in allen drei Läufen an erster Stelle, die Sprachreihenfolge
unverändert. Kein Test wurde übersprungen.

| Lauf auf FIX01 | Ergebnis | Befund |
| --- | --- | --- |
| Unit | 2.717/2.717, darunter alle 100 gezielten Methoden | 49 CFPreferences-Schreibfehler in neun isolierten Testdomänen der Filmabendabschluss-Tests. Die separate Simulatorbeobachtung ist damit offen |
| iPhone | 10/11 | Die vorhandene Statistikprüfung erreichte den Ort Kino nach der Genreliste nicht. Eine Neustartmeldung des Runners und Fehler 72 beim Sammeln der Diagnose |
| iPad | 4/4 | Vollständiger Testbaum und unauffällige Beobachtung. Kein Neustart und kein Diagnosefehler |

**Offen für PR03.** Nach Neustart des iPhone-Simulators den Unit-Lauf
mit null CFPreferences-Fehlern und die elf iPhone-UI-Methoden mit dem
Prüfwerkzeug von FIX02 bestätigen. Alle übrigen Kriterien sind im
Abschnitt zu PR03 unten aufgeführt. Der [angepasste Test](PR_NOTES/TMC_RUECKBLICK_PR03.md)
ist ausschließlich Teil der iPhone-Auswahl. App, Unit-Tests, Rückblicktests
und iPad-Auswahl sind unverändert. Die iPad-Abnahme gilt fort.

## Rückblicke 03/09 · FIX01 · 19.12.2026

**Stand vor FIX01.** Der Unit-Lauf belegt 2.717 von 2.717 Methoden,
darunter alle 100 gezielt geprüften Kennungen. 234 parametrisierte
Methoden mit 811 Ausführungen ergeben insgesamt 3.294 Einzelausführungen.
Auf dem iPhone 17 Pro bestanden 9 von 11 UI-Methoden, auf dem iPad Pro
13 Zoll (M5) 2 von 4. Beide Simulatoren liefen mit iOS 26.5. Alle
geforderten Kennungen waren vorhanden, keine wurde übersprungen.
Auf beiden Geräten scheiterten dieselben zwei Vergleiche des Jahresmittels.
Alle sieben zusätzlichen Statistiktests auf dem iPhone bestanden.

Bei allen drei Läufen blieb Deutsch an erster Stelle, die Reihenfolge
unverändert und die Zahl der CFPreferences-Fehler bei null. Die
Zusammenfassungen melden keine Laufzeitwarnungen. In beiden UI-Läufen
gab es je zwei Neustartmeldungen des Runners und anschließend Fehler 72
beim Sammeln der Diagnose. Ein App-Absturz ist dadurch nicht belegt.

**Abnahme von FIX01 offen.** Nach der [Korrektur der Zahlenanzeige](PR_NOTES/TMC_RUECKBLICK_PR03.md)
den Unit-Lauf und beide UI-Auswahlen aus dem folgenden Abschnitt mit
dem Prüfwerkzeug aus FIX01 wiederholen. Die Sollzahlen bleiben unverändert.
Auf beiden Geräten müssen „6,714 von 10“ und „8,333 von 10“ sowie die
nachfolgenden Prüfschritte bestätigt sein. Den Diagnosebefund separat prüfen.

## Rückblicke 03/09 · Unser Jahr in der Statistik · 18.12.2026

**PR02 ist nachträglich bestätigt.** Der Unit-Lauf im iPhone-17-Pro-
Simulator mit iOS 26.5 belegt 2.692 von 2.692 Methoden, darunter alle 82
ausgewählten Methoden und die 22 neuen PR02-Fälle. Keine Fehler oder
Auslassungen, keine Laufzeitwarnungen, keine neuen Compilerwarnungen
gegenüber dem früheren Buildlog, Deutsch unverändert, null CFPreferences-
Fehlerzeilen. Dieser Nachweis aktualisiert den offenen PR02-Lieferstand.

**PR03 ist nativ offen.** Zuerst im Projektordner
`Tools/TMCSimulator/TEST.command --mode unit` verwenden. Anschließend die
Lieferbeilage `PRUEFEN.command` jeweils mit `--mode iphone` und `--mode ipad`
sowie dem absoluten Projektordner aufrufen. Der feste Modus `ui` des
Projektstarters umfasst die neuen Rückblicktests nicht. Alle automatischen
Tests ausschließlich mit isoliertem Host oder isolierter AppShell-Fixture
auf einem iOS-Simulator durchführen. Keine automatischen Wiederholungen.

| Prüfung | Erwarteter Beleg |
| --- | --- |
| Debug und Isolation | `filmfreaks`, `TMC-Deutsch`, Swift-Typprüfung und Build erfolgreich, keine neuen Warnungen, DataSafety aktiv, keine produktiven Zugriffe |
| Unit insgesamt | 2.717 deklarierte Methoden, keine Fehler oder Auslassungen. Parametrisierung separat zählen |
| Auswahl im Unit-Lauf | 100 Methoden. 25 neue aus PR03, 47 aus PR01 und PR02, 22 Statistik- und Shell-Regressionen, sechs aus `DataSafetyHostedXCTestTests` und `DataSafetyIsolationTests` |
| Regressionen | `StatsLiveInputGateTests`, `StatsIncrementalRaceTests`, `StatsPresentationStateTests`, `StatsPresentationNavigationTests`, `StatsPresentationLayoutTests` und `AppShellStateTests` |
| iPhone-UI | 11 Methoden. Vier in `YearInReviewUITests`, vier in `StatsPresentationUITests` und drei in `StatsIncrementalUITests` |
| iPad-UI | Dieselben vier `YearInReviewUITests` zusätzlich auf dem iPad. Breite und schmale Darstellung sowie Rückweg prüfen |
| Je Lauf | Ergebnisbaum und Methodenauswahl vollständig, keine neuen Compiler- oder Laufzeitwarnungen, keine Abstürze, Runnerneustarts oder Diagnosefehler 72. Sprachreihenfolge vor und nach dem Lauf lesbar und gleich, null CFPreferences-Fehlerzeilen |

[PR03](PR_NOTES/TMC_RUECKBLICK_PR03.md) ordnet die neuen Tests einzeln
zu. Abnahmen für Empfehlungen PR11 mit FIX02 und Abnahmepaket sowie
Abschluss FIX10 mit PR5-Messnachtrag bleiben eigenständige Nachweise.

## Rückblicke 02/09 · Clubkennzahlen und Höhepunkte · 18.12.2026

**PR01 nachträglich bestätigt.** Der Wiederholungslauf nach dem Neustart
des iPhone-17-Pro-Simulators mit iOS 26.5 meldet 2.670 bestandene Methoden,
keine Fehler oder Auslassungen und keine Laufzeitwarnungen. Die 77 für
PR01 ausgewählten Methoden sind belegt. Deutsch blieb an erster Stelle.
Die Beobachtung meldet null CFPreferences-Fehlerzeilen. Dieser Nachweis
aktualisiert den unten dokumentierten offenen Stand bei Lieferung von PR01.

**PR02 ist nativ offen.** Im Projektordner einmal
`Tools/TMCSimulator/TEST.command --mode unit` mit einem iOS-Simulator
ausführen. Debug, `filmfreaks`, `TMC-Deutsch`, nur `filmfreaksTests`.
Die Auswahl ist Teil dieses Laufs. Ein Full- oder UI-Lauf ist für PR02 entbehrlich.

| Prüfung | Zu bestätigen |
| --- | --- |
| Build | Swift-Typprüfung und Debug-Build erfolgreich, keine neuen Compilerwarnungen |
| DataSafety · 6 | `DataSafetyHostedXCTestTests` und `DataSafetyIsolationTests`. Isolierter Start und lokale Abhängigkeiten, Live-Zugriffe bleiben gesperrt |
| PR01 · 25 | `YearInReviewCalendarTests`, `YearInReviewIndexTests`, `YearInReviewOwnershipTests`, `YearInReviewSourceTests` und `YearInReviewStoreTests` einschließlich beider Parameterfälle der lokalen Speicherung |
| PR02 · 22 | `YearInReviewClubCalculatorTests` (5), `YearInReviewClubScoreTests` (7), `YearInReviewClubRankingTests` (7) und `YearInReviewClubGenreTests` (3) |
| Regressionen · 29 | `StatsMissingNumericRatingTests` (5), `StatsNumericInsightRegressionTests` (5), `StatsSnapshotBuilderTests` (11), `StatsSnapshotParityTests` (3) und `MovieTasteFeatureTests` (5) |
| Gesamt | 82 ausgewählte Methoden im Ergebnis belegt. Der Quellstand enthält 2.692 Unit-Methoden. Keine Fehler oder Auslassungen, keine Sprachänderung oder CFPreferences-Fehler. Simulatorneustart im Lauf und Diagnosefehler 72 gesondert untersuchen |

Die [Handrechnung](PR_NOTES/TMC_RUECKBLICK_PR02.md) trennt Jahresmittel,
Filmstimmen und Streuung. Die früheren Abnahmen für Empfehlungen PR11
mit FIX02 und Abnahmepaket sowie Abschluss FIX10 mit PR5-Messnachtrag
bleiben auf ihren jeweiligen Stand bezogen.

## Rückblicke 01/09 · Lokale Jahresquelle · 18.12.2026

**Native Abnahme offen.** Im Projektordner
`Tools/TMCSimulator/TEST.command --mode unit` ausführen. Nur einen
iOS-Simulator aus der geprüften Auswahl nutzen. Der unveränderte Modus
umfasst das gesamte Unit-Target unter `TMC-Deutsch`. Kein Full- oder
UI-Lauf erforderlich. Die folgenden Gruppen im Ergebnis einzeln bestätigen.

| Prüfung | Erfolgskriterium |
| --- | --- |
| Debug und Warnungen | App und Tests kompilieren, keine neuen Compilerwarnungen |
| Isolation | `DataSafetyHostedXCTestTests` und `DataSafetyIsolationTests` bestätigen den gesperrten Live-Start und die lokale Ablage |
| Fünf neue Suites | `YearInReviewIndexTests`, `YearInReviewCalendarTests`, `YearInReviewSourceTests`, `YearInReviewOwnershipTests`, `YearInReviewStoreTests` mit allen 25 Methoden, einschließlich beider Storevarianten |
| Bestand und Beiträge | `MovieTasteSourceTests`, `MovieTasteOwnershipTests`, `MovieTasteStoreTests`, `OwnMovieRatingResolverTests`, `RatingCalculationTests` |
| Datum und bestehende Auswertungen | `MovieWatchedDateContextTests`, `TimelineSnapshotBuilderTests`, `ClubHomeGoalAndTimeTests`, `StatsSnapshotParityTests` |
| Gesamtes Unit-Target | Keine Fehler oder Auslassungen. Sprachreihenfolge unverändert, keine CFPreferences-Zugriffsfehler. Diagnosehinweise separat auswerten |

[PR01](PR_NOTES/TMC_RUECKBLICK_PR01.md) dokumentiert die Handwerte und
Zuordnungsfälle. Die folgenden Nachweise für Empfehlungen PR11 FIX02,
Abschluss FIX10 und den PR5-Messnachtrag betreffen die jeweiligen
Ausgangsstände. Sie sind kein Laufnachweis für die neuen Tests.

## Empfehlungen 11/11 · Automatisierte Nachweise vollständig · 18.12.2026

| Lauf | Bestanden | Fehler | Ausgelassen | Einordnung |
| --- | ---: | ---: | ---: | --- |
| FIX01 · `full` · iPhone 17 Pro | 2.899 | 2 | 13 | Fehlgeschlagen, Ausgangsmenge 2.914 Methoden |
| FIX02 · `iphone` · iPhone 17 Pro | 3 | 0 | 0 | Beide Fehler geschlossen, eine erfolgreiche Gegenprobe |
| FIX02 · `ipad` · iPad Pro 13 Zoll (M5) | 13 | 0 | 0 | Genau die 13 iPad-Methoden aus der Ausgangsmenge |

**2.645 Unit- und 269 UI-Methoden jeweils mindestens einmal bestanden.**
Die Auswahl wurde über die Testkennungen abgeglichen. Der Beleg verteilt
sich auf drei Läufe und zwei Stände. Beide Nachläufe blieben ohne
Runnerneustart, Diagnosefehler 72, Sprachänderung oder CFPreferences-Fehler.
Die 45 Proben für Entdecken sind eine eigenständige Messreihe.

Die [abschließende Matrix für alle elf Schritte](PR_NOTES/TMC_EMPFEHLUNGEN_PR11_ABNAHME.md)
und der [Praxischeck](PR_NOTES/TMC_EMPFEHLUNGEN_PR11_PRAXISCHECK.md)
ergänzen die nachstehenden historischen Stände. Offene Nachläufe in
früheren Einträgen beziehen sich auf den jeweiligen Lieferzeitpunkt.
Release, Instruments, Bedienung auf realen Geräten und der Clubvergleich
stehen separat aus.

## Empfehlungen 11/11 · Gesamtlauf auf FIX01 und Nachlauf mit FIX02 · 18.12.2026

| Nachweis | Beleg auf FIX01 | Stand |
| --- | --- | --- |
| Unit | 2.645 von 2.645 bestanden, einschließlich Durchlauf mit Film-UUID, Layoutmatrix und drei Scrolltests | Erledigt |
| Empfehlungen in der UI | Beide Wege zur Filmübernahme und beide Feedback-Fälle bestanden | In der UI-Gesamtzahl enthalten |
| Messung Entdecken `full` | 45 gültige Proben, 15 Sitzungen, 100 / 1.000 / 5.000 Filme | Erledigt, [Messnachtrag](PR_NOTES/TMC_EMPFEHLUNGEN_PR11_FIX02.md) |
| Funktionen `full` | 2.899 bestanden, 2 fehlgeschlagen, 13 übersprungen | Gesamtlauf fehlgeschlagen |
| UI auf iPhone | 254 bestanden, zwei Fehler in Einstellungen und Terminbestätigung | FIX02 `iphone` mit drei Methoden einschließlich Gegenprobe offen |
| Breite Fenster | Alle 13 Auslassungen mit iPad-Bedingung | FIX02 `ipad` mit diesen 13 Methoden offen |
| Umgebung | Sprache unverändert, Deutsch, keine CFPreferences-Zugriffsfehler. Diagnosefehler 72 nach Testende | Bei beiden Nachläufen prüfen |

Die Ergänzung ändert nur zwei UI-Testdateien und Dokumentation im Projekt.
Spätere Einzelnachweise separat mit Stand und Zielgerät erfassen.
Der historische Lauf behält seinen Status. Release, Instruments, reales
Layout und zwei Fenster, gehörtes VoiceOver, echte Gruppen, TMDb und der
qualitative Clubvergleich bleiben eigene manuelle Prüfungen.

## Empfehlungen 11/11 · Lauf vom 18.12.2026 vor FIX01

| Bereich | Ergebnis | Nächster Nachweis |
| --- | --- | --- |
| Unit inklusive zusammenhängendem Nutzerlauf | 2.640 von 2.642 bestanden, 0 übersprungen. Nutzerlauf bestanden. Zwei Layoutmethoden mit drei fehlerhaften Breitenfällen | `unit` nach FIX01 einschließlich `RecommendationLayoutScrollTests` |
| UI-Auswahl Empfehlungen | 4 von 4 bestanden | Bei unveränderter App für diesen Fix erledigt |
| Messung `quick` | Gültig, 3 von 3 Proben bei 100 Filmen | Streuung und größere Sammlungen im separaten Messmodus `full` |
| Umgebung | Dreimal Deutsch vor und nach dem Test, unveränderte Sprachreihenfolge und 0 CFPreferences-Fehlerzeilen | Beobachtung auch beim Nachlauf prüfen |

Der [Messnachtrag zu FIX01](PR_NOTES/TMC_EMPFEHLUNGEN_PR11_FIX01.md)
ergänzt die Ausgangsmatrix. Funktionslauf `full`, große Messreihe und
die gesonderten manuellen Abnahmen bleiben offen. Die frühere Messmatrix
der Abschlussserie bleibt eigenständig.

## Empfehlungen 11/11 · Abnahmematrix vom 18.12.2026

**Implementierung aller elf Schritte vorhanden. Native Abnahme des
gemeinsamen Standes offen.** Die nachstehenden früheren Ergebnisse sind
den jeweiligen Ständen zugeordnet. „Gemeldet“ bezeichnet Marcs Rückmeldung.
Jede Zeile benötigt den aktuellen Simulatornachweis. Ein bestandener
Einzellauf belegt nur seine Auswahl.

| PR und Implementierung | Konkreter Nachweis | Bisheriges Ergebnis | Offenes Risiko und praktische Kontrolle |
|---|---|---|---|
| 01 · Lokale Profile integriert | `MovieTasteCalculatorTests`, `MovieTasteOwnershipTests`, `StatsSnapshotParityTests` | Nach FIX03 alle Tests als bestanden gemeldet | Gleichnamige Mitglieder und reinen Text getrennt prüfen. Fehlende Sichtung bleibt undatiert. |
| 02 · Herkunft integriert | `MovieDiscoveryServiceTests`, `MovieDiscoveryProvenanceCacheTests`, `MovieSearchRecommendationRecoveryTests` | FIX15 mit den beiden Fehlerfällen erfolgreich gemeldet. Kein gemeinsamer grüner Nachlauf belegt. | Alte Dateien dürfen keinen konkreten Grund liefern. Offline nach Fristablauf muss die Aktion gesperrt sein. |
| 03 · Gewichtung und Vielfalt integriert | `MovieRecommendationScoringTests`, `MovieRecommendationDiversityTests`, `MovieRecommendationAcceptanceComparisonTests` | Früherer Einzelbericht offen. Referenzwerte von Hand berechnet. | Die gleiche Quelle darf nur einmal zählen. Im Club Reihenfolgen mit gleichem Vorrat vergleichen. |
| 04 · Clubreihe integriert | `MovieSearchClubProjectionRaceTests`, `MovieSearchClubProjectionLifetimeTests`, `MovieSearchClubLifetimeTests` | Im Eingang von PR05 bestätigt. Separater nativer Bericht offen. | Während einer laufenden Anfrage Tab und Gruppe wechseln. Kein alter Inhalt, andere Reihen und Anker bleiben erhalten. |
| 05 · Gründe und Ähnlichkeit integriert | `MovieSearchClubExplanationTests`, `MovieSearchRecommendationsUITests`, `MovieRecommendationsPresentationTests` | Gezielter Nachlauf mit FIX02 erfolgreich gemeldet | Normale und gezielte Detailöffnung sowie Schließen während des Ladens in beiden Hosts prüfen. |
| 06 · Persönliche Sicht integriert | `MoviePersonalRecommendationsTests`, `MovieSearchRecommendationIsolationTests`, `MovieSearchViewModelProgressRaceTests` | Unit und korrigierter Suchlauf als bestanden gemeldet | Bei Profilwechsel und Rückkehr alte Menüaktion verwerfen. Anderes Fenster behält seine Perspektive. |
| 07 · Persönliche Ablage integriert | `MovieFeedbackFileBoundaryTests`, `MovieFeedbackRaceTests`, `MovieFeedbackRetryTests` | Ausgeführte Tests als bestanden gemeldet | Unlesbare Datei und Profilwechsel dürfen keine leere Ersatzdatei oder fremde Einträge erzeugen. |
| 08 · Ausblenden und Rücknahme integriert | `MovieFeedbackActionsTests`, `MovieFeedbackUITests` | `unit` und `suche` als bestanden gemeldet | In zwei Fenstern die Entscheidung ersetzen. Alte Rücknahme muss wirkungslos bleiben. Nach Neustart in Einstellungen wieder freigeben. |
| 09 · Backlog integriert | `ContentMovieItemsModelTests`, `MovieBacklogRecommendationsUITests` | Sechs UI-Fälle im Erstlauf und beide Nachtests mit FIX01 erfolgreich gemeldet | Liste, Karten und Raster mit Suche und Sortierwechsel prüfen. Kein Grund im Standardmodus. |
| 10 · Aktuelle Zusagen integriert | `FilmPollRecommendationFilterTests`, `MovieNightEditRecommendationBoundaryTests`, `MovieNightRecommendationsUITests` | 2.629 Unit-Tests vor FIX01 bestanden, Umgebung damals offen. Nach FIX01 Erfolg gemeldet. | Termin verschieben, neu antworten, Preset oder Recht wechseln. Reihenfolge darf Auswahl und Freigabe nicht ersetzen. |
| 11 · Gemeinsame Prüfung und Messweg umgesetzt | `AcceptanceRecommendationJourneyTests`, `MovieRecommendationJourneyUITests`, `RecommendationLayoutTests`, `RecommendationPerformanceUITests` | Werkzeugtests und statische Prüfung im Lieferprotokoll. Neue Apple-Läufe offen. | UUID bis zur Textbewertung prüfen. Vier UI-Fälle, Größenmatrix und Messungen getrennt abnehmen. Clubnutzen bleibt offen. |

### Getrennte Vorbedingungen für die Roadmappunkte 1 bis 6 und 9

Für Sichtungsdatum, Abendabschluss, Entwürfe und Fortsetzung, Planung und
Filmwahl, Bedienbarkeit, Start und Caches sowie Kalender und Reminder gilt
weiter die [bisherige Zuordnung](PR_NOTES/TMC_ABSCHLUSS_PR5_ABNAHME.md).
Die **14 von 14 UI-Methoden** sind für Abschluss-FIX10 belegt. Für FIX10
und für Abschluss-PR 5 sind je 60 Proben mit Datenversion 1 und der
separate Scrolllauf mit vier Messreihen belegt. Die Strecken führen über
Club, Statistik und Filme. Der [Messnachtrag](PR_NOTES/TMC_ABSCHLUSS_PR5_MESSERGEBNIS.md)
behält seinen ursprünglichen Bezug. Er enthält keine Zeit für Entdecken.

### Freigabe des neuen Standes

- Aktuellen Build und die isolierten Funktionsläufe einschließlich der
  Gesamtsuite getrennt protokollieren. Für die kurze Prüfung zunächst
  `unit` und `PRUEFEN.command`. Vier bestandene UI-Methoden sind ein Teilnachweis.
- Die eigene Messung für Entdecken mit `quick` und anschließend ausdrücklich
  mit `full` ausführen. Für die Auswertung sind 45 gültige Proben erforderlich.
- Release, Instruments, reales Layout und gehörtes VoiceOver sowie reale
  Gruppen und TMDb bleiben eigenständige manuelle Prüfungen. Die Einschätzung
  der Clubmitglieder wird getrennt festgehalten.

[Schritte, Sollwerte und genaue Ergebnisdateien](PR_NOTES/TMC_EMPFEHLUNGEN_PR11.md)

## Empfehlungen 10/11 · Stand 18.12.2026

PR09 FIX01 ist vollständig im Eingang enthalten. Alle 1.222 Vergleichspfade
stimmen überein. Marc meldete beide korrigierten Backlog-UI-Tests als
bestanden. Sechs weitere Fälle des ursprünglichen Backloglaufs waren
bereits grün. Das sind getrennte Läufe. Für PR10 stehen der native Build
und die Simulatorabnahme noch aus.

| Prüfschritt | Abnahmekriterium |
| --- | --- |
| `unit` mit `Tools/TMCSimulator/TEST.command` | Bestehende und neue Fälle bestehen ohne Auslassungen. Lokale Zusage dreht A vor B zu B vor A. Späte Ergebnisse und veraltete Taps greifen nicht. |
| `FILMABEND.command` aus der PR10-Lieferung | Genau zwei UI-Fälle bestehen. Die Vorschau behält die Auswahlreihenfolge. Der Editor zeigt die gewählte Film-UUID und kann den Entwurf speichern. Beide Wege ohne Refresh. |
| Umgebung | `TMC-Deutsch`, dedizierter iOS-Simulator und DataSafety. Sprachreihenfolge vor und nach jedem Lauf gleich, keine CFPreferences-Zugriffsfehler. Keine Liveabhängigkeit. |
| Zusätzliche Sichtprüfung | Schmale Breite, große Schrift, VoiceOver und iPad. Schalter, Status, Grund und Warnungen lesbar. Ausgeblendete Auswahl und „ohne Film“ erreichbar. |
| Übergänge | Einstieg ohne Ziel, Presetwechsel, geänderter Beginn, aktuelle Neuzusage, Konflikt, Abschluss, Transfer und Aktivierungswechsel führen zu keiner stillen Auswahl oder Veröffentlichung. |

Die bestehenden Abnahmen einschließlich FIX10, der Messmatrix und des
Messnachtrags zu Abschluss-PR 5 bleiben erhalten. Die Prüfungen der
Python-Werkzeuge sind keine App-Messung. PR10 schließt die Gesamtserie
noch nicht ab. [Testfälle und Rückgabe](PR_NOTES/TMC_EMPFEHLUNGEN_PR10.md)

## Empfehlungen 09/11 · Stand 18.12.2026

Marc hat für PR08 `unit` und `suche` als fehlerfrei gemeldet. Die 1.087
Prüfpfade der PR08-Lieferung stimmen mit dem Eingang überein. Daraus folgt
keine zusätzliche Sicht-, VoiceOver- oder Vollabnahme. Die bisherige Serie
einschließlich FIX10, Messmatrix und Messnachtrag zu Abschluss-PR 5 sowie
die Korrekturen der Empfehlungsserie bleiben erhalten.

Für PR09 stehen der native Build, `unit` und die acht UI-Fälle der
Auswahl `backlog` auf einem isolierten iOS-Simulator aus. Die beiden
neuen Fälle sind darin enthalten. Testbaum und Umgebung getrennt prüfen.
Die Auswahl muss alle acht Fälle ohne Fehler oder Auslassung enthalten,
die Sprachreihenfolge muss vergleichbar und unverändert sein, die Zahl
der CFPreferences-Zugriffsfehler null.

Zur Sichtprüfung gehören beide Rückwege zur normalen Sortierung,
Suchfokus und Trefferzahl, „Vorgeschlagen von“, fehlende Evidenz,
unveränderte Film-UUID bei Navigation und Wischen, getrennte Scrollanker,
schmaler Split, große Schrift, Kontrast, reduzierte Bewegung und VoiceOver.
Kein neuer Messwert und kein `full`-Ergebnis. Ablauf und Sollwerte in
[PR_NOTES/TMC_EMPFEHLUNGEN_PR09.md](PR_NOTES/TMC_EMPFEHLUNGEN_PR09.md).

## Empfehlungen 08/11 · Stand 18.12.2026

Marc meldet die ausgeführten PR07-Tests als bestanden. Alle 861 von
PR07 geprüften Pfade entsprechen dem gelieferten Projekt. Die Abnahmen
bis FIX10, der Messnachtrag zu Abschluss-PR 5 und die Korrekturen der
Empfehlungsserie gelten weiter. Es gibt keine neue Vollabnahme oder
Performance-Messung für PR08.

Für PR08 sind Build, Unit-Tests, 19 Such-UI-Fälle und die visuelle
Kontrolle am Mac offen. Der erwartete Ablauf ist in
[PR_NOTES/TMC_EMPFEHLUNGEN_PR08.md](PR_NOTES/TMC_EMPFEHLUNGEN_PR08.md)
beschrieben. Im isolierten Lauf muss die dreizehnte Karte ohne weitere
Anfrage nachrücken. Rücknahme, Neustart, Profilwechsel, fehlende
Lesefreigabe und das leere Dokument nach der letzten Rücknahme sind
gesondert zu prüfen. Ausblendungen bleiben aus öffentlichen Antworten,
manueller Suche und Filmwahl heraus. Testbaum und Umgebung getrennt
bewerten. Ein offener Sprachvergleich ist kein bestätigter Sprachabgleich.

## Empfehlungen 07/11 · Stand 18.12.2026

Marc bestätigt für PR06 den Unit-Lauf und nach zwei abgebrochenen
Runnerstarts den erfolgreichen Suchlauf mit 17 UI-Fällen. Die beiden
vorherigen AX-Zeitüberschreitungen ereigneten sich vor dem ersten
Testfall. Aus dieser Rückmeldung folgt keine erneute Vollabnahme.

Für PR07 sind die bisherigen Tests und die Messmatrix einschließlich
FIX10 unverändert. Neu sind isolierte Prüfungen der Datei- und
Profilbindung, paralleler Fenster, unterbrochener Aufträge, gezielter
Rücknahme sowie des Gruppenendes vor Refresh und Handoff. Der
Mac-Nachweis steht aus. `Tools/TMCSimulator/TEST.command` mit `unit`
deckt die neuen Tests ab. `quick` ergänzt den isolierten
Shell-Neustart. Keine Ausblendaktion an Karten vor PR08 erwarten.

[Testzuordnung und erwartete Ergebnisse](PR_NOTES/TMC_EMPFEHLUNGEN_PR07.md)

## Empfehlungen 06/11 · Stand 17.12.2026

Marc meldet den gezielten Nachlauf mit PR05 FIX02 erfolgreich. Damit ist
die zuvor offene Schmalprobe für diesen Stand bestätigt. Der letzte
gesamte Suchlauf auf FIX01 hatte 15 bestandene Fälle. Ein zusätzlicher
Gesamtlauf auf FIX02 wird hieraus nicht abgeleitet. Die bisherigen
Abnahmen einschließlich Abschluss-FIX10 und Messnachtrag zu Abschluss-PR 5
bleiben in ihrem bisherigen Umfang erhalten.

| Prüfpunkt | Stand für PR06 |
|---|---|
| Eingabe | Alle 616 im FIX02-Manifest erfassten Projektpfade stimmen. Der neuere Xcode-Fensterzustand bleibt unberührt. |
| Profil und Sicht | Neue Tests für persönliche Auswahl, Umbenennung, fehlende und doppelte UUID, beide Fenster, aktivierte lokale Gruppe, Profil- und Gruppenrundlauf bei offener und geschlossener Suche. |
| Öffentliche Daten | Gleiche und unterschiedliche ID-Folgen, lokale Neuwertung, abgelaufene Karten, gehaltene Seiten, alte Fehler und verzögerte Detailantworten. |
| UI | `MovieSearchRecommendationsUITests` enthält nun sechs Methoden. Die neue wechselt vom Club zur Person und zurück. Die Schmalprobe prüft zusätzlich beide Perspektivbuttons. |
| Lokal ausgeführt | Statische Swift-Syntaxprüfung, Modellrechnungen, 48 Tests des Simulatorwerkzeugs und 14 des Messwerkzeugs. |
| Offen auf dem Mac | Debug-Build und isolierte Läufe `unit` und `suche` mit 17 UI-Fällen auf PR06. Release, VoiceOver und manuelle Fensterprüfung gesondert nachweisen. |

[Testzuordnung und erwartete Ergebnisse](PR_NOTES/TMC_EMPFEHLUNGEN_PR06.md)

## Empfehlungen 05/11 · FIX02 · Stand 17.12.2026

Für FIX01 meldet Marc `unit` erfolgreich. Der erste Suchlauf ohne
gestartete Testfälle bleibt getrennt. Nach dem Simulatorneustart liefen
in `suche` alle 16 Fälle auf dem iPhone-17-Pro-Simulator mit iOS 26.5.
15 bestanden, eine Schmalprobe scheiterte am Menü, keine Überspringung.
Alle drei zuvor fehlgeschlagenen Detailwege bestanden. Deutsch blieb
an erster Stelle, die Reihenfolge unverändert, null CFPreferences-Fehler.
Eine Runnerneustartmeldung und Diagnosefehler 72 bleiben separat erfasst.

Für FIX02 sind Xcode-Build und die isolierte Einzelprüfung `schmal`
offen. Bei maximaler Schrift und 320 Punkten Breite müssen alle sechs
Ziele erreichbar sein. Auch das Menü muss eine vollständig nutzbare
Trefferhöhe von mindestens 44 Punkten bieten. Die 15 Ergebnisse gelten
für FIX01. Ein gesamter Suchlauf auf FIX02 wurde bisher nicht belegt.
[Testzuordnung und Nachlauf](PR_NOTES/TMC_EMPFEHLUNGEN_PR05_FIX02.md).

## Empfehlungen 05/11 · FIX01 · Stand 17.12.2026

Vom Nutzer gelieferte Debug-Ergebnisse vor FIX01 auf dem iPhone-17-Pro-
Simulator mit iOS 26.5 und `TMC-Deutsch`

| Lauf | Testergebnis | Umgebungsprüfung |
|---|---|---|
| `unit` | 2.495 bestanden, kein Fehler, keine Auslassung | Deutsch unverändert, ein gescheiterter Schreibzugriff in `filmfreaks.isolated.completion-workflow` |
| `suche` | 12 von 16 bestanden, drei fehlende Detailansichten im Testbaum und eine fehlgeschlagene Scrollprobe | Deutsch unverändert, kein CFPreferences-Fehler, Xcode-Diagnose 72 |

Die drei direkten Detailtests und beide Progress-Tests waren grün.
Vier Neustartmeldungen belegen für sich keinen App-Absturz. FIX01 ergänzt
vier Unit-Fälle. Native Abnahme, VoiceOver und Geräteprüfung bleiben offen.
Für die gezielte Wiederholung siehe [FIX01](PR_NOTES/TMC_EMPFEHLUNGEN_PR05_FIX01.md).
Die früheren Abnahmen einschließlich Abschluss-FIX10 und der Messmatrix
bleiben in ihrem bisherigen Umfang erhalten.

## Empfehlungen 05/11 · Stand 17.12.2026

Alle 339 im PR04-Manifest geprüften Projektpfade stimmen in der Eingabe
überein. Das bestätigt den integrierten Stand. Frühere Abnahmen einschließlich
Abschluss-FIX10, Messnachtrag zu Abschluss-PR 5 und Empfehlungen-FIX15
bleiben in ihrem bisherigen Umfang bestehen. Kein neuer Full- oder Messlauf.

| Prüfpunkt | Stand |
|---|---|
| Erklärung und Herkunft | Einzelquelle, mehrere Quellen, Similar, unbekannte Herkunft, vorsichtige Genreaussage und gleiche ID in anderer Reihe sind als Fälle hinterlegt. |
| Abwechslung | Identischer Datenstand, Rückkehr zur Standardfolge, Anker, Ablauf, Retry, zweites Fenster und neue Aktivierung sind abgedeckt. |
| Details und Übernahme | Normaler Anfang, einmaliger Sprung, laufende Aktualisierung, leeres Ergebnis, Schließen und Nachrücken nach Backlogannahme sind Prüfziele. |
| Lokal ausgeführt | 48 Tests des Simulatorwerkzeugs und 14 des Messwerkzeugs bestanden. Statische Swift-Syntaxprüfung und separate Kontrolle der Reihenfolgen durchgeführt. |
| Native Abnahme offen | Xcode Debug und Release, isoliert `unit` mit 18 neuen Fällen sowie `SUCHE.command` mit fünf neuen und elf bestehenden UI-Fällen. Schmale Ansicht mit maximaler Schrift im neuen Szenario. VoiceOver und reale Geräte separat manuell prüfen. |

[Testzuordnung, Sollwerte und Rückmeldungen](PR_NOTES/TMC_EMPFEHLUNGEN_PR05.md)

## Empfehlungen 04/11 · Stand 17.12.2026

Das gelieferte Projekt enthält PR03. Alle 264 im PR03-Manifest erfassten
Projektstände stimmen überein. Für PR03 liegt hier keine separate native
Erfolgsmeldung vor. Die gezielte Bestätigung von FIX15, das Ergebnis des
früheren Gesamtlaufs, FIX10 der Abschlussserie und der Messnachtrag zu
Abschluss-PR 5 bleiben unverändert. Die Messmatrix hat eigene Testdaten.

| Prüfung | Abnahmekriterium |
| --- | --- |
| Club und lokale Speicherung | Gleicher Plan 11, 12, 13. Nach Änderung des Fazits von 9 auf 1 führt 202 vor 201. Gründe wechseln mit. Ein Abo für die Clubreihe, drei Quellaufrufe und zwei Rangberechnungen auch nach einer weiteren reinen Textänderung. |
| Aktualisierung | Planwechsel betrifft die Clubreihe. Filteränderungen prüfen den Bestand neu. Ein abgelaufener Ersatz verschwindet. Ein Teilfehler bleibt bis zum gezielten Retry als solcher erkennbar. |
| Fenster und Wechsel | Bei gemeinsamem Abruf gelten unterschiedliche Ausschlüsse je Fenster. Keine alte Veröffentlichung nach Aktivierungswechsel, Abbruch, Titelsuche, Fokuswechsel oder Suspend. Unabhängige Reihen und Scrollanker bleiben erhalten. |
| Nachweis | 19 neue Testmethoden in sieben Suiten einschließlich sechs Unterbrechungsvarianten in einer Methode. Bestehende Tests und Timeouts bleiben erhalten. |

Die [Testzuordnung](PR_NOTES/TMC_EMPFEHLUNGEN_PR04.md) beschreibt die
Simulatorprüfung. Offen bleiben beide Builds, `unit` und die acht UI-Fälle
der Suche. Ein gemeinsamer neuer `full`-Lauf bleibt separat offen.
Ein Teillauf ändert den Status der Gesamtabnahme nicht.

## Empfehlungen 03/11 · Stand 17.12.2026

Der Nutzer meldet `fix15` mit beiden zuvor fehlgeschlagenen UI-Methoden
als bestanden. Das ergänzt die Ergebnisse auf FIX14 und die 13 separat
bestätigten iPad-Fälle. Für FIX15 liegt kein erneuter grüner Gesamtlauf
vor. Dieser Nachtrag erhält die bisherigen Abnahmen einschließlich FIX10
und der [Messmatrix von Abschluss-PR 5](PR_NOTES/TMC_ABSCHLUSS_PR5_MESSERGEBNIS.md).

| Prüfbereich | Soll im isolierten Simulator für PR03 |
|---|---|
| Gemeinsame Antwort und Bestand | Abweichende öffentliche Schlüssel bleiben über den Dateineustart erhalten. Bekannte Varianten und ausgeblendete IDs verbrauchen keinen Platz. Alte Karten ohne Herkunft bleiben allgemein. |
| Reihenfolge | Dieselben Daten liefern mit Limit zwei bisher X und Y, im Rechner Y und W mit jeweils 21/11. Auch Treffer hinter Platz zwölf können aufrücken. |
| Persönliche Evidenz | Clubwerte 595/576 und 557/576. Eine andere Zielgruppe kann die Reihenfolge umkehren. Reiner Text stützt nur die Herkunft. |
| Auswahl | Bei den Genres 28, 28, 18 bleibt Normal stabil. „Diesmal etwas anderes“ zieht den dritten Treffer vor. Nur eine tatsächliche Verdrängung bekommt den zusätzlichen Beleg. |
| Lokale Filme | Unbekannt, neutral und negativ unterscheiden. Lokale UUIDs erhalten. Alle 20 gleichrangigen Filme bleiben in ihrer Eingangsreihenfolge. |

Die 31 zusätzlichen Methoden in sieben Suiten sind im [PR-Nachweis](PR_NOTES/TMC_EMPFEHLUNGEN_PR03.md)
aufgeschlüsselt. Nächster gezielter Schritt ist `unit` mit DataSafety im
bestehenden Simulatorstarter. Native Builds und Tests von PR03 sind offen.
Ein späterer gemeinsamer `full`-Lauf bleibt separat nachzuweisen. Suche
und Karten bleiben in diesem Schritt unverändert.

## Empfehlungen 02/11 · PR02-FIX15 · Stand 17.12.2026

Der Nutzer bestätigt `fix14` auf dem iPad. Zusammen mit den elf
unveränderten erfolgreichen Fällen aus dem vorherigen iPad-Lauf liegen
damit für alle 13 iPad-Methoden Erfolge aus Teilläufen vor.

| Gesamtlauf auf FIX14, iPhone 17 Pro im Simulator 26.5 | Bestanden | Fehlgeschlagen | Übersprungen |
|---|---:|---:|---:|
| filmfreaksTests | 2.427 | 0 | 0 |
| filmfreaksUITests | 239 | 2 | 13 |
| Gesamt | 2.666 | 2 | 13 |

Die Auslassungen decken sich namentlich mit `ipad`. Die zwei
Fehler betrafen die Navigation zum langen Diagnosetext und zum ersten
Agendatermin. Im UI-Log stehen zwei Neustartmeldungen. Beim späteren
Sammeln der Diagnose meldete Xcode Fehler 72. Deutsch blieb an erster
Stelle, die Reihenfolge unverändert. Keine CFPreferences-Zugriffsfehler.

Offen sind die beiden Methoden in `fix15` sowie die Bestätigung in
einem grünen `full`-Lauf. Ein kurzer Nachlauf allein ändert den
Status des vorliegenden Gesamtlaufs nicht. Frühere Abnahmen bis
Abschluss-FIX10 und der Messnachtrag zu Abschluss-PR 5 bleiben erhalten.

## Empfehlungen 02/11 · PR02-FIX14 · Stand 17.12.2026

| Lauf | Ergebnis vor FIX14 | Nachweis |
|---|---|---|
| `unit` auf FIX12 | bestanden | Nutzerangabe. App- und Unit-Quellen seitdem unverändert. |
| `fix13`, `kontrolle13` auf FIX13 | 3 und 44 bestanden | Nutzerangabe. Die Teilmengen sind disjunkt. |
| `ipad` auf FIX13 | 12 bestanden, 1 fehlgeschlagen, 0 übersprungen | Testbaum, Zusammenfassung und Log auf iPad Pro 13 Zoll (M5) im Simulator 26.5 |
| `full` | offen | Laut Nutzer noch nicht gestartet. |

Der Fehler betraf im schmalen Fenster den Wechsel zu „Statistik“ bei
maximaler Schrift. Der zweite adaptive Einstellungstest bestand. Die
Sprachreihenfolge blieb gleich, keine CFPreferences-Zugriffsfehler.
Ein Runnerneustart ohne zugeordneten Absturzbericht und einmal
Diagnosefehler 72 sind getrennt dokumentiert.

Für FIX14 zuerst `fix14` auf demselben iPad-Simulator mit zwei Erfolgen
ohne Auslassung und unauffälliger Umgebungsprüfung bestätigen. Die
elf weiteren iPad-Methoden sind unverändert. Ein erneuter gemeinsamer
`ipad`-Lauf ist möglich. Der kurze Nachlauf ist ein separater Nachweis.
Danach `full` auf dem iPhone-Simulator prüfen. Die breiten iPad-Fälle
können dort wegen der Mindestbreite übersprungen werden. Andere
Auslassungen und Fehler einzeln bewerten. Alle bisherigen Abnahmen
bis Abschluss-FIX10 und der Messnachtrag zu Abschluss-PR 5 bleiben erhalten.

## Empfehlungen 02/11 · PR02-FIX13 · Stand 17.12.2026

| Lauf auf PR02-FIX12 | Ergebnis | Beleg |
|---|---|---|
| `unit` | laut Nutzer bestanden | Kein neuer Unit-Export zur gesonderten Umgebungsprüfung |
| `fix12` | 2 bestanden, 3 fehlgeschlagen, 0 übersprungen | Auswahl, Testbaum und Zusammenfassung stimmen überein |

Bestanden haben der Wechsel durch die fünf Tabs mit erhaltenem
Filmdetail und die Bewertungsfolge bei maximaler Schrift. In den zwei
weiteren Filmtests blieb die eigentliche Aktualisierung ungeprüft. Der
verbleibende Entwurfstest scheiterte beim Scrollen zum vierten Eintrag.
Sprachreihenfolge unverändert, null CFPreferences-Zugriffsfehler im
UI-Log. Drei Runnerneustarts ohne zugeordneten Absturzbericht. Einmal
Fehler 72 bei der Diagnosesammlung. Keine Animations- oder Ruhezeitwarnung.

Für FIX13 sind `fix13` (3) und `kontrolle13` (44) offen. Die Kontrolle
umfasst die bisher in Teilläufen erfolgreichen 41 Methoden und drei
Geometrieprüfungen. Zusammen werden 47 verschiedene Methoden geprüft.
Die App- und Unit-Quellen sind unverändert. `unit` bleibt verfügbar.
Die getrennte iPad-Abnahme und der Gesamtlauf `full` bleiben offen.
Abschluss-FIX10 und Messnachtrag zu Abschluss-PR 5 gelten unverändert.

## Empfehlungen 02/11 · PR02-FIX12 · Stand 16.12.2026

| Lauf auf PR02-FIX11 | Ergebnis | Beleg |
|---|---|---|
| `unit` | laut Nutzer bestanden | Kein neuer Unit-Export zur separaten Umgebungsprüfung |
| `fix11` | 5 bestanden, 5 fehlgeschlagen, 0 übersprungen | Testbaum, Fehlerliste und Xcode-Auswahl stimmen überein |

Grün waren die Übergaben zu Push und Einstellungen beim Speichern, der
interaktive Schließschutz im Kalender, die Clubdarstellung mit Jahresziel
und der Statistikfilter bei maximaler Schrift. Die UI-Beobachtung zeigt
unveränderte Sprachreihenfolge und null CFPreferences-Zugriffsfehler.
Fünf Runnerneustarts ohne zugeordneten Absturzbericht, keine
Animations- oder Ruhezeitüberschreitung. Fehler 72 betrifft die
Diagnosesammlung. Der Export enthält für alle fünf Fehlschläge konkrete
Testfehler.

Auf PR02-FIX12 stehen `unit`, `fix12` (5) und `kontrolle12` (42) aus.
Die Auswahlen `detail` (3) und `text12` (2) zerlegen `fix12` vollständig.
Die Kontrolle umfasst die 39 bisher in den Teilläufen erfolgreichen
Methoden sowie drei Geometrieprüfungen. Diese Resultate verschiedener
Stände ersetzen keinen gemeinsamen Lauf. Weiter offen bleiben die
iPad-Prüfung mit Größenwechsel, die übrigen Formularwege und `full`.
Die Abnahmen bis Abschluss-FIX10 und die Messmatrix bleiben unverändert.

## Empfehlungen 02/11 · PR02-FIX11 · Stand 16.12.2026

| Lauf auf PR02-FIX10 | Ergebnis | Nachweis |
|---|---|---|
| `unit` | laut Nutzer vollständig bestanden | Kein neuer Unit-Export für die separate Umgebungsprüfung |
| `fix10` | 3 bestanden, 10 fehlgeschlagen, 0 übersprungen | Testbaum, Zusammenfassung und Auswahl aus dem Buildlog stimmen überein |

Der UI-Lauf meldet unveränderte Sprachreihenfolge und null
CFPreferences-Zugriffsfehler. Beide Animationswarnungen stehen beim
bestandenen Pull-Test. Die zehn Runnerneustarts sind ohne zugeordneten
Absturzbericht geblieben. Fehler 72 betrifft das Einsammeln der Diagnose.
Für jede rote Methode liegt ein konkreter Testfehler vor.

Auf PR02-FIX11 stehen `unit`, `fix11` (10) und `kontrolle11` (37) aus.
Die kürzeren Auswahlen `detail` (3), `sichern` (3) und `gross` (4) zerlegen
`fix11` vollständig. Die Kontrolle enthält die auf FIX09 bestandenen
31 Methoden, die drei auf FIX10 bestandenen Methoden und drei
Geometriemethoden. Zusammen ergeben beide UI-Läufe 47 verschiedene
Methoden. Diese Auswahl deckt einen Teil der Gesamtabnahme ab.
Breite und schmale iPad-Darstellungen, weitere Formularwege und
`full` bleiben offen. Frühere Abnahmen einschließlich Abschluss-FIX10,
Messnachtrag und Messmatrix gelten unverändert.

## Empfehlungen 02/11 · PR02-FIX10 · Stand 16.12.2026

| Lauf auf FIX09 | Ergebnis | Beobachtung |
|---|---|---|
| `unit` | 2.417/2.417 bestanden | 1 CFPreferences-Zugriffsfehler, Ursache ohne Buildlog offen |
| `probe` | 4/6 bestanden | Club-Jahresziel und Warten auf Refresh fehlgeschlagen |
| `folge` | 27/38 bestanden | 11 Fehler, darunter ein Timeout beim Ausführen einer Geste |

Alle drei Sprachvergleiche waren unverändert. Kein Test wurde übersprungen.
Die UI-Läufe melden keine CFPreferences-Zugriffsfehler. Beide enthalten
Diagnosefehler 72. Die 2 und 11 Runnerneustarts sind keine bestätigten
App-Abstürze. Die einzelne fehlende Ruhemeldung gehört zu einem
bestandenen Statistikfall.

Auf PR02-FIX10 offen, jeweils einzeln im isolierten iOS-Simulator

1. `unit` einschließlich der sieben zusätzlichen Unit-Methoden.
   Testergebnis und Umgebungsprüfung getrennt auswerten.
2. `fix10` mit allen 13 zuvor fehlgeschlagenen Methoden. Alternativ
   `wege` mit 7 und `gesten` mit 6 disjunkten Fällen.
3. `kontrolle` mit den 31 zuvor bestandenen UI-Methoden und den
   3 Methoden aus `ShellViewportGestureTests`. Erwartet werden 34/34.
4. Breiter iPad-Simulator und Gesamtlauf bleiben für die Abnahme offen.

Die frühere Abschlussabnahme einschließlich Abschluss-FIX10 und Messnachtrag
zu Abschluss-PR 5 bleibt unverändert. Keine neue Leistungsmessung.

## Empfehlungen 02/11 · FIX09 · Stand 16.12.2026

| Auswahl auf FIX08 | Von Xcode ausgeführt | Ergebnis |
|---|---:|---|
| `unit` · gesamtes Unit-Target | 0 | Buildabbruch |
| `probe` · 6 UI-Methoden | 0 | Buildabbruch |
| `folge` · 38 weitere UI-Methoden | 0 | Buildabbruch |

Alle drei Exporte melden `unknown` und einen leeren Testbaum. Der
Compiler verweist jeweils auf `AppShellUITestFixture.swift:186:45` im
Stand FIX08. Die Sprachreihenfolge blieb in allen drei Läufen gleich.

Nach FIX09 sind im isolierten Simulator nacheinander `unit`, `probe`
(6/6) und `folge` (38/38) offen. Die letzte Auswahl enthält beide
Szenarien mit angehaltenem Entfernen eines Entwurfs. Bei erneutem
Buildabbruch genügt das erste Buildlog. Der breite iPad-Lauf und die
Gesamtabnahme bleiben offen. Frühere Abnahmen einschließlich Abschluss-
FIX10 und Messnachtrag zu Abschluss-PR 5 bleiben erhalten.

## Empfehlungen 02/11 · FIX08 · Stand 15.12.2026

| Auswahl auf FIX07 | Nachweis |
|---|---|
| `unit`, `editor` | Von Marc als bestanden gemeldet. |
| `entwurf` | 0 von 8 bestanden. Alle warten auf die Wiederholung der Navigation. |
| `dialog` | 0 von 4 bestanden. Die Aktion „Weiter bearbeiten“ fehlt in der Abfrage. |
| `scrollen` | Zehn ausgewählt. Ein bestätigter Fehler in der Timeline, ein angefangener Clubfall, für acht weitere fehlt ein aktuelles Ergebnis. |
| `rest` | 0 von 22 bestanden. 13 fehlgeschlagene Prüfungen und neun Einträge mit `signal kill`. |

Die drei vollständigen Archive melden Deutsch vor und nach dem Test,
keine Änderung der Sprachfolge und null Preferences-Zugriffsfehler.
Fehler 72 betrifft jeweils die Diagnosesammlung. Der Scrollauszug hat
weder Schlussmeldung noch Sprachvergleich. Die Zeitfenster von
`scrollen` und `rest` überschneiden sich auf demselben Simulator.
Der konkrete Grund der Prozessabbrüche ist offen.

Für FIX08 zuerst `unit`, dann `probe` (6) und `folge` (38) einzeln im
isolierten Simulator prüfen. Alternativ deckt `fix08` alle 44 gemeinsam
ab. Die Methodennamen bleiben erhalten. Für diese UI-Auswahlen sind
null Fehler, null Auslassungen und ein vollständiger Testbaum erforderlich.
Die 13 breiten iPad-Fälle und der Gesamtlauf bleiben gesondert offen.
Alle früheren Abnahmen einschließlich Abschluss-FIX10 und der Messnachtrag
zu Abschluss-PR 5 bleiben erhalten. Keine neue Performancemessung.

## Empfehlungen 02/11 · FIX07 · Stand 15.12.2026

| Auswahl auf FIX06 | Befund | Quelle |
|---|---|---|
| `unit` | 2.407 bestanden, ein Fehler, null übersprungen | Testbaum, Ergebnisübersicht, Buildlog und vollständiges Unit-Bundle |
| `drehung`, `suche` | beide bestanden gemeldet | Rückmeldung von Marc. Die Drehung ist in der vollständigen Suche enthalten. |
| `zwei` | Filmabendbearbeitung bestanden, Wiederholung mit offenem Editor fehlgeschlagen | UI-Ergebnisarchiv mit zwei Methoden |

Die beiden vollständigen Protokolle zeigen Cocoa 516 und POSIX 17
beim Schreiben. Der Unit-Test erreichte den Flush. Beim UI-Test blieb
der Editor mit dem ungesicherten Kommentar offen. Die beiden neuen
Dateitests aus FIX06 bestanden. Im Unit-Bundle sind 2.928 Ausführungen
einschließlich der Parametervarianten erfasst. Maßgeblich für die Zahl
der Testfälle sind die 2.408 Einträge des Testbaums.

Beide Beobachtungen zeigen Deutsch an erster Stelle, eine unveränderte
Sprachreihenfolge und null CFPreferences-Zugriffsfehler. Xcode meldete
beim anschließenden Sammeln der Diagnose jeweils Fehler 72.

Auf FIX07 stehen der vollständige Unit-Lauf und die Editorprüfung im
isolierten Simulator aus. Der einzelne Modus `editor` und die Auswahl
`zwei` enthalten denselben Editorfall. Die früheren Gruppen- und
Suchergebnisse bleiben erhalten. Die übrigen Auswahlen des früheren
Gesamtlaufs bleiben gesondert offen. Die Abnahmen bis FIX10 und der
Messnachtrag zu Abschluss-PR 5 bleiben unverändert.

## Empfehlungen 02/11 · FIX06 · Stand 15.12.2026

| Lauf auf FIX05 | Ergebnis | Beleg |
|---|---|---|
| `unit` | 2.405 bestanden, ein Fehler, keine Auslassung | Testbaum und Zusammenfassung. Betroffen ist nur die gemeinsame Ablage in `RatingDraftPersistenceTests`. |
| `suchprobe` | als fehlgeschlagen gemeldet | Kein auswertbarer eigener Testbaum. Das zusätzliche Log gehört zum Build von `gruppenprobe`. |
| `suche` | 12 bestanden, ein Fehler, keine Auslassung | Nur die Drehung mit Tastatur scheitert. Person, Trailer, Land und Streaming-Link sind wieder erfolgreich. |
| `gruppenprobe`, `gruppen` | erfolgreich gemeldet, 10 von 10 in der Gesamtauswahl | Rückmeldung von Marc. Die Probe ist in den zehn enthalten. |

Die beiden vollständigen Protokolle stammen vom iPhone-17-Pro-Simulator
mit iOS 26.5. Beide Beobachtungen zeigen Deutsch an erster Stelle, eine
unveränderte Sprachreihenfolge und null CFPreferences-Zugriffsfehler.
Fehler 72 folgt jeweils bei der Diagnosesammlung nach dem Testfehler.

Auf FIX06 sind die Unit-Auswahl einschließlich zweier zusätzlicher
Dateifälle, die einzelne `drehung`, die Wiederholungsprüfung über `zwei`
und die komplette `suche` offen. Der Editor in `zwei` arbeitet jetzt
wieder neben der isolierten Filmsammlung. Die bisherigen Gesamtläufe,
die Abnahmen bis FIX10 und der Messnachtrag zu Abschluss-PR 5 bleiben
gesondert dokumentiert. Keine neuen Performance-Messwerte für FIX06.

## Empfehlungen 02/11 · FIX05 · Stand 15.12.2026

| Nachweis auf FIX04 | Ergebnis | Beleg |
|---|---|---|
| `zwei`, `start` | beide erfolgreich gemeldet | Rückmeldung von Marc. Die zwei Fälle sind in den sieben enthalten. |
| `unit` | offen | Im alten Menü des UI-Nachlaufs fehlte diese Auswahl. |
| `suche` | 11 bestanden, 2 fehlgeschlagen, 0 übersprungen | Clubkopf im Querformat, Personenbutton im Suchdetail |
| `gruppen` | 4 bestanden, 6 fehlgeschlagen, 0 übersprungen | Fünf Gesten und einmal „Fertig“ ohne anschließende Ruhemeldung |

Beide ZIPs stammen vom iPhone-17-Pro-Simulator mit iOS 26.5 (23F77).
Deutsch blieb jeweils an erster Stelle, die Sprachreihenfolge war
unverändert und die Beobachtungen enthalten null CFPreferences-Fehler.
Die Runner meldeten einen bzw. sechs Neustarts. Keinem ist ein
Absturzbericht zugeordnet. Xcodes Diagnosefehler 72 trat in beiden
Läufen zusätzlich auf. Maßgeblich sind Testbaum und jeweilige Assertion.

Auf FIX05 sind `unit`, `suchprobe` (2) und `gruppenprobe` (1) offen.
Erst die vollständigen Auswahlen `suche` (13) und `gruppen` (10)
bestätigen die beiden Bereiche. Die Proben zählen dabei nur einmal.
Die übrigen Fälle aus dem früheren Gesamtprotokoll, die Prüfung auf
breitem iPad, die Abnahme bis FIX10 und der Messnachtrag zu Abschluss-PR 5
bleiben separat. Für FIX05 liegt keine neue Laufzeitmessung vor.

## Empfehlungen 02/11 · FIX04 · Stand 15.12.2026

Im Debug-Lauf `20261215T113440Z-pr02-start-24f1b0181430` auf **FIX03**
bestanden fünf von sieben Methoden, zwei scheiterten, keine wurde
ausgelassen. iPhone-17-Pro-Simulator mit iOS 26.5. Die beiden
Sprachmessungen ergaben Deutsch bei unveränderter Reihenfolge.
Keine CFPreferences-Zugriffsfehler. Zwei Meldungen zum Neustart des
Testrunners, kein zugeordneter Absturzbericht. Die Diagnose scheiterte
erst nach den Testfehlern mit Code 72.

| Prüfbereich | Stand vor FIX04 |
|---|---|
| Festlegen bei großer Schrift | erstmals im Nachlauf erfolgreich |
| Einstellungen und drei Erinnerungswege | alle vier erneut bestanden |
| Bearbeiten bei großer Schrift | Aktion zur Filmauswahl im Formular nicht erreichbar |
| Wiederholung mit offenem Editor | zweite Aktualisierung bestätigt, anschließender Schließversuch bei sichtbarem Editorfehler erfolglos |

Auf FIX04 sind die beiden Fälle in `zwei` einzeln nachzuvollziehen.
Die Auswahl `start` deckt dieselben zwei und fünf Kontrollen ab.
`geometrie` prüft die Rechenregeln. Der getrennte Unit-Lauf enthält
die Persistenzprüfungen einschließlich des gemeinsamen Gruppenordners.
Anschließend bleiben `suche` mit 13 und `gruppen` mit zehn Methoden offen.
Ein grüner Lauf in der getrennten Testablage allein klärt die Ursache
im ursprünglichen Verzeichnis nicht. Die übrigen 44 offenen Fehler und
13 iPad-Fälle aus dem früheren UI-Gesamtlauf bleiben getrennt erfasst.
Keine Änderung an FIX10 oder der Messmatrix aus Abschluss-PR 5.

## Empfehlungen 02/11 · FIX03 · Stand 15.12.2026

Der vorliegende Export gehört zu **FIX02**. Im Debug-Lauf `start`
auf dem iPhone-17-Pro-Simulator mit iOS 26.5 bestanden vier von sieben
Methoden, drei scheiterten, keine wurde ausgelassen.

| Bereich | Ergebnis auf FIX02 |
|---|---|
| Einstellungen und Erinnerungen | Wiederholung bis zum Ende des Lesens sowie alle drei Erinnerungsfälle bestanden |
| Filmabend bearbeiten | Profil und Breitenwahl bestätigt, Detail und Bearbeitung geöffnet, Filmauswahl nicht bedienbar |
| Termin festlegen | Profil und Breitenwahl bestätigt, der nächste Filmabend im Club nicht bedienbar |
| Bewertung während der Aktualisierung | Freigabe und Kommentarprüfung erfolgreich, Schließen nach acht Sekunden nicht bestätigt |
| Umgebung | Sprache vorher und nachher Deutsch, Reihenfolge unverändert, null CFPreferences-Zugriffsfehler |

Die drei Neustartmeldungen folgten jeweils auf eine fehlgeschlagene
Methode. Kein zugeordneter Absturzbericht. Erst nach der letzten
fehlgeschlagenen Prüfung meldete die Simulatordiagnose Fehler 72.

**Offen auf FIX03** bleiben `start` mit sieben, danach `suche` mit 13
und `gruppen` mit zehn Methoden im neuen Nachlauf. Alle sieben Fälle
bleiben in der ersten Auswahl. Die ergänzten Geometrieprüfungen in
`NightActionScrollTests` gehören zur separaten UI-Abnahme. Die übrigen
44 Fehler außerhalb dieser drei Auswahlen und die 13 breiten iPad-Fälle
des früheren Gesamtlaufs behalten ihren bisherigen Status. Der Nachweis
für die Abschlussserie einschließlich FIX10 und die Messmatrix bleibt
unverändert. Kein Gesamturteil aus einem Teillauf.

## Empfehlungen 02/11 · FIX02 · Stand 15.12.2026

Die Rückmeldung zum getrennten Suchlauf und der vorliegende Export aus
`alle-ui` schließen den offenen Großschriftfall aus FIX01 ab. Auf dem
iPhone-17-Pro-Simulator mit iOS 26.5 bestanden am 15.12. alle acht
Suchmethoden und alle drei `ShellViewportGestureTests`. Der lange Titel
war nach zwei Gesten erreichbar, die Backlog-Aktion nach drei weiteren.
XCTest bestätigte den Tap und die Rückmeldung „Im Backlog“.

| Befund auf PR02-FIX01 | Nachweis |
|---|---|
| UI-Target | 254 verschiedene Methoden, 182 bestanden, 59 Fehler in 32 Testklassen, 13 wegen fehlender iPad-Breite übersprungen |
| Neustart | 55 Meldungen nach jeweils einem anderen fehlgeschlagenen Test. Vier weitere Fehler ohne Neustarthinweis. Kein expliziter App-Absturz im Export. |
| Gruppentests | Sechs fehlende Ruhemeldungen, davon fünf mit zusätzlicher Animationswarnung. Die bisherige Diagnose erkennt die im Log verwendete Formulierung nicht. |
| Fehler 72 | Die Xcode-Simulatordiagnose findet `simctl` nach dem letzten Test nicht. |
| Beobachtungen | Sowohl das separate Unit-Protokoll als auch `alle-ui` melden Deutsch vor und nach dem Test, unveränderte Reihenfolge und null CFPreferences-Zugriffsfehler. |

Die 2.774 CFPreferences-Fehler und der nicht lesbare abschließende
Sprachvergleich des älteren kombinierten Laufs bleiben ein getrennter
Befund. Die beiden neuen Beobachtungen klären dessen Ursache nicht.

**Offen nach FIX02.** Zuerst die sieben Fälle aus `start` prüfen, danach
die ergänzte Auswahl `suche` und die Gruppe `gruppen` getrennt ausführen.
Weitere 44 Fehler müssen gesondert abgeklärt werden. Die 13 ausgelassenen
Fälle erfordern den iPad-Simulator. Die gesamte UI- und kombinierte Abnahme
bleibt offen. FIX10, der Messnachtrag zu Abschluss-PR 5 und alle bisherigen
Messwerte behalten ihren dokumentierten Stand.

## Empfehlungen 02/11 · FIX01 · Nachtrag vom 14.12.2026

| Lauf auf PR02 vor FIX01 | Ergebnis |
|---|---|
| `quick`, `unit` und `ui` | Laut Rückmeldung einzeln bestanden. `ui` ist die bestehende Auswahl von 14 Methoden. |
| `full` | 2.403 Unit-Methoden bestanden, darunter die 33 neuen aus PR02. Beim UI-Start blieb die Accessibility-Initialisierung aus. 2.774 CFPreferences-Meldungen und offener Sprachvergleich gehören zu diesem Lauf. |
| `suche` | iPhone 17 Pro im Simulator, iOS 26.5. Beide Fortschrittstests und fünf der sechs Suchtests bestanden. Der Großschrifttest scheiterte beim Scrollen vor dem Antippen. Keine übersprungenen Tests, keine CFPreferences-Fehler, Sprache vorher und nachher Deutsch, Reihenfolge unverändert. |
| `alle-ui` | Noch nicht gestartet. |

Die Diagnosemeldung 72 folgte im Suchlauf auf die fehlgeschlagene Assertion.
Der Runner startete einmal neu. Die anschließende Pagination bestand.
Ein App-Absturz ist im Export nicht belegt.

**Nach FIX01 offen** sind der erneute isolierte Suchlauf mit acht bestandenen
Tests und der isolierte Lauf des ganzen UI-Targets einschließlich der
erweiterten `ShellViewportGestureTests`. Ausgelassene Fälle einzeln prüfen.
Auch die betroffenen Unit-Suiten und die kombinierte Abnahme bleiben offen.
Vor deren Wiederholung die Preferences-Beobachtung des getrennten Unit-Laufs
auswerten. Der Nachweis der Messmatrix aus Abschluss-PR 5 und FIX10 bleibt
bestehen. Frühere Abschnitte dokumentieren den damaligen Stand.

## Empfehlungen 02/11 · Abnahmestand 14.12.2026

Der Nutzer meldet alle Tests auf dem Stand von PR01 einschließlich FIX03
als bestanden. Diese Rückmeldung schließt die offene Wiederholung des
Vorgängerstands ab. Für PR02 liegen noch keine nativen Ergebnisse vor.

| Prüfbereich | Abnahmekriterium für PR02 |
|---|---|
| Ausgangsfilme und Abrufe | Schlüssel, Eingabe und Transport verwenden denselben Plan. Kein ungültiger Abruf, höchstens drei serielle Quellen und ein begrenzter Similar-Versuch. |
| Überlappungen | Acht Rohplätze liefern vier Filme mit sechs Belegen. Reihenfolge und Belege stimmen nach Neustart von Dateistore und Service überein. Alte Fremdtitel erscheinen nie. |
| Gemeinsame Arbeit | Zwei Verbraucher mit gleichen öffentlichen IDs teilen den Abruf, behalten eigene Titel, Filter und Limits. Zwei Slots, FIFO, Einzelabbruch und Schutz anderer Reihen bleiben wirksam. |
| Fehler | Ein gültiger vollständiger Inhalt hat Vorrang. Teilergebnisse ohne Frischestatus sind befristet und gezielt wiederholbar. Keine negative Speicherung nach Fehler oder Abbruch. |
| Regression | Die 33 zusätzlichen Testmethoden unter `filmfreaksTests/MovieSearch/Discovery`, die bisherigen Unit- und UI-Prüfungen und DataSafety im isolierten Simulator ausführen. |

Die [PR02-Notiz](PR_NOTES/TMC_EMPFEHLUNGEN_PR02.md) enthält die Testzuordnung.
Die 14 UI-Fälle von FIX10 und der [Messnachtrag zu Abschluss-PR 5](PR_NOTES/TMC_ABSCHLUSS_PR5_MESSERGEBNIS.md)
bleiben ihren jeweiligen Quellständen zugeordnet. Die Datenversion 1, je
60 Messproben und der getrennte Scrolllauf bleiben unverändert. PR02 enthält
keine neue Performance-Messung oder Änderung der damaligen Aussagegrenzen.

## Empfehlungen 01/11 · FIX03 · 14.12.2026

Der eingesandte Lauf auf dem Stand **FIX02** enthält zwei ausgeführte
Fälle. Der Jahr-Neustarttest bestand. Im Kalender erreichte der Test
den ersten Termin im Raster nach fünf Gesten. Nach dem Wechsel zur
größten Schrift maß XCTest für die Bereichswahl 45,33 × 36 pt.
Die Höhenprüfung in Zeile 163 schlug fehl. Aus den Rahmen folgen
338 − 248 = 90 pt zwischen Kopf und Tableiste. Zur Assertion der
freien Höhe und zum Öffnen des Termins kam es noch nicht. Der spätere
Diagnosefehler 72 bleibt separat offen.

**FIX03 ist auf dem Mac noch zu prüfen.** Nur den isolierten
iOS-Simulator mit DataSafety und lokalen Abhängigkeiten verwenden.

| Auswahl | Nachweis |
|---|---|
| `fix01` | 2/2. Erreichbare Bereichswahl mindestens 44 × 44 pt, genau ein Kontextkopf, getrennte Aktionen und mehr als 44 pt freie Höhe. Richtigen Filmabend mit seiner eigenen Notiz öffnen. Selbe Store-Kennung und erfolgreicher Jahr-Neustart. |
| `quick` | 26/26 auf diesem Stand. |
| `unit` | Vollständige Suite mit `MovieNightPlanningContextRowTests`, `MovieNightPlanningSectionMenuTests`, `MovieNightPlanningLayoutTests`, `ContentContextLayoutTests`, `ContentContextLayoutPolicyTests` sowie bisherigen Isolations- und Empfehlungsfällen. |
| `ui` | Unveränderte Auswahl aus FIX10 mit 14/14 Fällen. |
| `full` | Ergänzende Abdeckung der übrigen Club-Ziele, Langnamen, Hochformat, Split- und Gestenfälle. Geräteabhängige Auslassungen einzeln ausweisen. |

Die Kriterien für Sprache, Zugriffsmeldungen und den Messnachtrag zu
Abschluss-PR 5 bleiben erhalten. [Hinweise zu FIX03](PR_NOTES/TMC_EMPFEHLUNGEN_PR01_FIX03.md)
beschreiben die Prüfung des Menüs und die Diagnosebelege.

## Empfehlungen 01/11 · FIX02 · 14.12.2026

Der eingesandte Lauf `fix01` auf dem Stand FIX01 enthält zwei ausgeführte
Fälle. Der Jahresschalter bestand vor und nach dem Neustart. Das
Kalenderraster erreichte den Termin in fünf Gesten. Nach dem Wechsel zur
größten Schrift scheiterte die freie Höhe mit 13,33 pt an der Grenze
von mehr als 44 pt. Die anschließende Diagnosesammlung meldete erneut
Fehler 72. Beide Sprachmessungen ergaben Deutsch. Die Reihenfolge blieb
gleich und die Zugriffsmeldungen lagen bei null.

Nach FIX02 steht die Abnahme auf dem isolierten iOS-Simulator aus.

| Auswahl | Erwartung |
|---|---|
| `fix01` | 2/2. Im Querformat den zweizeiligen Kontext behalten, Bereichswahl mindestens 44 × 44 pt und erreichbar. Erinnerung und Vorschlag bleiben neben dem Menü bedienbar. Freie Höhe über 44 pt. Filmabend 1 mit richtigem Film und eigener Notiz öffnen. Store-Kennung beibehalten. |
| `quick` | 26/26 auf diesem Stand, einschließlich beider Neustartfälle. |
| `unit` | Vollständiger Lauf einschließlich `MovieNightPlanningSectionMenuTests`, `MovieNightPlanningLayoutTests`, `ContentContextLayoutTests`, `ContentContextLayoutPolicyTests` und der bisherigen Empfehlungs- und Isolationstests. |
| `ui` | 14/14 aus der unveränderten FIX10-Auswahl. |
| `full` | Zusätzliche Abdeckung der übrigen UI-Tests, insbesondere des Hochformatwegs in `AppShellLayoutInteractionUITests` und der Geometriefälle in `ShellViewportGestureTests`. Geräteabhängige Auslassungen einzeln ausweisen. |

Der Modus `fix01` bleibt absichtlich erhalten. Maßgeblich für den
Kalender ist der gemessene Wert im Log unter `TMC-FIX02`. Die
rechnerische Projektion von 90 pt ist kein Abnahmewert. Die Regeln zu
DataSafety, Ergebnisdateien, Diagnose und der Vergleichsmatrix gelten
weiter. Einzelheiten stehen in den [Hinweisen zu FIX02](PR_NOTES/TMC_EMPFEHLUNGEN_PR01_FIX02.md).

## Empfehlungen 01/11 · FIX01 · 14.12.2026

Der vorliegende Mac-Lauf **vor FIX01** meldet für `unit` 2.363 von 2.363
bestanden, für `quick` 25 von 26 und für `ui` 13 von 14. Die Unit-Summe
belegt keine einzelne Methodenliste. Quick und UI zeigten jeweils
`languageOrderChanged == false` und `preferencesErrorLines == 0`.
Bei der anschließenden Diagnosesammlung meldete Xcode jeweils Fehler 72.

**Nach FIX01 noch offen** sind folgende Läufe auf demselben isolierten
iOS-Simulator mit DataSafety und lokalen Abhängigkeiten.

| Auswahl | Nachweis |
|---|---|
| `fix01` | Genau beide bisher fehlgeschlagenen UI-Methoden bestanden. Schalter 1 → 0 → Neustart mit altem Wert → 0. Im Querformat Bereichswahl mindestens 44 pt, freie Höhe strikt über 44 pt, richtiger Filmabend und dieselbe Store-Kennung. |
| `quick` | Alle acht bisherigen Gruppen einschließlich beider Neustartfälle, im gelieferten Stand 26 Tests. |
| `unit` | Komplette Unit-Suite einschließlich der erweiterten `MovieNightPlanningLayoutTests`, der 19 Empfehlungsmethoden und der bisherigen Referenzen. |
| `ui` | Unveränderte Auswahl aus FIX10, 14 von 14. |
| `full` | Beide vollständigen Targets einschließlich der drei reinen `ShellViewportGestureTests`. |

Jeweils keine Fehler und keine übersprungenen Fälle. Sprachvergleich und
Zugriffsmeldungen in `observation.json` prüfen. Ein erneuter Fehler bei
der Diagnosesammlung ist gesondert zu klären. Der Messnachtrag zu
Abschluss-PR 5 und die gesonderte Vergleichsmatrix gelten weiter.
Details stehen in den [Hinweisen zu FIX01](PR_NOTES/TMC_EMPFEHLUNGEN_PR01_FIX01.md).

## Empfehlungen 01/11 · Abnahmestand 14.12.2026

Die 19 neuen Swift-Tests sind angelegt. Ihre Ausführung und die native
Buildprüfung stehen aus. Automatisierte Abnahmen ausschließlich mit
DataSafety im isolierten iOS-Simulator vornehmen.

| Bereich | Erwartung |
|---|---|
| `MovieTasteStoreTests` | Lokales Speichern und Löschen vor Sync, unveränderlicher Stand, alte Aktivierungen und Cache- oder Wiederherstellungsfehler gesperrt |
| `MovieTasteSourceTests` | Eindeutige Film- und Gruppenherkunft, keine Backlogstimme, gleichnamige neue Gruppe und stabile Ergebnisse bei umgeordneten Listen |
| `MovieTasteOwnershipTests` | Echte UUID, Umbenennung, Legacy-Eindeutigkeit im ganzen Club, synthetische Kennung, Text nach Zahl und alle Zeitgleichstände |
| `MovieTasteCalculatorTests` | Vergleichsnoten 4, 9 und 6, vierte Person ohne Zahl, Clubwert 5/108 bei Abdeckung 3/4, Teilgruppe 1/72, Kriterienersatz und leere Auswahl |
| `MovieTasteFeatureTests` | IDs und Rollen, Genreersatz, begrenzte Besetzung, Einzelbeleg, neutrale Werte und Widerspruch |

Der Eingangsdigest stimmt mit dem unten dokumentierten PR-5-Messstand
überein. Dessen Ergebnis gilt für den gemessenen Stand. Keine neue Messung
oder native Freigabe aus der Quellprüfung ableiten. Die [Testzuordnung und
Schritte für den Mac](PR_NOTES/TMC_EMPFEHLUNGEN_PR01.md) ergänzen die
bisherige Abnahme einschließlich FIX10.

## TMC-Abschluss 5/5 · Abnahmestand am 14.12.2026

Die [gemeinsame Abnahmematrix](PR_NOTES/TMC_ABSCHLUSS_PR5_ABNAHME.md)
ordnet Planung, Filmabend, Sichtungsdatum, Bewertung, Reminder,
Barrierefreiheit, Start und Performance ihren Tests und Gerätefällen zu.
Für automatisierte Tests gilt ausschließlich der isolierte Simulatorweg.

| Stand | Nachweis |
|---|---|
| FIX10 vor PR 5 | 14/14 UI-Methoden bestanden. Separat 60/60 Messproben und vier Scrollreihen zu je fünf Werten. |
| PR 5 umgesetzt | `StatsSnapshotParityTests`, `OptionalCastBatchTests` und `MovieJournalBaselineTests` ergänzen die Regressionen. Bisherige Tests und Zeitgrenzen bleiben erhalten. |
| PR 5 hier geprüft | Referenz und Quelldigest geprüft, Swift-Syntax mit externem Parser geprüft. Python-Tests der Runner und des Installers siehe Prüfprotokoll der Lieferung. |
| PR 5 nativ belegt | Debug im iPhone-17-Pro-Simulator mit iOS 26.5. Beide Messmethoden bestanden, 60/60 Proben mit Datenversion 1 und vier Scrollreihen zu je fünf Werten. [472 Vergleichszeilen aus den Rohwerten bestätigt](PR_NOTES/TMC_ABSCHLUSS_PR5_MESSERGEBNIS.md). |
| Weitere Nachweise | Die separaten PR5-Unit- und UI-Ergebnisse sind im Messarchiv nicht enthalten. Release, Instruments, VoiceOver und reale Gerätefälle separat dokumentieren. |

## Testisolation nach dem Sprachwechsel · 13.12.2026

Vorerst gilt der [Simulator-Prüfweg](PR_NOTES/TMC_TESTISOLATION_FIX02.md)
für die nachfolgenden automatischen Abnahmen. Die native Ausführung ist offen.

| Prüfbereich | Erwartung |
|---|---|
| `TransientDisplaySettingsTests` | Unabhängige Instanzen, Presetwechsel und Reset ohne Zugriff auf Defaults oder Archiv |
| Gruppen, Statistik, Bewertungen, Filmabende, Timeline und Club | Gleiche Layoutprüfungen, Breiten, Schriftgrößen und Zeitgrenzen |
| `quick` | Alle acht ausgewählten Testgruppen nachgewiesen. Der unabhängige Neustarttest prüft den Wert der Testsuite |
| `unit` und `full` | Vollständiges Unit-Target bzw. beide Targets. Ergebnisbündel und Sprachvergleich je Lauf getrennt aufheben |
| Sprachvergleich | Wechsel der Reihenfolge oder passende Fehlermeldung im Log kennzeichnen den Lauf als auffällig. Nicht lesbare Reihenfolge bleibt offen |
| iPhone | Deutsch bleibt an erster Stelle. Nach normalen Starts stimmen Darstellung und Prüfwert. Weitere Gerätetests bleiben gesondert abzunehmen |

## Persistenz nach PR 4 · 13.12.2026

Die native Abnahme ist offen. Der [Prüfweg auf dem Gerät](PR_NOTES/TMC_PERSISTENZ_FIX01.md)
trennt die Wiederherstellung der Darstellung von der Prüfung der iOS-Einstellungen.

| Prüfung | Erwartung |
|---|---|
| `DisplaySettingsArchiveTests` | Fehlende oder alte Defaults, Presets, Reset, gesperrter Zugriff, Wiederholung und geschütztes Original |
| `DefaultsLaunchProbeTests` | Erster Start, gleicher Prozess, passende, fehlende oder fremde Marke, beschädigte Prüfdatei und Erholung |
| `DisplaySettingsRelaunchUITests` | Ausgeblendetes Jahr trotz alter Einstellung. Separater Nachweis eines echten Suite-Neustarts |
| `PerformanceDefaultsCheckTests` | Nur eine vollständig vorbereitete Suite mit passender Sitzung, Gruppe und Profil darf zur Messung führen |
| Settings und Laufzeit | `DisplaySettingsHydrationTests`, `AppearancePresetRatingModeTests`, `DataSafetyIsolationTests` und `AppLaunchSelectionUITests` unverändert ausführen |
| Messung | Erst nach fehlerfreiem Speichercheck am jeweiligen Ziel den kurzen DEBUG-Lauf verwenden. Fehlerlauf und frühere Messstände getrennt halten |

## TMC-ABSCHLUSS – PR 4/5 · Start, Statistik und Caches · 13.12.2026

Die folgenden Abnahmen sind im Projekt angelegt. Ihre Ausführung auf Apple-Plattformen steht aus.

| Bereich | Prüffall | Erwartung |
|---|---|---|
| Sammlung | `PerformanceCollectionTests`, `PerformanceCollectionInvalidationTests` | Reproduzierbare IDs, unbekannte Daten, Textbeiträge, echtes Neuladen und Ablehnung unvollständiger Daten |
| Sitzung und Start | `PerformanceSessionTests`, `PerformanceStartTests` | Fremde Ordner und erneuten Messstart abweisen. Erst Animationsergebnis und aktuelle Clubprojektion zählen. |
| Statistik | `PerformanceStatisticsTests` | Lokale Veröffentlichung vor optionalem Erfolg oder Fehler, Abbruch und Ablösung berücksichtigen |
| Caches und Cast | `PerformanceCachesTests`, `PerformanceCastTailTests` | Quellenaufrufe und Bildidentitäten prüfen. Nur berechtigte Backlogfilme dürfen sich nach Freigabe ändern. |
| DEBUG-Shell | `ShellPerformanceUITests/testCollectionPerformance` | Kontrollierter Relaunch, bedienbarer Club, Statistik und Scrollstrecke. 6 oder 60 vollständige Stichproben |
| Scrollen | `ShellPerformanceUITests/testCollectionScrollMetrics` | Getrennter Zeit- und Speicherlauf im selben Appprozess |

Zusätzlich die bisherigen Unit- und UI-Regressionen mit dem regulären Testplan
auf dem Mac ausführen. Debug-Build, Release-Build und Release-Profilierung auf
Hardware separat protokollieren. Es gibt keine gerätespezifischen Zeitgrenzen
und keine aus Gesten abgeleiteten Bildraten. Die [PR-Notiz](PR_NOTES/TMC_ABSCHLUSS_PR4.md)
beschreibt die Instruments-Strecke und die Ergebnisdateien für PR 5.

## TMC-ABSCHLUSS – PR 3/5 · Gruppenübersicht und Statistik · 13.12.2026

Die folgenden Tests sind im Projekt ergänzt. Die Ausführung mit Xcode steht aus.

| Prüfziel | Neue Abnahme | Bestehende Regression |
|---|---|---|
| Aktive und weitere Karten, lange Namen, Status, Mitglieder und Aktivitäten | `GroupSettingsHeaderLayoutTests`, `GroupSettingsCardLayoutTests` | `GroupSettingsActiveCardSnapshotTests`, `GroupSettingsActiveCardSnapshotModelTests`, `GroupSettingsPresentationTests` |
| Gruppenverwaltung in der Shell bei größter Schrift | `AcceptanceGroupOverviewUITests` | `GroupDiscoveryPresentationTests`, `AppShellGroupDiscoveryUITests`, `AppShellSettingsRatingHandoffUITests` |
| Monatsfläche, Umbruch, Jahr und gefilterte Filmzahl | `StatsMonthActionTests` | `StatsSnapshotBuilderTests`, `StatsPresentationLayoutTests`, `StatsContextTests` |
| Passende Filmliste nach Antippen eines Monats | `AcceptanceStatsMonthUITests` | `StatsPresentationNavigationTests`, `StatsPresentationUITests`, `StatsIncrementalUITests` |

Die Hostingtests bieten den Komponenten 280, 320, 768 und 1024 Punkte
bei normaler und größter Accessibility-Schrift an. Die UI-Läufe prüfen
zusätzlich echte Positionen und bedienbare Flächen. Den gesprochenen
Inhalt und die Fokusfolge mit VoiceOver separat anhören. Das gilt auch
für die Mitgliederliste und die Einzahl „1 Film“.

Die Abnahmen aus PR 1–2 bleiben Teil der Regression.
[Gerätematrix und Durchführung](PR_NOTES/TMC_ABSCHLUSS_PR3.md)

## TMC-ABSCHLUSS – PR 2/5 · Reminder bis zum Filmabend · 13.12.2026

Alle folgenden Fälle sind implementiert. Die nativen Läufe stehen noch aus.

| Prüfziel | Neue Abnahme | Bestehende Vertiefung |
|---|---|---|
| Aktuelle Quelle, Add, Beleg, Tap vor lokalem Laden und im laufenden Prozess | `ReminderJourneyOpeningTests` | `MovieNightReminderIngressTests`, `MovieNightReminderOpeningOwnerTests`, `MovieNightReminderReconcilerRaceTests` |
| Falsches Profil, entzogene Mitgliedschaft, neue Terminrevision, Abschluss und Gruppenrundlauf | `ReminderJourneyOpeningTests`, `ReminderJourneyInvalidationTests` | `MovieNightReminderOpeningSessionTests`, `AppPushReminderAdmissionTests` |
| Doppeltap, letzte Eingabe, zwei Modellfenster, neue Dateileser, Fehler und Retry | `ReminderRatingHandoffTests` | `HandoffIntegrationRatingDraftTests`, `AppWindowRatingHandoffsTests` |
| Profil A→B→A während des Writes und nachfolgender regulärer Filmauftrag | `ReminderRatingIdentityTests` | `AppPushInboxTests`, `AppRatingHandoffCoordinatorTests` |
| Kalender speichern oder abbrechen, inneres und äußeres Sheetende | `ReminderCalendarHandoffTests` | `MovieNightCalendarPresentationTests`, `MovieNightCalendarOuterHandoffTests` |
| Echte Shell, Warmtap, Retry und Kaltstart mit Splash und Quickstart | `AcceptanceReminderUITests` | `MovieNightPersonalReminderUITests`, `AppStartupPresentationTests`, `AppPersonalReminderStartupTargetTests` |

Die bisherige PR-1-Abnahme bleibt Teil der Regression. Auf dem Gerät sind
der EventKit-Dialog, echte Berechtigungen, Einstellungen, Zustellungen bei
laufender und geschlossener App sowie zwei echte iPad-Fenster gesondert
zu prüfen. [Ablauf für die native Abnahme](PR_NOTES/TMC_ABSCHLUSS_PR2.md)

## Ergänzende Startabnahme · 13.12.2026

`AppLaunchSelectionTests` und `AppLaunchSelectionPersistenceTests` prüfen das
Neuladen bei leeren und veralteten Einstellungen, die exakte Profilbindung,
lokale Wahl, Austritt, beschädigte Daten und Schreibfehler.
`DisplaySettingsHydrationTests` prüft nebenwirkungsfreies Lesen und spätere
Änderungen. `AppLaunchSelectionUITests` startet die echte isolierte Shell nach
einem Gruppen- und Profilwechsel mit fehlenden Einstellungen neu. Die nativen
Läufe und der Vergleich von Xcode- und Homescreen-Start stehen noch aus.

## TMC-ABSCHLUSS – PR 1/5: gemeinsame Abnahme Roadmappunkte 1–4, 13.11.2026

Die neue Abnahme verbindet die bereits integrierten Serien. Sie ersetzt weder die
vorhandenen Einzelfälle noch deren Assertions oder Timeouts. Der Testcode ist
implementiert; ein bestandener nativer Lauf wird hier nicht behauptet.

| Zusammenhängendes Ergebnis | Neue Zuordnung | Erhaltene Vertiefung |
|---|---|---|
| Genau ein Ergebnisabend, gültige Terminrevision, neue Antworten und bewusste Festlegung | `AcceptancePlanningJourneyTests` und dauerhafte Shell-Abnahmestufen | PollFinalization-, Planning-, PlanningRecovery- und ResponseHistory-Tests |
| Bewusster zulässiger Film, derselbe Event und Beginn im Home-Fokus | dieselbe fachliche Kette und `Acceptance*UITests` | FilmFinalization-, FilmPollUI-, Lifecycle- und ClubHome-Tests |
| Abschluss und derselbe Backlogfilm in Gesehen | fachliche Kette, `AcceptanceCompletionVariantsTests`, `AcceptanceRecoveryTests` | CompletionWorkflow-, CompletionPresentation- und CompletionRating-Tests |
| Textbeitrag, Entwurf aus Datei, vorhandener Editor und Speichern & weiter | `AcceptanceRatingPersistenceTests` und `Acceptance*UITests` | RatingContinuation-, RatingDraft-, Checkpoint- und Handoff-Tests |
| Neustart erhält leere Listen und angenommene Operationsidentitäten | Fixturevorbereitungs-, Recovery- und neue UI-Neustarttests | vorhandene Runtime-/DataSafety- und Persistence-Tests |
| Polloberfläche und wirkliche Storemutation verwenden dieselbe injizierte Zeit | `AcceptancePollClockTests` | vorhandene Poll- und FilmPoll-Surfacetests |

Tatsächlich ausführbare Grammatik-, Quellintegritäts-, Paket- und Installerchecks
stehen mit ihrem Ergebnis in `VALIDATION.md` der Lieferung. Native Swift-Typprüfung,
Debug-/Release-Builds, neue gezielte Tests und danach die vollständige bestehende
Unit-/UI-Suite sind ohne Swift/Xcode/Simulator offen. Das Eingangsarchiv enthält
den im vorhandenen Scheme referenzierten `TMC-Deutsch.xctestplan` nicht; für native
Scheme-Testläufe muss dieser vorhandene Plan im lokalen Projekt verfügbar sein.
Der PR verändert weder Scheme noch Spracheinstellungen.

Verbleibende Geräteabnahme: zusammenhängender Nutzerlauf in isolierter privater und
geteilter Testgruppe auf zwei aktuellen Geräten; Offline→Online und Neustart an
bestätigter Journalgrenze; unbekanntes Datum und Textbeitrag; Unterbrechung mit
offenem Entwurf; echte innere/äußere Sheetenden bei Kalender und Bewertung;
VoiceOver, große Schrift und iPadfenster. Keine CloudKit-Schemaaktion ist Teil
dieses PRs. Einzelheiten und ausführbare native Befehle: `PR_NOTES/TMC_ABSCHLUSS_PR1.md`.

## TMC-KALENDER – PR 5/5 und Abschluss Roadmappunkt 9, 28.10.2026

PR 1–5 ist im produktiven Quellstand integriert. Die frühere Abgrenzung offener
Folge-PRs in den historischen Abschnitten ist damit ersetzt. Persönliche
Kalenderkopie, dauerhafte ausdrückliche Gerätewahl, tatsächlicher Systemabgleich,
Quellen-/Lifecycleanschlüsse und sichere Tapnavigation verwenden dieselben
bisherigen Besitzer und Speichergrenzen. Native Abnahme ist keine hier behauptete
Erfolgsmeldung: Swift, Xcode und Simulator fehlen in dieser Umgebung.

Neu sind die Bedienung in beiden Detailhosts, eine UUID-genaue Übersicht in der
bisherigen Planung, injizierbare Status-/Formular-/Präsentationsmodelle und
gezielte isolierte Bedienungs-/Scope-/Layout-/Mehrfenster-/UI-Tests. Sie prüfen
Auswahl und Fehlererhalt, bestätigten Wunsch gegenüber Systembeleg, Berechtigungen,
späte Werte, Profilrundläufe, Abbruchentscheidungen und tatsächliche Sheetenden.
Der Kalender verwendet nun auch vor seiner Präsentation den vorhandenen
appweiten Fensterhandoff. Ein Erststart fragt Mitteilungen nicht mehr automatisch
an; Delegate, APNs und lesende Settingsprüfung bleiben erhalten.

Auf dem Mac mit unverändertem Scheme filmfreaks sind noch auszuführen:

1. Debug und Release bauen, Compilerdiagnosen/Warnungsfreiheit und sämtliche
   neuen PersonalPlanning-/Notifications-Tests prüfen; danach die vollständige
   bestehende Unit-/UI-Suite. Keine Testabschaltung, Timeoutverlängerung oder
   abgeschwächte Assertion ist Bestandteil dieses Patches.
2. Kalender-Save/Cancel/erneute Kopie in beiden Hosts, gewöhnliches aktuelles
   Mitglied, automatische Planung und ausdrückliche Festlegung prüfen.
3. Berechtigung erlaubt/provisional/denied/temporär unlesbar, Wunsch-/Systemstatus,
   Retry, Rückkehr aus Einstellungen und ausdrückliches Ausschalten abnehmen.
4. Terminrunde Freitag→Samstag→Freitag, Vorschlagpause, erneute Festlegung,
   eigene Absage und sämtliche Endfakten einschließlich Wiedereinsetzen prüfen.
5. Zwei Fenster mit gehaltenen alten Add-/Removeantworten, Neustart, Profil-/
   Gruppenwechsel und mehr Wünschen als Kapazität abnehmen. Fremde/ff.act.-Requests
   müssen unverändert bleiben; zurückgestellte Wünsche müssen sichtbar bleiben.
6. Coldtap mit Quickstart, Tap bei offenem Rating und tatsächlichen inneren/
   äußeren Sheetenden prüfen. Falsches Profil und überholte Generationen müssen
   erklärbar scheitern; Speichern & weiter und Entwürfe bleiben funktionsfähig.
7. Kleinste iPhonebreite, schmale iPad Split View, größte Schrift, lange Namen,
   VoiceOver, Hell/Dunkel, erhöhter Kontrast und Reduce Motion prüfen.

Der kurze durchgehende Weg steht in PR_NOTES/TMC_KALENDER_PR5.md und ABNAHME.md
der Lieferung; tatsächlich ausgeführte Quell-/Grammatik-/Hash-/Installations- und
Rollbackchecks in VALIDATION.md. Kalender/Reminder erzeugen keine Sichtung oder
Bewertung. CloudKit-Schema, Projekt/Scheme, Signing, Deployment, Entitlements,
Sprach-/Concurrencyeinstellungen, Runtimeisolation und Backgroundumfang bleiben
unverändert. Ein offener Systemauftrag garantiert keine spätere Zustellung.

## TMC-KALENDER – PR 4/5: geprüfter persönlicher Tap, 27.10.2026

Implementiert: strikt persönlicher Ursprung, echte Öffnungsaktion, Warm-/Cold-
Deduplizierung, lokale Readiness, ursprüngliche Lease über Fensterclaims,
persistierte exakte Wahl-/Addbelegprüfung, geprüfter Gruppenwechsel, exakte
Profil-UUID/Mitgliedschaft, aktuelle Zielauflösung, manuelle Wiederaufnahme
und persönliche Vordergrundprüfung. Die fünf Tabs, Stores, Ratingcheckpoint-/
Closegrenzen und normalen Benachrichtigungswege bleiben erhalten. Die sichtbare
Reminderwahl bleibt PR 5.

Neue isolierte Tests prüfen doppelte Zustellung, falsche/zukünftige Payloads
ohne Activityfallback, gleiche Namen bei verschiedenen UUIDs, gespeicherte
Zielgruppenauswahl, Profil-/Gruppen-/Quellenrundläufe, entfernte Mitglieder,
Choice-/Generationswechsel, Storeload, fremde sichtbare Gruppe, Belegneustart
und Dateifehler. Koordinatortests verwenden typisierte Reminder, gehaltenen
Refresh, zwei Fenster, einen inzwischen neuen Ratingeditor, fehlgeschlagenen
Checkpoint und dessen ausdrücklich freigegebenen tatsächlichen Dismiss.
Weitere Tests verwenden echte Startup-/Quickstartmodelle mit gehaltenem Ende.
Die vorhandenen Push-/Refresh-/Startup-/Quickstart-/Handoffsuiten bleiben erhalten.
Ein Lifecycle-Assertionzweig präzisiert die Trennung unbekannter Reads von neuen
Schedulingfakten; keine Testfälle werden entfernt.

Tatsächliche Ausführung: statische Swift-Grammatik, Quellintegrität und
Installations-/Rollbackprüfungen siehe VALIDATION.md im Lieferpaket. Swift/Xcode
sind hier nicht vorhanden. Debug/Release, sämtliche nativen Unit-/UI-Tests und
Geräteprüfung von Warm-/Cold-Taps/Foreground bleiben lokal offen. Statische
Ergebnisse sind kein nativer grüner Testlauf.

## TMC-KALENDER – PR 3/5: Systemregistrierung und Abgleich, 27.10.2026

Implementiert sind Live-UserNotifications-Adapter, tatsächliche Settingsreads,
getrennte Add-/Pendingbelege, stabile persönliche IDs, absolutes UTC-Einmaldatum,
serielle nicht kooperative Mutationen, bestätigte Removegrenzen, höchstens ein
zusammengeführter Folgeauftrag und begrenzte Reparatur. Unbekannte, fremde und
`ff.act.`-Mitteilungen bleiben erhalten.

Quellenanschlüsse unterscheiden bestätigte Reads, Seeds, ungeladene Bestände,
Fehler, lokale Änderungen und endgültige Verluste. Persönliche Checkpoints
überleben Gruppen-/Profilabwesenheit; neue widersprüchliche Fakten entwerten sie.
Nach Accountwechsel werden Requests pausiert und erst mit passenden frischen
Quellen/Mitgliedern und Zugriff erneut angewendet. Wünsche bleiben gespeichert.
Keine Account-ID wird aus flüchtigen Tickets erfunden.

Die bestehende Push-/Completion-/Poll-Recovery im erfolgreichen zentralen Refresh
bleibt in derselben Reihenfolge. OS-Arbeit wird ausschließlich eingereiht.
Bootstrapberechtigung, Delegate und APNs bleiben erhalten; ausdrückliche spätere
UI-Autorisierung ist injizierbar und zusammengeführt.

Neue isolierte Tests prüfen gehaltenes Add nach Aus/Verschiebung, gehaltenes
Remove vor neuem gleichen Request, mehrere Fenster/Trigger, Read-back-Barrieren,
Neustart/verlorene Addrückmeldung, unbekannte Requests, Budget, Zeitablauf während
IO, Settingsfehler und Quellen-/Account-/Mitgliedsrundläufe. Tests öffnen keine
echten Dialoge und verändern keine Systemeinstellungen.

Hier wurden keine nativen Swift-/Xcode-/UI-Tests oder Builds ausgeführt.
Ausgeführte Grammatik-, Hash-, Paket- und Installerprüfungen: `VALIDATION.md`.
Native Abnahme: `PR_NOTES/TMC_KALENDER_PR3.md`. Tapweg und sichtbare Bedienung
bleiben PR 4/5. CloudKit-Schema, Projekt-/Scheme-/Signing-/Deployment-/Entitlement-/
Sprach-/Concurrencyeinstellungen bleiben erhalten. Pending garantiert keine Zustellung.

## TMC-KALENDER – PR 2/5: Wünsche und Zeitplaner, 27.10.2026

PR 1 und PR 2 sind im Quellstand implementiert. Die produktive
Reminderoberfläche, Berechtigungen, OS-Registrierung und deren Lifecycle aus
PR 3–5 bleiben offen. Alle Aussagen älterer Abschnitte zur noch fehlenden
Wunschablage beziehungsweise Zeitplanung werden durch diesen Stand ersetzt.

Neue isolierte Tests prüfen alle Vorläufe und ihre exklusive Zukunftsgrenze,
beide Sommerzeitwechsel und unveränderte Zeitzonenanzeige, Vergangenheit,
automatische Planung/manuelle Festlegung, offene Teilnahme, aktuelle/alte
Absage, Termin-/Statusrundläufe, Cancel/Reopen, Removal/Reinsert, Completion,
unbekannte Quellen und beschädigte Planung. Weitere Tests prüfen 32er-Appbudget,
fremde Pendingrequests, stabile Gleichstände, mehrere Gruppen und gleichnamige
Profil-UUIDs, strikte Payload-/Belegbindung und neue Generationen.

Die lokalen Speicherprüfungen umfassen Neustart, unveränderte Wahl, idempotenten
Retry nach späterer Änderung, parallele Fensteraufträge, aktuelle Leserechte,
Write-/Read-back-Fehler, widersprüchliche/future-version Inhalte und erhaltene
Kalenderhistorie. Eine bestehende isolierte Domainfixture prüft echte
Präferenzwrites gegen unveränderte Events, Antworten, Filme, Ratings, Journale
und Cloudqueues. Kein Test verändert produktive Ressourcen oder Einstellungen.

Auf dem Mac: unverändertes Scheme `filmfreaks`, zuerst neue Reminder- und alle
PR-1-Kalendertests, danach bestehende Planungs-/Completion-/Discovery-/Refresh-/
Rating-/Runtime-Regression und vollständiger Testplan. Debug und Release samt
Warnungen prüfen. Die Kalenderübergabe in beiden Detailhosts einschließlich
Save/Cancel und tatsächlichen inneren/äußeren Sheetenden erneut abnehmen.
Für PR 2 gibt es noch keinen Reminder-Schalter in der App und keine zu prüfende
Systemmitteilung. Details: `PR_NOTES/TMC_KALENDER_PR2.md`.

Native Ergebnisse werden erst nach tatsächlicher Ausführung bestätigt. Hier
fehlen Swift/Xcode; Build, Typprüfung und native Tests sind offen. Ausgeführte
Quell-/Hash-/Installer-/Rollbackprüfungen stehen in der Paketdatei VALIDATION.md.
Projektdateien, Signing, Entitlements, Sprach-/Concurrencymodus und Cloudschema
bleiben unverändert. Rollback des Quellpatches verändert keine Appdaten.

## TMC-KALENDER – PR 1/5: persönliche Kalenderkopie, 27.10.2026

PR 1 ist im Quellstand implementiert; App-Erinnerungen aus PR 2–5 bleiben offen.
Die persönliche Übernahme ergänzt beide bestehenden Detailhosts und bleibt
unabhängig von Vorschlagenden- und CloudKit-Schreibrechten. Gruppenplanung,
Abschluss, Ratinghandoff, Navigation und die integrierten Vorgängerserien bleiben
erhalten. Vertrag: Contracts/MOVIE_NIGHT_PERSONAL_PLANNING_CONTRACT.md.

Neue isolierte Tests unter MovieNights/PersonalPlanning prüfen die gemeinsame
Eligibility samt beiden geplanten Varianten und Sperrgründen, korrekte reine
Vorbefüllung, eigene Lesebindung, Quellen-/Kontextrundläufe, Editorresultate,
Doppeltaps, ursprüngliche Tokens und lokale Historie einschließlich Neustart
und Speicherfehlern. Kontrollierte Adapter öffnen keinen echten Kalender;
Fixtures verwenden keine produktiven Defaults, Liveumgebung oder Clouddienste.
Bestehende Tests und Assertions bleiben erhalten.

Native Debug-/Release-Builds, Warnungsprüfung, Unit-/UI-Suite und Geräteabnahme
sind hier ohne Swift/Xcode nicht ausgeführt. Insbesondere müssen beide echten
Detailhosts, Calendar-Editor-Save/Cancel, anschließender Completion-/Ratinghandoff
und die tatsächlichen inneren/äußeren Sheetenden auf dem Mac geprüft werden.
Die frühe unmontierte Handoff-Reservierung darf nur vor tatsächlicher Montage
ohne Dismisscallback gelöst werden; montierter Editor und äußeres Detailsheet
müssen ihre echten onDismiss-Grenzen erreichen, bevor globale Navigation beginnt.
Schmale Breiten, Split View, große Schrift, VoiceOver und Darstellungshilfen
gehören zur nativen Abnahme. Ein externer Systemsave während Quellenentwertung
ist kein atomar vermeidbarer Gruppen-/Kalenderwrite.

Der manuelle Abnahmeweg und Committext stehen in PR_NOTES/TMC_KALENDER_PR1.md;
hier tatsächlich ausgeführte Quell-/Paket-/Installerprüfungen in VALIDATION.md
des Lieferpakets. Keine CloudKit-/Projektdatei-/Scheme-/Deployment-/Signing-/
Entitlement-/Sprach-/Concurrencyänderung ist erforderlich. Installerrollback
verändert weder Appdaten noch persönliche Kalendereinträge.

## TMC-QUALITAET – PR 7/7 und durchgehende Serienabnahme, 27.10.2026

PR 1–7 ist im Quellstand umgesetzt. Eine gezielte Quellprüfung hat die
Verbindungen der sieben Qualitätsbereiche nachvollzogen. Native Builds,
Compilerwarnungen, Swift-Tests, UI-/Geräteabnahme und Performance wurden hier
ohne Swift/Xcode nicht ausgeführt und gelten ausdrücklich noch nicht als
bestätigt. Die vorhandenen Assertions und Serienregressionen bleiben erhalten.

PersonPopularityFreshnessTests, PersonPopularityLegacyTests,
PersonPopularitySeedPersistenceTests, PersonPopularityRequestSharingTests und
PersonPopularityRequestProvenanceTests
prüfen lokale Storekonstruktion, exakte 30-Tage-/6-Stunden-Grenzen, frischen Hit,
abgelaufenen Erfolg, Fehler mit/ohne letzten Wert, echte Null, sinkende Werte,
ungültige Eingaben und Altformat. Gehaltene Transporte prüfen zwei Wartende,
Abbruch eines Consumers, verworfene unbegonnene Arbeit und das gemeinsame
Sechserlimit über parallele Aufrufe. Neuere datierte Seeds müssen älteren
Erfolg und Fehler abweisen; unbekannt datierte Ergänzungen dürfen echte
Beobachtungen nicht verdrängen. Ein während des Requests angenommener streng
älterer Cachebeleg darf dessen neue Antwort nicht blockieren; zeitgleich
angenommene neue Seeds behalten ihren Versionsschutz. Combine-Publikation und
Persistenz werden für
Bulkübernahmen je einmal gezählt; wiederholte alte Seeds verändern nichts.

MovieMetadataPopularityProvenanceTests prüfen die vollständige Strecke vom
Detailcache beziehungsweise Netzresultat über den Coordinator bis zur lokalen
Personenannahme. Wiederholtes Cacheöffnen muss ursprüngliche Herkunft behalten;
alte Credits dürfen neuere Werte nicht ersetzen oder ihre Frische verlängern.
Neue erfolgreiche Credits dürfen sinkende Werte mit neuem Datum übernehmen.
OptionalTailPopularityProvenanceTests prüfen Cast- und Goalsnachlauf sowie
Belegwiederverwendung mit ursprünglichem Zeitpunkt. GoalsView besitzt weiterhin
keinen eigenen Seed-/Transportweg. StatsPopularityFreshnessTests prüfen den
echten Storeadapter, last known bei unvollständiger Anreicherung und einen alten
Gruppenconsumer bei gemeinsamem Cacheerfolg samt kontrollierter PendingOrder.

Die gezielte native Serienabnahme bleibt in dieser Reihenfolge offen:

1. Unverändertes Scheme filmfreaks in Debug und Release bauen und Diagnosen
   prüfen. Neue Tests und anschließend die vollständige bestehende Unit-/UI-
   Suite ausführen. Insbesondere StatsActorEnrichmentRankingTests sowie alle
   StatsIncremental-, StatsActorInteraction-, StatsContext- und bisherigen
   PendingOrderprüfungen erhalten. Keine Test-/Schemeanpassung oder Abschwächung.
2. MovieRatingAdaptiveLayoutTests/MovieRatingAccessibilityTests und die
   TimelineCardLayout-/TimelinePosterMotion-/TimelineCardAccessibilityTests
   ausführen. Auf kleinem iPhone und schmalem iPad Split View mit größter
   Accessibility-Schrift lange Titel/Kriterien/Orte prüfen. VoiceOver muss den
   vollständigen vorhandenen Inhalt lesen; Reduce Motion verwendet statische
   Timelineposter. Die bisherigen Timelinekontext-/Navigationstests mitnehmen.
3. AppStartupPresentationTests, AppStartupPresentationWindowTests und
   AppStartupPresentationUITests ausführen. Frühen präzisen Push vor tatsächlicher
   Startfreigabe und erstem Quickstart halten. Navigation erfolgt erst nach
   Freigabe und tatsächlichem Sheetende. Reduce Motion, Presenter schließen,
   weitere Fenster und Hintergrund/Vordergrund dürfen keinen Start neu halten.
4. SettingsCacheSizeWorker-/Measurement-/Service-/ViewModel-/ClearFilesystem-
   Tests und ImageDiskAdmission-/Maintenance-/Failure-/Epoch-/SerializedMaintenance-
   Tests ausführen. Zwei Settingsfenster bei gehaltener alter Messung bereinigen,
   neu messen und alte Antwort zuletzt freigeben. Poster/Avatare vor und nach
   Clear laden; alte Downloads dürfen keine neuen Disk-/Flightrechte erhalten.
5. OptionalTailAppRefreshTests mit tatsächlich gehaltenen Credits ausführen:
   bestätigter Pflichtread samt gemeinsamem Wartenden muss erfolgreich enden.
   OptionalMovieMetadataService-/ReceiptRestart-/GoalsMetadataEnrichment-Tests
   sowie vorhandene Refresh-/Completion-/Pollregressionen mitnehmen.
6. Bei gehaltenen Personrequests lokale Statistik sofort anzeigen. Sichtbare
   spätere Reihenfolge erst über PendingOrder übernehmen. Gruppen-/Profil-/
   Jahreswechsel und A → B → A während geteilter Arbeit durchführen: alte
   Consumer bleiben ungültig, auch wenn der lokale Cache inzwischen erfolgreich
   gefüllt wird. Große Häufigkeitsgleichstände am 50. Rang vollständig erhalten.

Auf dem Gerät zusätzlich langsame/offline TMDb-Antworten und erneute Nutzung
nach den Fristgrenzen prüfen. Keinen Start-/Timerrefresh des gesamten
Personenbestands erwarten. Projekt-/Scheme-/Signing-/Deployment-/CloudKit-/
Sprach-/Concurrencykonfiguration bleiben unverändert. Die Serienumsetzung
erfordert keine neue CloudKit-Personendomain. Umfang und Committext:
PR_NOTES/TMC_QUALITAET_PR7.md; tatsächlich ausgeführte Quell-/Installer-/Paketchecks:
VALIDATION.md im Lieferpaket.

## TMC-QUALITAET – PR 6/7, Quellstand vom 27.10.2026

Einen Creditsrequest kontrolliert halten. Der echte erfolgreiche Movie-/
Ratingsread mit bestätigter Baseline muss trotzdem inklusive passender
refreshFromCloudResult-/CloudRefreshCompletion-Wartender enden; sämtliche
Refreshflags müssen beendet sein. Ein fehlgeschlagener Pflichtread darf dadurch
keinen Erfolg erhalten. AppRefresh und die zentrale Completion-/Poll-Recovery
behalten ihre bisherigen erfolgreichen Pflichtreadvoraussetzungen und Reihenfolge.

Viele Cast- und Goalsziele sowie parallele Fenster/Trigger müssen zusammen
höchstens drei tatsächliche Credits-/Detailsaufrufe erreichen und gleiche
Endpoint-/TMDb-Arbeit teilen. Die vollständige Legacy-Castmenge darf mehr als
zwanzig Filme umfassen. Jeder Snapshot endet; eigene Metadatenwrites erzeugen
keine Nachläufe. Zusätzliche äußere Trigger dürfen passende Arbeit teilen oder
einen zusammengeführten Folgeauftrag ergänzen.

Kontext-, Account-/Runtime-, Routing- und Reparaturrundläufe während gehaltener
Antworten prüfen. Alte Abschlüsse dürfen weder neue Modelle beschreiben noch
neuere Besitzerzustände entfernen. Löschen/Wiedereinsetzen, Backlog/Gesehen-
Wechsel, TMDb-Wechsel und neuere Castwerte müssen alte Patches abweisen.
Während des Fetchs Ratings, Sichtungsdatum/-ort, Herkunft und weitere Felder
ändern und anschließend vollständige Modelle vergleichen. Goals darf nur die
ursprünglich angeforderten und weiterhin unveränderten Zielfelder ergänzen.
Journalfehler müssen dieselbe Abweisung wie andere lokale Mutationen behalten.

Fehler vor 15 Minuten und erfolgreiche leere Credits vor 24 Stunden dürfen keinen
weiteren Transport starten; an der Grenze braucht es weiterhin einen neuen
äußeren Trigger. Leere Credits erhalten Legacyinformationen. Quellenwechsel
entwerten alte Belege; deren Wiederverwendung erhält den tatsächlichen
Beobachtungszeitpunkt. Dieselben 15-Minuten-/24-Stunden-Grenzen nach einem
echten Store-/Serviceneustart mit wiederhergestellter Quellenidentität prüfen;
Ebenso die 24-Stunden-Grenze vollständig für Goals leerer Details prüfen.
Vollständige positive Payloads dürfen dabei nicht persistiert sein.
Keine zusätzlichen Personrequests oder Änderungen an der
bisherigen Personenfrische gehören zu PR 6.

Neue lokale OptionalMovieMetadata-/Cast-/Goalsprüfungen sowie die vorhandenen
CoordinatedRefresh-, CloudRefreshCompletion-, Ratingrefresh-, Presence-,
CacheRecovery-, Completion-, Poll- und Goalsregressionen ausführen. Danach
Debug-/Release-Build, Warnungsprüfung und vollständige Unit-/UI-Suite mit dem
unveränderten Scheme filmfreaks. Auf dem Gerät Listen, Zielanzeige und Refresh
bei langsamer/offliner TMDb-Verbindung prüfen. Swift/Xcode fehlen hier; native
Ausführung und Geräteabnahme bleiben offen. Keine CloudKit-Schema-, Projekt-,
Scheme-, Signing-, Deployment-, Sprach- oder Concurrencyänderungen sind nötig.
Abnahmeweg und Committext: PR_NOTES/TMC_QUALITAET_PR6.md. Tatsächlich ausgeführte
Quell-/Paket-/Installerprüfungen: VALIDATION.md im Lieferpaket.

## TMC-QUALITAET – PR 5/7, Quellstand vom 27.10.2026

Die Bildcachewartung verwendet einen flüchtigen Bestand im bestehenden Actor.
Viele erfolgreiche Downloads unter Budget müssen nach der ersten zulässigen
Inventur ohne weitere Vollinventuren auskommen. Kaltbestand muss einmal zählen;
Budgetdruck muss tatsächlich alte Dateien entfernen. Datumsgleichstände sind
über lexikografische Dateinamen deterministisch. Ersetzungen, Diskhits,
Fehlwrites, Fehldeletes und externe Entfernung werden einzeln geprüft. Nullbudget
und übergroße Einzelbilder dürfen andere Cachebilder nicht verdrängen und
müssen Daten regulär liefern. Ein Diskfehler darf keinen Netz-/RAMerfolg brechen.

Neue ImageDisk-Tests und die unveränderten PreparedImageCacheTests,
PosterImageAdmissionTests, PosterImageRequestCompatibilityTests,
ClubHomeImageLayoutTransitionTests und MemberAvatarImageCacheTests ausführen.
Kontrollierte alte Ergebnisse über removeAll hinweg dürfen weder neue
gleichnamige Dateien mutieren noch neue Flights entfernen. Inventur und
Dateimutation sind vollständig synchron im Actor; es gibt keinen später
zurückkehrenden externen Wartungsscan. Fehlgeschlagenes physisches Clear wird
best effort behandelt und in der nächsten Epoch neu inventarisiert.

Native Debug-/Release-Builds, Warnungen, neue Tests und vollständige Unit-/UI-
Suite bleiben ohne Swift/Xcode hier offen. Auf dem Gerät Poster/Avatar laden,
Pixelgrößen wechseln, Settingsbereinigung und erneutes Laden prüfen. Die
PR4-Anzeige misst weiter tatsächliche Dateien unabhängig vom Index. Keine
gemessene native Beschleunigung wird behauptet; Arbeit ist über Inventur- und
Pfadprüfungszähler reproduzierbar prüfbar. Projekt-/Build-/Sprach-/Concurrency-
konfiguration und Fachbereiche bleiben erhalten. Details und Committext:
PR_NOTES/TMC_QUALITAET_PR5.md; tatsächliche Paketchecks: VALIDATION.md.

## TMC-QUALITAET – PR 4/7, Quellstand vom 27.10.2026

Die Bild-/Metadatencacheanzeige verwendet eine echte serielle IO-Grenze
außerhalb des MainActor. Vollständige, teilweise und fehlgeschlagene Messungen
sind getrennt; fehlende Verzeichnisse sind null Bytes ohne Verzeichnisanlage.
Gemessen werden ausschließlich reguläre, nicht versteckte Dateibytes in
ImageCacheStore und TMDbMetadata. Die bestehenden Rechnerprüfungen mit
12 + 8 = 20 Bytes und fehlenden Verzeichnissen bleiben erhalten.

Ein prozessweiter Service teilt laufende Reads und sperrt mehrere Löschtaps
auch über zwei Fenster. Jede Ansicht besitzt eigene Lebenszeit- und
Requestrechte. Verschwinden, erneutes Öffnen und eine angenommene Bereinigung
entwerten alte Abschlüsse einschließlich ihrer Loaderänderungen. Erst nach dem
bestehenden best-effort-Löschablauf wird neu gemessen; legitime neue Downloads
können bereits wieder einen positiven Wert ergeben. Die neutrale Rückmeldung
Bereinigung ausgeführt behauptet weder eine atomare Löschung noch einen
dauerhaft leeren Cache. Ein Messfehler bleibt ausdrücklich sichtbar.

Für die native Abnahme Settings bei laufender Messung verlassen und erneut
öffnen, zwei Settingsfenster öffnen, aus einem Fenster bereinigen und weitere
Löschtaps versuchen. Beide Anzeigen müssen anschließend ausschließlich den
neuen tatsächlichen Bestand zeigen. Kontrollierte Regressionen halten einen
alten Read, führen Bereinigung und neuen Read aus und beenden den alten Read
zuletzt; weder neuer Wert noch neuer Loader dürfen zurückgesetzt werden.
Teilfehler, vollständiges Scheitern und fehlende Verzeichnisse getrennt prüfen.
Suche und Resize dürfen keine zusätzlichen Inventuren starten. Avataroriginale,
Domain-/Draft-/Journalbytes und die Ergebnisse von PR 1–3 bleiben erhalten.

Keine CloudKit-, Sichtungs-, Domain-, Rating-, Navigations-, Refresh-, Runtime-
oder Projekt-/Build-/Sprach-/Concurrencyänderung. Bildcachewartung bleibt PR 5.
Native Debug-/Release-Builds, Warnungsprüfung, gezielte neue und vollständige
bestehende Unit-/UI-Tests sowie Geräte-/Mehrfensterabnahme sind ohne Apple-
Toolchain hier offen. Der genaue Weg steht in PR_NOTES/TMC_QUALITAET_PR4.md;
tatsächlich ausgeführte Checks stehen in VALIDATION.md des Lieferpakets.

## TMC-QUALITAET – PR 3/7, Quellstand vom 27.10.2026

Die einmalige kurze Startüberblendung ist im Quellstand umgesetzt. Das Ende der
lokalen Shell-Einrichtung beginnt die 0,2-Sekunden-Opacityanimation ohne Haltezeit;
die tatsächliche Completion gibt Quickstart/Push frei. Reduce Motion entfernt
die Präsentation unmittelbar. Presenterwechsel/-verlust kann den Prozess nicht
blockieren; freigegebene Prozesse zeigen in weiteren Fenstern und nach erneuter
Aktivierung keinen Splash. AppRefresh bleibt unabhängig und unverändert.

Neue AppStartupPresentationTests und AppStartupPresentationWindowTests prüfen
zwölf Fälle mit gehaltenen synchronen Abschlussgrenzen. Die neue isolierte
AppStartupPresentationUITests prüft zwei echte Shellabläufe: früher präziser
Push bleibt bei gehaltenem Animationsabschluss ungeclaimt; der vorhandene
Bereit-Knopf umgeht die Grenze nicht. Nach Freigabe beansprucht Quickstart sein
echtes Sheet; vor dessen Ende bleiben Owner und Inbox erhalten. Erst danach
öffnet das exakte Filmziel. Umgekehrte Freigabereihenfolge, Storeidentität,
Tabwechsel und Aktivierung ergänzen diesen Ablauf. Bestehende Tests, darunter
QuickStart, Inbox, WindowRatingHandoffs, RatingHandoff und PushRefreshRecovery,
sowie alle PR-1/2-Quellen bleiben bytegleich.

Ohne Swift/Xcode bleiben Debug/Release, Compilerwarnungen, die neuen nativen
Unit-/UI-Tests, die vollständige bestehende Suite und Geräteabnahme offen.
Die Abnahme umfasst normalen Kaltstart, aktiviertes Reduce Motion, Umschaltung
während der Präsentation, zwei Fenster einschließlich Presenter schließen,
Hintergrund/Vordergrund und frühen Push mit/ohne ersten Quickstart. Kein
Timinggewinn synchroner Arbeit vor Rootmontage wird behauptet. Der genaue Weg
steht in PR_NOTES/TMC_QUALITAET_PR3.md; tatsächlich ausgeführte Prüfungen im
Lieferpaket VALIDATION.md. Alle bisherigen Serienabnahmen gelten weiter.

## TMC-QUALITAET – PR 2/7, Quellstand vom 27.10.2026

Die Timelinepräsentation ist im Quellstand um adaptive Informationsflächen,
begrenzte Postergrößen, einen statischen Reduce-Motion-Pfad und ein vollständiges
gemeinsames VoiceOver-Label ergänzt. Die vorhandene Filmnavigation einschließlich
Gruppe und activationID, Filter, Monatsordnung und Bewertungsberechnung bleiben
erhalten. PR 1 und die folgenden Abnahmen der Vorgängerserien gelten unverändert.

Neue isolierte Tests unter filmfreaksTests/Timeline/Quality ergänzen die
unveränderten TimelineSnapshotBuilderTests, TimelineViewModelTests und
TimelineContextTests einschließlich A → B → A und Navigationsidentität. Locale,
Schrift, Accessibility und Bildquellen werden lokal injiziert. Es gibt keine
Änderung an Gerätesprache, AppleLanguages, AppleLocale oder Systemeinstellungen.

Lokal offen bleiben ohne Swift/Xcode: Debug/Release, native Typprüfung und
Warnungen, die neuen Hosting-/Projektions-/Bewegungsprüfungen, die vollständige
bestehende Unit-/UI-Suite und die Geräteabnahme. Dabei kleines iPhone, breites
iPad, schmales Split View, größte Accessibility-Schrift, lange Titel/Orte,
fehlendes Poster, statische Bewegung, alle Bewertungssichtbarkeiten und VoiceOver
als einzelner Navigationslink prüfen. Undatierte Filme bleiben nach dem
unveränderten Snapshotvertrag außerhalb der Timeline; Datum unbekannt wird nur
an einer isolierten Karte geprüft. Der konkrete Weg steht in
PR_NOTES/TMC_QUALITAET_PR2.md. Tatsächlich ausgeführte Quell-, Installer-,
Rollback- und Paketprüfungen stehen getrennt in VALIDATION.md des ZIPs.

## TMC-QUALITAET – PR 1/7, Quellstand vom 27.10.2026

Adaptive Gruppenkennzahlen und Kriterienprofile, vollständige Mitgliederköpfe
und derselbe Rezensionenreader sind im Quellstand umgesetzt. DisplaySettings,
reduzierte Transparenz und erhöhter Kontrast sind gemeinsam angeschlossen.
Die verbindlichen Regeln stehen in Contracts/QUALITY_CONTRACT.md; die konkrete
Geräteabnahme in PR_NOTES/TMC_QUALITAET_PR1.md.

Neue MovieRatingAdaptiveLayoutTests und MovieRatingAccessibilityTests ergänzen
die unveränderten GroupSummary-/ReviewPresentation-/ScorePresentation- und
MemberSelection-Tests. Alle bestehenden Tests und Projektdateien bleiben
bytegleich. Ohne Swift/Xcode hier keine nativen Builds oder Testläufe:
Debug/Release, die neuen Hostingtests, die vollständige bestehende Suite,
kleines iPhone, iPad/Split View, größte Schrift und VoiceOver bleiben lokal
abzunehmen. Ausgeführte Quell-/Paket-/Installationsprüfungen: VALIDATION.md im ZIP.
Die folgende Abnahme der integrierten Vorgängerserien gilt weiterhin.

## PR 12/12 – Streamingfilter, Quellabschluss am 26.10.2026

Der produktive gemeinsame Filterdialog enthält Region, Anbieter und Angebotsarten
sowie die ausdrückliche Übernahme persönlicher Geräteanbieter. Anbieter und Arten
gelten jeweils ODER, Streaming/Genre/Laufzeit gemeinsam UND. Standardarten sind
Abo, kostenlos und mit Werbung; Leihen und Kaufen sind ausdrücklich zuschaltbar.
Leere aktivierte Auswahl ist ein Validierungsfall. Frische erfolgreiche Angebote
der exakten Region begründen Treffer; ein frischer erfolgreich leerer Bestand
begründet Nichttreffer. Stale/Legacy-negative/Fehler/fehlende TMDb-ID bleiben
ungeprüft. Land und Datenstand werden erklärt. Katalogdaten ersetzen keine
Filmangebote. Kein Gruppenabo und keine Verfügbarkeit für alle wird behauptet.

Der Anschluss verwendet den vorhandenen Cache und die begrenzte PR-11-Prüfung:
höchstens zwanzig unterschiedliche Filme je ausdrücklichem Start und höchstens
drei gleichzeitig laufende Planungsnetzrequests. Quellen-, Kontext-, Filter- und
Regionsgenerationen begrenzen späte Antworten. Roulette hält den konkreten Pool
fest und prüft explizite Ergebnisaktionen erneut. Kein automatischer Ersatzpool;
die veröffentlichte PR-09-Siegermenge bleibt von späteren lokalen Filtern getrennt.

Die zwölfteilige Umsetzung ist im gelieferten Quellstand abgeschlossen. Das ist
kein behaupteter nativer Abnahmeerfolg. Tatsächlich ausgeführte Prüfungen stehen
im Lieferpaket VALIDATION.md. Ohne Apple-Toolchain bleiben Debug/Release, Build
for Testing, gezielte und vollständige native Swift-/UI-Suite offen. Zusätzlich
offen: kleines iPhone, iPad/Split View, Accessibilityschrift, VoiceOver,
Hell/Dunkel, Reduce Motion und zwei aktualisierte Geräte mit privater/geteilter
Testgruppe. Die bisherigen Assertions und nativen Regressionen bleiben bestehen.

Verbindliche durchgehende Geräteabnahme:

1. Bestehenden Abend bearbeiten und verschieben. Eine bisherige Antwort wird
   Erneut antworten; neu antworten und trotz einer Absage bewusst festlegen.
   Teilnehmerzahlen müssen die tatsächlichen Antworten behalten.
2. Gemeinsame Terminoptionen beantworten und genau einen Termin festlegen.
   Genau ein Ergebnisabend entsteht; dessen Teilnahmeantworten beginnen offen.
   Offline/Neustart und verlorenen ACK ohne doppelten Abend prüfen.
3. Eine Presetkopie für eine Filmabstimmung verwenden, Favoriten und Gleichstand
   herstellen, ausdrücklich einen zulässigen Film wählen/auslosen und ihn
   demselben Abend zuordnen. Spätere persönliche Providerfilter eines anderen
   Mitglieds verändern weder veröffentlichte Optionen noch Siegerpool.
4. Genre, Laufzeit, Region, Anbieter und Arten kombinieren. Vorhandenen Cache
   ohne Netzabruf nutzen, ungeprüfte Filme getrennt sehen und ausdrücklich
   begrenzt prüfen. Landtrennung DE/AT, Abo gegenüber Leihen/Kaufen, frische
   positive/leere Ergebnisse, stale/Legacy-negative/Fehler/fehlende TMDb-ID,
   leere aktivierte Wahl und persönlich kopierte Anbieter ohne Settingsänderung
   prüfen. Nach Regions-/Kontextrundlauf keine alten Antworten übernehmen.
5. Mit dem tatsächlichen Filterpool drehen. Filter, Region oder Quelle ändern
   bzw. Frischegrenze überschreiten und die alte Ergebnisübernahme versuchen:
   erneute Prüfung ist erforderlich; null Treffer startet keinen Ersatzspin.
6. Begonnenen Abend ausdrücklich abschließen. Der Backlogtransfer behält die
   Movie-ID, Ratings und Metadaten. Vor der Bestätigung bleiben Sichtungsnil,
   Bewertung und Entwurf unverändert. Danach Film bewerten und den vorhandenen
   Speichern-&-weiter-Handoff mit Checkpoint und tatsächlichem Sheetende prüfen.

PR 12 verlangt keine neue CloudKit-Schemaaktion. Vor nativer Mehrgeräteabnahme
die vorhandenen PR-01–11-/Abschlussfelder und die zwei groupId-Queryable-Indizes
in Development prüfen; nur dort noch fehlende bereits dokumentierte Struktur
manuell ergänzen und nach Prüfung gezielt nach Production bereitstellen.
Production/TestFlight mit bestehenden Testgruppen gesondert prüfen. Keine
Schema-Bereitstellung, Rechteänderung, Appdatenlöschung oder Migration wurde hier
ausgeführt. Konkrete Feldtypen, Routing und Grenzen älterer Clients stehen in
PR_NOTES/TMC_PLANUNG_PR12.md und den drei Planungs-/Poll-/Filterverträgen.

## PR 11 – Testnachtrag 01, 26.10.2026

Nutzerbefund: App kompiliert und läuft; eine bestehende Assertion zu älteren
Cachewerten schlägt fehl. Der Anzeigetext enthält wieder keine aktuelle
Netzprüfung sowie den PR-11-Hinweis zur ausdrücklichen Nachprüfung.
Der bestehende Test und alle seine Fach-/Zeitstempelassertions bleiben exakt
erhalten. Ausschließlich ein produktiver Erklärungstext und Abschlussdokumente
ändern sich. Native Wiederholung bleibt hier ohne Swift/Xcode offen;
ausgeführte Paketprüfungen stehen im Nachtragspaket VALIDATION.md.

## PR 11/12 – fehlende Metadaten kontrolliert nachladen, 26.10.2026

Der explizite Planungsbatch ergänzt den lokalen PR-10-Filter. Pro Start werden
höchstens zwanzig unterschiedliche zulässige Film-IDs bearbeitet; weitere
Prüfungen brauchen eine bewusste Aktion. Kein Start durch Darstellung, Suche,
Filterwechsel oder Scrollen. Drei tatsächliche Planungsnetzrequests pro Prozess,
geteilte Endpunkte für mehrere Verbraucher und Abbruchrechte sind eigenständig
begrenzt. Schmale Facts verwenden keine Credits, Empfehlungen oder Collections.

Frische vollständige Details und schmale Fakten werden aus dem bestehenden
Cache wiederverwendet. Veraltete Daten werden bewusst revalidiert. Erfolgreich
leere Providerantworten sind von Fehlern und alten negativen Einträgen ohne
Herkunft getrennt. Teilerfolge bleiben verwendbar; Fehler sind keine erfolgreichen
leeren Ersatzantworten. Eine begrenzte ausdrückliche Wiederholung respektiert
retryAfter. Quellen-/Kontextwechsel entwerten alte Arbeit; Roulettepool und
Gewinner verwenden weiter die bestehenden Revisionsgrenzen.

Keine Änderung an Domain-Snapshots/-Journals, Movie.runtime, Appdaten, CloudKit-
Schema/-rechten, Projektdatei, Scheme, Sprachen, Signing oder Concurrency.
PR 12 bleibt der getrennte Anschluss für die sichtbare Streamingauswahl.
Die neuen isolierten Fach-/Cache-/Transport-/Sitzungstests und vorhandene
Detail-/QuickAdd-/Discoveryregressionen sind Teil der nativen Abnahme.
Hier fehlen Swift, Xcode und Simulator; daher werden keine nativen Builds,
Testläufe oder Performancegewinne behauptet. Die tatsächlich ausgeführten
Syntax-, Integritäts-, Installer- und Rollbackprüfungen stehen in VALIDATION.md
im Lieferpaket. Manueller Ablauf: PR_NOTES/TMC_PLANUNG_PR11.md.

## PR 10/12 – lokale Genre- und Laufzeitfilter, 26.10.2026

Gemeinsamer Filterunterbau und erste produktive Oberfläche für klassisches
Roulette, Backlog-/Presetpicker neuer Filmabstimmungen, gespeicherte Auswahlen
sowie Vorschlag/Bearbeiten. Exakte Genrezuordnung, ODER/UND, inklusive
Laufzeitgrenze und dreistufige Wahrheit sind im neuen Filtervertrag festgelegt.
Ungeprüfte bleiben separat und nur ausdrücklich einbezogen; gewählte verborgene
UUIDs werden erhalten und erklärt. Tatsächlich geänderte Roulettepools entwerten
alte Spins/Gewinner. Null Treffer erzeugt keinen ungefilterten Ersatzpool.

Eine neue Filmabstimmung übernimmt auch aus Presets ausschließlich ausdrücklich
gewählte Filme. Init/Quellenwechsel starten mit leerem gewähltem UUID-Satz;
die bisherige automatische Presetvorwahl und ihre eine betroffene Erwartung
werden entsprechend ersetzt. Quellen-/Kandidatenprüfungen bleiben streng.

Nur vorhandene Moviewerte und cache-only bekannte Detailkeys; keine neue TMDb-
Anfrage, Filmmigration oder Streamingfilter. Veröffentlichte Polloptionen,
Stimmen, Presets, Sichtungen, Bewertungen und Entwürfe bleiben durch Filtern
identisch. Abschluss-/Gesehen-Picker, bestehende Stores/Refresh-/Handoffbesitzer,
CloudKit-Schema/-rechte und Projektkonfiguration bleiben erhalten.

Gezielte isolierte Filter-/Cache-/Sitzungs-/Roulettetests ergänzen unveränderte
Regressionen. Tatsächlich ausgeführte statische und Installer-/Rollbackchecks
stehen im Paket VALIDATION.md. Swift/Xcode/Simulator fehlen: Debug/Release,
Build for Testing, native Suite sowie Geräte-/Accessibilityabnahme bleiben offen.
Es wird kein gemessener Performancegewinn behauptet. Kurzer manueller Weg:
PR_NOTES/TMC_PLANUNG_PR10.md. Keine neuen Development-/Production-Schritte.

## TMC-PLANUNG-PR 09 – Testnachtrag 01 vom 26.10.2026

- Der native Nutzerlauf bestätigt erfolgreiche Appkompilierung und laufende App, meldet aber drei getrennte Fehlergruppen. Ein exakt bereits gespeicherter früherer Wiederzulassungsauftrag darf nach einer neueren Zulassung ausschließlich den aktuell gelesenen vollständigen Pollstand bestätigen. Der Cloudadapter behandelt diese lesende Wiederholung jetzt idempotent; weder eine alte Baseline noch ein veränderter Auftrag erhält neue Schreibrechte.
- Die Filmübernahmeoberfläche beobachtet aktuelle Mitglieds-IDs unmittelbar. Eine tatsächliche Mitgliedschaftsänderung beendet unbestätigte Spins synchron, entwertet ihre Inputgeneration und verlangt erneute Prüfung. A → B → A erneuert keine Rechte. Reine Reihenfolge-/Namensänderungen erzeugen keine neue Entscheidungsgrundlage; festgehaltene Ergebnisse bleiben unverändert.
- Der Test für unbekannte Abschlussdaten scheiterte bereits beim Aufbau: Der gewöhnliche Testadapter verwendete den produktiven Writer, der Schema 999 zu Recht ablehnt. Ein ausdrücklich benannter Testeinstieg injiziert jetzt bereits vorhandene rohe Cloudfelder. Die eigentliche Übernahmesperre, fehlende Writes und der exakte Erhalt des unbekannten Felds werden weiterhin streng geprüft. Produktive Abschlussprüfung und Quarantäne bleiben unverändert.
- Zwei produktive Dateien und drei Testdateien geändert; gezielte Regressionen ergänzen die bisherigen Assertions. Keine Deaktivierung, abgeschwächten Erwartungen oder erhöhten Timeouts. Datenformate, CloudKit-Schema/-rechte, Projekt-/Buildkonfiguration und Appdaten bleiben unverändert. Ausgeführte Syntax-/Paket-/Installer-/Rollbackchecks stehen in VALIDATION.md des Nachtragspakets. Swift/Xcode/Simulator fehlen; native Testwiederholung bleibt offen.



## PR 09/12 – Film übernehmen und Gleichstände auslosen, 26.10.2026

Meilenstein C ist im Quellstand vollständig ergänzt: Kandidaten gemeinsam
abstimmen, eindeutige Führung bestätigen, Gleichstand ausdrücklich auswählen
oder mit dem vorhandenen Roulette auslosen und denselben Film dem bestehenden
Zielabend zuordnen. Ohne gültige Stimme entsteht kein angeblicher Sieger;
ein ausdrücklicher Losentscheid darf alle aktuell zulässigen Optionen verwenden.
Ohne zulässige Kandidaten bleibt die Übernahme gesperrt. Spinende schreibt nichts.

Die bestehende PR-06-Zustandsmaschine und der PR-01-Eventpatch tragen stabile
Film-/Methoden-/Auswertungs-/Zielbaselines über Neustart und verlorene ACKs.
Getrennte Poll-/Eventrecords bleiben getrennte Commits. Ein beanspruchtes Ergebnis
mit Zielkonflikt bleibt als Noch nicht dem Filmabend zugeordnet erhalten.
Frische ausdrückliche Wiederzulassung gilt ausschließlich demselben Ziel und
Film. Erhaltene Eventoperationsnachweise verhindern ein Zurücksetzen späterer
manueller Filmänderungen, auch nach weiterem Planungsauftrag.
Ein angenommener Cloudclaim verändert den lokalen Zielabend noch nicht.
Tatsächlicher Cloudread des angewandten Operationsnachweises, bestätigter
Snapshot und bestehendes haltbares Aktivitätsjournal grenzen Eventcommit und
finalen ACK ab. Eine erneute ausdrückliche Zulassung wird vorher als
pendingFilmApplication im bestehenden Receipt bestätigt und exakt wiederaufgenommen.

Teilnahmeantworten, gültige ausdrückliche Festlegung, Notiz, Sichtungsnil,
Movie-/Rating-/Draft-/Presetbestände sowie klassisches Roulette bleiben geschützt.
Neue isolierte FilmFinalization-Tests ergänzen die bestehenden FilmPoll-, Poll-,
Finalization-, Planning-/Completion- und Persistenzregressionen. Keine Tests
werden deaktiviert oder Timeouts zur Fehlerbehebung erhöht.

Hier ausgeführt werden die im Lieferpaket VALIDATION.md konkret aufgeführten
Quell-/Manifest-/Konfigurations- und Installer-/Rollbackchecks. Swift, Xcode,
Simulator und native Swift-Typprüfung sind nicht verfügbar: Debug-/Releasebuild,
Build for Testing, native Suite und Geräte-/Accessibilityabnahme bleiben offen.
Ein kurzer Weg steht in PR_NOTES/TMC_PLANUNG_PR09.md. PR 09 benötigt keine neuen
CloudKit-Felder, Typen, Indizes oder Rechte und ändert keine Projektkonfiguration.

## PR 08/12 – Filme gemeinsam abstimmen, 26.10.2026

Im Quellstand vollständig ergänzt: Filmoberfläche im gemeinsamen Planungshub,
Einstiege aus Zielabend und Roulette-Auswahl, aktueller eigener Zielabend,
Backlog-/Presetkandidaten mit Gründen für alte Referenzen, Suche, zwei bis zwanzig
UUID-getrennte Optionen, ausdrückliche Vorschau und stabile Veröffentlichung.
Kein stiller Termin und keine Änderung gespeicherter Auswahlen.

Mehrfachfavoriten, Keine Favoriten, vollständige Rücknahme, geantwortete/offene
Mitglieder, Gleichstand und eigene gespeicherte Auswahl verwenden PR 07.
Historie und ungültige Kandidaten bleiben lesbar. Eigene Gerätekonflikte erhalten
Eingaben und verlangen ausdrückliche Prüfung; Titel/Notiz/Abbruch sind getrennte
Erstelleraktionen. Zielabschluss/-cancel/-entfernen, unbekannte Daten und
fehlgeschlagene Abschlussreads sperren neue Stimmen. Keine Gewinneraktion in
PR 08; PR 09 bleibt ein eigener Anschluss.

Neue isolierte Tests unter MovieNights/FilmPollUI prüfen echte Snapshot-/Read-back-
Receipts, stabile Retry-Identität, Pending/ACK/Restart, Kandidatengrenzen, historische
Quellen, parallele Mitglieder/eigenes CAS, Ziel-/Profil-/Gruppenrennen sowie
Originalkontext nach tatsächlichem Hostende und Ratingcheckpoint. Der bisherige
date-only-Test prüft ausdrücklich .dates und zusätzlich die gemeinsame Liste.
Alle übrigen früheren Tests bleiben unverändert; keine Timeouts/Assertions
abgeschwächt. Bestehende Rouletteanimation und Preseteditor bleiben erhalten.

Ausgeführt: Syntaxparserprüfung der geänderten Swiftquellen und Tests,
Quell-/Konfigurations-/Manifestkontrollen und Installer-/Rollbackprüfungen im
Lieferpaket VALIDATION.md. Nicht ausgeführt: Swift-Typprüfung, Debug-/Releasebuild,
native Unit-/UI-Suite und Geräte-/Accessibilityabnahme, weil Swift, Xcode und
Simulator fehlen. Der kurze manuelle Weg und konkrete bestehende CloudKit-
Voraussetzungen stehen in PR_NOTES/TMC_PLANUNG_PR08.md. PR 08 hat kein Schema,
keine Rechte, Projektdatei, Signing-, Deployment- oder Concurrencyeinstellung geändert.

## PR-07-Testnachtrag 01 – Presetfixture, 26.10.2026

Der gemeldete native Fehler betrifft die erwartete leere gespeicherte
Presetmenge in publishedPresetSnapshotSurvivesRenameDeletionAndEventInformationChanges.
Nach Veröffentlichung hatte der Test das Preset nur im Arbeitsspeicher geändert
und gelöscht. Ein bestätigter späterer Write liest zu Recht den weiterhin
gespeicherten Originalbestand. Die Fixture verwendet jetzt die vorhandenen
produktiven Preset-Speicher-/Lösch-APIs, wartet deren Persistenz ab und verlangt
den tatsächlichen strikten Datei-/Neustartstand. Alle bisherigen Assertions zur
unveränderten veröffentlichten Quelle und zu den Originaloptionen bleiben erhalten.

Nur eine Testdatei und PROJECT_CONTEXT.md, ARCHITECTURE_NOTES.md sowie dieses
Dokument ändern sich. Produktionsquellen, übrige Tests und Konfiguration bleiben
bytegleich zum ausgelieferten PR 07. Keine abgeschwächten Assertions, erhöhten
Timeouts, deaktivierten Tests oder neuen CloudKit-Schritte.

Hier ausgeführte Quell-/Paket-/Installer-/Rollbackchecks stehen in VALIDATION.md
des Nachtragspakets. Swift/Xcode/Simulator fehlen. Auf dem Mac zuerst den genannten
Test wiederholen, danach MovieNightFilmPollTargetTests und die übrigen FilmPolls-,
Poll-, PollFinalization-, Planning-/Completion-/Persistence-Regressionen sowie
die bisherige Suite ausführen. Keine Appdaten löschen oder neu importieren.

## PR 07/12 – Filmabstimmungen als zweite Pollvariante

Im Quellstand implementiert: bestehender Zielabend derselben Gruppe,
vorschlagendes aktuelles Mitglied als Ersteller, zwei bis zwanzig stabile
Movie-UUID-Kandidaten aus aktuellem zulässigem Backlog bzw. kopierter Presetquelle,
getrennte Film-Ballots, ausdrücklich leerer Favoritensatz und replaygeschützte
Rücknahme. Reine Auswertung zeigt aktuelle Mitgliedschaft, historische Stimmen,
eigene Favoriten, Gleichstände und aktuell nicht wählbare Kandidaten.

Dieselben bestätigten Datei-/Receipt-/Journal-/Cloud-/ACK-/Recoverygrenzen tragen
beide Typen. Event-Cancel/Completion und ursprüngliche Aktivierungs-/Account-/
Routinggrenzen werden berücksichtigt. Keine neue Oberfläche oder Filmübernahme,
keine Änderung an Movie-/Rating-/Draft-/Presetdaten, fünf Tabs und dauerhafte
Domainbesitzer bleiben erhalten. Alte Termin-/Ergebnis-/Revisions-/Abschlusstests
bleiben erhalten; neue isolierte Filmtests ergänzen die Abnahme.

Tatsächlich ausgeführte Quellen-, Paket- und Installer-/Rollbackprüfungen stehen
in VALIDATION.md des Lieferpakets. Swift, Xcode, xcrun und Simulator fehlen;
Debug/Release, Build for Testing, native Film-/Poll-/PollFinalization-/Planning-/
Completiontests und vollständige bisherige Unit-/UI-Suite bleiben auf dem Mac offen.

Kurzer lokaler Weg: Paket installieren, App und Testtarget bauen, neue Filmtests
und die genannten Regressionen ausführen. Kalender/Roulette/Terminabstimmung samt
Terminübernahme unverändert prüfen. PR 07 hat keinen sichtbaren Filmeinstieg;
Filmfälle werden in isolierten Testfixtures oder einem expliziten lokalen
Testhost geprüft: Mehrfachfavoriten, Keine Favoriten, Rücknahme/Neustart,
zwei Mitglieder und zwei eigene Geräte, Presetänderung/-löschung, entfernte/
fremde/gesehene Kandidaten, Mitgliedswechsel und Cancel/Completion während
angehaltener Operation. Movie-/Rating-/Draft-/Presetdateien müssen unverändert
bleiben. Accessibility der späteren Filmoberfläche folgt mit PR 08.

Keine zusätzlichen CloudKit-Felder, Recordtypen, Queryindizes oder Rechte.
Vorhandene PR-04-Typen und groupId-Queryable-Indizes in der tatsächlich verwendeten
Development-/Production-Umgebung kontrollieren; gleiche Gruppenroute/Parents.
Alle aktiv planenden Geräte aktualisieren. Snapshot 5 und opaque kind=film-Payloads
brauchen keine Lesemigration; Quellrollback ist keine Appdatenrückmigration.
Details und klare PR-08/09-Anschlüsse: MOVIE_NIGHT_POLL_CONTRACT.md.

## PR-06-Testnachtrag 01 – Kompatibilitätstest, 26.10.2026

Appbuild und Appfunktion sind laut Nutzer erfolgreich. Die drei Fehler im alten
Poll-Snapshot-Kompatibilitätstest stammen aus dessen überholter Erwartung, dass
Version 5 unbekannt sei. Zukunftsfixture jetzt Version 6, beide konkreten
unsupportedVersion-Erwartungen und bytegleicher Erhalt bleiben erhalten; der
Erhalt wird zusätzlich direkt nach dem Read geprüft. Version-1–3-Fixtures lassen
das neue Recoveryfeld tatsächlich weg und verlangen eine leere Lesedarstellung
ohne Dateischreibzugriff. Produktionsquellen und übrige Tests bleiben unverändert.

Hier ausgeführte Quell-/Paket-/Installer-/Rollbackprüfungen: VALIDATION.md im
Nachtragspaket. Swift/Xcode/Simulator fehlen. Auf dem Mac den gemeldeten Test
actualVersionOneThroughThreeDecodeWithoutPollMigrationWrites erneut ausführen,
danach Poll-/PollFinalization-/Persistence-Tests und die bisherige Suite prüfen.
Keine CloudKit-Aktion oder Appdatenbereinigung erforderlich.

## PR 06/12 – Ergebnisübernahme und Meilenstein B

Implementiert: ausdrückliche Terminwahl, aktueller Erstellerzugang, stabiler
durabler Übernahmeplan, bedingter Cloudclaim, idempotenter einzelner Ergebnisabend,
festgehaltene Auswertung und geschützter Ergebnislink. Alle Responses beginnen
offen; die explizite Festlegung bleibt unabhängig von Absagen erhalten.

Neue isolierte Tests unter MovieNights/PollFinalization sowie Poll-/Shelltests
prüfen Plan, lokale Datei-/Read-backgrenzen und jede Phase, konkurrierende Claims,
verlorene ACKs, fehlende/fremde/geänderte/abgeschlossene Ziele, late Ballots,
Journalrestart/alte Tokens, unbekannte Versionen und Kontext-/Ratinghandoffs.
Vorhandene Regressionen bleiben erhalten; nur drei ausdrücklich geschriebene
Snapshotversionserwartungen werden von 4 auf 5 aktualisiert.

Hier ausgeführt werden Quell-/Paket-/Konfigurationsprüfungen und echte
Installer-/Rollbackversuche auf Wegwerfkopien (VALIDATION.md im ZIP). Swift,
Xcode, xcrun und Simulator fehlen; Debug/Release, Build for Testing, native
Unit-/UI-Suite und Geräte-/Accessibilityabnahme sind noch offen.

Kurzer manueller Weg: aktualisierte Testgeräte, Umfrage mit Gleichstand und
offenen Antworten; nicht führenden Termin ausdrücklich übernehmen; ein Abend,
reservierte ID, offene Antworten und feste Planung trotz Absage prüfen. Zwei
Geräte wählen unterschiedlich, Doppeltap/Offline/Neustart/ACKverlust und späte
Stimmen prüfen. Fremde, gelöschte, bearbeitete und abgeschlossene Ziel-ID darf
nicht überschrieben/wiederangelegt werden. Profil-/Gruppenumlauf und offenen
Ratingeditor beim Ergebnislink prüfen. iPhone/Split View, größte Schrift,
VoiceOver/Hell/Dunkel/Reduce Motion prüfen. Vollständige Fallliste und konservative
Pausengrenze nach Zustellungsmarke: MOVIE_NIGHT_POLL_CONTRACT.md.

Keine zusätzlichen CloudKit-Typen/Felder/Indizes oder Berechtigungsänderungen.
Bestehende PR-04-Pollstruktur und PR-01–03-Eventfelder in verwendeter Development-
und Production-Umgebung kontrollieren. Snapshot 5 verlangt aktuelle Geräte;
Quellrollback beinhaltet keine Rückmigration gespeicherter Appdaten.

## PR-05-Nachtrag 02 – Schemafehler und Testmakro, 26.10.2026

Der neue Quellstand korrigiert die allSatisfy-Keypath-Auswertung vor dem
Testing-Makro im Vergleichstest und bündelt doppelte Cloudfehler lesbar.
Neue isolierte Tests prüfen konkrete Schemaerkennung ohne pauschales Umdeuten
von Unknown Item, sichere Oberflächentexte, unabhängige Datenprobleme,
weiterhin dauerhafte Pendingantworten und den beobachteten Home-Lesestatus.
Ein einzelner erfolgreicher Write darf den fehlgeschlagenen Read nicht räumen.
Die vorhandenen echten Persistenz-/Backfill-/Tokenregressionen bleiben erhalten.

Lokale Abnahme: Build for Testing, Poll- und ClubHome-Tests sowie gesamte
bisherige Suite. In der für den Gerätebuild verwendeten CloudKit-Umgebung beide
PR-04-Typen und groupId-Queryable-Indizes prüfen/einrichten; anschließend Erneut
laden. Danach eigene Teilantwort auf zwei Geräten prüfen, App neu starten und
Home ohne Fehlbanner kontrollieren. Bei absichtlich fehlendem Schema bleibt
ein konkreter Hinweis sichtbar; lokal angenommene Daten bleiben erhalten.
Swift/Xcode/Simulator und ein Live-CloudKit-Zugriff stehen hier nicht bereit;
native Builds, Geräteabnahme und Schemaeinrichtung sind noch offen.

## PR 05/12 – Termine beantworten und vergleichen, 25.10.2026

Im Quellstand umgesetzt: dritter Bereich Abstimmungen im bestehenden Planungshub,
explizite Club-/Shellroute, Erstellung, eigene Teilantworten/Rücknahme, Vergleich,
Informationsbearbeitung und ausdrücklicher Abbruch durch den Ersteller. PR 06
und die Ergebnisübernahme bleiben offen. Es gibt dafür keine Ersatz-/Platzhalter-
aktion. Die fünf Tabs und bestehenden Domain-/Refresh-/Ratingbesitzer bleiben.

Neue isolierte Tests prüfen Formulargrenzen und Sommerzeit, mehrere Optionen,
Teilantworten/No-op/Rücknahme, aktuelle/entfernte Mitglieder, Gleichstände,
Ersteller-/eigene Rechte, echte lokale Annahme/Read-back/Retry/Neustart,
Pending-/Fehlerdarstellung, konkurrierende eigene Baselines, Doppeltaps,
Aktivierungsrundläufe, Abbruch/opaque Daten und Schließschutz einschließlich
zweier Fenster. Bestehende Tests bleiben erhalten; nur die ausdrücklich
ersetzte Zweibereichserwartung wird auf Kalender/Roulette/Abstimmungen erweitert.

Hier ausgeführt: statische Quellen-/Integritäts-/Konfigurationskontrollen und
ausführbare Installer-/Rollbackprüfungen einschließlich Originalbyte-Rundlauf
auf einer Wegwerfkopie. Einzelheiten und konkrete Ergebnisse: VALIDATION.md im
Lieferpaket. Swift, Xcode und Simulator fehlen; kein nativer Build, Swift-Testlauf
oder gemessener Layout-/Performanceerfolg wird behauptet.

Manueller kurzer Abnahmeweg:

1. Debug und Release mit bestehendem Scheme bauen; neue Poll-/Shelltests sowie
   bisherige Unit-/UI-Suite ausführen. Eine Testgruppe und eigenes Profil wählen.
2. Club → Abstimmungen öffnen. Zwei bis zwölf ausdrückliche zukünftige Termine
   ohne Eingabe einer Zeitzone anlegen. Duplikat, Ablauf vor Speichern, fehlende
   Frühlingsstunde und beide Vorkommen der Herbststunde prüfen. Die Prüfung
   ungültiger Zonen erfolgt mit isolierten Daten. Bei bestehender Abstimmung
   die ursprüngliche Zone und auf Reisen den örtlichen Tag vergleichen.
   Verwerfen und Weiterbearbeiten beim Bereichs-, Tab- und Profilwechsel testen.
   Die Erstellung allein erzeugt keinen Filmabend im Kalender oder im Club.
3. Auf zwei Geräten mit verschiedenen aktuellen Mitgliedern unabhängig einzelne
   Optionen beantworten und ausdrücklich speichern. Offen lassen/zurücknehmen;
   neu öffnen und neu starten. Zahlen, aktuelle Namen und Gleichstand vergleichen.
4. Dasselbe Mitglied auf zwei Geräten bearbeiten: fremder Stand darf Eingaben
   nicht ersetzen/vereinigen. Aktuellen Stand prüfen und erneut speichern. Offline-
   Annahme, Serverfehler, Pendinganzeige, Neustart und anschließenden ACK prüfen.
5. Als Ersteller Titel/Notiz bearbeiten, feste Optionen prüfen und Abbruch zuerst
   verwerfen, dann bestätigen. Als anderes Mitglied keine fremden Antworten oder
   Erstellertexte ändern können. Neue/entfernte Mitglieder und unbekannte Payloads
   prüfen; gespeicherte Nachbarn und Abschlussdaten bleiben erhalten.
6. Kleines iPhone, iPad/Split View, größte Schrift, VoiceOver, Hell/Dunkel,
   Reduce Motion und RTL prüfen. Auf schmaler Breite vollständige Karten statt
   einer horizontalen Pflichttabelle. Kalender-, Roulette-, Abschluss- und
   Bewertungsrouten sowie alle fünf Tabs anschließend kurz prüfen.

PR 05 führt keine CloudKit-Schemaänderung aus. Die PR-04-Typen MovieNightPoll und
MovieNightPollBallot mit je groupId Queryable sowie deren Felder müssen manuell
in Development und nach Abnahme in Production vorliegen. Konkrete Schritte und
Altclientgrenzen: Contracts/MOVIE_NIGHT_POLL_CONTRACT.md.

## PR 04 – Testnachtrag 03 vom 25.10.2026

App- und Testbuild funktionieren laut Nutzer. Vier Laufzeitassertions erwarteten
noch alte Snapshotversionen oder zwingend einen leeren Pollgruppenbucket. Die
zwei betroffenen Testdateien verlangen jetzt explizit geschriebene Version 4
bei weiterhin echten Legacy-Eingaben und unveränderter Nutzdatenparität. Der
Korruptionsfallback wird zusätzlich vom fehlschlagenden strikten Read und
bytegleichem Dateierhalt abgegrenzt. Der Poll-Löschtest verlangt Leere nach
bestätigtem Neustartread plus exaktem Tombstone und gruppen-/operationsgebundenem
sourceRemoved-Beleg; alte Create-/Ballot-Konflikte bleiben geprüft.

Keine Produktionsdatei, Speicherversion, Fachregel, CloudKit-Einstellung oder
Projektkonfiguration wird in diesem Nachtrag geändert. Keine Testdeaktivierung,
Toleranz oder Timeouterhöhung. Ausgeführte Quell-/Paket-/Installer-/Rollbackchecks
stehen im Fixpaket. Ohne Swift/Xcode bleiben die native Wiederholung der vier
betroffenen Testmethoden und der gesamte Testlauf auf dem Mac offen.

## PR 04 – Testbuild-Nachtrag 02 vom 25.10.2026

Der native Testbuild meldete nach dem ersten Makrofix eine doppelte lokale
content-Deklaration im Journal-Rücknahmetest. Die erste Deklaration und ihr
Optionszugriff verwenden jetzt den eindeutigen Namen pollContent. Alle
Testmethoden, Assertions, Fehlererwartungen, Timeouts und die vorherigen
try-Korrekturen bleiben erhalten. Nur dieses Testfile und Dokumentation ändern
sich gegenüber dem erneut beigefügten Projekt. Appquellen, übrige Tests und
Projekt-/Sprach-/Concurrencyeinstellungen bleiben bytegleich.

Ausgeführt sind statische Quell-/Deklarationskontrollen und Paket-/Installer-/
Rollbackprüfungen gegen diese aktuelle Basis. Details im Fixpaket. Ohne
Swift/Xcode bleiben nativer Testbuild sowie gezielte und gesamte Suite offen.

## PR 04 – Testbuild-Nachtrag vom 25.10.2026

Der Appbuild funktioniert laut Nutzer. Der Testbuild meldet einen fehlenden try
in der generierten require-Expansion des Backfilltests. Alle 15 gleichartigen
werfenden Aufrufe in neun neuen Polltestdateien werden jetzt ausdrücklich vor
dem Makro ausgewertet. Die 74 Testmethoden, sämtliche Assertions, Fehlererwartungen
und Timeouts bleiben erhalten. Vorherige Tests außerhalb dieser neun Dateien,
Appquellen, Datenformate, CloudKit und Projekt-/Sprach-/Concurrencyeinstellungen
bleiben bytegleich; kein zusätzlicher Schema- oder Rechtewechsel.

Ausgeführt: lexikalische Quellkontrolle, Makrostellenprüfung, Datei-/Assertion-
Zählvergleich und Installer-/Rollbackprüfungen gegen die integrierte PR-04-Basis.
Details im Nachtragspaket. Swift/Xcode fehlen; nativer Testbuild, gezielte Polltests
und gesamter Testlauf sind weiterhin auf dem Mac zu bestätigen.

## PR 04/12 – Terminabstimmungen speichern und synchronisieren, 25.10.2026

PR 04 ist im Quellstand implementiert; es ergänzt keine Oberfläche und keinen
Ergebnisabend. PR 5 und spätere PRs bleiben offen. Der vorherige Meilenstein A
und die Vorgängerserie bleiben erhalten. Maßgeblich ist der neue Pollvertrag.

| Abnahmegegenstand | Implementierter Nachweis / neue isolierte Tests |
|---|---|
| Fachregeln und Versionen | Date-Poll-/Ballotumschläge, UTC-Minuten/Zeitzone, Bounds, immutable Optionen, Status/opaque Daten, Regel-/Codec-/Auswertungstests |
| Eigene Antworten und Rennen | Ganze Antwortmengen, Baselines, revisionierte leere Rücknahme; parallele Mitglieder, Multi-Device-CAS, alte Uploads/ACKs, Gruppen-/UUID-Kollisionen |
| Lokale Annahme | Snapshot 4, Read/Write/Read-back, Receipt-/Journal-/ACK-Fehler, Offline/Neustart, alte Snapshots, Rücknahme/Cancel/Tombstones |
| Cloudtransport | Zwei neue Typen, Root-Parent/bestehende Route, CAS, Präfixretry, ungültige Optionen/Versionen, Quarantäne lesbarer Nachbarn |
| Upgrade/Domainread | Backfill trotz fortgeschrittenem Token, Marker/Token erst nach Commit; fehlende Capability/Teilread, Legacy-Full, Cancel/Delete, Account-/A → B → A-Grenzen |
| Bestehende Daten | Bekannte/opaque completionPayloads, Recoverymarker, unbekannte Sichtung, Filme, Ratings und Drafts unabhängig; alte Testdateien unverändert |

Hier tatsächlich ausgeführt: lexikalische Quellkontrolle, Schutzprüfung aller
Projekt-/Scheme-/Entitlementdateien, Originaltestvergleich und Paket-/Manifestcheck;
15 Installer-/Rollbackfälle sowie vollständiger Bytevergleich einer Installation
und ihres Rollbacks auf dem hochgeladenen Ausgangsprojekt. Details: VALIDATION.md
im Paket. Swift, Xcode und Simulator fehlen; keine native Grammatik-/Typprüfung,
kein Build und kein Swift-Testlauf wird behauptet.

Lokal offen: Debug/Release mit unverändertem Scheme bauen, MovieNights/Polls und
gesamte bisherige Unit-/UI-Suite ausführen. Zwei Mitglieder, zwei Geräte desselben
Profils, Rücknahme, Offline/Neustart, Abbruch/Uploadrennen und Upgradebackfill mit
altem movieNights-Token in isolierten Development-Testgruppen prüfen. Die zwei
CloudKit-Typen und groupId-Queryable-Indizes manuell erst in Development, nach
Abnahme in Production bereitstellen. Feldliste und manueller Weg stehen in
Contracts/MOVIE_NIGHT_POLL_CONTRACT.md. Kein Schema und keine Rechte wurden hier
geändert. Neue Bedienungs-/Accessibilityabnahme folgt mit PR 5.

## PR 03/12 – Bewusst festlegen, 24.10.2026

Meilenstein A ist im gelieferten Quellstand vollständig implementiert. Native
Abnahme bleibt getrennt offen. TMC-CLUB-ALLTAG bleibt integriert; PR 04–12 dieser
Planungsserie werden nicht vorweggenommen.

Kurzer manueller Abnahmeweg mit isolierter Testgruppe:

1. Vier gültige Zusagen, eine Absage und nach Bedarf offene Mitglieder anlegen.
   Als Vorschlagender Termin festlegen öffnen. Zahlen und Hinweis prüfen,
   zuerst abbrechen, danach festlegen. Niemand erhält eine neue Antwort.
2. Home, Kalender und Detail zeigen Festgelegt. Eigene Antwort danach auf Nein
   ändern: Zahlen ändern sich, Festgelegt bleibt. Mitglied hinzufügen/entfernen;
   Status bleibt ausdrücklich festgelegt.
3. Aufheben bei Absage/offener Antwort ergibt Vorschlag. Bei ausschließlich
   gültigen Zusagen bleibt automatisch Geplant. Dialogerklärung prüfen.
4. Erneut festlegen; Film/Notiz bearbeiten erhält den Fakt. Verschieben und
   zurückverschieben: Vorschlag, erneut antworten, kein Wiederbeleben. Absagen
   und Wiederöffnen stellt die Festlegung ebenfalls nicht wieder her.
5. Offline nach bereits bestätigter Zulassung festlegen, App neustarten und
   Sync ausstehend/Retry prüfen. Zwei Geräte mit konkurrierendem Lösen/Festlegen
   und parallelem Abschluss: Konflikt statt Überschreiben, alter ACK entfernt
   keinen neuen Auftrag. Abschluss bleibt endgültig und separat.
6. Beide Detailhosts, schmale iPhones, iPad/Split View, Accessibility-Schrift,
   VoiceOver, Hell/Dunkel und Reduce Motion prüfen. Fokusfenster, fünf Tabs und
   anschließender Abschluss-/Rating-Handoff bleiben erhalten.

In Development und gezielt Production ausschließlich das neue optionale Stringfeld
MovieNightEvent.schedulingPayload ohne Index/Recordtyp/Rechtewechsel ergänzen.
Vorgängerfelder müssen bestehen. Alle aktiv planenden Geräte aktualisieren;
Einzelschritte und Altclientgrenzen stehen im Planungsvertrag. Kein Schema wurde
automatisch verändert.

Neue Scheduling-Fach-/Persistenz-/Journal-/Cloudfake-/Kontext-/Abschluss-/Form-/
Projektions-/Layouttests ergänzen den Bestand. Ausgeführte Quell-, Grammatik-,
Integritäts- und Installerchecks stehen in VALIDATION.md im Paket. Hier fehlen
Swift/Xcode/Simulator. Debug/Release, gezielte neue und vorhandene Planning-/Editing-/
Completion-/Home-/Kalenderregressionen, danach gesamte native Unit-/UI-Suite und
Geräteabnahme bleiben offen. Kein grüner nativer Lauf oder Messgewinn wird behauptet.

## PR-02-Testnachtrag 02 – 24.10.2026

Der Nutzer bestätigt Appbuild/Betrieb und nun ausgeführte Testassertions. Die
gemeldeten Fehler betreffen eine falsche Journalfeldannahme und eine implizite
Date.now-Testzeit. Der Nachtrag liest den vollständigen verschachtelten
Planungsbeleg mit strikter Identität und erhält die bisherige vollständige
Antwortgleichheit mit deterministischer Fixture. Zusätzliche isolierte Tests
prüfen alte ACKs/Neustart/Retry und schwierig darstellbare Sekundenbruchteile
gegen deren erstmals bestätigten Diskstand. Keine App-/Format-/Schemaänderung,
kein deaktivierter Test und keine erhöhten Timeouts.

Native Nachprüfung: MovieNightEditActivityTests, MovieNightEditActivityJournalTests,
MovieNightPlanningPersistenceTests und MovieNightPlanningResponsePrecisionTests;
danach bestehende Editing-/Planning-/Completiontests und Gesamtsuite. Swift/Xcode
fehlen hier; tatsächlich ausgeführte Checks stehen im Nachtragspaket. Kein neuer
CloudKit-Schritt und kein hier behaupteter nativer Testerfolg.

## PR-02-Testbuild-Nachtrag – 24.10.2026

Laut Nutzer kompiliert und läuft die App. Der Testbuild meldet einen SIL-
Function-type-mismatch an der Aktivitätsfilterung. Im Nachtrag sind genau drei
PR-02-Testdateien auf konkrete nichtwerfende Aktivitäts-/Journalsuchen umgestellt;
ein kleiner Testhelfer kommt hinzu. Die bisherigen fachlichen Erwartungen und
31 PR-02-Testmethoden bleiben erhalten; keine bisherigen Tests werden deaktiviert,
keine Timeouts erhöht. Appquellen/CloudKit/Projektkonfiguration bleiben bytegleich.

Lokal zu prüfen: zuerst Testbuild, danach MovieNightEditActivityTests,
MovieNightEditFormTests und MovieNightEditFailureTests; anschließend die übrigen
Editing-/Planning-/Completiontests und die bestehende Gesamtsuite. Hier sind nur
die im Nachtragspaket protokollierten statischen/Paket-/Installerchecks möglich;
Swift/Xcode/Simulator fehlen. Kein neuer CloudKit-Schritt.

## Abschluss TMC-PLANUNG-PR 02/12

Stand: 23.10.2026. Im Quellstand umgesetzt: vollständiger flüchtiger Editor im
bestehenden eingebetteten und Sheet-Detailhost, gezielte Patches über PR 01,
lokale Backlogsuche, explizites Entfernen, Änderungsumfang, geschützte Originalrechte,
Konfliktprüfung, gleicher Command bei IO-Retry und lesbare Änderungsaktivitäten.
Keine Festlegung oder Umfragen aus PR 03–12.

| Abnahme | Neue gezielte Tests unter MovieNights/Editing |
|---|---|
| Vollständiges Vorbefüllen, optionale Felder/no-op | DraftTests, FormTests |
| Verschieben mit erneuter Antwort, Informationsedit ohne Verlust | FormTests, PresentationTests; bestehende PR-01-Projektionstests bleiben erhalten |
| Alter Film weg/gesehen, unzulässiger neuer Ersatz, Legacygruppe | MovieSourceTests |
| Fremdes Fenster, letzter Commit, Event entfernen/wieder einsetzen | ConflictTests |
| Laufender/angenommener Abschluss, beschädigtes Journal, Quarantäne | ConflictTests, ContextTests |
| Write-/Read-back-Fehler, stabile ID, Doppeltap, pending Sync/Neustart | FailureTests, ActivityTests |
| Voller Originalkontext, Profil/Mitglied/Account/Routing | ContextTests |
| Nil-Daten, Dateibytes, echte Entwürfe und vorhandene Outboxes | DataSafetyTests |
| Schmale Breiten, Split View, große Schrift, natürliche Höhen | LayoutTests; UI-Tests in MovieNightEditUITests |
| Beide echten Hosts mit Verwerfen und erhaltenem Abschluss/Rating-Handoff | MovieNightEditUITests; frühere Completion-/Rating-UI-Tests bleiben bytegleich |

Hier fehlen Swift, Xcode und Simulator. Es wurde kein nativer Build, Testlauf,
VoiceOverlauf oder Performancegewinn behauptet. Die ausgeführten Quellintegritäts-,
Datei-/Paket- und Installerprüfungen stehen in VALIDATION.md des Lieferpakets.
Bestehende Testdateien, Timeouts und alle Projekt-/Scheme-/Signing-/Deployment-/
Entitlement-/Sprach-/Concurrencyeinstellungen bleiben bytegleich.

Manueller kurzer Abnahmeweg:

1. Als tatsächliches vorschlagendes Mitglied einen Abend aus Home öffnen,
   Filmabend bearbeiten wählen: vollständige Angaben, Speichern zunächst aus.
   Notiz ändern/Film entfernen, Abbrechen → Weiter bearbeiten → Eingaben verwerfen.
2. Erneut bearbeiten, nur Film/Notiz sichern: bestehende Antworten bleiben. Dann
   Datum/Uhrzeit verschieben: alter/neuer Start, alle erneut offen, auch eigener
   Altwert in Details/Home/Kalender ausdrücklich Erneut antworten. Keine Zusage
   für den Bearbeitenden und kein Sichtungsdatum/Filmtransfer.
3. Über Kalender als Sheet denselben Ablauf prüfen. Begonnenen Abend korrigieren;
   anschließend ausdrücklich abschließen und Film bewerten: genau ein vorhandener
   Ratinghost nach tatsächlichem Sheetende. Abgesagt/abgeschlossen/Quarantäne sperrt.
4. Zwei Fenster/Geräte: anderer Edit oder Abschluss während Eingabe. Eingaben
   bleiben; aktueller Storestand muss ausdrücklich geprüft werden. Schreibfehler
   behalten dieselbe ID für Speicherung prüfen, pending Sync bleibt getrennt.
5. Profil-/Gruppenrundlauf, entfernten/verschobenen Ersatzfilm, Neustart und
   ausstehenden Versand prüfen. Keine automatische Gruppe/Profilauswahl.
6. Unverändertes Scheme Debug/Release bauen, neue Editing- und bestehende Planning- /
   Completion-/Rating-Tests, danach komplette Unit-/UI-Suite ausführen. Schmales
   iPhone, iPad/Split View, Accessibility XXXL, VoiceOver, Hell/Dunkel und Reduce
   Motion nativ prüfen; diese Schritte sind hier offen.

CloudKit: zusätzlich zu den vorhandenen Voraussetzungen genau ein optionaler
String MovieNightActivity.editPayload, kein Index. Zuerst Development ergänzen und
mit isolierten privaten/geteilten Gruppen prüfen, danach gezielt Production und
passenden Build prüfen. Die Einzelschritte und Grenzen älterer Clients stehen im
Planungsvertrag. Keine Schema-/Rechteänderung wurde ausgeführt.

## Abschluss TMC-PLANUNG-PR 01/12

Stand: 23.10.2026. Der aktuelle Quellstand enthält die neue Revisions-/Antwortbasis,
bestätigte typisierte Storewrites, Wiederaufnahme auf vorhandener Persistenz/Queue
und die lesenden Anschlüsse von Home, Kalender und Details. Kein Bearbeitungsdialog,
keine manuelle Festlegung und keine Abstimmungsmodelle aus späteren PRs.

- Fachliche Abnahme: Legacy ohne Write, neue explizite Bindungen, Zu-/Absagen nach
  Verschieben/Rückverschieben offen, Film/Notiz ohne Entwertung, No-op ohne Write,
  alte Changed-Keys-Antworten, gleiche wirksame Zahlen und automatische Einstimmigkeit.
- Persistenz-/Syncabnahme: strikter Write/Read-back, originale Annahmebelege,
  ältere Snapshots, IO-/Journalfehler, Neustart/Reparatur, geordnete schnelle Patches,
  Präfixretry, alte Event-/Antwort-ACKs und bedingte Cloudbaselinekonflikte.
- Rechtegrenzen: ursprüngliche volle Aktivierung und Mitgliedschaft, A → B → A,
  Profil-/Account-/Routingwechsel, Quellenrundlauf, keine mutierende Rückfallrolle,
  gleichzeitig laufender/angenommener Abschluss und unlesbare Abschlussabsicht.
- Datenerhalt: bestehende Abschlussstrings und fremde Cloudfelder, nil-Sichtungsdaten,
  vollständige Movie-/Rating-/Draftdateien und ihre bisherigen Queues bleiben erhalten.

Für diese Grenzen sind neue isolierte native Tests unter MovieNights/Planning
ergänzt. Bestehende Tests bleiben bytegleich. Hier ausgeführt: Swift-Grammatikvergleich
mit dem Originalstand, Quell-/Konfigurationsintegrität und Paket-/Installerprüfungen
wie im gelieferten VALIDATION.md ausgewiesen. Swift, Xcode und Simulator fehlen;
es wird kein nativer Build oder Testlauf behauptet.

Nachtrag zur lokalen Rückmeldung: App- und Testbuild sind laut Nutzer jetzt erfolgreich;
der Testlauf meldete in `confirmedChangesSurviveOldSnapshotsOmissionsRestartAndIdempotentRetry`
eine verlorene Legacy-Antwort. Der Snapshotschutz ist um die fehlende Antwortgeschichte
des geschützten Events ergänzt; die bestehende Assertion und ihre Testdatei bleiben
unverändert. Fünf zusätzliche isolierte Testmethoden mit acht Fällen prüfen beide
Entscheidungen, fehlende/leere Gruppen, ACKs, Neustart/Retry, gebundene/opaque Antworten,
vollständigen Abschluss, Gruppen-/Eventgrenzen, aktuelle Snapshots und Write-/Read-back-
Fehler. Statische und Paketprüfungen stehen im Nachtragspaket; dessen nativer Testlauf
bleibt hier mangels Xcode/Swift offen. Kein zusätzlicher CloudKit-Schritt.

Lokal offen: Debug/Release mit unverändertem Scheme, gezielte MovieNights/Planning-
Tests und komplette bisherige Unit-/UI-Suite; tatsächliche Antwortwege über Home,
Kalender und Details, Neustart/pending Sync, zwei Geräte/Fenster und Cloudkonkurrenz;
schmales iPhone, iPad/Split View, Accessibility XXXL, VoiceOver, Hell/Dunkel und
Reduce Motion. Die zwei optionalen CloudKit-Stringfelder sind manuell zuerst in
Development, danach geprüft in Production bereitzustellen. Details und Grenzen
älterer Clients: MOVIE_NIGHT_PLANNING_CONTRACT.md. Keine Schemaaktion wurde ausgeführt.

## Integrierte Vorgängerserie TMC-CLUB-ALLTAG – PR 1 bis PR 8

Stand: 23.10.2026. Alle acht PRs sind im gelieferten Quellstand integriert.
Hier fehlen Swift, Xcode und Simulator. Es wird kein bestandener nativer Build,
Testlauf, VoiceOverlauf oder Performancegewinn behauptet.

## Serienprüfung

| Nutzerergebnis | Geprüfter Quellpfad / vorhandene Regression | Tatsächliche Prüfung hier / lokal offen |
|---|---|---|
| Unbekanntes Sichtungsdatum bleibt beim Öffnen unbekannt | MovieDetailPersonalInfoEditor, MovieDetailView+Lifecycle, WATCHED_DATE_CONTRACT, MovieWatchedDate-Tests | Quellgrenze erhalten; bestehende Tests bytegleich. Native Lifecycle-/UI-Abnahme offen. |
| Abend bleibt nach seinem Beginn sichtbar | ClubHomeMovieNightFocus, zentrale Home-Zeitprojektion, MovieNight-Lifecycle-Tests | Fokusfenster und reine Zeitprojektion erhalten. Native Mitternacht-/DST-/Kalenderabnahme offen. |
| Abschluss ist nach Unterbrechung fortsetzbar | CompletionWorkflow mit accepted/movieCommitted/finished, Journal/Recovery-/Presentationtests | Vorhandener Ablauf und seine echten Persistenzgrenzen erhalten. Neustart an jeder Grenze nativ offen. |
| Film erscheint genau einmal in Gesehen | MovieStore+CompletionTransfer, stabiler Movie-Savetoken und Workflow-Idempotenztests | Transferquelle unverändert; keine neue Moviewarteschlange oder Kopie. Native Integration offen. |
| Entwurf ist aus Home fortsetzbar | RatingDraftCatalogModel, ClubRatingDraftActionResolver und vorhandener Ratinghost | Derselbe Katalog-/Draftbesitzer; Metadaten-/Admissionprüfungen erhalten. Native Home-/Neustartabnahme offen. |
| Mehrere Bewertungen können bewusst nacheinander abgegeben werden | MovieRatingContinuationModel, gemeinsamer Submissionpfad, Receipt und tatsächliche Sheet-onDismiss-Grenze | Neue Grammatik-/Quellprüfung und Paket-/Installerprüfung ausgeführt; neue Unit-/Integration-/UI-Tests geschrieben, native Ausführung offen. |

Die tatsächlich ausgeführten Prüfungen mit Ergebnissen stehen im Lieferpaket in
VALIDATION.md. Die originalen Unit-/UI-Testdateien, alle Projekt-/Scheme-/Signing-
und Concurrencyeinstellungen sowie die Domain-/Syncmodule der früheren PRs bleiben
bytegleich, soweit VALIDATION.md keine ausdrücklich genannte Präsentationsgrenze
als PR-8-Änderung ausweist. Kalender-/Roulette-, Discovery-, Statistik-, Push- und
Datenisolationsregressionen werden weiterhin vollständig ausgeführt, nicht ersetzt.

## Endgültige Nutzerabläufe

1. Unbekanntes Datum wird nur durch eine ausdrückliche Datumsauswahl geändert.
   Ein erreichter Filmabendbeginn bestätigt keine Durchführung.
2. Abend abschließen öffnet das vorhandene Formular. Erst bewusstes Bestätigen
   übernimmt einen Backlogfilm unter derselben UUID; bereits gesehene Filme behalten
   ihre Angaben. Ein angenommener unterbrochener Ablauf wird mit Fortsetzen wiederholt.
3. Film bewerten nach Abschluss öffnet den vorhandenen Ratinghost. Bewertung
   fortsetzen auf Home lädt den ursprünglichen lokalen Entwurf samt Konfliktwahl.
4. Alle fehlenden Bewertungen bleibt der Filterzugang nach Gesehen. Der zusätzliche
   Button Fehlende nacheinander bewerten beginnt einen endlichen Durchlauf der
   jetzt fehlenden eigenen Bewertungen in derselben Reihenfolge wie Home.
5. Bewertung speichern gibt nur die sichtbare Bewertung ab und lässt den Editor
   offen. Speichern & weiter kann auch im Editor einen Durchlauf beginnen. Es
   wechselt erst nach lokalem Erfolg, sauberem ursprünglichem Draftabschluss,
   letztem Checkpoint und tatsächlichem Schließen zum nächsten noch passenden Film.
6. Neuere Eingaben, lokale Fehler, Cleanupfehler oder Konflikte verhindern das
   Weitergehen. Profil-/Gruppenwechsel oder neuere globale Navigation beenden
   die alten Weiterrechte. Beim letzten Film bestätigt Speichern & abschließen
   den Abschluss über denselben Closepfad. Erfolg und Fehler schließen nicht per Timer.

## Verbleibende native Abnahme

- Mit unverändertem Scheme filmfreaks Debug und Release bauen. Die neuen
  RatingContinuation-Tests gezielt ausführen, danach die gesamte vorhandene
  Unit-/UI-Suite einschließlich Runtime-/Datenisolations- und Kalenderregressionen.
- Den obigen Serienablauf auf isolierten Testdaten durchspielen: unbekanntes
  Datum, Beginn/Mitternacht, Unterbrechung und Neustart des Abschlusses, genau eine
  Gesehen-UUID, Homeentwurf und drei ausdrückliche Abgaben inklusive Textbeitrag.
- Lokal offline/pending Sync, Schreib-/Cleanup-/Checkpointfehler, neue Eingabe
  während Save und identisch erneuerten Wert, Doppeltap, entferntes/anderweitig
  bewertetes Folgeziel, Profil-/Gruppenrundlauf und Push während Save prüfen.
  Zwei iPadfenster öffnen; globale Navigation muss beide realen Sheetenden abwarten.
- Tastatur, schmale Hochformatbreite, Accessibility XXXL, VoiceOver-Aktionsreihenfolge,
  vollständigen Gruppenreader sowie Reduce Motion/Transparency auf Gerät prüfen.
  Den identischen installierten Build über Xcode und anschließend vom Homescreen starten.
- PR 8 ergänzt keine CloudKit-Felder. Für den bereits vorhandenen Filmabendabschluss
  muss MovieNightEvent.completionPayload als optionaler String zuerst in Development
  geprüft und anschließend gezielt nach Production deployt sein. Die verbindlichen
  Einzelschritte stehen in MOVIE_NIGHT_COMPLETION_CONTRACT.md. Keine Umgebung wurde
  hier automatisch geändert. Native Prüfungen verwenden ausschließlich isolierte
  Ressourcen und lokale kontrollierte Transporte; Produktivdaten bleiben unberührt.
