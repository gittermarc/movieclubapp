# TMC-RUECKBLICK-PR 08/09 · Die geprüfte Karte im richtigen Fenster teilen

Stand 20.12.2026 · filmfreaks · [Fachvertrag](../Contracts/YEAR_IN_REVIEW_CONTRACT.md)

## Ausgangspunkt

PR01 bis PR07 einschließlich FIX01 bis FIX03 liegen im Projekt vor.
Die 267 durch FIX03 geprüften Dateien stimmen überein. Das frühere
iPhone-Ergebnis 23/24 und die gezielte Wiederholung der letzten Methode
mit 1/1 sind zwei Läufe. Für PR08 werden beide Geräte neu geprüft.
Die PR07-Korrekturen an Importen, PNG, Accessibility und Scrollweg bleiben
erhalten. App, Targets, Scheme, Testplan, Einstellungen, Signing und
Deployment bleiben unverändert. Die neuen Quellen liegen in vorhandenen
synchronisierten Xcode-Ordnern.

## Vom geprüften Bild zur iOS-Freigabe

1. Im bestehenden Karteneditor erscheint „Karte teilen“ nur in der fertigen
   Vorschau. Die Taste verwendet dieselbe Darstellung wie „Auswahl ändern“.
   Die vollständige Textkontrolle bleibt erhalten. Ohne injizierten Presenter
   und Fensterbezug gibt es keine Freigabeaktion.
2. `YearInReviewShareTicket` hält die Öffnung über ihr Modell und das
   angezeigte Bild schwach. Generation, Karten-ID, Render-ID, Bedienrevision,
   Format, Layout, Profil und Inhalt müssen bei jeder Prüfung übereinstimmen.
   Die bestehende Prüfkette über `contentForPreview` und `snapshot` schließt
   Lesefehler, unpassende Aktivierung, falsche Revision und veraltete Tage aus.
   Der Rückblick beobachtet zusätzlich Ausfälle der lokalen Leseerlaubnis.
   Selbst Verlust und Wiederherstellung im selben MainActor-Durchgang
   verwerfen die Auswahl. Die übrigen Aufrufer der Stores bleiben unverändert.
3. `YearInReviewShareRoute` prüft die Statistiköffnung der Shell.
   `YearInReviewShareBackground` liefert die tatsächliche View der Taste.
   `YearInReviewShareSource` prüft Sichtbarkeit und ermittelt ihren Controller.
   `YearInReviewShareAnchor` merkt sich diesen Host und sein Fenster schwach.
   Bei Verlust entzieht er den Zugriff dauerhaft für diesen Versuch.
   Ein vorübergehender Wechsel zu einer Systemaktivität nach Montage darf
   die Anzeige überdecken. Es gibt keine Suche über globale Fensterlisten.
4. Die `YearInReviewShareSession` der bestehenden Vorschau reserviert über
   `register(isPresented: false)` einen freien Platz des lokalen
   `AppRatingHandoffCoordinator`. Sie prüft den Auftrag vor der Reservierung,
   nach dem Task-Wechsel, nach der Factory, beim Anzeigen und vor jeder
   Datenlieferung erneut. Verweigerte Anzeige endet über
   `cancelUnpresented`. Bei bestätigter Präsentation folgt
   `presentationDidMount`. Ein neuer Navigationswunsch sperrt den Anbieter
   und schließt nur die eigene Freigabe. Die Registrierung hält die Sitzung
   bis zur Rückgabe des Fensters. Die Sitzung referenziert den Koordinator
   schwach.
5. `YearInReviewShareItem` registriert bei einem `NSItemProvider` genau
   `UTType.png` mit dem Namen `Filmjahr-<Jahr>.png`. Es hält nur die
   unveränderten Vorschau-Daten, den neutralen Namen und eine schwache
   Berechtigungsabfrage. Das MainActor-Modell prüft die Erlaubnis. Der
   Provider kennt keine Stores, Profile, Rohmodelle oder Empfänger. Er
   erzeugt weder eine Datei noch eine Bildkonvertierung. Der Widerruf
   trennt die Daten auch von einem noch gehaltenen Provider.
6. `YearInReviewSharePresenter` trennt Factory, Darstellung und Ereignisse.
   Die Live-Wurzel bietet `liveIfPermitted` an. DataSafety sperrt zusätzlich
   Factory, Systemaufruf und verzögerte Live-Ausgabe. `YearInReviewSystemShare`
   verwendet `UIActivityItemsConfiguration(itemProviders:)` und
   `UIActivityViewController(activityItemsConfiguration:)`. Auf dem iPhone
   öffnet sich ein Blatt. Auf dem iPad verfolgt der Popover-Anker die
   Tastengeometrie bei Drehung und Größenwechsel (`sourceView`, `sourceRect = .null`).
7. Das erste Systemergebnis sperrt den Abruf. Das tatsächliche Ende ergibt
   sich aus dem Präsentationsdelegate oder aus der beendeten UIKit-Beziehung
   nach dem Übergang. Ein Beobachter in der Dialog-View erfasst das Entfernen
   auch ohne Activity-Callback. Eine abgebrochene Geste oder abgelaufene
   Wartezeit genügt nicht zum Freigeben. Erst `didDismiss` gibt eine montierte
   Registrierung zurück. Bei fehlendem Ergebnis bleibt höchstens die ID für
   eine späte Fehlermeldung. Ein neuer Versuch oder eine Entwertung löscht
   sie. Abbruch bleibt still. Ein technischer Fehler lässt die gültige
   Vorschau für einen erneuten bewussten Tipp stehen.

Die Reservierung entspricht dem Schutzprinzip der Kalenderkopie.
Es gibt keine EventKit-Abhängigkeit, keinen Aufruf eines globalen
Kontextwechsels und keine neue Warteschlange. Push, Erinnerung und erneuter
Clubaufruf nutzen ihre bisherigen Übergaben. Andere Fenster behalten ihre
Bewertungen und die Pflicht, offene Entwürfe vor einer Navigation dauerhaft
zu sichern. Gruppeneinladungen, CloudKit-Freigaben und Datenformate bleiben
unberührt. Es gibt keinen Empfänger- oder Aktivitätsverlauf. Bereits
ausgehändigte Daten entziehen sich der Kontrolle der App.

## Testzuordnung

Nur Debug-Simulator mit DataSafety und lokalen Ressourcen. Die gemeinsame
synthetische Historie und die bestehenden Modellhilfen liefern die Zeit,
Gruppe, Profile und Bewertungen. `YearInReviewShareProbe` trennt Anzeige,
Abruf, Ergebnis und Ende. `YearInReviewLocalReceiver` prüft im isolierten
Rückblick der Shell über den echten Provider typisierte Bytes. Die Meldung
„PNG lokal geprüft“ gibt es ausschließlich in diesem Testpfad.

| Suite | Neu | Prüffälle |
| --- | ---: | --- |
| YearInReviewShareItemTests | 3 | Beide Perspektiven mit Titel und Mittel, vollständiger Bytevergleich, unveränderter Renderauftrag, Typ, Anzahl, Dateiname, später Abruf, Widerruf, gesperrte Systemfactory und Live-Daten, lokaler Empfänger |
| YearInReviewShareSessionTests | 6 | Fehlendes Bild, Renderphase, alter Bedienstand, Doppeltipp, keine oder doppelte Completion, verspätete Fehler, interaktives Ende, Ablehnung, erneuter Tipp, Ankerverlust, Inaktivität |
| YearInReviewShareStoreTests | 9 | Reparatur vor Montage, Gruppe und Profil A → B → A, Kader, Filme und Backlog, kurzzeitiger Cache-, Journal- und Kontextverlust, Tag, Zone, Jahr, Perspektive, gleichwertiger Neuentwurf |
| YearInReviewShareWindowTests | 2 | Getrennte Fenster und Aufträge, Wechsel der verfügbaren Fläche, sichtbare Taste und endgültiges Entfernen des Ankers |
| YearInReviewShareHandoffTests | 4 | Push mit zwei Fenstern und fehlgeschlagenem Entwurfscheckpoint samt Wiederholung, belegte Bewertung, Erinnerung vor Montage, erneuter Clubaufruf |
| YearInReviewShareUITests | 2 je Gerät | „Unser Jahr“ mit 5 Filmen und „Mein Jahr“ mit 4, März und Thriller, maximale Schrift, Kontrolle der vollständigen Fassung, expliziter Tipp, lokaler Beleg, Korrektur |

Die vollständigen Kennungen stehen in der Beilage `UNIT_AUSWAHL.txt`.
Die Regressionen umfassen `MovieNightCalendarPresentationTests`,
`MovieNightCalendarReservationTests`, `MovieNightCalendarWindowHandoffTests`,
`AppRatingHandoffCoordinatorTests`, `DataSafetyHostedXCTestTests` und
`DataSafetyLiveServiceGuardTests`. Die UI-Auswahl erhält die bisherigen
24 iPhone- und 18 iPad-Methoden einschließlich FIX03 und ergänzt pro Ziel
beide Freigabewege. Keine bestehende Assertion und kein Timeout wurde geändert.

## Abgrenzung und offene Abnahme

Die statische Prüfung ersetzt keinen SDK-Build. Offen sind die native
Kompilierung einschließlich Warnungsvergleich, Unit 2.866 mit 313 gezielten
Methoden, die vollständigen UI-Bäume iPhone 26 und iPad 20 sowie Laufzeit-,
Sprach- und CFPreferences-Befunde je Ziel. Die tatsächliche Systemoberfläche
ist von den automatisierten Tests ausgeschlossen.

Separat mit ausschließlich synthetischen Inhalten in einer normalen
App-Sitzung kontrollieren. Auf dem iPhone das Blatt abbrechen, anschließend
erneut öffnen. Auf dem iPad die Verankerung in zwei Fenstern und bei Drehung
prüfen. Für „In Dateien sichern“ einmal bewusst einen lokalen Ordner wählen,
eine PNG, Abmessungen, neutralen Namensvorschlag und sichtbare Inhalte
prüfen. Keine Freigabe an Dritte. Beide Perspektiven, Bildqualität und
VoiceOver separat kontrollieren. Details und Rücknahme in der Mac-Anleitung.

PR09 bleibt der gemeinsamen Abschlussabnahme vorbehalten.
