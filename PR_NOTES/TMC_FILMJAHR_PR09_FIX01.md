# Filmjahr PR09 FIX01 · Jahreskarte und Sammlungsexport getrennt prüfen

## Natives Ergebnis vor der Korrektur

Der eingereichte PR09-Unit-Lauf vom 22.12.2026 auf iPhone 17 Pro, Simulator iOS 26.5, arm64, Debug, TMC-Deutsch gehört zum ausgelieferten Swift-Stand 87e25ad7a610df0d22a5435eea0f8f1506726f24578a311ba2e00effbb0d5aad. Auswahl und erfasste Methoden samt Argumentzahlen stimmen überein. 215 Suiten, 831 Methoden, 1.082 Ausführungen. 830 Methoden erfolgreich, eine fehlgeschlagen, keine Auslassung oder Wiederholung. Die beiden zusammenhängenden Unit-Durchläufe sind erfolgreich. Die UI-Läufe stehen aus.

YearInReviewExportBoundaryTests/revokingThePersonalCoverOnlyStopsThePNGProvider scheiterte in Zeile 66. Alle drei Varianten sind erfasst. Der gefilterte Bericht unterscheidet die Fehler je Variante nicht. Xcode endete mit 65. Ein Diagnosefehler 72 trat getrennt davon auf. Keine Swift-Kompilierfehler, Laufzeitwarnungen, Absturz- oder Neustartmarker, Symbolfehler, unbalancierten UIKit-Übergänge oder CFPreferences-Meldungen. Deutsch blieb bei gleicher Reihenfolge erste Sprache.

Die 98 Swift-Warnstellen stimmen nach Dateiname, Zeile und Spalte mit der Kurzprüfung PR08 FIX01 und dem iPhone-Lauf PR05 überein. Keine liegt in der PR09-Lieferung. Das neuere Ergebnisformat enthält keine vollständigen Warntexte. Der unmittelbar vorherige Unit-Lauf PR08 FIX01 hatte keine Warnung ausgegeben.

## Ursache und Änderung

Der bisherige Test schloss Liv Berg, Jonas Bell und Ada Winter sowohl aus dem Kartentext als auch aus der gesamten Sammlungsdatei aus. YearInReviewCreditFixture trägt sie bereits in den Filmstammdaten ein. Der [Exportvertrag](../Contracts/COLLECTION_EXPORT_CONTRACT.md) verlangt die lokalen Namen in den Feldern cast und directors in Quellreihenfolge. Der vorhandene CollectionExportProjector und beide Encoder erfüllen genau diese Vorgabe. Ein globaler Namensausschluss widerspricht dem Format.

Der korrigierte Test vergleicht den vollständigen Kartentext mit den sieben erwarteten Zeilen. Die vorhandenen unabhängigen Leser dekodieren JSON und CSV mit beiden Trennzeichen. Der Test vergleicht je Film Titel, Jahr, Besetzung und Regie einschließlich älterer Schreibweisen und mehrfacher Einträge sowie weitere Felder und die gespeicherten Namen und Kommentare der Beiträge. Die Vergleichstexte, Rückblickkapitel und Bildpfade bleiben ausgeschlossen. Die Sammlungsdatei ist vor Bestätigung nicht abrufbar. Die vorbereitete Version muss über den Widerruf hinweg erhalten bleiben.

Der erste PNG-Abruf bleibt bytegleich. Nach Widerruf der Bildfreigabe darf der wartende PNG-Abruf keine Daten erhalten. Der parallel wartende Dateileser muss weiterhin genau die bestätigten Bytes erhalten. Es bleibt bei einem Schreibvorgang. App, Export, Testdaten, Zugriffsregeln, Projekt, Scheme und Plan bleiben unverändert.

## Nachweis

Swift-Syntax der Änderung statisch geprüft. Beide v1-Vorprüfungen und 21 Werkzeugtests der Jahresmessung erfolgreich. Swift-SHA-256 der korrigierten Kopie ist 5c2c991837a79f27ae4de27d5456b1ab46e486fba257a3dd12ab820ad2382c35. Die native Abnahme des Fixes ist offen.

1. Im neuen Prüfstarter optional Menü 9 für genau die betroffene Methode mit JSON, CSV Semikolon und CSV Komma.
2. Menü 1 für den vollständigen Unit-Nachweis. Soll sind 831 von 831 Methoden mit 1.082 Ausführungen.
3. Nach erfolgreicher Unit-Auswahl Menü 2 für die 90 iPhone-UI-Fälle. Danach die weiteren Schritte der [Abnahmematrix](TMC_FILMJAHR_PR09_ABNAHME.md).
