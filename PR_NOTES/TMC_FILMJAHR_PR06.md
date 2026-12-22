# Filmjahr 06/09 · Besetzung und Regie im interaktiven Abspann

22.12.2026 · filmfreaks · iOS 26 · iPhone und iPad

## Was sich für den Club ändert

„Schon wieder du!“ ergänzt ausschließlich „Mein Jahr“. Das Kapitel steht nach den verfügbaren Vergleichen vor der persönlichen Auszeichnung. Gibt es nur Textbeiträge, kann der Abspann auch unmittelbar vor dem Finale stehen. Eine einzelne Person bekommt die ganze Bühne. Bei mehreren Beispielen wechselt ein Tipp auf das kleinere Porträt die hervorgehobene Person und ihre Filme. Nur bei zwei belegten Rollen erscheint die Wahl zwischen Besetzung und Regie. Beim Zurückblättern bleibt die Auswahl erhalten. Ein Neustart beginnt wieder mit dem ersten Beispiel.

Die Gestaltung greift Petrol, Mint, die runde Porträtbühne und die kleinen Filmplakate aus der [Studie](TMC_FILMJAHR_DESIGN/Gestaltung.md) auf. Fehlt ein Foto, stehen an seiner Stelle die Initialen. Der aufgelöste Name, die Rolle, die Filmzahl und die einzelnen Titel sind auch offline lesbar. Die Plakate erscheinen in Gruppen von bis zu drei Filmen. Die Auswahl bewegt sich nur auf Wunsch. Bei großer Schrift stehen die Elemente untereinander. VoiceOver erhält Auswahl und Belege ohne zusätzliche Ansage der dekorativen Bilder.

## Zugehörige Filme

- Der bisherige persönliche Bericht bestimmt die Führenden ab zwei Filmen derselben Rolle, die vollständige Zahl der Gleichstände und die bis zu drei gleichwertigen Beispiele je Rolle. Häufigkeit ist keine Wertung. Die Zuordnung verwendet Rolle und positive ID. Weder gleiche Namen noch eine Doppelfunktion verschmelzen zwei Einträge.
- YearInReviewPersonalJob läuft weiterhin abbrechbar außerhalb des Hauptthreads. YearInReviewCredits gleicht die eigenen Filme im persönlichen Kalender mit der Mitgliedsmenge im ausgewählten Jahr ab. Die Reihenfolge folgt lokalem Sichtungstag und UUID. Die wenigen Notenbelege aus PersonalReport.filmIDs würden eigene Textbeiträge und weitere Filme auslassen.
- YearInReviewCreditEvidence prüft pro Film die vollständigen vorbereiteten Rollenverzeichnisse durch höchstens drei ID-Zugriffe je Rolle. Doppelte Einträge zählen einmal. Die Namen folgen der bewährten Regel des jüngsten brauchbaren Belegs. Jahresmenge, Zuordnung, Rollenabdeckung und die einzelnen Beispielzahlen müssen stimmen. Für nicht gezeigte Gleichstände wird zusätzlich geprüft, ob genügend weitere Rollenbelege möglich sind. Die vollständige Zahl kommt weiterhin aus dem Bericht.
- Beim Wechsel zwischen Personen oder Seiten erhält die neue Auswahl eine eigene Kennung. Veraltete Bedienelemente können keine neue Seite auslösen. Im Kapitelmenü sind keine Personenfilme aktiv. Der persönliche Bericht wird beim Blättern weder neu angefordert noch verändert.

## Lokale Bilder und freiwilliges Nachladen

Je sichtbarer Person prüft die lokale Leseschicht zuerst bis zu drei zugehörige Filme, beginnend mit dem jüngsten. Die Person muss in der richtigen Rolle belegt sein. Ein lokaler Porträtpfad stammt ausschließlich aus brauchbaren Details genau dieses Films und aus einem Besetzungseintrag mit derselben positiven ID. Bei Regie kann das zutreffen, wenn diese Person auch in der Besetzung steht. Crew und Popularität liefern keinen Bildpfad. Ein lokal verfügbares Foto hat Vorrang vor einem bekannten Pfad ohne Bild.

Die gezielte Erweiterung der Plakataktion aus PR03 gilt nur hier. „Fehlende Bilder laden“ kündigt die Bildpfade und bei fehlenden Porträtpfaden die konkreten Personen-IDs an. Nur auf diesen Tipp darf der zugelassene Live-Adapter für die aktuelle Rolle höchstens drei verschiedene Personen bedienen. Über TMDbAPI.fetchPersonDetails wird nur der Pfad zur übereinstimmenden Antwort-ID übernommen. Bekannte Pfade sparen diese Anfrage. Es gibt keine Namenssuche, keinen Onlineabruf kompletter Filme oder Credits und keine Änderung von Popularität, Bewertungen oder Berichten.

Zwei Arbeitsslots pro Öffnung begrenzen alle Bildarbeiten gemeinsam. Laufende Abbrüche belegen ihren Platz bis zur Rückkehr. Gleiche IDs werden gebündelt. Die Prüfung nach der Personenantwort verhindert bei Kontextverlust schon den nachfolgenden Fotoabruf. Ein erneuter Versuch erfordert einen neuen Tipp. Nur fertige Bilder mit identischen Belegen und Maßen können innerhalb derselben Rolle direkt weiterverwendet werden. Es gibt keinen neuen persistenten Index. Der Datenschutzhinweis in TMDbAttributionPrivacyView ist angepasst.

Die bisherige Karte mit ihrer optionalen Titelwahl, Vorschau, PNG-Erzeugung und Freigabe bleibt unverändert. Kein Name, Personenbeleg oder Porträt wird hinzugefügt. Sammlungsexport, CloudKit, Speicherung, App-Aktualisierung, Projektdatei, Scheme, Testplan und alte Messdaten bleiben unverändert.

## Reproduzierbare Abnahme

Die bisherige Basisgeschichte ohne Wiederholungen und die Kontrolle holdPeople bleiben eigenständig. Die neuen UI-Tests wählen eine getrennte Variante mit Profil A und vier eigenen Filmen im Jahr 2026. „Nebel“ belegt einen reinen Text. Für die automatisierten Aufnahmen entstehen vor Ort synthetische Plakate und illustrierte Initialen mit Filmmotiven. Es werden keine Gesichter erfunden und keine externen Dienste genutzt.

| Lokale Aufnahme | Erwartete Ansicht |
| --- | --- |
| PR06-Liv-Berg | Besetzung, ID 66001, Brücke · Flut · Nebel |
| PR06-Jonas-Bell | Besetzung, ID 66002, Brücke · Hafen · Flut |
| PR06-Ada-Winter | Regie, ID 66003, Hafen · Nebel |
| PR06-Ohne-Bilder | Monogramme, Titel und Hinweis auf 66001 und 66002, noch kein Abruf |
| PR06-Nachgeladen | Gleiche Filme mit lokal simulierten Bildern, kein Abruf für die Regie |
| PR06-Grosse-Schrift | Jonas bei AX5 und reduzierter Bewegung, alle Titel durch Scrollen erreichbar |

Die automatisierten Fälle stehen in YearInReviewCreditsUITests. Die Varianten credits, creditsHold und creditsAccessible verwenden die vorhandene isolierte AppShell. In creditsHold wartet die Antwort für Ada auf ein ausdrückliches Testsignal. Nach dem Wechsel A → B → A wird sie freigegeben. Der alte Pfad darf keinen Bildabruf starten. Die übrigen Fälle prüfen unter anderem schnelle Auswahl, die unveränderten Zahlen und die Kartenansicht.

YearInReviewPersonalCreditTests, YearInReviewPersonalRankingTests und die neuen Projektionstests decken ungültige IDs, gleiche Namen, beide Rollen, ältere Namen, späte Besetzungspositionen und reine Texte ab. Vier führende Personen ergeben drei sichtbare Beispiele. Sieben Filme ergeben Seiten mit drei, drei und einem Film. Vergleichstests prüfen für Club und Person alle 15 zulässigen Kartenkombinationen gegen die unveränderte Geschichte. Die Bildtests zählen Abfragen, überprüfen falsche und fehlende Identitäten, Abbrüche, Kontextwechsel und die gemeinsame Obergrenze. Die sechs neuen Hostingzustände durchlaufen vier Breiten und 16 Varianten je Breite.

## Prüfstand und offene Praxis

- Statisch wurden der Projektstand, die Swift-Syntax der geänderten Dateien per Parser, die Testauswahl, die Aufnahmenamen und die unveränderten Projektvorgaben geprüft. Der Parser ersetzt keine Typprüfung durch Xcode.
- Die 98 Python-Tests der vier Projektwerkzeuge liefen unter Linux erfolgreich. Die getrennte Paketprüfung verwendet eine Projektkopie und simulierte Werkzeugantworten für Auswahl, deutsche Sprachumgebung, Ergebnisbaum, Warnungen, Fehler und Bilderexport. Diese Simulation führt keine iOS-Tests aus.
- Auf dem Mac nach der Installation PRUEFEN.command je Lauf neu starten. Zuerst 1 Unit auf dem iPhone, dann 2 UI auf dem iPhone, danach 3 UI auf dem iPad. Auswahl 4 ist nur zur gezielten Wiederholung des früheren AX5-Einzeltests nötig. Die deutsche Sprachreihenfolge des Simulators wird geprüft und bleibt unangetastet.
- Offen sind der native Build, die tatsächlichen Testresultate, neue Compilerwarnungen und die Sichtprüfung der lokalen Aufnahmen. Auf beiden Geräten zusätzlich VoiceOver-Fokus nach Personenwechsel, Lesbarkeit mit AX5, Kontrast, Bewegung und die Erreichbarkeit aller Belege kontrollieren. Auf dem iPad das Fenster auch schmal einstellen. In einer regulären App-Öffnung die Ausschnitte realer Porträts, den Offlinefall und den freiwilligen Abruf nach dem Hinweis kontrollieren.

Commit-Vorschlag

    feat(filmjahr): wiederkehrende Personen mit ihren Filmen verbinden
