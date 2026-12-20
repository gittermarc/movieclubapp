# Praxischeck für die Jahresrückblicke

Stand 20.12.2026 · Alle folgenden Punkte sind manuell offen. Dieser Check ist unabhängig von Unit, UI und Messreihe.

## Vorbereitung

Eine eigene Testgruppe mit frei erfundenen Profilen und Titeln verwenden. Die Testdaten vorher in einer kleinen Liste festhalten. Pro Film eine Zeile mit Sichtungstag, persönlichem Beitrag und gegebenenfalls Fazit oder Kriterien anlegen. Zwei lokale Filme dürfen denselben Titel tragen. Einen weiteren Film im Backlog lassen, eine Sichtung ohne Datum behalten. Keine private Sammlung, Einladungslinks oder echten Empfänger verwenden. Die folgenden manuellen Schritte außerhalb jedes automatisierten Testprozesses durchführen.

## Kurzer Durchlauf

1. Im Club „Unser Jahr“ öffnen. Kalenderjahr, Zahl der gesehenen Filme und stärksten Monat gegen die Liste prüfen. Unbewertete Sichtungen zählen mit. Den undatierten Film separat suchen. Über Statistik ein zweites Mal öffnen und dieselben Ergebnisse kontrollieren.
2. Einen im Dezember gesehenen Testfilm im Januar bewerten. Dazu eine echte Sichtung mit bewusst eingetragenem Dezemberdatum verwenden. Die Geräteeinstellungen und Systemuhr unangetastet lassen. Bis zu einem tatsächlichen Januar bleibt diese Kalenderbeobachtung offen. Entwurf, gespeicherten Text, spätere Zahl und Löschung einzeln prüfen. Das Sichtungsjahr bleibt im Dezember. Erst nach bewusster Datumsänderung nach Januar folgt der Film.
3. Das eigene Profil wählen und „Mein Jahr“ öffnen. Nur Filme mit eigenem Beitrag zählen. Das Mittel berücksichtigt ausschließlich eigene Zahlen. Den Vergleich bis zum angezeigten Stichtag prüfen. Beim Wechsel zu einem gleichnamigen Profil müssen die bisherigen persönlichen Details und eine angefangene Karte verschwinden.
4. Eine Clubkarte und eine persönliche Karte zusammenstellen. Titel und Durchschnitt sind anfangs aus. Bei einem geeigneten Testtitel die Einwilligung einmal aktivieren, Text und Bild kontrollieren, dann wieder abwählen. Auch alle anderen Highlights abwählen. Schriftzug, Perspektive, Jahr, gegebenenfalls Stichtag und Filmzahl müssen die vollständige reduzierte Karte ergeben.
5. Die beiden Grafiken auf dem Mac bei Originalgröße betrachten. Bei drei gewählten Werten zusätzlich lange Titel, Zeilenumbrüche, vollständige Ziffern, Ränder und die 4:5-Proportion prüfen. Bei unpassendem Titel muss eine Korrektur angeboten werden. Keine abgeschnittenen Inhalte. Weder Namen noch Kommentare, Orte oder Einzelnoten dürfen erscheinen.
6. Im normalen manuellen Testbetrieb die native Freigabe einmal abbrechen. Danach eine reduzierte Karte bewusst in „Dateien“ unter „Auf meinem iPhone“ bzw. „Auf meinem iPad“ sichern. Keinen Cloudspeicher und keinen Versand wählen. Genau eine PNG mit 1.080 × 1.350 Pixeln, neutralem Dateinamen und derselben Darstellung erwarten. Auf dem iPad Verankerung an der Taste und Rückkehr nach Abbruch kontrollieren. Die Vorschau darf keinen Zugriff auf die Gruppe eröffnen. Die lokale Testdatei anschließend entfernen.

## Gesonderte Beobachtungen

| Nachweis | Erfolgskriterium | Status |
| --- | --- | --- |
| Gehörtes VoiceOver | In beiden Perspektiven Bericht, Wechsel, Vergleich, Auswahl und Vorschau durchgehen. Die endgültige Karte ist einmal vollständig und in sinnvoller Reihenfolge hörbar. Fehler und Rückkehr lassen sich erreichen. | Offen |
| Große Schrift und Kontrast | Größte Schrift, höherer Kontrast, Hell/Dunkel und reduzierte Bewegung. Enges Fenster und Querformat. Alle Tasten erreichbar, Korrektur sichtbar. | Offen |
| Zwei echte Fenster | Unterschiedliche Jahre öffnen. In einem Fenster eine Übergabe beginnen und im anderen eine Bewertung mit Entwurf öffnen. Nur die zugehörige Präsentation schließen. Nach einem Profil- oder Gruppenwechsel darf keine alte Karte erneut angeboten werden. | Offen |
| Native Übergabe | iPhone und iPad separat, Abbruch, Popover, lokales Sichern und Rückkehr wie oben. Bereits übergebene Bytes können nicht zurückgerufen werden. | Offen |
| Release | Separaten Release-Build prüfen, ohne Signing zu verändern. Navigation, Rückkehr und lokale Karte mit Testdaten prüfen. Keine Debug-Messsteuerung im Produkt. | Offen |
| Instruments | Getrennt mit synthetischen Filmzahlen Profiling für CPU, Hänger und Allokationen durchführen. Vor dem Öffnen, nach Wechseln, nach Renderabbruch und nach dem Schließen vergleichen. Keine PNG-Serie oder fortlebende Fensteraufträge erwarten. | Offen |

Je Befund Datum, Projektstand, Geräteklasse, Betriebssystem, Darstellung und beobachtetes Verhalten ohne Namen oder Screenshots aus privaten Daten festhalten. Abweichungen mit konkretem Schritt und Erwartung notieren. Nur tatsächlich ausgeführte Nachweise schließen.
