# TMC-QUALITAET – verbindliche Darstellungsregeln

## Gültigkeit ab PR 1/7

Dieser Vertrag ergänzt die bestehenden Fach-, Runtime- und Bewertungsverträge.
PR 1 betrifft ausschließlich lesende Bewertungsübersichten und ihre direkten
Hosts. Weitere Qualitäts-PRs werden hierdurch nicht vorweggenommen.

## Platzangebot und Schrift

- Maßgeblich ist die tatsächlich angebotene Containerbreite, einschließlich
  Sheets, Split View und Mehrfensterbetrieb. Gerätemodell und UIScreen sind keine
  Layoutgrundlage.
- Kriterien stehen bei allen Accessibility-Schriftgrößen immer untereinander.
  Sonst sind höchstens zwei gleich breite Spalten zulässig: erst ab zweimal
  160 Punkten, mit der Caption-Schriftgröße skaliert, zuzüglich des gemeinsamen
  Zwischenraums. Kennzahlkarten verwenden dieselbe Regel mit 180 Punkten.
- Alle sieben Kriterien bleiben in ihrer bestehenden Reihenfolge vorhanden,
  auch ohne Zahlenwert. Das kleine Grid misst alle Inhalte unmittelbar; es
  besitzt keine Lade-, Scroll-, Geometriezustands- oder Persistenzaufträge.
- Kriterientitel, Namen, Kennzahlen und Beitragszahlen haben natürliche
  Zeilenumbrüche und mitwachsende Höhen. Keine einzeilige Begrenzung,
  feste Texthöhe oder Verkleinerung zur erzwungenen Einpassung.
- Mitgliedsname, Du-Kennzeichnung, Aktualisierung und Zahlenwert bleiben
  vollständig sichtbar. Ein nicht passender Mitgliederkopf stapelt sich;
  Accessibility-Schrift stapelt zusätzlich Avatar und Identität. Bestehende
  Leseaktionen können umbrechen und bleiben mindestens 44 Punkte hoch.
- Bewertungsinhalte benötigen keine horizontale Navigation. Der vorhandene
  vertikale Scrollbereich und der vollständige Rezensionenreader bleiben bestehen.

## Gemeinsame Darstellung und Accessibility

Abstände, Rundungen und Schriftentwurf kommen aus DisplaySettings; Tints aus
dem bereits übergebenen Darstellungskontext beziehungsweise der Fazitskala.
MovieRatingCardStyle teilt die vorhandene Reader-Regel: Material wird bei
reduzierter Transparenz durch secondarySystemBackground ersetzt. Erhöhter
Kontrast verstärkt Umrisse und inaktive Kriterienmarkierungen. Maßgeblich ist
MovieDetailAccessibility, einschließlich seines lokalen Test-Overrides.
Es gibt keine zweite unabhängige Reader-Oberflächenlogik.

Jede Kriterienkachel ist ein zusammenhängendes VoiceOver-Element mit Name und
tatsächlichem Wert auf der bestehenden Dreierskala, bei Gruppenmitteln außerdem
mit Beitragszahl. Fehlende Zahlen heißen Nicht bewertet beziehungsweise Kein
Zahlenwert vergeben; sie sind keine Nullwertung. Kennzahlen enthalten ihren
Titel, Wert und die zugehörige Anzahl numerischer Wertungen. Dekorative
Markierungen, Icons und bereits durch den Namen erklärte Avatare sind verborgen.

## Erhaltene fachliche und technische Grenzen

MovieRatingGroupSummary, Mitgliedergleichgewicht, Reihenfolge, Kriterien- und
Fazitskala sowie die Unterscheidung von Beiträgen und Zahlenwerten bleiben
unverändert. Reine Textbeiträge sind weiterhin vollständige Beiträge und über
denselben vorhandenen Rezensionslink vollständig lesbar. Die begrenzte Vorschau
ersetzt den vollständigen Reader nicht.

Fünf Tabs, dauerhafte Stores, View-/Navigationsidentitäten, Ratinghosts,
Entwürfe, Speichern & weiter, Checkpoints, tatsächliches Sheetende und
Mehrfenstergrenzen gelten unverändert. Keine neuen Bewertungsaktionen oder
Navigationswege, keine CloudKit-/Persistenz-/Sichtungs-/Syncänderungen und keine
Projekt-, Scheme-, Sprach-, Signing-, Deployment- oder Concurrencyänderungen.
Die beiden TMC-WARNUNGEN-83-PRs bleiben erhalten; keine Warnungsunterdrückung
oder pauschale Sendable-Ausnahme.

## Prüfung und Nachweis

Bestehende GroupSummary-, ReviewPresentation-, ScorePresentation- und
MemberSelection-Tests werden unverändert erhalten. Neue Hostingtests prüfen
280/320/768/1024 Punkte, normale und größte Accessibility-Schrift, alle sieben
Gridkinder, lange Namen einschließlich Du, Oberflächenwechsel und reine
Textbeiträge. Die Labeltests prüfen die tatsächlich von den Views verwendeten
semantischen Helfer; sie behaupten keine ausgelesene VoiceOver-Hierarchie.

Locale, Dynamic Type, Accessibility und Bildquellen werden lokal injiziert.
Eigene Testdefaults dürfen ausschließlich testbezogene Werte enthalten.
Keine persistenten AppleLanguages-/AppleLocale-Werte, Prozess-/Gerätesprache,
Systemeinstellungen, produktiven Dateien, Defaults oder Netzabfragen.

Native Typprüfung, Builds, Hostingtests, vollständige bestehende Suite und
VoiceOver-/Geräteabnahme werden nur nach tatsächlicher Ausführung bestätigt.
Die Lieferung benennt ausgeführte Checks und offene native Prüfungen getrennt.
