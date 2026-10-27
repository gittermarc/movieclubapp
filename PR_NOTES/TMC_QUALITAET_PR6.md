# TMC-QUALITAET – PR 6/7: begrenzte optionale Filmmetadaten

## Änderung

Der Movie-/Ratingspflichtread bestätigt weiterhin echte Reads und die bestehende
dauerhafte Baselineübernahme. Erst danach plant er den Castnachlauf ein, ohne
auf TMDb zu warten. CloudRefreshCompletion und passende Result-Wartende enden
auch bei gehaltenen Credits. Die zentrale Apprefresh-/Completion-/Poll-
Recoveryreihenfolge bleibt unverändert. Optionale Fehler erfüllen keinen
fehlgeschlagenen Pflichtread.

MovieStore besitzt kleine Cast-/Goalsnachlaufbesitzer für endliche Snapshots
und höchstens einen zusammengeführten wartenden Auftrag. Init und spätere
erfolgreiche Reads verwenden denselben Castbesitzer. Eigene Metadatenwrites
starten keine neue Arbeit. OptionalMovieMetadataService teilt Credits und
Goalsdetails in einer FIFO mit höchstens drei tatsächlichen Workern insgesamt;
gleiche Endpoint-/TMDb-Schlüssel teilen Transporte. Eine Task je Film vor einem
Semaphore wird nicht verwendet. Die vollständige Castmigration bleibt unabhängig
von der 20er-Grenze der expliziten Planungsanreicherung.

## Rechte und Schreibgrenzen

Vollständiger ursprünglicher MovieRatingWriteContext einschließlich activationID,
Runtime-ID, Routingrevision und Reparaturgeneration bleiben über Awaits erhalten.
Quellenrevisionen schützen ursprüngliche Listenlage, Gruppe, TMDb-ID und
Entfernen/Wiedereinsetzen. Eine eigene Castrevision schützt die ursprüngliche
Castbaseline auch bei zwischenzeitlichen Änderungen und Rückwechseln. Alte
Taskabschlüsse dürfen neue Besitzerzustände nicht löschen. Nicht abbrechbare
Transporte dürfen auslaufen und verlieren ihre alten Veröffentlichungsrechte.

Cast ergänzt ausschließlich Cast auf den aktuellen vollständigen Modellen;
erfolgreich leere Credits löschen keine Legacynamen. GoalsMetadataEnrichment
bleibt die Anwendungsgrenze für die angeforderten Genre-/Keyword-/Regisseur-
Felder. Neuere Zielfelder und alle übrigen Werte einschließlich Ratings,
Sichtungsdatum/-ort und Herkunft bleiben erhalten. Gebündelte Zuweisungen
verwenden weiterhin die vorhandenen didSet-/Dirty-Journal-/Persistenzgrenzen.
Es gibt keine Unterdrückung durch isApplyingCloudUpdate; Journalfehler bleiben
wirksam und werden nicht zum Erfolg erklärt.

## Wiederholung und Personenanschluss

Lokale Belege gelten je ursprünglicher Quelle und Endpunkt. Fehler erlauben
einen neuen Transport frühestens nach 15 Minuten, erfolgreiche Antworten
einschließlich leerer Credits nach 24 Stunden. Nur ein neuer äußerer Trigger
prüft die Grenze. Es gibt keine Timer, dauernden Retrys oder neue Cloudqueue.
Neue Quellenidentität entwertet den alten Beleg; passende noch laufende
Endpunktarbeit kann weiterhin geteilt werden.

Fehler, erfolgreich leere Credits und Details ohne sämtliche Goalsfelder samt
observedAt/retryAfter werden lokal
gespeichert; dieselbe Quellenidentität überlebt das erneute Laden derselben
Gruppe, Film-UUID und Liste. Dadurch starten Init und erneute Reads nach einem
Neustart keinen vorzeitigen Versuch. Quellen-/Listenwechsel und Entfernen/
Wiedereinsetzen erneuern die Quellen-UUID; eine neue Aktivierung allein erneuert
nur Veröffentlichungsrechte. Vollständige positive Film-/Credits-/Details-
Payloads oder Personenwerte werden nicht persistiert. Ein rekonstruierter
Leerbeleg enthält keine Crew- oder Personseeds. Vollständig für Goals leere
Details werden als minimale erfolgreiche Antwort ohne Genre-/Genre-ID-/
Keyword-/Keyword-ID-/Regisseurpatch und ohne Seeds rekonstruiert. Teilweise
gefüllte erfolgreiche Detailpayloads bleiben ausschließlich im RAM.
Der Livedienst öffnet Defaults
erst nach Runtimezulassung; Servicetests erhalten Speicher nur bei ausdrücklicher
Injektion einer isolierten ReceiptStorage.

Popularityseeds kommen aus Credits-/Detailsantworten ohne zusätzliche
Personrequests. Der tatsächliche Beobachtungszeitpunkt bleibt an der Antwort
und ihrer injizierbaren Seedübergabe erhalten. Der Liveadapter nutzt weiterhin
die bisherige PersonPopularityStore-Politik. Deren Frischeänderung gehört PR 7.

## Native Abnahme

1. Mit lokal injiziertem, gehaltenem Creditsrequest einen echten erfolgreichen
   Movie-/Ratingsrefresh starten. Baselinecommit, Ergebnis, passende Wartende
   und beendete Refreshflags vor Freigabe der Credits prüfen. Danach Credits
   freigeben und den optionalen Patch prüfen. Fehlgeschlagene Pflichtreads
   müssen weiterhin fehlschlagen.
2. Viele Watched-/Backlog- und Goalsziele sowie parallele Trigger/Fenster
   verwenden. Insgesamt höchstens drei tatsächliche Credits-/Detailsaufrufe
   halten; gleiche Endpoint-/TMDb-Schlüssel müssen einen Transport teilen.
   Mehr als zwanzig Legacyziele müssen vollständig verarbeitbar bleiben.
3. Kontext-/Runtime-/Routingrundlauf und Reparatur während gehaltener Antworten
   prüfen. Danach neue Sitzung starten und den alten Task zuletzt beenden:
   kein alter Patch und kein Löschen des neuen Besitzerzustands.
4. Löschen/Wiedereinsetzen, Listenwechsel, TMDb-Wechsel sowie neuere Castdaten
   während des Fetchs prüfen. Ratings, Datum/Ort, Herkunft und weitere Felder
   ändern und die vollständigen aktuellen Modelle nach Anwendung vergleichen.
   Goals darf nur seine angeforderten unveränderten Zielfelder ergänzen.
5. Journalfehler, erfolgreiche leere Credits und Fehlerbelege prüfen. Vor
   15 Minuten beziehungsweise 24 Stunden darf kein weiterer Transport starten.
   An der Grenze braucht es einen neuen äußeren Trigger. Neue Quellenidentität
   muss alte Belege entwerten; Belegwiederverwendung erhält observedAt.
   Die Grenzen zusätzlich nach tatsächlichem Store-/Serviceneustart prüfen;
   ebenso die 24-Stunden-Grenze vollständig für Goals leerer Details.
   vollständige positive Antworten dürfen dabei nicht wiederhergestellt werden.
6. Neue OptionalMovieMetadata-/Cast-/Goalsprüfungen, bestehende CoordinatedRefresh-,
   CloudRefreshCompletion-, Ratingrefresh-, Presence-, CacheRecovery-, Goals-,
   Completion- und Pollregressionen ausführen. Danach vollständige Unit-/UI-
   Suite und Debug-/Release-Build samt Warnungen mit dem unveränderten Scheme
   filmfreaks. Auf dem Gerät Refresh und Goals bei langsamer/offliner
   TMDb-Verbindung sowie Gruppenwechsel prüfen.

Tests verwenden ausschließlich lokale Ressourcen und injizierte Dienste,
Zulassungen, Uhren und Seedsinks. Ohne Injektion erhalten isolierte Starts keine
Livezugriffe. In dieser Umgebung fehlen Swift und Xcode; native Builds,
Warnungsfreiheit, Testausführung und Geräteabnahme bleiben offen. Tatsächlich
ausgeführte Quell-/Paket-/Installerprüfungen stehen in VALIDATION.md im Paket.

PR 1–5, DataSafety und die jüngste Warnungsbereinigung bleiben erhalten. Keine
CloudKit-Schema-, Projekt-, Scheme-, Signing-, Deployment-, Sprach- oder
Concurrencyänderung und keine Cloudmigration erforderlich.

## Committext

perf(metadata): bound optional film enrichment outside required refresh
