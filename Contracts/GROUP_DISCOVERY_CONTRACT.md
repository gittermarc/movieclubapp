# Gruppenerkennung: Anschlussvertrag für TMC-NACHARBEIT-PR 3

Ergänzung TMC-RUNTIME-FIX 1/1: Der Liveadapter verwendet weiterhin die gemeinsame Servicegrenze vor dem ersten CloudKit-Zugriff. Die neue typisierte Runtimeentscheidung und ihre festen Sperrgründe sind in `RUNTIME_ISOLATION_CONTRACT.md` beschrieben. Eine Sperrmeldung enthält nun den konkreten Klassifikationscode. Discoveryzustände, Account-/Scopeauswertung, Routing, Zugriffsprüfung und die Trennung vom Domain-Syncstatus bleiben unverändert; ein früherer Domain-Syncerfolg bestätigt keine aktuelle Gruppenprüfung.

PR 3 verwendet diesen Vertrag jetzt im appweiten `AppRefreshCoordinator`. Der ergänzende Start-/Abschluss-/Wiederholungsvertrag steht in `APP_REFRESH_CONTRACT.md`. Die nachstehenden Discoverywerte behalten ihre Bedeutung; die unten beschriebene frühere Abgrenzung von PR 2 ist historisch zu lesen. Gruppenviews und Live-Share-Acceptance starten keine eigene Kaskade mehr. Account- und Routinginvalidierung sind getrennt: `invalidateDiscoverySession()` entwertet den Accountlauf, `invalidateDiscoveryMetadata()` nur die Anfrage und ihre Metadatenautorität.

## Abwartbarer Aufruf

`let result = await groupStore.refresh()` wartet die Accountprüfung und die unabhängige Auswertung der privaten/geteilten Zonen einschließlich ihrer Gruppen-Roots ab. Das Ergebnis ist ein `GroupDiscoveryResult`; die Rückkehr einer alten Void-Funktion oder die Länge von `ownedGroups`/`sharedGroups` ist kein Abschlussnachweis.

`refresh()` setzt zunächst `.loading`. Jeder Aufruf besitzt eine eigene `requestID`; ein neuerer Aufruf löst ältere Veröffentlichungsrechte ab. Vor der Verwendung nach weiteren asynchronen Arbeitsschritten müssen `result.isCurrent` und `groupStore.isCurrent(result.ticket)` stimmen. Ein zurückgegebenes Ergebnis ist ein Snapshot, kein dauerhaft gültiger Berechtigungsnachweis.

## Zustände und Ziele

| Wert | Bedeutung |
|---|---|
| `.notLoaded` | In dieser Sitzung noch kein abgeschlossener Abruf. Cacheeinträge sind nur zuletzt bekannt. |
| `.loading` | Abruf läuft; kein bestätigter leerer Bestand. |
| `.loaded` | Beide Scopes sind ausreichend vollständig geprüft. Bestätigt fehlende Roots sind abgeschlossene negative Ergebnisse. |
| `.partial` | Ein Scope oder mindestens ein Root ist erfolgreich geprüft; andere Teile bleiben ungeklärt. |
| `.failed` | Kein ausreichend erfolgreicher Teilabschluss oder Account-/Abruffehler. Kein Nachweis eines leeren Bestands. |
| `owned` / `shared` | Unabhängige `entries`, `problems`, zielbezogene `rootProblems` und `isComplete`. |
| `isConfirmedEmpty` | Aktueller verfügbarer Bestand vollständig geprüft und ohne bestätigte Gruppen. Nicht verfügbare Cachezeilen dürfen daneben sichtbar bleiben. |
| `entry(for:)` | Optionaler Darstellungskontext mit `.verified`, `.lastKnown` oder `.unavailable`. Kein erfundener Kontext bei einem Rootfehler ohne Cache. |
| `availability(for:)` | Verfügbarkeit des Ziels, auch bei bestätigtem negativem Ergebnis ohne Cache; `nil` bedeutet noch ungeklärt. |
| `problem(for:)` | Tatsächlicher zielbezogener Rootfehler beziehungsweise Fehler des vorhandenen Eintrags. |

Für die relevante Gruppe muss PR 3 die Zielverfügbarkeit prüfen. Ein globaler Teilerfolg kann eine konkrete Gruppe bereits bestätigen; der Fehler des anderen Scopes darf diese Bestätigung nicht verwerfen. Umgekehrt reicht eine gespeicherte Gruppe niemals als aktueller Zugriffsnachweis. Für die Leeranzeige prüft die Oberfläche zusätzlich, ob noch nicht verfügbare Cachezeilen erklärt werden müssen.

`account` unterscheidet `.available`, `.couldNotDetermine`, `.temporarilyUnavailable`, `.noAccount`, `.restricted` und `.notChecked`. Bei nicht verfügbarem Account endet Discovery ohne Zonen-/Rootabrufe. `accountProblem` enthält die Ursache. `.couldNotDetermine` und `.temporarilyUnavailable` bleiben ungeklärt und wiederholbar; `.noAccount`/`.restricted` bestätigen keinen leeren Gruppenbestand.

## Lesegrenze und Fehler

`GroupDiscoveryReading` ist MainActor-isoliert und liefert Werte für `accountStatus()`, `zones(in:)` und `root(in:scope:)`. Der Liveadapter liest unverändert Zone `group.<GROUP_ID>` und Record `<GROUP_ID>` in private/shared. Es gibt weder eine recordName-Query noch eine Public-DB-Suche. Bestehende nichtleere Nicht-UUID-Zonenkennungen bleiben kompatibel; ungültige Adressen werden nicht zu Gruppen erklärt.

`GroupDiscoveryFailure.Kind` trennt `.temporary`, `.permissionDenied`, `.missing`, `.account`, `.other` und `.superseded`; tatsächlicher Meldungstext und vorhandenes `retryAfter` bleiben erhalten. `unknownItem`, `zoneNotFound` und `userDeletedZone` sind bestätigte negative Rootergebnisse. Netzwerk-/Dienst-/Authentifizierungsfehler und unbekannte Fehler sind kein autoritativer leerer Bestand. Ein Rootproblem erhält seine Ziel-ID auch dann, wenn kein gespeicherter Kontext existiert.

## Cache und Gültigkeitsgrenzen

`GroupContextStore` speichert ausschließlich das bisherige Routingformat. Ein synchroner, nur prozessinterner Revisionstoken ändert sich bei tatsächlichen Metadatenänderungen, auch bei A→B→A. `GroupDiscoveryTicket` enthält Anfrage-, Laufzeit- und Kontextrevision. Accountwechsel entwerten die Laufzeit synchron; entfernte/ersetzte Kontexte entwerten alte Ergebnisse bereits vor der späteren Notification. Eigene erfolgreiche Upserts werden innerhalb einer synchronen Veröffentlichung übernommen und in deren Ticket berücksichtigt.

Temporäre Discoveryfehler verändern keine Gruppenauswahl, Filme, Mitglieder, Entwürfe oder Outbox und löschen keine Kontexte. Bestätigt nicht verfügbare Cachegruppen bleiben als solche sichtbar; daraus entsteht keine Cloudberechtigung. `canUseCloudActions(for:)` verlangt einen aktuell bestätigten exakten Kontext. Teilen, Löschen und Verlassen prüfen Account und Root zusätzlich frisch und verwerfen veraltete Abschlüsse. Nur erfolgreich abgeschlossene ausdrückliche Lösch-/Verlassenaktionen behalten ihren bisherigen lokalen Cleanup.

Der Pushresolver nutzt den lesenden Discoverymotor ohne Discovery-Schreibnebenwirkungen, löst danach den tatsächlichen Zugriff per frischem Rootread auf und trägt dessen Gültigkeit durch die vorhandenen geschützten Handoffs. Eine eigene synchrone Gruppenaktivierung darf ausschließlich ihre Kontextrevision übernehmen; ein anderer Anfrage-/Accounttoken bleibt ungültig. Kein Cachetreffer ersetzt den Rootread, kein stiller Beitritt und kein Public-Fallback für kontextlose UUID-Gruppen.

## Bewusst erst PR 3

Dieser PR führt keine zentrale Start-/Retrypolitik ein. Bestehende Aufrufstellen, ausdrücklich betätigte Wiederholen-Aktionen, Share-Accept-Refresh und vorhandene Aktivierungsgrenzen bleiben bestehen. Der Accountwechsel entwertet Zugriff, plant aber keinen eigenen Wiederholungszyklus. PR 3 kann den obigen Abschluss-/Verfügbarkeitsvertrag verwenden, ohne neue View-eigene Abrufschleifen oder Heuristiken über leere Arrays einzuführen.

Die Gruppenerkennung hat einen separaten Fehlerbereich in den Einstellungen. Bestehende Movie-/Rating-/Mitgliederfehler, Pending-Zähler, Ratingcheckpoints und `retrySynchronization()` sind davon unabhängig. Neue lokale Reader- und Shell-Fixture-Tests benötigen keinen Live-CloudKit-/TMDb-Zugang. Der vollständige lokale Apple-SDK-Testlauf bleibt Teil der Abnahme.
