# Betriebsmodus, Erkennung und Testisolation

## Prozessgrenze und Besitz

`DataSafetyRuntime.prepareForAppBootstrap()` erfasst die Startentscheidung, bevor `filmfreaksApp` den Delegate-Adaptor und den Appzustand einrichtet. Delegate, `FilmfreaksAppState` und die direkt konstruierbare Liveumgebung prüfen diese Grenze zusätzlich selbst. Isolierte Starts erhalten keine Liveumgebung. Die Entscheidung öffnet weder Defaults noch Dateien und erzeugt keinen CloudKit-Container.

`DataSafetyRuntimeEvidence` enthält injizierbare Erkennungsdaten. Der reine Klassifikator liefert einen Betriebsmodus (`application`, `testing`, `preview`) und einen festen Grundcode. Eine prozessweit besessene, durch einen Lock geschützte Policy behält die Startentscheidung. Sämtliche vorhandenen Zugänge über `requiresIsolation`, `allowsLiveServices` und `defaults` verwenden dieselbe Policy.

Die Runtime besitzt keinen Benutzer-Override und keine Freigabe nach Buildkonfiguration. Debugstarts können normale Appstarts sein; Tests und Previews bleiben gesperrt. Testtarget-Abhängigkeiten, Scheme und Buildkonfiguration werden nicht verändert.

## Aktive Nachweise und passive Verfügbarkeit

Explizite Shell-/Bewertungs-Fixtureargumente, der explizite isolierte Testhost und aktive Preview-/Swift-Testing-Flags sind Startnachweise. Boolean-Flags werden nach ihrem Wert ausgewertet: fehlend, leer, `0`, `false`, `no` oder `off` aktivieren keine Isolation. Pfadmarker benötigen die zu ihrem Zweck passende Testkonfiguration beziehungsweise Testbundleadresse; eine Sitzungskennung muss eine UUID sein. Die Nachweise und ihre Grundcodes stehen im Klassifikator und in `DataSafetyRuntimeReason`.

Eine lediglich auffindbare XCTest-Klasse oder ein geladenes XCTest-/Testing-Framework ist kein aktiver Testnachweis. Weder allgemeine Debug-/Entwicklungswerkzeugmarker noch beliebige Argumente mit ähnlichem Namen oder einem `xctest`-Teilstring aktivieren den Testmodus. Ein geladenes Testbundle benötigt dagegen ein tatsächlich geladenes ausführbares `.xctest`-Bundle mit passender Bundlemetadaten-/Executable-Zuordnung; eine bloß ähnlich benannte Ressource genügt nicht.

Hosted-Tests müssen bereits beim Appbootstrap durch ihre Startnachweise gesperrt sein, bevor ihr Testbundle möglicherweise nachgeladen wird. Der echte Hosttest prüft deshalb sowohl die ursprüngliche Startentscheidung als auch die früh festgehaltene Bootstrapentscheidung und `FilmfreaksAppState().live == nil`. Ein erst während des Testcodes isolierter Zustand würde diese Prüfung nicht erfüllen. Diese Apple-SDK-Prüfung ist hier mangels Xcode noch nicht ausgeführt; sie bleibt Voraussetzung für die lokale Abnahme mit dem vorhandenen Scheme.

## Stabilität und spätere Sicherheitsprüfung

Passive Frameworkänderungen verändern weder Servicefreigabe noch Defaults-Suite, Dateipfadzuordnung oder Fixtureauswahl. Die normale App bleibt bei ihren bisherigen produktiven Ressourcen. Diese Änderung migriert, löscht oder überschreibt keine gespeicherten Daten.

Ein später belastbar erkannter aktiver Test oder Preview aktiviert ausschließlich in Richtung Isolation eine dauerhafte Sicherheitssperre. Der ursprüngliche Startgrund bleibt zur Unterscheidung erhalten. Neue Runtime-Ressourcenauflösungen verwenden dann den isolierten Bereich, und weitere Live-Servicezulassungen werden verweigert. Ein anschließendes Verschwinden des Markers hebt die Sperre nicht auf. Das ist keine rückwirkende Migration bereits erzeugter Storeobjekte oder bereits begonnener Betriebssystemoperationen. Die frühe Testhostprüfung bleibt deshalb zwingend.

Die CloudKit-Liveadapter prüfen die Runtime vor neuen Servicezugriffen, auch wenn sie bereits vor einer späten Sperre erzeugt wurden. Rein lesende Routingberechnungen und injizierte lokale Transportschnittstellen bleiben unabhängig ausführbar. TMDb, Bilder, Gruppenprüfung, Push, Sharing und Berechtigungszugänge behalten ihre vorhandenen Sperren. Dieser PR führt keine weitere Start-/Refreshkoordination ein.

Die beiden UI-Fixtures verwenden dieselbe unveränderliche Fixtureauswahl und Defaults-Suite wie die Runtime. Sitzungsspezifische UUIDs bleiben über Appneustarts erhalten; ohne gültige Sitzungskennung wird eine prozessbezogene isolierte Sitzung verwendet. Bei gleichzeitig angegebenen Fixtureargumenten gilt eindeutig die Bewertungs-Fixture, passend zum bestehenden App-Root. Andere Test-/Preview-Fixtures besitzen weiterhin eigene Ressourcen und räumen nur diese auf.

## Lesbare Diagnose und Syncstatus

`DataSafetyIsolationError.liveServiceDisabled` enthält den festen, verständlichen Klassifikationsgrund samt Code. Die bestehende Gruppenfehleranzeige kann ihn dadurch ohne Debugger vollständig anzeigen. Ein bereits beim Start isolierter Prozess zeigt eine kleine rein lesende Sperransicht ohne Domain-Stores. Weder Anzeige noch Fehlermeldung enthalten Prozessumgebungen, rohe Markerwerte, Pfade, Sitzungskennungen oder Zugangsdaten. Es gibt keinen Diagnoseexport.

Gruppenprüfung und Domain-Syncstatus bleiben getrennt. Ein früher erfolgreicher Domain-Sync bestätigt keine aktuelle Gruppenprüfung. Pending-Zähler, Writer, Outboxes, Gruppen-/Profilwahl, CloudKit-Routing, Subscriptions, Berechtigungen und Bewertungscheckpoint-/Close-Verträge werden nicht neu definiert.

## Nachweis und Grenze

Die [Festlegungstests](../PR_NOTES/TMC_ABSTIMMUNGEN_PR05.md) verwenden die bestehenden isolierten Planungs- und Einladungsdaten, Testuhren, kontrollierte Schreibzugänge und lokalen Persistenzkopien. Die UI geht über dieselbe Auswahl und Bestätigung wie die App. Die Offline-Prüfung lässt einen angenommenen lokalen Antwortbeleg erkennen und die fehlende verbindliche Übernahme gesperrt. Keine neuen Schalter, Systemsprachänderungen oder Live-Cloud-Zugriffe.

Der [Antworttest](../PR_NOTES/TMC_ABSTIMMUNGEN_PR04.md) verwendet dieselbe isolierte Phase `poll-invitation`. Der ausschließlich im Debug-Simulator gebaute Nachweis liest die echte Publikation, die Folge eigener Antwortbelege einschließlich leerer Rücknahme und die wiederhergestellte lokale Warteschlange. Die Prüfung umfasst zwei Neustarts ohne Netz und ohne Live-Dienste. Sie schreibt keine Testantwort am Editor vorbei. Hosting verwendet flüchtige DisplaySettings in der geprüften Testlaufzeit. Das Fokusfenster wartet auf den vollständigen UIKit-Erscheinungsübergang.

Für die [Einladungsprüfung](../PR_NOTES/TMC_ABSTIMMUNGEN_PR03.md) ist die Phase `poll-invitation` auf die bestehende isolierte Debug-Simulatorumgebung ohne Live-Dienste begrenzt. Erst nach der normalen Vorbereitung wird der bestehende Filmabend-Synchronisierer mit Sitzungsjournal angebunden. Netzwerk, Routing und automatische Übertragung sind gesperrt. Die Oberfläche der Testumgebung liest IDs, Anzahl und Warteschlangenstatus aus dem tatsächlichen Store. Ein Neustart verwendet dieselben Sitzungsdateien. In der produktiven Erstellung gibt es keine Sonderaktion für Tests.

Für die [Kalenderauswahl](../PR_NOTES/TMC_ABSTIMMUNGEN_PR02.md) verwenden Unit- und Hostingtests die injizierte Uhr, transiente Darstellungseinstellungen und die bestehende isolierte Testumgebung. Die UI-Tests für die Monatsliste verwenden die vorhandene Größensteuerung des Planungshosts. Die Kalenderwoche und der Tag in der Planungszone sind unabhängig von der Gerätezone.

Die [Prüfungen der Terminzeiten](../PR_NOTES/TMC_ABSTIMMUNGEN_PR01.md) verwenden explizite Zeitzonenwerte und vorhandene isolierte Uhren. Für den UI-Weg bleiben die lokalen Planungsdaten und die bestehende Auswahl des Testhosts maßgeblich. Die Prüfungen ändern weder die Gerätesprache noch die Systemzeitzone und benötigen keinen weiteren Startschalter.

Reine Tests injizieren Werte und kontrollierte Folgen von Erkennungsdaten in eigene Policies. Sie verändern keine Prozessumgebung und öffnen keine produktiven Defaults oder Dateien. Reale Host-, Service- und Persistenzisolationsprüfungen bleiben zusätzlich erhalten. Der geänderte Gerätebefund muss mit demselben installierten Build über Xcode und anschließend ohne Debugsitzung vom Homescreen lokal bestätigt werden. Welches einzelne alte Erkennungssignal auf dem Gerät ausgelöst hat, ist weiterhin nicht nachgewiesen.

## TMC-FILMJAHR PR01 · Bildquellen der Rückblicköffnung · 21.12.2026

Der Standard für die Bildabhängigkeit ist eine leere lokale Quelle. Die isolierte Shell, die Messwurzel mit direkter Modellöffnung und Vorschauen benötigen keinen produktiven Cache. Tests injizieren ausschließlich eigene Quellen und temporäre Verzeichnisse. Nur die Livewurzel bindet die Produktionsabhängigkeit. Sie löst die beiden lokalen Cachezugänge erst bei zugelassenem Bedarf nach Prüfung der Laufzeit auf. Die Bildquelle prüft die Freigabe auch im Metadaten-Actor unmittelbar vor dem Dateizugriff. Ein späterer Wechsel in die Isolation entwertet den bisherigen Anzeigeauftrag. Der lokale Bildpfad löst in keinem Betriebsmodus einen Download aus.

[Prüfungen im isolierten Host](../PR_NOTES/TMC_FILMJAHR_PR01.md)

## Filmjahr · PR02 · Isolierte Szenenprüfung · 21.12.2026

Der Durchlauf verarbeitet die bereits berechneten Kennzahlen der lokalen Jahresauswertung und nutzt ausschließlich gebündelte Gestaltungsmittel. Er fragt keine externen Bilder an. Die UI-Tests verwenden die bestehende isolierte Shell mit synthetischer Historie. Der vorhandene lokale Empfänger prüft die Freigabe. Die neun benannten App-Aufnahmen je Gerät bleiben als lokale Testanlagen erhalten. Der Prüfstarter exportiert nur diese Motive in den lokalen Bilderordner. Die Ergebnis-ZIPs enthalten die Sollauswahl und den gefilterten Prüfbericht. Screenshots, Rohprotokolle, Systemsprachen und produktive Daten gehören nicht in die ZIPs.

## Filmjahr · PR03 · Poster und isolierter Bildnachweis · 21.12.2026

Die Livewurzel verwendet weiterhin die injizierte Bildquelle. Vor lokalem Produktivzugriff und explizitem Posterabruf prüft der Adapter `DataSafetyRuntime.allowsLiveServices`. Die leere Quelle startet für die Darstellung weder Bildkatalog noch Bildarbeit. Das gilt auch für die Messwurzel v1. Die Vorschau der Jahreskarte erhält keinen Posterzugriff.

Im Debug-Simulator erlaubt die bestehende isolierte Jahres-Shell zusätzlich genau eine der Optionen `-shell-ui-year-posters` oder `-shell-ui-year-missing`. Nur Kopien der datierten Testfilme erhalten synthetische Pfade. Beide Quellen zeichnen eigene Motive im Speicher. Die zweite stellt sie erst nach Tipp über den isolierten Testadapter bereit. Getrennte Zähler messen lokale Nachschläge und ausdrückliche Anforderungen. Es gibt keinen Zugriff auf Live-TMDB, produktive Caches, Benutzerdateien oder die Designreferenzen im Projekt. Die Fensterprüfung kann die drei Abrufzustände ohne Bildquelle darstellen. Sie liefert keine produktive Freigabe.

## Filmjahr · PR04 · Isolierte Club-Szenen · 21.12.2026

Die PR03-Testquelle zeichnet weiterhin nur synthetische Poster. Varianten im Debug-Simulator verändern ausschließlich die Kopien der ausdrücklich gestarteten Jahres-Fixture. Die Varianten decken gleiche Titel, gemeinsame Motive, mehrere Genrezuschreibungen, unbekannte Genres, fünf gleichauf Führende, einheitliche Noten und ungerundete Werte ab. Die Erstposition im isolierten Durchlauf ist fest. Eine Wiederholung wechselt auch hier zur nächsten Position. Der isolierte Host gibt kein haptisches Feedback aus.

Eine gesonderte Testvariante hält die fertig gezeichnete Antwort im Speicher, bis der UI-Test nach einer Datenänderung die Rückgabe auslöst. Kein automatischer Abruf und kein Zugriff auf den produktiven Bildcache sind dazu erforderlich. Die alten Historien und die Referenzmotive bleiben unverändert. 25 benannte Aufnahmen je Gerät verbleiben lokal. Die Ergebnis-ZIPs enthalten die gefilterte Auswertung und die Sollauswahl.

## Filmjahr · PR 05/09 · Profil, Antwort und Bild · 22.12.2026

Erst der ausdrückliche Wechsel zu „Mein Jahr“ erlaubt die persönliche Berechnung. Die vorhandene Profilprüfung bestimmt UUID und Aktivierung. Bericht, Kalender und Szenen werden gemeinsam übernommen. Öffnung, Generation, Gruppe, Stichtag, Zeitraum, Jahr, Revision und Profil müssen gültig sein. Solange das Ergebnis fehlt, werden keine Clubbelege als persönliche Szene eingesetzt. Eine Profilwahl allein erfordert keinen neuen Clubbericht.

Bei Profilverlust und beim Wechsel A → B → A verlieren alte Aktionen, Antworten und Bildaufträge ihre Gültigkeit. Verspätete Werte und Fehler bleiben verworfen. Bei geänderten Namen gilt das erneut aufgelöste Verzeichnis. Jedes Fenster behält seine eigene Öffnung und Jahreswahl. Der Tipp verbleibt als flüchtiges Ergebnis im Durchlauf. Es gibt keinen Schreibweg zu Bewertung, Entwurf, Journal, Defaults, CloudKit oder Tracking.

Die persönliche Bildauswahl verwendet die bisherige Posterbindung und die eigenen Filme. Für Filmzwillinge werden weder Bilder noch Kontaktdaten abgerufen. Testprofile, Namenswechsel, lokale Poster und steuerbare späte Antworten verwenden ausschließlich die isolierten Testwege. Tests und Vorschauen erhalten keine produktiven Caches, Dienste, Systemfreigaben oder Nutzerdateien.

## Filmjahr · PR 06/09 · Porträts und ausdrückliche Bildaktion · 22.12.2026

Die Bildbühne darf in der persönlichen Abspannszene zuerst nur die für diese Öffnung geprüften Rollen und eigenen Filme lokal lesen. Sichtbarwerden, Blättern, Auswahl, Rückkehr und ein Cachefehler erlauben keinen Netzabruf. Der Hinweis vor „Fehlende Bilder laden“ nennt die tatsächlich benötigten Personen-IDs, soweit kein brauchbarer Pfad vorliegt. Eine Freigabe gilt einmal für die aktuelle Auswahl. Der Live-Adapter prüft DataSafety und Abbruch beim Dienstzugriff. Er übernimmt nur einen zur angefragten ID passenden Profilpfad. Weder Namenssuche noch Online-Aktualisierung der Filme, der Credits oder der Popularität gehören zur Aktion.

Die bestehende Warteschlange erlaubt höchstens zwei gleichzeitige Arbeiten je Öffnung einschließlich lokaler Leser und auslaufender Abbrüche. Eine Personenabfrage und ihr nachfolgender Bildabruf teilen einen Platz. Gleiche Personen-IDs werden zusammengefasst. Kein Fehler löst eine automatische Wiederholung aus. Es gibt keinen dauerhaften Porträtindex. Für Bilddateien gilt weiterhin der vorhandene Bildcache.

Für jede Aktion und sichtbare Übernahme gelten Öffnung, Leserecht, Gruppe, Revision, Stichtag, Jahr, Perspektive, Profilaktivierung und aktuelle Szenenauswahl. Veraltete Werte, Fehler und Ladeaktionen verfallen auch nach A → B → A. Nur bereits fertige Porträts dürfen beim Wechsel der Person oder Plakatseite innerhalb derselben Rolle mit identischem Kontext, Belegen und Bildmaß unmittelbar weiterverwendet werden. Die Weitergabe umfasst keine Berechtigung und keinen zurückgestellten Abruf.

Die visuellen Testvarianten verwenden ausschließlich synthetische Daten, injizierte lokale Bildantworten und kontrollierte Freigaben. Die bisherigen Sperren für Produktivdienste, produktive Caches, Nutzerdaten und Systemfreigaben bleiben auch in Tests und Vorschauen verbindlich.

## Filmjahr · PR 07/09 · Lokale Kartenmotive · 22.12.2026

Die bestehende Öffnung erhält die Quellenprüfung über YearInReviewCoverPolicy. Im Standardfall wird kein fremdes Poster zur Weitergabe zugelassen. Eine zugelassene Quelle liefert eine stabile Freigabe für eine Film-UUID und genau einen Posterpfad. Vor Austausch oder Entzug widerruft sie die bisherige Freigabe synchron. Eine spätere Freigabe erhält eine neue Identität. Weder der lokale Bildbesitz noch die gesonderte Ladeaktion der Story begründen eine Erlaubnis zur Weitergabe.

Erst die angeforderte Vorschau mit gewähltem Cover darf den Jahresbeleg der aktuellen Perspektive und die vorbereiteten lokalen Pixel prüfen. Der Leser nutzt die bestehende Warteschlange mit insgesamt höchstens zwei gleichzeitigen Arbeiten je Öffnung. Ein auslaufender Abbruch zählt bis zum tatsächlichen Abschluss weiter. Weder alternativer Pfad aus den Filmdetails noch Namenssuche, Netzabruf, eigener Cache oder Speicherung der Motivwahl sind zulässig. Keine Wiederholung ohne erneute Aktion.

Der Besitzer prüft vor jeder Übernahme und vor Übergabe der Bytes erneut Auftrag, Bedienstand, Motiv und Kontext. Abbruch, Entzug und Wechsel sperren alte Ergebnisse und Fehler einschließlich verspäteter Lieferungen. Eine bereits erzeugte PNG ist kein Berechtigungsnachweis. Die Bereinigung entfernt fremde Bildmetadaten. Für Tests und Previews gelten weiter die bestehenden DataSafety-Sperren. Nur explizit eingerichtete isolierte Varianten dürfen ein eigens gezeichnetes lokales Motiv freigeben. Die Übergabe erfolgt dort ausschließlich an den lokalen Testempfänger.

## Filmjahr · PR 08/09 · Bildformat und Fensterbindung · 22.12.2026

Das Format ist eine flüchtige Entscheidung im Kartenauftrag der ursprünglichen Öffnung. Jedes Fenster beginnt mit 4:5. Beide Formate verwenden dieselben lokalen Motivquellen, dieselbe Prüfung der Freigabe und denselben seriellen Rasterworker. Beim Formatwechsel entfallen Leser, Renderauftrag, alte Bedienaktionen und noch nicht ausgegebene Daten der vorherigen Vorschau. Die Rückkehr zu denselben Werten erteilt keine neue Berechtigung. Es gibt keine spekulative zweite PNG, Hintergrundveröffentlichung oder dauerhafte Formatablage.

Der bestehende Weg über YearInReviewShareRoute und den fenstergebundenen AppRatingHandoffCoordinator gilt auch für 9:16. Am sichtbaren Quellbutton, vor der Montage und beim Abruf sind Öffnung, Leserecht, Sitzung und erforderlicher Fensterzustand zu prüfen. Nach Montage kann iOS die Quelltaste verdecken oder das Fenster vorübergehend inaktiv machen. Die Zuordnung zu Quelle, Host und Auftrag bleibt erforderlich. Ein Entzug sperrt den Anbieter sofort. Das tatsächliche Ende einer montierten Präsentation gibt die Reservierung frei.

Automatisierte Versuche bleiben auf den isolierten lokalen Empfänger mit synthetischen Daten beschränkt. Es gibt weder echte Ziel-Apps noch eine Übergabe an Produktivdienste in Tests und Vorschauen. Der Sammlungsexport und die Übernahme von Bewertungsentwürfen behalten ihre eigenen Zugriffsregeln.

## Filmjahr · PR 09/09 · Lokale Gesamtabnahme · 22.12.2026

Nur im isolierten Simulator darf der persönliche UI-Durchlauf die Testvarianten für Plakate, Abspann und das eigene Flut-Plakat gemeinsam verwenden. Dafür müssen unter den Shell-Optionen genau die vier Schalter für Jahresrückblick, lokale Plakate, Credits und Testkarte vorliegen. Das Recht bleibt auf die synthetische Film-ID und deren festen Pfad beschränkt. Die normale Motivfreigabe, die Basishistorie und die gesonderte Kontrolle für zurückgehaltene Personendaten bleiben unverändert.

Die Bildmessung setzt zusätzlich die Übersetzungsbedingung TMC_FILMJAHR_VISUAL im Debug-Simulator voraus. Sie verwendet temporäre, isolierte Speicherorte, künstlich gezeichnete Motive und einen lokalen Transport. Der Beobachter sieht ausschließlich die vom regulären Posteranschluss geprüfte Darstellung. Nur die definierten Zähler, Größen und Zeitwerte der Messung dürfen in den gefilterten Bericht. Ein Start der App, der reguläre Testplan und die v1-Messung aktivieren diesen Lauf nicht.
