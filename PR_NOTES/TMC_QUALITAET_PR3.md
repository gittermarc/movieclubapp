# TMC-QUALITAET-PR 3/7 – kurze Startpräsentation

## Umsetzung

Ein prozessbesessener Präsentationszustand ersetzt showSplash. Die lokale Shell
bleibt dauerhaft montiert und meldet ihr angeschlossenes Setup. Ohne Haltezeit
beginnt genau eine einfache Opacity-Ausblendung mit 0,2 Sekunden. Die tatsächliche
SwiftUI-Completion mit removed gibt den Start frei; das Modellziel opacity = 0
allein reicht nicht. Die finale Entfernung hat keine weitere Transition.

Reduce Motion entfernt die Deckfläche sofort nach lokalem Aufbau. Ein Wechsel
während des Fades oder der Verlust des präsentierenden Fensters entfernt alle
Deckflächen ohne Animation und entwertet alte Callbacks. Weitere Fenster und
erneute Aktivierungen starten nichts neu. Der Besitzer hält keine Tasks, Views,
Storeinstanzen oder produktiven Ressourcen.

AppRefresh, die bisherigen Quickstart-/Pushbedingungen, tatsächliches Sheetende,
Bewertungscheckpoints, Entwürfe, Navigation und Stores bleiben erhalten.
CloudKit/Discovery/Metadaten sind keine Voraussetzung. Keine Beschleunigung
synchroner Arbeit vor Rootmontage wird behauptet. APP_REFRESH_CONTRACT und
RUNTIME_ISOLATION_CONTRACT bleiben bytegleich. Projekt, Scheme, Deployment,
Signing, Entitlements, Sprachen und Concurrencyeinstellungen bleiben unverändert.

## Automatisierte native Abnahme in Xcode

Neue Tests:

- filmfreaksTests/AppShell/AppStartupPresentationTests.swift: sechs Tests für
  gehaltenes Ende, Idempotenz, Reduce Motion und Besitzerlebenszeit.
- filmfreaksTests/AppShell/AppStartupPresentationWindowTests.swift: sechs Tests
  für geteilte Fenstergrenze, Verschwinden, spätere Fenster und Reaktivierung.
- filmfreaksUITests/AppStartupPresentationUITests.swift: zwei reale Shellabläufe
  im vorhandenen isolierten Host, einschließlich frühem präzisem Push,
  unabhängig gehaltenem ready-Gate und tatsächlichem Quickstartsheetende.

Zuerst diese Tests im vorhandenen Scheme ausführen. Danach insbesondere
AppQuickStartCoordinatorTests, AppPushInboxTests, AppWindowRatingHandoffsTests,
AppRatingHandoffCoordinatorTests und AppPushRefreshRecoveryTests ausführen,
anschließend die vollständige bestehende Unit-/UI-Suite. Debug und Release mit
den unveränderten Projekteinstellungen bauen und Warnungen prüfen.

Die neue UI-Fixture hält nur mit -shell-ui-hold-startup-completion die Completion
an. Der Knopf Start freigeben löst sie ausdrücklich aus; Bereit setzt weiterhin
nur das bestehende Fixturegate. Ohne das neue Argument ist die Grenze sofortig,
ohne echten Timer. Die Tests verwenden lokal reduceMotionOverride = false,
keine Änderung der Systempräferenz. Im tatsächlichen Willkommen-Sheet werden
der vorhandene Quickstartowner und die injizierte Inbox nur lesend angezeigt.

## Manuelle Geräteabnahme

1. App vollständig beenden und normal starten: kurze Markenüberblendung ohne
   Klappbewegung, Skalierung oder Haltephase; anschließend normale Bedienung.
2. Mit bereits aktivierter Systemeinstellung Bewegung reduzieren starten:
   keine Animation und keine künstliche Wartezeit. Die App verändert diese
   Einstellung nicht. Wechsel während der Überblendung ebenfalls prüfen.
3. Auf iPad zwei Fenster öffnen. Kein zweiter Ablauf; Startfenster während der
   Präsentation schließen. Verbleibendes und späteres Fenster dürfen nicht
   blockieren. Der enge Zeitbereich ist zusätzlich deterministisch unitgetestet.
4. Tabs wechseln und App mehrfach in Hintergrund/Vordergrund bringen: kein
   erneuter Splash, aktuelle Navigation und lokale Zustände bleiben erhalten.
5. Frühen Push mit und ohne noch erforderlichen Quickstart prüfen. Kein Ziel
   vor Freigabe; Quickstart bleibt bis zu seinem tatsächlichen Ende zuständig.
   Danach öffnet das passende Ziel. Vorhandene Rating-/Entwurf-/Checkpointwege
   zusätzlich als Regression prüfen; keine automatische Bewertungsabgabe.

Ohne Swift/Xcode/Simulator sind diese nativen Prüfungen hier nicht ausgeführt.
Die tatsächlich ausgeführten Quell-/Syntax-/Installer-/Rollbackprüfungen stehen
separat in VALIDATION.md des Lieferpakets; keine Laufzeitmessung wird behauptet.

## Committext

`feat(startup): gate one-time brand fade on actual animation completion`
