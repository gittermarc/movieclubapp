# Filmjahr PR04 FIX01 · Einstieg bei größter Schrift

## Befund am 21.12.2026

Der eingereichte PR04-Lauf im Simulator iPhone 17 Pro mit iOS 26.5 enthält 614 erfolgreiche Unit-Ausführungen und 39 von 40 erfolgreichen UI-Tests. Alle zwölf neuen Clubtests waren erfolgreich. Beide Läufe meldeten dieselbe neue Warnung in der Geometrieprüfung.

In `YearInReviewStoryUITests.testLargestTextBothNumbersButtonsRevealTheSelectedFilmCount` gelang der erste Sprung mit „Alle Zahlen“ zu den fünf Clubfilmen. Nach dem Wechsel zur persönlichen Ansicht lag „Film ab!“ bei y = 1304 pt. Bei allen 40 Messungen vor den Gesten blieb die Position gleich. Die freie Fläche reichte von etwa 387 bis 791 pt. Die drei üblichen Wischbahnen lagen im Inneren der Seite. Das Log zeigt nicht, welches Element die Gesten verarbeitet hat. Beim Filmzähler hatte eine Wischbewegung bei x = 12 pt bereits Erfolg.

## Änderung

Nur die UI-Teststeuerung für „Film ab!“ und „Alle Zahlen“ auf der Berichtsseite verwendet jetzt wie der Karteneinstieg den vorhandenen Statistikhelfer. Er zieht am freien Rand, misst nach jeder Geste neu und verlangt, dass die Taste vollständig sichtbar und antippbar ist. Die Grenze bleibt bei 40 Gesten. Eindeutigkeit, Mindestgröße, Beschriftung und Aktivierung werden weiterhin geprüft. Der eigentliche Test, die Gesten innerhalb der Kapitel und die allgemeine Scrollhilfe bleiben unverändert. „Alle Zahlen“ muss die passende Filmzahl ohne Nachscrollen zeigen.

Bei der Prüfung der Lesereihenfolge erhält die Szene zuerst ein nicht optionales `CGRect` aus `#require`. Der optionale Vorgänger wird erst danach gesetzt. Eine fehlende Szene muss weiterhin scheitern. Die App, die Daten und die Projektkonfiguration bleiben unverändert.

## Erneute Prüfung

Der Prüfstarter enthält einen eigenen iPhone-Einzeltest für den betroffenen Weg. Der Test muss fünf Clubfilme und vier persönliche Filme in derselben Öffnung zeigen. Das Einzelresultat enthält nur diese Methode und hat keine Bildvorgabe. Die vollständige Auswahl bleibt bei 614 Unit-Ausführungen und 40 UI-Tests mit 25 Bildern je Gerätefamilie.

Swift-Syntax und die 69 Python-Tests der beiden Projektwerkzeuge wurden lokal geprüft. Native Bestätigung in Xcode steht aus. In beiden neuen Läufen auf Warnungen in den gelieferten Dateien achten. Die frühere Warnung durch den optionalen Ergebniskontext muss verschwunden sein. Der iPad-Lauf kann separat folgen.
