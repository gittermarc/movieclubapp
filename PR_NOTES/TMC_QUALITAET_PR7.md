# TMC-QUALITAET – PR 7/7

Personen werden bei aktuellem Bedarf nach 30 Tagen erneut gelesen; Fehler
sperren sechs Stunden. Exakte Grenzen zählen als abgelaufen. Verwendbare letzte
Werte bleiben für die sofortige lokale Statistik erhalten, auch bei Fehlern.
Echte Null, fehlender Wert, erfolgreiche Beobachtung und Fehlversuch sind
getrennt. Der bestehende Persistenzkey liest alte Records rückwärtskompatibel.

Datierte neuere Beobachtungen dürfen Werte auch senken. Alte oder wiederholt
gelesene Credits verlängern keine Frist. Unbekannt datierte Quellen ergänzen
nur fehlende last-known-Werte. Bulk-Seeds validieren und publizieren/persistieren
gesammelt. Vollständige Detailcaches, Coordinator und die bereits vorhandenen
Cast-/Goalsnachläufe reichen ihren ursprünglichen Zeitpunkt bis zum Store weiter.

Eine gemeinsame FIFO startet höchstens sechs tatsächliche Personrequests;
gleiche IDs teilen abwartbare Arbeit. Abbruch beendet nur den eigenen Consumer.
Flightkennung und Personversion erhalten inzwischen angenommene neuere Seeds
auch bei späterem altem Fetchfehler. Filmnachläufe und Planung behalten ihre
eigenen bisherigen Budgets.

StatsPopularityClient hat dieselbe injizierbare lokale Storegrenze wie der
Liveadapter und beurteilt Vollständigkeit über Frische/Fehler. Die bestehende
Pipeline, lokale Erstpublikation, PendingOrder, Häufigkeitsgleichstände am
50. Rang und sämtliche Kontext-/Generationsprüfungen bleiben erhalten.

Neue isolierte Tests stehen unter filmfreaksTests/PersonPopularity sowie in
StatsPopularityFreshnessTests, MovieMetadataPopularityProvenanceTests und
OptionalTailPopularityProvenanceTests. Vorhandene Metadatenfixtures bekommen
ausschließlich den zusätzlichen Herkunftsparameter; Assertions bleiben erhalten.
Projekt-/Scheme-/Signing-/Deployment-/CloudKit-/Sprach-/Concurrencykonfiguration
und PR 1–6 werden unverändert erhalten.

Die sieben Qualitäts-PRs sind im Quellstand umgesetzt. Swift/Xcode fehlen in
dieser Umgebung. Native Builds, Warnungsprüfung, Unit-/UI-Ausführung und
Geräte-/VoiceOver-/Mehrfensterabnahme bleiben offen. Durchgehender nativer Weg:
SERIES_ACCEPTANCE.md. Die tatsächlichen Quell-/Installer-/Paketchecks stehen in
VALIDATION.md des Lieferpakets. Kein gemessener Performancegewinn wird behauptet.

Committext:

    fix: enforce person freshness and coalesce shared popularity requests
