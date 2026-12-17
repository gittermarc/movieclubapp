# TMC-Empfehlungen · PR 02 · FIX02 · 15.12.2026

## Ausgangslage

Der vollständige UI-Lauf nach FIX01 umfasst 254 verschiedene Methoden.
Die 59 Fehler und 13 ausgelassenen Fälle sind einzeln im Lieferordner
`Auswertung` zu finden. Die Dateizeilen dort beziehen sich auf FIX01.
Das Protokoll belegt keine fehlgeschlagene Herkunftsberechnung. Zwei
weiterführende UI-Wege der Suche blieben offen.

## Anpassungen und Prüffälle

| Modus im beiliegenden Starter | Betroffene Typen und Nachweis |
|---|---|
| `start` · 2 Refresh-Fälle | `AppShellUITestRefreshControlsModifier` unterscheidet die lokale Freigabe in der Ansicht von der in der Testleiste. `AppShellRefreshHandoffUITests` und `AppShellRefreshRecoveryUITests` verlangen genau ein bedienbares Ziel und prüfen Editor bzw. Lesestatus anschließend unverändert. |
| `start` · 2 schmale Ansichten | `MovieNightEditUITests` und `MovieNightSchedulingUITests` verwenden `fixtureAction` zum Erreichen der außerhalb des Fensters liegenden Breitenwahl. Die Einstellung 540 wird vor der weiteren Bedienung kontrolliert. Auf dem 402-Punkte-Telefon bleibt die reale Fensterbreite die Obergrenze. |
| `start` · 3 Erinnerungsfälle | `MovieNightPersonalReminderUITests` scrollt bei fehlender Statuszeile zum gespeicherten Wunsch wie `AcceptanceReminderUITests`. Erst dann folgen dieselben Status-, Berechtigungs- und Bestandsprüfungen, auch beim Ausschalten. |
| `suche` · Rotation | `AppShellLayoutInteractionUITests` nutzt die kompakte DEBUG-Leiste aus `AppShellUITestContent` mit den bisherigen Daten. Die Tastatur bleibt während der Drehung geöffnet. Die Toleranz von zwei Punkten bleibt erhalten. Der alte Export meldet 94 Punkte Kopfoberkante bei 154 Punkten Navigationsunterkante. Die Vermessung soll den Einfluss der Testleiste klären. |
| `suche` · Suchdetail | `SearchResultDetailHierarchyUITests` misst den Rahmen in `search.detail.scroll` mit `ShellViewportGesture` und `SearchResultViewport`. Der frühere Lauf fand die Person 910100, konnte sie nach 40 Gesten jedoch nicht antippen. Das Budget bleibt bei höchstens 40 Gesten pro Ziel. Alle Folgeaktionen bleiben erhalten. |
| `gruppen` · 6 Fehler und 4 Kontrollen | `AppShellGroupDiscoveryUITestCase` und `AppShellGroupDiscoveryUITests` führen die Gesten auf dem Gruppenblatt mit `revealForMeasurement` aus `AppShellUITestCase+MeasuredActions` am geschützten Rand aus. Zwölf Gesten je Ziel, bisherige Messungen weiterhin vierzig. Der Weg der Einstellungen bleibt getrennt. |

Diese Änderungen betreffen 15 der 59 gescheiterten Methoden. Ob die
Gruppenansicht selbst hängt, ist noch offen. Ein Fehler entstand beim
Schließen, fünf weitere bei Elementabfragen. Ein Erfolg mit Randgesten
allein würde eine Blockade bei anderer Bedienung nicht ausschließen.

## Weitere 44 offene Fälle

| Auswahl | Befund und nächster Prüfschritt |
|---|---|
| `entwurf` · 8 | Nach einem simulierten Schreibfehler wird `shell.rating.retryNavigation` nicht innerhalb von acht Sekunden gefunden. Zuerst Übergangszustand im `AppRatingHandoffCoordinator` und Kennungen von Eltern- und Kindansichten im `MovieRatingNavigationHandoffStatusView` unterscheiden. Die Speicherung und der Schutz vor Navigation bleiben unverändert. |
| `dialog` · 4 | Die erwartete Taste „Weiter bearbeiten“ fehlt. Dialogrolle, tatsächliches AX-Ziel und Erhalt der Eingaben vor einer Änderung prüfen. |
| `scrollen` · 10 | Vier Ziele fehlen nach dem gemeinsamen Scrollhelfer, sechs sind nicht bedienbar. Die konkrete Scrollansicht pro Weg messen. |
| `rest` · 22 | Darunter der Pull-to-Refresh-Zähler, zwei leere Sortierwerte, zwei fehlende Zurücktasten, die Bewertungsfortsetzung und Statistik. Erstes fehlgeschlagenes Prüfkriterium je Methode im Bericht. |

`ipad` prüft separat die 13 ausgelassenen Methoden auf einem bestätigten
iPad-Simulator mit ausreichend breitem Fenster. Die Methoden aller Modi
stehen in `Nachlauf/Auswahl.json`. Der Starter wiederholt keine Auswahl
automatisch und schreibt keine Moduseinträge ins Projekt.

## Abnahme

Zuerst nur `start` mit dem beiliegenden `Nachlauf/UI-Nachlauf.command`
ausführen. Bei sieben Erfolgen ohne Auslassungen, unveränderter Sprache
und null Preferences-Zugriffsfehlern folgen `suche` mit 13 und `gruppen`
mit 10 Methoden, jeweils separat. Bei Hängern den ersten betroffenen
Test, die Logzeilen und das lokale Ergebnisbundle sichern. Die restlichen
Modi sind für die weitere Eingrenzung vorgesehen.

Alle nativen Ergebnisse für FIX02 stehen aus. Die Projektkopie verwendet
die vorhandene isolierte Testumgebung. Es gibt keine Änderungen an den
produktiven Daten, am Livezugriff, an der Sprache oder am Testplan.
