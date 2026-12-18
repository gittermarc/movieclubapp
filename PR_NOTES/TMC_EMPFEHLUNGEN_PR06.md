# Empfehlungen 06/11 · Persönliche Empfehlungen für das gewählte Mitglied

## Stand und Umfang

Grundlage ist das Projekt vom 17.12.2026 mit PR05 FIX02. Alle 616
Projektpfade des vorherigen Manifests stimmen. Der zusätzlich geänderte
Xcode-Fensterzustand gehört nicht zum Patch. Marc meldet den gezielten
FIX02-Nachlauf erfolgreich. Diese Rückmeldung gilt für den Vorgänger.

Die erste Entdecken-Reihe bietet „Für euch“ und „Für dich“. Der Club ist
die Vorgabe. Ein Wechsel trifft keine Profilwahl und lässt „Diesmal etwas
anderes“ bestehen. Die persönliche Ansicht erklärt, wenn die Auswahl oder
eine belastbare Quelle fehlt. Die anderen Reihen, Suche, Scanner und
Pagination haben weiterhin ihre eigenen Lebenszyklen.

## Betroffene Typen und Anschlüsse

| Bereich | Änderung |
|---|---|
| Aktuelle Person | `MovieSearchProfileGuard` und `MovieSearchCollection+Actions` sichern jede Aktion mit der aktuellen Gruppen- und Profilaktivierung ab. Ein zweiter Wächter in `MovieSearchPerspectiveState` überdauert das Schließen von `MovieSearchSheetView`. Keine Änderung an `UserStore`, `MovieStore` oder der Profilauswahl. |
| Persönliche Eingabe | `MovieTasteSource` verwendet den vollständigen `MovieTasteReviewerIndex` für die Zuordnung. `MoviePersonalRecommendations` erhält nur eigene Beiträge. Ab 7 von 10 zählen bis zu drei verschiedene gültige TMDb-IDs. Bei Gleichstand entscheidet ein bekanntes neueres Datum vor den stabilen IDs. |
| Öffentlicher Plan | `MovieDiscoverySeedPlan` übernimmt die Reihenfolge. `MovieDiscoveryRequest` und `MovieSearchDiscoveryInput` unterscheiden den bisherigen Clubaufbau vom ausdrücklich leeren Plan. `MovieDiscoveryCacheKey` und `MovieDiscoveryTransport` bleiben unverändert. |
| Fenster und Rennen | `MovieSearchDiscoveryBinding`, `MovieSearchReadKey` und `MovieSearchDiscoveryRead` binden Eingabe und Ausgabe an die geprüfte Auswahl. `MovieSearchViewModel` und seine Erweiterungen für Bindung, Perspektive, Reihen, Rangfolge und Lebenszyklus sperren veraltete Veröffentlichungen. `MovieSearchClubProjection` behält beim Wechsel nur die neutrale Grundlage mit ursprünglichen Fristen. |
| Karte und Detail | `MovieSearchClubCards`, `MovieSearchDiscoveryItem` und `MovieSearchClubExplanation` trennen lokale Gründe und Darstellungen. `MovieSearchDetailPresentation` prüft bei der ersten Reihe auch die aktuelle Karte. Die vorhandene Gültigkeitsabfrage des Detailhosts umfasst damit den verzögerten Sprung und spätere Aktionen. |
| Anzeige | `MovieSearchView` mit Aktionen, Lebenszyklus und Präsentationen, `MovieSearchIdleContentView`, `MovieSearchDiscoveryShelfView`, `MovieSearchDiscoverySectionHeaderView`, `MovieSearchPerspectivePicker` und `MovieSearchRecommendationsSkeletonStrip` halten denselben Reihenschlüssel und Scrollhost. Der Hinweis erläutert, welche Angaben an TMDb gehen. |
| Lokaler Nachweis | `AppShellUITestConfiguration`, `AppShellUITestRecommendations`, `AppShellUITestRecommendationData` und `AppShellUITestRecommendationControls` ergänzen ein ausdrücklich gewähltes lokales Szenario. Film- und Nutzerdaten, Uhr und Antworten stammen aus der isolierten Testumgebung. |

Die allgemeinen Rangformeln bleiben auf Version 1. Bei gleichen IDs
und verwendbarem frischem Bestand kommt die neue Gewichtung aus dem
vollständigen Vorrat vor dem Zwölf-Karten-Limit. Die persönliche Eingabe
enthält genau eine UUID. Eine Bewertung ohne positive öffentliche ID
kann die eigene Vergleichsnote beeinflussen, aber keinen Abruf auslösen.
Der Vertrag beschreibt die Rechnung und den Umgang mit Dubletten.

## Tests

| Suite | Neuer Nachweis |
|---|---|
| `MoviePersonalRecommendationsTests` | Vier Fälle für Schwelle, Kriterien, Text statt Zahl, strenge und großzügige Mitglieder, fehlende IDs, unbekannte Daten, fremde Datensätze, doppelte Filme und stabile Sortierung. |
| `MovieSearchActionContextTests` | Gültige lokale Aktivierung, falsche Gruppe, gleichnamige Mitglieder, doppelte/fehlende UUID, Umbenennung und ein weiterlebender Wächter. |
| `MovieDiscoveryCacheKeyTests` | Identische öffentliche Schlüssel bei gleichem Plan. Leerer persönlicher Plan, verschiedene Quellen und unabhängige andere Reihen. |
| `MovieDiscoveryShelfLoaderTests` | Geteilte neutrale Antwort mit entgegengesetzten lokalen Wertungen sowie unterschiedliche Quellen für denselben Treffer. |
| `MovieSearchViewModelPersistentDiscoveryTests` | Lokale Neuwertung ohne erneute Subscription, geänderter Plan, Rückkehr über Cache, beide erklärten Leerfälle, getrennte Fenster und Anker, alte Menüs nach Rundlauf. |
| `MovieSearchViewModelProgressRaceTests` | Angehaltene Antworten, gleiche und unterschiedliche ID-Folgen, später Fehler, abgelöste Wertung, Profil- und Gruppenrundlauf zwischen zwei modalen Öffnungen, unveränderte Query und laufende zweite Titelseite. |
| `MovieSearchPersonalRefreshTests` | Rückweg bei temporär gesperrtem Speicher und korrigierte eigene Bewertungen bei unveränderten Quellen. |
| `MovieSearchClubExplanationTests` | Einzelbezug, mehrere Quellen und keine Club-Genreaussage in der persönlichen Sicht. |
| `MovieSearchDetailPerspectiveTests` | Alte Detailanfrage und Aktion, Rückkehr zum identischen Film, Wechsel der Abwechslung und Fristablauf. |
| `MovieSearchRecommendationsUITests` | Neuer Wechseltest im echten Shell-Host. Die bestehende Schmalprobe prüft nun auch beide Perspektivbuttons. |

`MovieTasteClubFixture.personalHistory` und `MovieSearchPerspectiveExamples`
liefern feste Film- und Mitglieds-IDs. Sie verwenden keine Daten der
Performance-Matrix. Die bestehenden Zeitgrenzen und Assertions bleiben
erhalten. Weitere Referenzen sind die PR01-Ownership-Tests, PR02-Loader,
PR03-Rangfolge, PR04-Clubrennen sowie PR05-Detail- und Abwechslungstests.

## Erwarteter Weg auf dem Mac

1. Nach dem Einspielen `Tools/TMCSimulator/TEST.command` im Projekt starten.
   `unit` im dedizierten iOS-Simulator wählen. Auch die neuen Tests müssen
   ohne Fehler und Auslassungen laufen. Bei CFPreferences-Meldungen vor
   weiteren Läufen das Protokoll prüfen.
2. `SUCHE.command` aus der PR06-Lieferung starten. Erwartet sind die
   bisherigen 16 Fälle und der neue Fall
   `testPersonalPerspectiveReturnsToClubWithQueryAndPopularAnchorIntact`.
   Optional beschränkt `--perspektive` die Auswahl auf diesen Fall.
3. Im Test beginnt die Clubreihe mit „Blaue Stunde“ zu „Nachtzug“ und
   „Morgenrot“. „Für dich“ zeigt „Kleine Umwege“ zu „Küstenlicht“.
   Die Rückkehr stellt die frühere ID-Folge wieder her. Die Zahl der
   öffentlichen Empfehlungsseiten verläuft von 3 über 4 zu 4.
   „Beliebt“ behält Film 953002 als Anker und eine einzige Subscription.
   Die Suche bleibt leer. Eine laufende nichtleere Query mit Pagination
   prüft der separate Modelltest.
4. Bei manueller Sichtkontrolle zusätzlich maximale Schrift und VoiceOver,
   ein zweites Fenster sowie Profilwechsel bei geschlossenem Suchblatt
   prüfen. Im normalen Tabwechsel sollen Perspektive, Abwechslung und
   Position erhalten bleiben. Bei einem echten Profilwechsel soll der
   Club ohne persönliche Gründe zurückkehren.

Native Builds, Simulator- und manuelle Prüfungen für PR06 sind offen.
Keine automatisierten Tests auf realen Geräten. DataSafety und lokale
Abhängigkeiten beibehalten. CloudKit, TMDb, Bildserver und produktive
Ressourcen bleiben für die Testläufe gesperrt. Kein geändertes Schema,
Signing, Deployment, Buildsetting, Testplan oder Spracheinstellung.
