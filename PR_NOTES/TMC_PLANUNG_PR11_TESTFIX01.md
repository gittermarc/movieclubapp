# TMC-PLANUNG-PR 11 – Testnachtrag 01

Der bestehende Test missingIDNoCriteriaFreshnessAndExplicitUnknownInclusion
verlangt für ältere Cachewerte den Hinweis keine aktuelle Netzprüfung. PR 11
hatte diesen Hinweis beim Umstellen der Metadatenbeschreibung entfernt.
Die Cachewerte bleiben älter und erneut ausdrücklich prüfbar; daher wird der
Hinweis im stale-Anzeigetext wiederhergestellt. Der vorhandene Projektor nennt
weiterhin den gespeicherten Zeitpunkt als Stand.

Nur eine Textzeile im Produktivcode geändert. Die Testdatei und ihre Assertions
bleiben bytegleich; keine Fachregel, Frischegrenze oder Netzwerk-/Cachepolitik
ändert sich. Appdaten, CloudKit-Schema/-rechte und Projekt-/Build-/Sprach- und
Concurrencyeinstellungen bleiben unverändert. Keine manuellen CloudKit-Schritte.

Nach Installation in Xcode MovieSelectionFilterTruthTests ausführen, besonders
missingIDNoCriteriaFreshnessAndExplicitUnknownInclusion. Zusätzlich den bisherigen
Testlauf erneut ausführen. Optional ältere lokale Prüfdaten anzeigen: Hinweis
keine aktuelle Netzprüfung, ausdrückliche Prüfbarkeit und Stand sind sichtbar.

Der Nutzer bestätigt Build und laufende App für die vorherige PR-11-Lieferung.
Hier fehlen Swift und Xcode; die native Testwiederholung nach diesem Fix ist
deshalb noch offen. Ausgeführte Checks stehen im Paket VALIDATION.md.

Commit: fix(planning): Hinweis für ältere Cachewerte wiederherstellen
