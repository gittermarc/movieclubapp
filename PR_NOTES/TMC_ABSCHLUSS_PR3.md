# TMC-ABSCHLUSS 3/5 · Gruppenübersicht und Monatsaktionen

Stand 13.12.2026 · App und Scheme `filmfreaks`

In der Gruppenverwaltung wachsen Name, Status, Mitglieder und Aktivität
mit der Schrift. Die aktive Karte und die weiteren Gruppen verwenden
denselben Kartenkopf. Bei identischem Gruppentyp und Statustext genügt
für VoiceOver eine Ansage. Der Avatarstapel behält die Namen und die
Anzahl weiterer Mitglieder. Erhöhter Kontrast oder reduzierte Transparenz
blenden das dekorative Hintergrundmotiv aus.

In der Statistik brechen die Monatsaktionen unter den beiden Diagrammen
in weitere Zeilen um. Die ganze sichtbare Buttonfläche ist bedienbar.
Bei Accessibility-Schrift stehen Monat und Filmzahl untereinander.
Der Titel der geöffneten Liste und die Beschriftung der Aktion verwenden
denselben Monat und dasselbe Jahr.

## Testzuordnung für Xcode · offen

| Test | Erwartung |
|---|---|
| `GroupSettingsHeaderLayoutTests` | Aktiver und weiterer Kopf bieten langen Namen und Status mindestens die natürliche Texthöhe. Ein kurzer Status wechselt mit Platzangebot und Schrift seine Position. |
| `GroupSettingsCardLayoutTests` | Vollständige Karten samt Aktionen passen in den Container. Mitglieder und Aktivität werden mit ungekürzten Referenztexten verglichen. Die Zusammenfassung nennt vier Namen und zwei weitere Mitglieder. |
| `StatsMonthActionTests` | Einzelbutton und umbrochene Gruppe haben natürliche Höhe. Der Ortsfilter ändert vier Filme auf einen. Filme ohne Beiträge und mit reinem Text zählen mit, ein unbekanntes Sichtungsdatum erzeugt keinen Monat. Lokaler Januar bleibt auch östlich von UTC Januar. |
| `AcceptanceGroupOverviewUITests` | Die echte Shell öffnet die Gruppenübersicht mit langen Namen und größter Schrift. Die Prüfung umfasst Positionen, Abmessungen und den Wechsel in eine bestätigte geteilte Gruppe. Nach erneuter Öffnung muss diese aktiv sein und darf keine eigene Freigabe anbieten. |
| `AcceptanceStatsMonthUITests` | Taps nahe dem oberen und unteren Buttonrand öffnen die zwei Filme aus Oktober 2026 beziehungsweise den einen Film aus Oktober 2025. Ein weiterer Film aus September 2026 bleibt in beiden Listen ausgeschlossen. Die Gruppenaktivierung bleibt erhalten. |

Die Hostingtests messen mit `UIHostingController` bei 280, 320, 768 und
1024 Punkten mit `.large` und `.accessibility5`. Die Tests verwenden
eigene Defaults und lokale Bildquellen. Die UI-Läufe starten getrennte
Shell-Sitzungen mit eigenen Daten. Die SwiftUI-Umgebung liefert Locale,
Schriftgröße und Accessibility-Werte. Die Tests stellen keine
Gerätesprache um.

Debug und Release bauen, Warnungen vergleichen und die fünf Suites zuerst
ausführen. Danach beide Testtargets einschließlich der in
[SERIES_ACCEPTANCE.md](../SERIES_ACCEPTANCE.md) genannten Regressionen
und der Abnahmen aus PR 1–2 ausführen. Der im Scheme referenzierte
`TMC-Deutsch.xctestplan` fehlt im Eingangsarchiv. Für diesen Plan den
lokal vorhandenen Stand verwenden.

## Native Geräteabnahme · offen

Auf einem kleinen iPhone und in einem schmalen iPad-Fenster jeweils mit
normaler und größter Schrift prüfen. Das iPad-Fenster bei geöffneter
Ansicht auf eine breite Darstellung ziehen und wieder verengen. Gerät,
Systemversion, Fensterbreite, Einstellung und Ergebnis pro Lauf festhalten.

1. **Gruppen** · Einen Testclub mit langem Namen und mindestens sechs
   Mitgliedern öffnen. Die aktive Karte, die lokale Gruppe sowie eigene
   und geteilte Gruppen prüfen. Namen, Status, letzte Aktivität und
   Sammlungszahlen müssen vollständig lesbar sein. Bei fehlender Bestätigung
   bleiben die jeweiligen Cloud-Aktionen gesperrt. Freigabe und Optionsmenü
   im Testclub öffnen und abbrechen. Einen Wechsel bewusst auslösen und
   die aktuelle Auswahl kontrollieren.
2. **Statistik** · Unter „Filmjahr & Entdeckungen“ zwei Monate mit
   unterschiedlichen Filmzahlen wählen. Auch einen Monat mit nur einem
   Film und denselben Kalendermonat aus zwei Jahren prüfen. Nahe beiden
   Buttonrändern tippen. Listeninhalt und Jahr müssen zum gewählten
   Monat passen. Mit Ortsfilter wiederholen. Nach einem Gruppenwechsel
   darf die alte Auswahl keine Filmliste der neuen Gruppe öffnen.
3. **Darstellung** · Beide Wege in Hell und Dunkel wiederholen. Erhöhten
   Kontrast, reduzierte Transparenz und reduzierte Bewegung einzeln sowie
   gemeinsam prüfen. Auf lesbare Texte und Konturen, ungestörte Trefferflächen
   und eine stabile Position beim Ändern der Fensterbreite achten.
4. **VoiceOver** · Mit Wischgesten die Reihenfolge anhören. Das
   Hintergrundposter, Gruppen- und Uhrsymbol bilden keine eigenen Ziele.
   Die Mitgliederansage nennt Namen und Restzahl. Teilen und weitere
   Optionen sind verständlich benannt. Jeder Monat ist genau ein Button
   mit Monat, Jahr und korrekter Ein- oder Mehrzahl. Per Doppeltap öffnen
   und nach „Fertig“ die Fokusposition kontrollieren. Die automatisierten
   Labelvergleiche belegen keine tatsächlich gehörte Sprachausgabe.
