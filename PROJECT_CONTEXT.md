# PROJECT_CONTEXT.md

## TMC-FEINSCHLIFF-PR 4/7 – Entdecken reihenweise laden und aktualisieren

Dieser Abschnitt ersetzt den bisherigen Gesamtabschluss-/Revalidierungsablauf der Discovery. PR 1–3 und die aktuellen separaten Runtime-, App-Refresh- und Gruppenerkennungsverträge gelten weiter.

- Der aktive Pfad verwendet `MovieDiscoveryClient` mit einem endlichen, injizierbaren Ereignisstrom je Verbraucher. `loading`, `cached`, `loaded` und `failed` werden nach `MovieDiscoveryShelfKind` veröffentlicht. Jede fertige Reihe erscheint sofort. Die sechs bisherigen Arten, ihre kanonische Reihenfolge und ihre IDs bleiben fest; auch leere, wartende und fehlgeschlagene Reihen besitzen einen eigenen Platz und Status.
- `MovieDiscoveryShelfLoader` liest geeignete Cachewerte vor einem Netzwerkabschluss und verwaltet ausschließlich Discoveryarbeit. Maximal zwei Regalabrufe laufen gleichzeitig, einschließlich aller Fenster und des kompatiblen Servicezugangs. Gleiche öffentliche Cachekeys teilen einen laufenden oder wartenden Abruf. Die vorhandenen bis zu drei personalisierten Seedabrufe und der bestehende Similar-Fallback bleiben innerhalb dieses einen Platzes seriell. Ein einzelner Verbraucherabbruch entfernt seinen Bezug; wartende Arbeit ohne Verbraucher entfällt, laufende gemeinsame Arbeit behält ihren Platz bis zum tatsächlichen Abschluss und darf den neutralen Cache befüllen.
- Frische positive und negative Einträge schließen ihre Reihe ohne Netzwerk ab. Veraltete brauchbare Einträge erscheinen sofort und werden gezielt revalidiert. Fehlende, abgelaufene oder unbrauchbare Einträge werden nicht als aktuelle Daten veröffentlicht. Bei Fehlern wird die Brauchbarkeit des Fallbacks erneut geprüft. Persistierte `MovieDiscoveryResponse`-/Metadatenpayloads, Cachekeys, API-Endpunkte, TTLs, Seedwahl, Ranking, Filter, Anbieterpräferenzen, Limits, Titelsuche und Pagination bleiben fachlich unverändert. Die aus dem großen Service ausgelagerten Dependencies und Requestfunktionen enthalten denselben bisherigen Code.
- `MovieDiscoveryShelfState` ist ausschließlich flüchtige, fensterbezogene Präsentation: idle/loading/refreshing/ready/empty/failed, passende Inhalte, Fehler und unterbrochener Revalidierungsauftrag. Vorhandene Karten und Scrollhosts bleiben beim Refresh und bei einem Teilfehler bestehen. Der Reihenheader aktualisiert nur seinen `kind`; „Alle aktualisieren“ bleibt ein bewusster Gesamtauftrag. Frische abgeschlossene Reihen werden bei Tab-/Szenenrückkehr übersprungen. Unterbrochene Arbeit wird fortgesetzt, einschließlich einer ausdrücklich gestarteten Aktualisierung bei noch frischem Cache. Eine fehlgeschlagene Stale-Revalidierung startet keinen automatischen Endloszyklus; der gezielte Retry bleibt verfügbar.
- Jede Teilveröffentlichung prüft den vollständigen `MovieRatingWriteContext`, dessen live gelesene Aktivierung, den globalen Discoveryauftrag, den eigenen Reihentoken, den vollständigen `MovieSearchDiscoveryInput`, Cancellation und die aktuelle Sichtbarkeit inklusive Suchfokus. Region, Anbieter, Bestand und Seeds werden auch vor verspäteten SwiftUI-Observern aus den vorhandenen Besitzern gelesen. Abbruchabschluss und verspätetes `defer` dürfen nur den eigenen Reihentoken abschließen. Query/Fokus, suspend/resume und A→B→A bleiben geschützt. Öffentliche Rohantworten dürfen über Kontexte geteilt werden; jeder Verbraucher erhält seinen eigenen unveränderten Bestandsfilter.
- Die PR-2-Karten und der PR-3-Posterpfad werden unverändert weiterverwendet. Horizontale Film-ID-Bindungen und vertikale kind-Bindungen bleiben am behaltenen ViewModel. Fünf Tabs, Fenster-/Splitidentitäten, Navigation, Bewertungsentwürfe, Domainstores und sämtliche CloudKit-/App-Refreshpipelines bleiben erhalten.
- Bestehende Service-, Anbieter-, Filter-, Cache- und Lifecycle-Erwartungen bleiben erhalten. Vier vorhandene Testhilfen/-dateien wechseln auf den neuen Clientvertrag; der gehaltene Stale-Test beobachtet seinen Cache ausdrücklich vor dem Refreshabschluss. Neue isolierte Tests steuern einzelne Antworten und prüfen frühe Veröffentlichung, Cachepolicy, zwei Plätze, Zusammenfassung, Consumerabbruch, Teilfehler, Retry/Gesamtrefresh, Unterbrechungen, Live-Eingabewechsel und alte Teilantworten samt altem Flagabschluss. Der endliche `loadShelves`-Kompatibilitätszugang bewahrt seine bisherige Cache-first-Policy; die aktive Oberfläche wartet nicht darauf.
- Ausschließlich `-app-shell-ui-test -shell-ui-discovery-progress` aktiviert zwei einzeln steuerbare lokale Reihen in der vorhandenen isolierten DEBUG-Shell. Top bewertet beginnt mit brauchbarem Stale-Inhalt, Beliebt wartet ohne Inhalt. Fixturebuttons liefern Erfolg oder einen lokalen Teilfehler; Zähler machen gezielten Retry und Wiederaufnahme prüfbar. Zwei zusätzliche UI-Tests benutzen diesen Pfad. Die bestehenden PR-2-/PR-3-Fixtures bleiben verfügbar.
- `.xcodeproj`, Deployment Target, Signing, Entitlements und Concurrency-Konfiguration bleiben bytegleich. Xcode, Swift-Compiler, Simulator und Instruments fehlen hier. Ausgeführte Quell-/Grammatik-/Installerprüfungen sowie ausdrücklich offene native Tests, Geräte- und Instrumentsabnahme stehen im Änderungspaket in `VALIDATION.md` und `LOCAL_ACCEPTANCE.md`. Es werden keine gemessenen Performancegewinne behauptet.

## TMC-FEINSCHLIFF-PR 3/7 – Vorbereitete Poster auf den Browsingflächen

Dieser Abschnitt ergänzt PR 1 und PR 2. Maßgeblich bleiben die aktuellen separaten Runtime-, App-Refresh- und Gruppenerkennungsverträge.

- `PreparedPosterImage` führt Pfad- und bestehende URL-Aufrufer über `PosterImageRequest`, die tatsächliche Punktgröße und `displayScale` in dieselbe vorhandene Bitmapvorbereitung. Der bisherige `CachedAsyncImage.scale` bleibt 1 beziehungsweise bei unverändertem explizitem Altwert; Displaypixel werden nicht als Bildskala verwendet. 32-Pixel-Normalisierung, 2048-Pixel-Grenze und vorhandene TMDb-Posterbreiten bleiben erhalten. Ein optionaler `fillsBounds`-Weg fordert für beschnittene 2:3-Poster die vollständige Bitmapfläche an; der bisherige Fitvertrag einschließlich Club bleibt der Standard. Ungültige oder noch nullgroße Geometrie startet keinen Originaldaten-Ersatzpfad.
- Sammlungskarten verwenden 50×75 Punkte, Kompaktzeilen 34×50 und Aktivitätszeilen 28×42. Die Suchergebnisse übergeben ihre vorhandenen 76×114 Punkte. Grid und tatsächlich aktive Discoverykarten messen ausschließlich im Overlay des bereits reservierten 2:3-Posterplatzes. Damit fließen die wirkliche Zellbreite beziehungsweise die Kartenbreite nach Padding ein, ohne Bildschirmheuristik, Layout-Feedbackzustand oder Änderung natürlicher Texthöhen. Lade-, Fehler- und Ersatzphasen, Zuschnitt und Aktionen bleiben bestehen.
- Timeline verwendet die vorhandene Geometrie einschließlich ihres 70-Punkte-Parallaxüberhangs. Bewertungsminiaturen, Metadatenempfehlungen/Filmreihen und Ziele verwenden ihre festen Parameter. Die vorhandene `GoalPosterTileView`-Schnittstelle bleibt erhalten und versorgt dadurch auch die kleinen Filmabend-/Rouletteflächen. Der existierende Backdrop-Ersatz innerhalb der kleinen Metadatenkarte und ausschließlich das kleine Personenbadge in Ziele bekommen ebenfalls explizite Pixelziele; keine Hero-, allgemeinen Personen- oder Avatarsysteme werden umgebaut.
- Die Shell reicht den bereits besessenen vollständigen `ClubHomeContext` mit seiner synchron entwerteten persönlichen Aktivierung als `PosterImageScope` bis in ihre Ziele und Präsentationen weiter. Suche verwendet exakt `MovieSearchActionContext` aus PR 2. Suchdetails behalten ihre erfasste Aktion einschließlich verschachtelter Details. Es gibt keine geratenen Namens-/Gruppen-ID-Schlüssel, neuen Aktivierungsbeobachter, Domainstores oder Refreshaufträge.
- `CachedAsyncImage`/`CachedImageLoadModel` erhalten einen kompatibel optionalen synchronen Gültigkeitsgate. Er schützt Phasenlesen, Ladebeginn sowie Erfolg und Fehler nach dem Await zusätzlich zu vorhandener Generation, vollständiger Requestidentität, URL, Größe und Cancellation. Bereits angezeigte oder verspätete alte Phasen bleiben damit auch vor dem nächsten Viewtask und nach A→B→A unsichtbar. Gemeinsame öffentliche URL-/Größenvarianten dürfen weiterhin dieselben Bytes und Bitmaps teilen.
- Downloadzusammenfassung, Datei-/Bitmapbudgets, Cacheleeren und Epochengates sind bytegleich. Consumerabbruch stoppt keine von anderen benötigte Arbeit. Die Vorbereitung bleibt auf `ImagePreparationWorker`; es gibt keinen neuen synchronen MainActor-Datei-/Dekodierpfad und keine zusätzlichen Metadaten-, CloudKit- oder Avatarabrufe.
- Alle bisherigen Swift-/UI-Testdateien bleiben unverändert. Neue isolierte Hostingtests prüfen echte kompakte/Karten-/Such-/Aktivitätsansichten, die tatsächliche Discovery-Wrapperkette, Gridgrößenwechsel samt Rückkehr, natürliche Höhe und nullgroße Geometrie. Weitere Tests prüfen URL-Kompatibilität, Größen-Buckets, ausreichende Pixel für Zuschnitte und verspätete Erfolge/Fehler nach Profil-/Gruppenrundläufen ohne ersetzenden Viewtask. Bestehende Image-/Club-Race-, Sharing-, Cancellation-, Fehler- und Cacheleerentests bleiben erhalten.
- Für lokale Scroll-/Instrumentsabnahme ergänzt ausschließlich `-club-home-artwork browsing` die vorhandene isolierte DEBUG-Shell: 120 zusätzliche lokale Filme, lokale Discoveryposter und ein eingebettetes 1200×1800-PNG. Ein eigener Fixturebutton leert genau deren injizierten Bildcache. Der kontrollierte Zweifarben-Datensatz ist kein Nachweis realer Foto-/Netzwerkperformance; normale Appstarts und bestehende Fixtures behalten ihr Verhalten.
- Xcode, Swift-Compiler, Simulator und Instruments stehen hier nicht zur Verfügung. Ausgeführte Syntax-, Bestands-, Paket- und Installerprüfungen sind in `VALIDATION.md` des Änderungspakets von nativen Builds, Swift-/UI-Testläufen und tatsächlichen Messungen getrennt. `LOCAL_ACCEPTANCE.md` enthält die konkrete Geräte-/Instrumentsabnahme. `.xcodeproj`, Deployment, Signing, Entitlements, Concurrency, fünf Tabs, dauerhafte Fenster-/Splitidentitäten, Navigation, Bewertungsentwürfe und die drei aktuellen Verträge bleiben unverändert.

## TMC-FEINSCHLIFF-PR 2/7 – Kompakte Suche und direkt bedienbare Entdecken-Karten

Dieser Abschnitt ergänzt die umgesetzten Alltagseinstellungen aus PR 1 und ersetzt ausschließlich die bisherige Such-/Kartenpräsentation. Aktuell maßgeblich bleiben die separaten Runtime-, App-Refresh- und Gruppenerkennungsverträge.

- Der feste Suchkopf enthält dasselbe einzelne Textfeld mit derselben Fokusbindung und den Scanner. `MovieSearchAdaptiveRow` misst und positioniert diese zwei vorhandenen Controls: bei ausreichender Breite nebeneinander, bei Accessibility-Schrift oder Platzmangel untereinander. Kein zweiter Suchinhalt, kein größengesteuerter Modellwechsel und kein äußerer Tab-Inset. Die bestehende Suchhistorie steht in einer kompakten horizontalen Reihe mit bedienbaren Verlaufskontrollen.
- Genau ein initialer Suchindikator belegt den bisherigen Lupenplatz; bei Reduce Motion steht dort ein statisches Symbol. Trefferzahl und Sortierung befinden sich am Anfang der scrollbaren Ergebnisliste, statt bei großer Schrift dauerhaft weiteren Ergebnisraum zu belegen. Ihre gemeinsame adaptive Zeile behält natürliche Texthöhen. Pagination besitzt weiterhin ausschließlich `isLoadingMore` und ihren eigenen Footer. Submit, Clear, bisheriger Auslöseweg, Tastaturbeobachtung und Shell-Fokusauftrag bleiben erhalten; es wird keine automatische Suche beim Tippen ergänzt.
- Der aktive Pfad `MovieSearchIdleContentView -> MovieSearchDiscoveryShelfView -> MovieSearchDiscoveryCardView -> MovieSearchRecommendationCardView` verwendet die neue Karte. Ihr Titel wird vollständig umbrochen. Die Kartenbreite skaliert mit der Schrift und wird durch die echte horizontale Scrollbreite begrenzt; alle Posterphasen belegen denselben 2:3-Platz. Die Regale behalten ihre IDs und bestehenden Bindungen für horizontale und vertikale Scrollziele. Die Ergebnisliste verwendet dieselben kleinen Poster-/Metadaten-/Aktionsbausteine.
- Öffentliche Werte tragen ausdrücklich `TMDb` und die Skala `/ 10`. Es gibt keine Stimmenzahl, keinen ausgedachten `vote_count` und keine Kopplung an den Gruppen-Bewertungsmaßstab. DisplaySettings liefern Schriftdesign, Dichte, Kartenstil, Rundungen, Akzent und die Listenjahroption. Erhöhter Kontrast erhält klare Konturen; reduzierte Transparenz erhält deckende Such-/Toastflächen. Wichtige Aktionen besitzen mindestens 44 Punkte große Bedienflächen.
- Neue Filme bieten direkt „Zum Backlog“ an. Das vorhandene Menü führt zu Details/Trailer und „Zu Gesehen“. Ein noch sichtbarer bekannter Film zeigt „Im Backlog“ beziehungsweise „In Gesehen“ und eine deaktivierte direkte Aktion. Mitgliedschaft, Matching, Duplicate-/Move-Regeln und das echte optionale Add-Ergebnis bleiben aus der bisherigen Sammlung/Store-API. Discovery filtert bekannte Filme weiterhin regulär; es gibt keine optimistischen Mitgliedschaftssets und keinen Store-/CloudKitzugriff in Karten.
- Der Gruppenvertrag allein unterschied bisher keinen Profilwechsel. `MovieSearchActionContext` ergänzt deshalb nur für Benutzeraktionen eine lokale Profilaktivierung. `MovieSearchProfileGuard` entwertet alte Rückrufe synchron bei tatsächlichem Wechsel der ausgewählten Mitglieds-ID, auch A→B→A vor einem View-Observer. Die vorhandene `MovieSearchCollection` bleibt die einzige Schreibgrenze. Add, Scanner, Kandidatenwahl, Detailöffnung, verzögerter Fokus und Toasts prüfen die erfasste Aktion; Suchdetails behalten die erfasste Aktivierung über ihre gesamte Präsentationslebensdauer einschließlich verschachtelter Details. Normale Metadatenänderungen desselben Profils entwerten sie nicht. Suchdaten und ihre Modell-/Scrollzustände bleiben weiterhin gruppenbezogen.
- Skeletons verwenden lokalen Animationszustand statt des früher geteilten Puls-Bindings. Reduce Motion deaktiviert die Endlosanimation und die eigenen Bild-/Toast-/Tastaturübergänge. Ladeflächen bleiben dekorativ; die anfängliche Suche und Pagination haben getrennte verständliche Statusbeschriftungen. Discovery verwendet einen lesbaren Ladehinweis.
- Fünf neue Swift-Testing-Methoden sichern unmittelbare und verzögerte Profilwechsel, Gruppenrundläufe, bestehende Duplicate-/Mitgliedschaftsregeln und Metadaten desselben Profils ab. Sechs neue UI-Methoden verwenden opt-in lokale Daten in der bestehenden isolierten Shell für Suche, Sortierung, Rotation/Breitenwechsel, direkten Backlog-/Gesehen-Pfad, tatsächliche Discoverykarten, große Schrift, Pagination, Details und Scrollziele. Alle 332 bisherigen Testdateien bleiben bytegleich.
- Das Upload-ZIP wurde vollständig entpackt; es enthält keine verschachtelten Archive. Tatsächlich verfügbare Grammatik-, Quellvergleichs-, Paket- und Installerprüfungen stehen in `VALIDATION.md` des Änderungspakets. Xcode, Swift-Compiler, Simulator und Instruments fehlen hier; native Builds, Swift-/UI-Testläufe, echter Scanner und Geräte-/Splitfensterabnahme bleiben ausdrücklich lokal offen. Es werden keine gemessenen Performancegewinne behauptet.
- `.xcodeproj`, Deployment, Signing, Entitlements, Concurrency-Konfiguration, die drei separaten Verträge, fünf Tabs, AppShellContextInset, dauerhafte Split-/Fensteridentitäten, Domain-Stores, Rating-/Entwurfsformate sowie Discovery-Dienste, Seeds, Ranking, Anbieterabrufe und Cacheverträge bleiben unverändert. Die asynchrone Discovery-Überarbeitung bleibt PR 4 vorbehalten.

## TMC-FEINSCHLIFF-PR 1/7 – Alltagseinstellungen und unabhängiger Bewertungsmaßstab

Dieser Abschnitt aktualisiert den Einstellungsvertrag; fünf Tabs, der native Fensterpfad und die bestehenden Domain-/Refreshregeln bleiben erhalten.

- Der Einstieg beginnt mit Darstellung und Streaming. Danach zeigen zwei getrennte kompakte Zugänge den Status von Sammlung/Mitgliedern und die Gruppenprüfung. Offlinezustand, ausstehende Änderungen und vorhandene Fehler bleiben am Einstieg erkennbar. Ein Sammlungserfolg bestätigt weiterhin keine Gruppenberechtigung und keinen Gesamterfolg aller Domain-Stores.
- `SettingsDestination.syncDetails` öffnet „iCloud & Gruppen“ im vorhandenen `settingsPath`. Vollständige Movie-/Rating-/Mitgliederfehler, Gruppen-ID, Gruppendiagnose und die bisherigen Retry-Aktionen stehen dort unverändert zur Verfügung. `SettingsRecoverySectionView` führt von dort zum bisherigen `collectionRecovery`; eine ausdrückliche Suche nach Wiederherstellung bietet weiterhin den direkten Einstieg. Die native Suche bleibt eine lokale Abschnittssuche und löst keine Aktion aus.
- `SettingsSyncContentView` liest dieselben appweit vorhandenen Stores und verwendet unverändert `SettingsSyncSnapshot` und `SettingsSyncStatusPresentation`. Weder Summary noch Detail besitzen einen Cloud-/Gruppen-Ladelebenszyklus. Der verschobene Sync-Retry erfasst den ursprünglichen `MovieRatingWriteContext` vor seinem Task und ruft weiterhin `appRefresh(.settingsRetry, context)` auf. Der Gruppen-Retry erfasst ebenso den ursprünglichen Kontext und verwendet ausschließlich `.groupsRetry`.
- Der neutrale Suchtext und Unterseiten bleiben bei Tabwechseln erhalten; tatsächliche Gruppenaktivierungen verwerfen weiterhin den fensterbezogenen Pfad. Die kompatible `SettingsSheetView` verwendet dieselben typisierten Ziele. Es gibt weder einen zweiten Navigationsstack in der Detailseite noch neue Domain-Stores oder Statusaggregation.
- `AppearancePreset.PresetConfiguration`, Anwendung und Preseterkennung enthalten keinen `ratingDisplayMode` mehr. Alle vier Presets erhalten beide möglichen manuellen Modi. Die vorhandenen Defaults und deren Ladeweg bleiben bytegleich; der ausdrückliche vollständige Reset setzt den Bewertungsmodus weiterhin auf den bisherigen Standard zurück. Die Vorschau benennt den aktuellen Gruppenmaßstab; ihr TMDb-Beispiel hängt nicht mehr vom Gruppenmaßstab ab.
- Vier neue Swift-Testing-Methoden prüfen alle Preset-/Moduskombinationen, Wiederladen, unabhängige manuelle Wahl und Reset; Such-/Navigationsregressionen ergänzen den Bestand. Bestehende Fehler-/Discovery-/Refresh-UI-Tests öffnen die neue Detailseite tatsächlich. Vier neue Settings-UI-Methoden sowie eine zusätzliche Refresh-UI-Methode sichern Zugänge, Wiederherstellung, Zustandserhalt, große Schrift und den fehlenden zusätzlichen Abruf ab.
- Xcode, Swift-Compiler, Simulator und Instruments fehlen hier. Native Build-/Swift-/UI-Tests und visuelle Geräteabnahme sind deshalb offen. Tatsächlich ausgeführte Bestands-/Struktur-, Paket- und Installerprüfungen werden im Änderungspaket getrennt dokumentiert. `.xcodeproj`, Deployment, Signing, Entitlements, Concurrency, Laufzeit-/Refreshverträge, Bewertung, Entwürfe und Domain-Persistenz bleiben unverändert.

## TMC-LIBRARY-NAV-FIX 1/1 – Filmauswahl und sichtbare Kompaktspalte

Dieser Abschnitt ersetzt die frühere absichtlich schreibgeschützte Bindung der Kompaktspalte, nicht den dauerhaften Split- oder Fensterbesitz.

- `AppShellState` besitzt zusätzlich zur aktivierungsgebundenen Filmauswahl die tatsächlich bevorzugte Kompaktspalte. Der kleine Baustein `AppShellState+MovieNavigation` liefert dieselbe beidseitige Bindung an den nativen Split und an die isolierte Callback-Fixture. Eine behaltene Auswahl erzeugt bei einer Neuberechnung keine neue Detailanforderung. Native Listenrückmeldungen werden übernommen, ohne den vorhandenen Detailhost oder einen Bewertungseditor zu entfernen.
- Ein ausdrücklicher Filmauftrag fordert die Detailspalte neu an, auch bei erneutem Öffnen derselben Film-ID; native Spaltenrückmeldungen bleiben beidseitig. Der bestehende geschützte Filme-Zurückweg, „Offene Bewertungen“ und eine tatsächliche neue Gruppenaktivierung setzen Auswahl und Spalte gemeinsam zurück. Normale Aktualisierungen und Tabwechsel schreiben keinen dieser Zustände.
- Jede ausdrückliche Filmnavigation erhält eine sitzungsinterne Revision. Bindungsrückmeldungen und verzögerte Zurück-Aktionen prüfen Revision beziehungsweise ursprüngliche Aktivierung; ältere Rückmeldungen können auch denselben erneut geöffneten Film nicht überschreiben. Es gibt keine neue Persistenz oder Domainabfrage.
- Kontext-Inset und globale Toolbar folgen der sichtbaren Kompaktspalte. So erhält eine sichtbare Sammlung ihren Kontext auch bei einem für den Split behaltenen Film. Breite Fenster behalten ihre bisherigen dauerhaften Spalten, dieselbe Detail-ID, die Fenster-Navigation und die bestehenden Bewertungsübergaben.
- Neun neue Swift-Testing-Methoden und zwei UI-Testmethoden sichern Zustandsfolgen, identische Film-IDs, verspätete Rückmeldungen, A→B→A, Fenstertrennung, Aktualisierung in allen drei Darstellungsarten und beiden Listen sowie erhaltene Suche und Kontextbedienung ab. Die native Listenrückmeldung wird im UI-Test kontrolliert über genau die produktive Bindung eingespeist; das ist kein Nachweis des ursprünglichen Geräteauslösers. Die tatsächlichen Pull-Gesten verwenden den bestehenden lokal injizierten App-Refresh mit manuell freigegebenem Abschluss.
- Das Projekt wurde vollständig entpackt; im Upload waren keine weiteren Archive enthalten. Quellvergleich, statische Struktur-, Paket- und Installerprüfungen sind von den hier nicht ausführbaren Apple-Builds, Swift-/UI-Testläufen und der iPhone-Abnahme getrennt dokumentiert. `.xcodeproj`, Runtime-/Refreshverträge, Store-/CloudKitcode und Bewertungs-/Entwurfsformate bleiben unverändert.

## TMC-LAYOUT-PR 1/1 – Erreichbare Bedienelemente und kompakter App-Kontext

Dieser Abschnitt ersetzt für die aktuelle Shell die früher beschriebene gemeinsame Kontextzeile außerhalb der Tab-Navigation.

- `AppShellView` legt keinen oberen Kontext-Inset mehr um die `TabView`. Der kleine `AppShellContextInset` reserviert die natürliche Höhe der Kontextzeile direkt am jeweiligen Navigationsinhalt, unter der nativen Inline-Navigationsleiste. Alle fünf Tabwurzeln, die Club-/Statistik-/Settingsziele und die zusätzlichen Filmziele aus Aktivität, Timeline und Ziele verwenden diesen gemeinsamen Rahmen. Die native Settings-Suche bleibt in ihrem eigenen reservierten Navigationsbereich.
- Der Filmsplit erhält dieselben dauerhaft identifizierten Spalten. Kompakt ohne Filmauswahl besitzt die Sammlung den Kontext; breit oder mit gewähltem Film das Detail. Die Inset-Modifier bleiben an denselben Inhaltsplätzen und schalten nur ihre zusätzliche Leiste, nicht den Featureinhalt, um. Tab-, Such-, Scroll-, Detail- und Entwurfsidentitäten werden nicht größenabhängig ersetzt.
- `AppShellContextAction` übergibt ausschließlich die bisherigen Gruppen-/Profil-/Aktivitätsaktionen mit ursprünglichem Gruppenaktivierungskontext und aktuellem Navigationsgate. Die vorhandenen Bewertungscheckpoints, Kontextübergaben und das tatsächliche Sheet-Ende bleiben zuständig. Von der Shell präsentierte modale Inhalte erhalten keinen zusätzlichen Shellkontext.
- `ContentContextLayout` misst dieselben zwei oder drei Kontrollen. Skalierte Mindestbreiten und die echte Breite bestimmen eine kompakte Zeile, zwei Zeilen oder eine vertikale Anordnung; Accessibility-Schrift erzwingt mindestens zwei Zeilen. Namen behalten natürliche Höhen bis zu den bisherigen zwei sichtbaren Namenszeilen und vollständig beschriftete Accessibility-Labels. Auswahlflächen bleiben mindestens 44 Punkte groß. Dichte, Akzent, Schrift, Rundungen, Kontrast und Transparenzeinstellungen bleiben aus DisplaySettings beziehungsweise dem bestehenden Accessibility-Wrapper.
- Die Kontextaktivität verwendet ein kompaktes Symbol mit dem bisherigen begrenzten Zähler. Die gemeinsame Aktivitätsprojektion bleibt einmal in der Shell besessen; nur tatsächliche eigenständige Headeraufrufer erzeugen noch einen Fallback. Der Layoutbaustein erstellt weder eine zweite Avatarvariante für Alternativlayouts noch einen eigenen Store, Domainread oder Refresh.
- Monatswechsel und „Heute“ stehen im Kalenderinhalt. `MovieNightCalendarMonthControls` zeigt vollständige Monatsnamen und echte 44-Punkte-Aktionen; bei Accessibility stehen „Heute“ und Status untereinander. Die bestehende Kalender-Toolbar behält „Filmabend vorschlagen“. Globale Such-Shortcuts wechseln bei Unteransichten, Entdecken, Einstellungen oder einem wartenden Push in das vorhandene Mehr-Menü. Der direkte Push-Retry bleibt erreichbar.
- Der Suchkopf enthält weder den pauschalen 22-Punkte-Titelabstand noch zusätzliche 12 Punkte bei Tastaturfokus. Textfeld und Scanner erhalten normale Mindesthöhen; Suchmodell, Fokusauftrag, Scanner, Discovery und Ergebnis-/Tastaturverträge bleiben erhalten. Es wird keine zusätzliche Fokusanimation für einen künstlichen Abstand gestartet.
- Die isolierte Shell-Fixture reserviert ihre eigenen Testkontrollen mit einem normalen `VStack`, statt selbst wieder einen äußeren Inset um die Navigation zu legen. Ein opt-in Langnamenfall ergänzt die bestehende Fixture. Sieben Unit-/Hosting-Methoden und sieben UI-Testmethoden ergänzen Breiten-/Optional-/Accessibilityfälle, vollständige Zielrahmen, alle fünf Tabs, Kalenderaktionen, Tastatur/Drehung, Settings-/Timelineziele und den zuständigen Film-Split-Host. Bestehende Fachtests werden nicht abgeschwächt.
- Xcode, Swift-Compiler und Simulator fehlen hier. Ausgeführte Swift-Parser-, Bestands-, Paket- und Installerprüfungen sind im Änderungspaket ausdrücklich von noch ausstehenden Apple-Builds, Swift-/UI-Testläufen und visueller Geräteabnahme getrennt. Projektdateien, Deployment, Signing, Entitlements, Concurrency-Konfiguration, Runtime-, Refresh-, Rating- und CloudKit-Verträge bleiben unverändert.

## TMC-CLUB-VISUAL-PR 3/3 – Adaptiver Abschluss der visuellen Club-Seite

Die drei visuellen PRs sind im Code umgesetzt. Die nachfolgenden älteren PR-Abschnitte beschreiben den jeweiligen damaligen Stand; für die Gesamtkomposition gilt dieser Abschnitt. Apple-Build, Swift-/UI-Testlauf und visuelle Geräteabnahme dieses PRs sind hier weiterhin offen.

- `ClubHomeView` nutzt die vorhandene lesbare Inhaltsbegrenzung mit maximal 1040 Punkten; die bestehende zusätzliche Begrenzung auf 760 Punkte bei Accessibility-Schrift bleibt erhalten. `ClubHomeDashboardView` besitzt vier permanente Präsentationsplätze: Filmabend und persönliche Aufgaben, darunter Aktivitäten und Filmjahr einschließlich höchstens einer bereits gültigen Erkenntnis. Das bedarfsabhängige Onboarding bleibt davor, die gemeinsame Kontextzeile darüber.
- Zwei `ClubHomeAdaptivePair`-Instanzen messen die tatsächlich angebotene Inhaltsbreite. Ihre Mindestbreiten werden über `@ScaledMetric(relativeTo: .body)` skaliert: oben 380/320, darunter 360/280 Punkte als Normalwerte. Dichteabhängige Abstände kommen aus DisplaySettings. Jede Zeile kann unabhängig nebeneinanderstehen; alle Accessibility-Größen erzwingen eine Spalte. Der kleine reine `ClubHomeLayoutPolicy` kennt weder Gerätetyp noch Orientierung. Ohne verfügbaren optionalen Inhalt bleiben weder eine leere Spalte noch ein zusätzlicher Abstand.
- Der eigene SwiftUI-Layoutbaustein verändert ausschließlich Messung und Position derselben Kindplätze. Jede Karte behält ihre natürliche Höhe; es gibt keine Höhengleichsetzung, keine `.id`-Resets, keine zweite Shell, keinen weiteren NavigationStack und keine neuen Feature- oder Domainmodelle. Normale Tabwechsel, Fensterverkleinerung und Drehung bleiben beim bestehenden Fensterbesitz.
- „Poster im Fokus“ bleibt der Schwerpunkt: vollständiges 2:3-Poster mit normal 98 Punkten Breite und genau eine primäre Aktion zum vorhandenen Filmabenddetail. Eine klare Überschrift, dezenter Akzentrahmen und bei Kartenstil eine statische leichte Tönung heben die Fläche hervor. Akzent, Schrift, Abstände, Rundungen und Kartenstil bleiben aus DisplaySettings. Normale Spaltenwechsel ändern die Zielgröße der Poster nicht; größere Schrift verwendet weiterhin die bereits vorhandenen skalierten Zielgrößen und begrenzten Bildcaches.
- Laufende Aktualisierung bei vorhandener passender Projektion erhält einen kompakten Hinweis. Vollständige Fehlerhinweise und der initiale Ladezustand bleiben getrennt und lesbar. `ClubHomeModel.snapshot` und dessen synchroner Live-Kontextgate sind unverändert: Ein tatsächlicher Gruppen-/Profilwechsel entfernt alte persönliche Inhalte sofort, auch vor dem nächsten Observercallback und nach A→B→A. Layoutänderungen starten keinen eigenen Refresh und keinen Domainabruf.
- Die vorhandene Accessibility-Override-Struktur `MovieDetailAccessibilitySettings` hat kompatibel einen optionalen Initialisiererparameter `increasedContrast` mit Standard `false` erhalten. Liveansichten lesen die Systemwerte; isolierte Tests schreiben ausschließlich den eigenen Override. Clubflächen und gemeinsame kompakte Kontextzeile verwenden bei erhöhtem Kontrast klare Konturen und bei reduzierter Transparenz deckende semantische Flächen. Ladeindikatoren auf Club verwenden bei reduzierter Bewegung statische Symbole. Poster, Kalender und wiederholte Statusgrafiken bleiben dekorativ; die vorhandenen kombinierten Aktionsbeschriftungen bleiben vollständig.
- Die echte isolierte Shell-Fixture erhält opt-in Layoutproben mit tatsächlicher Geometrie und stabilen Kindkennungen, Schrift-/Breitenkontrollen sowie zusätzliche Zustände `refreshing`, `unavailable`, `members-unavailable` und `no-open-tasks`. `compact-plain` und `cozy-dark` decken unterschiedliche Dichte, Schriften, Akzente, Rundungen und Kartenstile ab. Die schmale Fixture begrenzt die tatsächliche angebotene Breite auf höchstens 540 Punkte und verbreitert kein kleineres Fenster. Verzögerte lokale Poster-/Avatarquellen melden zusätzlich ihre akzeptierte Zielgröße. Normale Appstarts und Releaseansichten zeigen diese Kontrollen nicht.
- Ergänzt sind 14 Unit-/Hosting-/Bildtestmethoden mit parametrisierten Grenz- und Ersatzfällen sowie zehn UI-Testmethoden für Layout, Größen-/Schriftwechsel, iPad-Rotation, Ziele und verzögerte Antworten nach Gruppen-/Profilrundläufen. Nur die bisherige vertikale Prioritätsprüfung eines bestehenden UI-Tests unterscheidet jetzt korrekt zwischen erster Spalte und vollständig vorausgehender Karte; alle fachlichen Erwartungen bleiben erhalten. Die vorherigen Bild-Testfixes bleiben bytegleich.
- `ClubHomeSnapshotBuilder`, Erkenntnis-/Jahresregeln, gemeinsame Aktivitätsquelle, Identitätsauflösung, Ratingcheckpoint, echtes Sheet-Ende, Refreshkoordination, Bild-/Avatarcaches und Settings-Cacheleeren bleiben unverändert. Es gibt keine neuen Metadaten-, CloudKit-, Anbieter-, Personenpopularitäts- oder Statistikabrufe durch das Layout. Weder Domain-, Entwurfs-, Antwort-, Ziel- noch Gelesen-Schreiben wird dem Home-Lesen hinzugefügt.
- Verfügbar sind lokale Syntax-, Bestands-, Paket- und Installerprüfungen. Xcode, Swift, Simulator und Instruments fehlen hier. Deshalb gibt es weder einen behaupteten grünen Apple-Testlauf noch eine gemessene Performanceverbesserung. `VALIDATION.md` trennt diese Ergebnisse; `LOCAL_CHECKLIST.md` enthält die noch erforderliche native Abnahme. `.xcodeproj`, Deployment, Signing, Entitlements, Concurrency-Konfiguration sowie Persistenz-, Rating- und CloudKit-Verträge bleiben unverändert.

## TMC-CLUB-VISUAL-PR 2/3 – Visuelle Aufgaben, Aktivitäten und Filmjahr

- Unter der unveränderten Filmabend-Karte aus PR 1 stehen kompakte Bewertungszeilen mit vollständig sichtbarem 2:3-Poster (normal 48 × 72 Punkte), vollständigem Titel, optionalem Listenjahr und „Jetzt bewerten“. Bildquellen und Zielpixel kommen ausschließlich aus der PR-1-Infrastruktur. Die bestehenden drei Vorschaufilme, ihre Ordnung, vollständigen Gesamtzahlen sowie der Gesehen-Filter samt Such-/Scrollregeln bleiben erhalten.
- `ClubHomePersonalRatingsState` leitet den Bewertungszustand im reinen Builder ab. „Deine Bewertungen sind auf dem aktuellen Stand“ benötigt einen gültigen persönlichen Kontext, eine verfügbare nicht leere Sammlung, keinen laufenden/unvollständigen Abruf und eindeutig abgegebene Beiträge für jeden gesehenen Film. Mehrdeutige Altbeiträge, Fehler, Ladezustand, fehlendes Profil oder fehlende Mitglieder erzeugen keine Erledigt-Aussage. Lokal angenommene Offline-Textbewertungen und Löschungen bleiben dieselben vorhandenen Store-Beiträge.
- Offene Antworten verwenden einen dekorativen Kalenderblock und vollständige Termin-, Status- und Filmtexte. Home zeigt weiterhin höchstens drei Termine; die bestehende Antwort-Unterseite bleibt vollständig. Beide verwenden denselben kleinen Präsentationsbaustein und die bisherigen kontextgesicherten Filmabendziele. Auch eine leere Antwortliste mit unvollständigem Abruf behauptet keinen bestätigten Erledigt-Zustand.
- Die drei gemeinsamen Aktivitäten zeigen kontextgeprüfte Avatare/Initialen, Ereignissymbole, gewichtete Personen-/Filmtexte und Zeitpunkte. Optionale kleine Poster stammen aus dem vorhandenen Ereignis; die kompakte Poster- und Listenjahreinstellung wird berücksichtigt. Eine explizite historische Mitglied-ID darf keinen gleichnamigen aktuellen Avatar übernehmen; Legacy-Namen verwenden ausschließlich die bisherige eindeutige Auflösung. Unbekannte Personen erhalten auf Home eine neutrale Silhouette. Gemeinsamer Bestand, Header, vollständiger Feed und Gelesen-Vertrag bleiben erhalten.
- `MemberAvatarView` bleibt für alle bisherigen Aufrufer kompatibel; nur ein optionaler Consumer-Kontext kommt hinzu. Tatsächliches Lesen lokaler Avatar-Dateien läuft im `MemberAvatarFileReader`, Aufbereitung im vorhandenen `ImagePreparationWorker`. `MemberAvatarImageCache` hält maximal 8 MiB tatsächlichen Bitmap-Speicher und höchstens 150 Varianten. Der Schlüssel enthält Quellwurzel, Gruppe, Mitglied, `avatarVersion` und normierte physische Zielgröße. Gleiche Varianten teilen Lesen/Aufbereitung; Consumerabbruch beendet keine gemeinsam benötigte Arbeit. Die Default-Pfade folgen weiterhin `GroupScopedStorage` einschließlich aktueller Runtime-Isolation. Avatar-Dateien und Speicherformate bleiben unverändert.
- Das Settings-Cacheleeren entwertet auch diesen reinen Speicher-Cache und seine laufenden Ergebnisse; es löscht keine Profilbilder. `CachedImageLoadModel` aus PR 1 schützt ebenso die neuen Anzeigen mit Quelle, Größe, voller Gruppen-/Profilaktivierung, Generation und Cancellation vor alten Veröffentlichungen. Es entstehen keine TMDb-Metadatenabfragen und kein zusätzlicher Avatar-Netzwerktransport.
- Das Filmjahr zeigt die tatsächliche Filmzahl und einen begrenzten Fortschrittsring ausschließlich für ein gültiges ausdrücklich gesetztes Ziel. Ein Standardwert bleibt „Zielvorschlag“ mit ungefülltem Ring; ungültige Ziele und ein noch nicht passender GoalsStore-Kontext werden ausdrücklich erklärt. `ClubHomeYearlyGoal` enthält dafür rein flüchtige Verfügbarkeit und sichere Darstellungswerte; Kalenderjahr, Sehdatumszuordnung, Zielbesitz und Persistenz bleiben erhalten. Höchstens die vorhandene gültige Erkenntnis erscheint als kleine Notiz mit Symbol und unveränderter Stichprobe, Tagesauswahl und Statistiknavigation.
- Kleine Module übernehmen Dichte, Akzent, Schrift, Rundungen und semantische Flächen. Vollständige Texte bekommen natürliche Höhen, große Schrift ordnet Poster/Datum/Avatar bei Bedarf vertikal an. Dekorative Bilder sind für VoiceOver verborgen. Die nativen Aktionslabels besitzen mindestens 44 Punkte wirksame Trefferfläche; sämtliche bisherigen `shell.club.*`-Aktionskennungen und Bewertungs-/Sheet-Handoffs bleiben erhalten.
- Neue deterministische Projektions-, Avataridentitäts-, Speicher-/Generations- und Hosting-Tests sowie lokale Bild-, Aufgaben-, Ziel- und Lesebeweis-Szenarien in der echten isolierten Shell ergänzen den Testbestand. Die ursprünglichen Fachtests bleiben erhalten; der echte Offline-Integrationstest erhält zusätzliche Zustandsprüfungen. Der Club-UI-Scrollhelfer erreicht die durch vollständige Texte natürlich höheren Accessibility-Layouts mit denselben Existenz-/Trefferprüfungen. `DataSafetyRuntime` und die Laufzeit-/Refreshverträge bleiben unverändert.
- Hier sind weder Swift noch Xcode verfügbar. Tatsächlich ausgeführte Syntax-, Integritäts-, PNG-, Paket- und Installerprüfungen sind im Änderungspaket von ausstehenden Apple-Builds, Swift-/UI-Tests und nativer visueller Abnahme getrennt. `.xcodeproj`, Deployment, Signing, Entitlements, Concurrency-Konfiguration, Domain-Persistenz, Rating-/CloudKit-Verträge und die PR-1-Filmabend-Karte bleiben unverändert. Die adaptive Gesamtkomposition folgt in PR 3/3.

## TMC-CLUB-VISUAL-PR 1/3 – Poster im Fokus und vorbereitete Bildvarianten

- Die bestehende Club-Startseite besitzt eine hervorgehobene Filmabend-Karte mit vollständig sichtbarem 2:3-Poster, natürlicher Titelhöhe, Kalenderblock, vollständigem Termin, getrennten Zusagen und eigener Antwort. Genau eine primäre Aktion `shell.club.next-night` öffnet weiterhin das bestehende Detail über den ursprünglichen `ClubHomeActionRequest`; Kalender, Roulette und Planung behalten ihre Kennungen. Ersatzdarstellungen unterscheiden laufenden Abruf, zuletzt bekannten Stand, keinen Termin, fehlenden Film und Bildfehler. Aufgaben, Aktivität, Filmjahr und die übrige Shell bleiben in diesem PR erhalten.
- Kleine reine Präsentationsviews verwenden DisplaySettings, skalierte Mindestbreiten, einen natürlichen Poster-/Text-Layout und bei Accessibility-Schrift vertikale Anordnung. Das Poster und der wiederholte Kalenderblock sind dekorativ; die Hauptaktion erhält eine kombinierte vollständige VoiceOver-Beschriftung. Native Aktionsflächen, semantische Farben und Rundungen bleiben erhalten. Kein Backdrop, keine Metadatenanreicherung und keine eigenen Animationen.
- `CachedAsyncImage` bleibt für vorhandene URL-/scale-/transaction-Aufrufer kompatibel. Optionales `targetPixelSize` aktiviert größenabhängige Vorbereitung; `requestIdentity` schützt Gruppen-/Profilaktivierungen. `PosterImageRequest` verwendet die bestehenden TMDb-URL-Helfer und physische, auf 32 Pixel normierte Zielmaße. Der bisherige Image-scale-Parameter behält seine Bedeutung.
- `ImageCacheStore` ist in kleine Module unter `Images` getrennt. SHA-Dateinamen, Cacheverzeichnis, HTTP-Policy und Zusammenfassung gleichzeitiger Downloads bleiben erhalten. `ImagePreparationWorker` erzeugt auf einem seriellen eigenen Actor orientierte, passend verkleinerte ImageIO-Bitmaps. Ein LRU hält maximal 32 MiB vorbereitete Bitmaps anhand `bytesPerRow * height` und höchstens 150 Varianten; zu große Einzelbilder werden nicht gehalten. Der zusätzliche Cache betrifft keine Domain-Persistenz.
- Das bestehende Settings-Cacheleeren leert auch vorbereitete Varianten und entwertet laufende Arbeit per Epoche. Abgebrochene Consumer beenden keine gemeinsam benötigten Downloads. Generation, Quell-/Größen-/Aktivierungsidentität und Task-Abbruch verhindern alte Bild-/Fehlerveröffentlichungen. Die synchrone Phasenabfrage verbirgt eine frühere Quelle bereits vor dem nächsten SwiftUI-Task. Verzeichnisanlage und Bild-/Dateiarbeit erfolgen im Cache-/Vorbereitungsactor.
- Der Default-Livetransport bleibt durch DataSafetyRuntime gesperrt. Explizit injizierte lokale Bildquellen ersetzen ausschließlich die Bildabhängigkeit der isolierten Shell-Fixture. Neue Szenarien decken vorhandene/fehlende/defekte/verzögerte Poster, Vorschlag, fehlenden Film und eigene Antwortlagen ab. Neue deterministische Cache-/Generations-/Hosting- und UI-Tests ergänzen den unveränderten bisherigen Testbestand.
- Swift und Xcode stehen hier nicht zur Verfügung: Swift-/UI-Tests, Build und native visuelle Abnahme sind lokal ausstehend. Tatsächlich ausgeführte Quell-, PNG-, Paket- und Installerprüfungen sind im Änderungspaket getrennt dokumentiert. `.xcodeproj`, Deployment, Signing, Entitlements, Concurrency-Konfiguration, Runtime-/Refreshverträge sowie Movie-/Rating-/Filmabend-/Entwurfsformate bleiben bytegleich. PR 2/3 gestaltet persönliche Aufgaben, Aktivitäten und Filmjahr; die adaptive Gesamtkomposition folgt in PR 3/3.

## TMC-SETTINGS-TAB – Einstellungen als fünfter Hauptbereich

- Die Hauptnavigation besitzt in dieser Reihenfolge `club`, `movies`, `discover`, `stats`, `settings`. „Einstellungen“ steht mit Zahnrad als fünfter Tab ganz rechts; die vorhandene native `.sidebarAdaptable`-Darstellung bleibt für iPad erhalten. Dieser aktuelle Vertrag ersetzt die älteren Aussagen zu vier Tabs und zum Einstellungsbutton in der Kopfzeile.
- `AppShellHeaderView` zeigt nur noch den gemeinsamen Gruppen-/Profil-/Aktivitätskontext. Zahnrad und doppelter Settings-Menüeintrag entfallen. Die übrigen globalen Aktionen bleiben auch im neuen Tab und seinen Unteransichten verfügbar.
- `SettingsView` ist einbettbarer Inhalt. Der Fensterzustand besitzt den eigenen typisierten `settingsPath`; normale Tabwechsel erhalten Suche und Unteransichten. Eine echte Gruppenaktivierung leert den Pfad, damit insbesondere die Sammlungswiederherstellung nicht als altes Navigationsziel weiterlebt. Domain-Stores werden weiterhin ausschließlich appweit besessen.
- `AppNavigationIntent.settings` führt durch den bestehenden Bewertungscheckpoint und das tatsächliche Sheet-Ende zum Tab. Einstellungen sind kein `AppShellPresentation`-Fall mehr. Der unabhängige ältere ContentView verwendet ausschließlich den kleinen `SettingsSheetView`-Wrapper mit Schließen-Aktion; die Shell erzeugt keinen Einstellungs-Sheet-Host.
- Die native Suche filtert die acht vorhandenen Einstellungsbereiche lokal nach mehreren Begriffen und hinterlegten Stichworten, etwa Schrift, Speicherplatz, Anbieter und Hilfe. Groß-/Kleinschreibung, Akzente, Leerraum und Bindestriche werden berücksichtigt. Ein leerer Suchtext zeigt alle bisherigen Bereiche; unbekannte Begriffe zeigen einen erklärenden Leerzustand. Die Suche startet keine Anbieterabfragen, Synchronisierung oder Speicheraktion.
- Syncprojektion, Gruppenprüfung, Retry, Cachelöschen, Wiederherstellung und sämtliche bestehenden Unteransichten bleiben erhalten. Neue reine Such-/Navigationsregressionen und ergänzte Shell-UI-Tests prüfen fünf Tabs, Zustandserhalt, Gruppenwechsel und geschützte Bewertungsübergaben. Bisherige Einstellungs-/Discovery-/Refresh-UI-Tests erwarten jetzt einen Tabwechsel statt eines Schließen-Buttons.
- `.xcodeproj`, Deployment, Concurrency, Signing, Datenformate, Bewertung und Clouddienste bleiben unverändert. Swift und Xcode sind hier nicht verfügbar; tatsächlich ausgeführte statische und Paket-/Installerprüfungen sind im Änderungspaket von noch ausstehenden Apple-Builds und UI-/Gerätetests getrennt dokumentiert.

## TMC-RUNTIME-FIX 1/1 – Stabiler Betriebsmodus und sichere Testisolation

- `DataSafetyRuntime` besitzt eine typisierte, früh erfasste Startentscheidung mit festen Grundcodes und eine gemeinsame, synchronisierte Policy für Appaufbau, Servicefreigabe und Persistenzzuordnung. `runtimeAtLaunch` steht vor den SwiftUI-Wrappern; Delegate, AppState und direkt erzeugte Liveumgebung sichern ihre eigenen Einstiege zusätzlich ab. Isolierte Prozesse erzeugen keine Liveumgebung.
- Passive XCTest-Klassen oder Frameworks sind kein aktiver Testnachweis. Boolean-Marker benötigen einen aktivierenden Wert, Sitzungs-/Pfadmarker ihre passende Form. Geladene Testbundles benötigen echte ausführbare Bundlemetadaten. Später nachgewiesener aktiver Test-/Previewbetrieb sperrt weitere Livezulassungen dauerhaft; passive Änderungen verändern normale Defaults und Dateipfade nicht. Der vollständige Vertrag steht in `RUNTIME_ISOLATION_CONTRACT.md`.
- Beide expliziten UI-Fixtures verwenden dieselbe unveränderliche Auswahl, Session und Defaults-Suite wie die Runtime. Die Bewertungs-Fixture hat bei widersprüchlichen Argumenten eindeutig Vorrang. Ohne gültige Sitzungs-UUID bleibt der Fallback prozessisoliert. Vorhandene eigenständige Fixture-Ressourcen bleiben getrennt.
- Servicefehler enthalten einen festen lesbaren Klassifikationsgrund. Bereits beim Start isolierte Prozesse zeigen eine kleine rein lesende Sperransicht ohne Domain-Stores. Keine Ausgabe roher Prozesswerte, Pfade oder Zugangsdaten und kein Diagnoseexport. Aktuelle Gruppenprüfung und früherer Domain-Syncstatus bleiben getrennt; Pending-Zähler werden nicht geändert.
- Zusätzliche deterministische Klassifikations-/Policy-/Fixturetests und echte XCTest-/Swift-Testing-Hostprüfungen ergänzen die bisherigen Service- und Persistenzisolationsprüfungen. Kein `setenv`, kein Live-CloudKit/TMDb in den neuen Tests. Weitere CloudKit-Servicezulassungen werden auch auf schon erzeugten Adaptern gesperrt; reine Routingprüfungen und lokale Fake-Transporte bleiben unverändert.
- Refreshkoordination, Writer, Outboxes, Gruppen-/Profilwahl, Bewertungsregeln, Persistenzformate und Projekt-/Scheme-/Signingkonfiguration bleiben erhalten. Der Gerätefehler wurde hier nicht reproduziert. Swift/Xcode fehlen; ausgeführte Quelltext-/Paket-/Installerprüfungen und lokal ausstehende Apple-Tests sowie die Abnahme desselben installierten Builds über Xcode und Homescreen sind im Paket ausdrücklich getrennt dokumentiert. Welches einzelne bisherige Erkennungssignal auf dem Gerät ausgelöst hat, bleibt unbewiesen.

## TMC-NACHARBEIT-PR 3/3 – Gemeinsamer Kaltstart und Refreshabschluss

- Die einmalige `FilmfreaksLiveAppEnvironment` installiert `AppRefreshServices` in den bestehenden app-eigenen `AppRefreshCoordinator`. Lokale Auswahl, Filme, Mitglieder und Ziele werden sofort geladen; Splash und Shellbereitschaft erhalten keine neue Cloudwartebedingung. Appstart/-aktivierung, tatsächliche Gruppenaktivierung, Pull-to-refresh, Settings-/Gruppenretry, Share-Acceptance sowie Netzwerk-/Accountereignisse verwenden denselben seriellen Besitzer. Sekundäre Kalender-/Roulette-/Detail-/Zieleinstiege delegieren ihre abwartbaren Leseaufrufe ebenfalls dorthin.
- `automaticallyLoadInitialCloudData` trennt die automatische Lesezuständigkeit von `useCloud` und `automaticallyStartCloudSync`. Nur die Liveumgebung setzt die neue Option für MovieStore/UserStore auf `false`. Bestehende Writer, Journalwiederherstellung, lokale Mutationen, Flush und Retrybeobachter bleiben eingerichtet. Settings behält `retryPendingRatings`; ein vor Routingbereitschaft gescheiterter Settingsauftrag verliert diesen Wunsch auch bei späterer Wiederverbindung nicht.
- `AppRefreshResult` und `DomainRefreshResult` beschreiben tatsächliche Abschlüsse. Erst Discovery mit ausreichend bestätigtem Zugriff, dann Filme, Mitglieder, Filmabende und Ziele. Ein intern abgefangener Fehler, belegter Einstieg oder übersprungener Pflichtabruf ist kein Erfolg. UUID-Gruppen ohne gültigen Kontext bleiben gesperrt; der bestehende Publicweg für echte Legacy-IDs wird nicht erweitert. Der vollständige Vertrag steht in `APP_REFRESH_CONTRACT.md`.
- Passende laufende Arbeit wird geteilt. Ein stärkerer/frischerer Wunsch erhält höchstens einen vereinigten Folgeauftrag; dessen wartende Aufrufer kehren erst nach seinem Abschluss zurück. Die bestehenden Void-/`waitForCurrentRefresh`-Wege bleiben für eigenständige Stores kompatibel. Abbrechbare Consumer-Joins und `CloudRefreshCompletion` warten tatsächliche Arbeit ab, ohne einen zweiten parallelen Leser zu starten.
- Account-, Anfrage-, Routing- und vollständige Aktivierungstokens einschließlich `activationID` verwerfen alte Erfolge und Fehler, auch bei A→B→A. Accountweite Discovery und die Aktivierung einer ausgewählten Gruppe sind getrennte Grenzen: eigene Routingänderungen dürfen keine Accountänderung vortäuschen. Normale Aktualisierung aktiviert abhängige Stores idempotent und setzt Profile/Entwürfe nicht zurück.
- Ein appweiter Wiederverbindungsbeobachter und Accountnotifications ermöglichen Erholung im selben Lauf. Maximal zwei zusammengeführte automatische Folgeversuche berücksichtigen vorhandenes `retryAfter`; Abbruch, Kontext-/Accountwechsel und Offlinezustand entwerten ausstehende Timer. Fehlender Account, Einschränkung, bestätigtes Fehlen oder fehlende Berechtigung starten keine dauernde Wiederholung. Daten, Gruppenauswahl und Outboxes werden dadurch nicht gelöscht.
- Push behält Inboxexklusivität, Splash-/Quickstartpufferung und konkrete Ziele. Eine testbare Produktionsfactory wartet den gemeinsamen tatsächlichen Refresh und prüft anschließend den Root frisch. Vor Aktivierung und abschließender Navigation gelten weiterhin die fensterübergreifenden Checkpoints. Nur wegen transientem Refresh pausierte Pushaufträge werden nach erfolgreicher gemeinsamer Arbeit automatisch fortgesetzt; fehlgeschlagene Editorcheckpoints bleiben ausdrücklich pausiert. Auch der lokale Nachlauf von Löschen/Verlassen prüft nach dem Cloudawait erneut zwischenzeitlich geöffnete Editoren.
- Neue deterministische Store-/Integrations-/Shelltests verwenden isolierte Persistenz, lokale Dienste und manuell freigebbare Gates. Bestehende Tests bleiben bytegleich. Keine Änderungen an `.xcodeproj`, Deployment, Concurrency, Signing, Entitlements, Persistenzformaten oder Bewertungsregeln. Hier fehlen Swift und Xcode; tatsächlich ausgeführte statische/Paket-/Installerprüfungen sind von lokal ausstehenden Apple-SDK-/Gerätetests getrennt dokumentiert. Der beobachtete Homescreen-/Xcode-Unterschied wurde hier nicht reproduziert und wird nicht als behoben oder als Signing-/Containerproblem behauptet.

## TMC-NACHARBEIT-PR 2/3 – Verlässliche Gruppenerkennung

- `CloudKitGroupStore.refresh()` liefert jetzt abwartbar einen typisierten `GroupDiscoveryResult`. Initialzustand, laufender Abruf, vollständiger Erfolg einschließlich bestätigt leerem Bestand, Teilerfolg und Fehler sind getrennt. Eigene/geteilte Scopes behalten ihre Ergebnisse unabhängig voneinander; bestätigte Zielausfälle bleiben von ungeklärten Fehlern unterscheidbar. Der genaue Anschlussvertrag für PR 3 steht in `GROUP_DISCOVERY_CONTRACT.md`.
- `GroupDiscoveryReading` injiziert ausschließlich Accountstatus, Zonen und einzelne Gruppen-Roots als Werte. Der Liveadapter behält `group.<GROUP_ID>` und Rootrecord `<GROUP_ID>` bei. Temporäre, Account-, Berechtigungs- und Fehlend-Fehler werden nicht mehr pauschal als leere Gruppenliste verschluckt. Ungeklärte Accountzustände starten keine weiteren Gruppenabrufe.
- Gültige gespeicherte `GroupContext`s bleiben ausdrücklich „Zuletzt bekannt“. Sie sind Routingmetadaten und kein Mitgliedschaftsnachweis. Bestätigt fehlende Ziele bleiben sichtbar als „Nicht verfügbar“. Auswahl, lokale Filme, Mitglieder, Entwürfe und Outbox werden durch Discoveryfehler nicht gelöscht oder auf die lokale Gruppe umgestellt. Cloudaktionen benötigen bestätigten Zugriff; Teilen/Löschen/Verlassen prüfen den tatsächlichen Root zusätzlich frisch.
- Anfrage-, Laufzeit- und synchrone Kontextrevision schützen Veröffentlichungen und Aktionen auch bei A→B→A und zwischenzeitlich entfernten Kontexten. Die Kontextrevision ist ausschließlich prozessintern; das bestehende Persistenzformat bleibt unverändert. Accountwechsel entwerten den bisherigen Zugriff, ohne neue Start-/Retrykoordination einzuführen.
- Der Pushresolver verwendet dieselbe lesende Ergebnislogik und behält seine frische Root-Zugriffsprüfung. Gespeicherte Discoverydaten ersetzen sie nicht. UUID-Ziele ohne gültigen Kontext gelangen weiterhin nicht in die Public-DB. Geschützte Navigation und vorhandene Bewertungscheckpoint-Verträge bleiben maßgeblich.
- Gruppenansicht und Einstellungen zeigen den tatsächlichen Discoveryzustand, getrennte Scopeinformationen und vollständige Fehlertexte mit ausdrücklicher Wiederholung. Die bisherigen Movie-/Rating-/Mitgliederfehler, Pending-Zähler und deren Retrycode bleiben getrennt und erhalten. Der direkte Settingszugang aus PR 1 bleibt bestehen.
- Neue deterministische Store-/Resolver-/Präsentations- und Shell-UI-Tests verwenden lokale Reader und die echte isolierte Shell-Fixture ohne Live-CloudKit/TMDb. Hier fehlen Swift und Xcode: ausgeführte statische/Paket-/Installerprüfungen und noch ausstehende Apple-SDK-/Gerätetests sind im Änderungspaket getrennt dokumentiert. Keine Änderungen an Projektdateien, Deployment, Concurrency, Signing, Entitlements, Bewertungsregeln oder Persistenzformaten.

## TMC-NACHARBEIT-PR 1/3 – Sichtbare Einstellungen und eindeutiger Syncbezug

- `AppShellHeaderView` ergänzt genau einen nativen Zahnrad-Button in der bestehenden gemeinsamen Shell-Kopfzeile. Der Kontext erhält den verbleibenden Platz und kann seine bisherigen Umbrüche verwenden; der Einstellungsbutton behält mindestens 44 × 44 Punkte und eine eigene Layoutpriorität. Die Kennung lautet weiterhin `shell.global.settings`, die Accessibility-Beschriftung „Einstellungen“. Es entsteht weder ein weiterer Tab noch ein zusätzlicher Settings-Host.
- Der Button verwendet ausschließlich die vorhandene `presentationAction(.settings)`. Ursprüngliche Gruppenaktivierung, bestehender Ratingcheckpoint und tatsächliches Sheet-Ende bleiben maßgeblich. Ein fehlgeschlagener Checkpoint hält den Editor offen; neuere Eingaben während des Speicherns werden weiterhin nach dem bisherigen Close-Vertrag gesichert.
- Globale Toolbars gehören jetzt zum Inhalt der jeweiligen NavigationStack-Wurzel und zu den expliziten Club-/Statistikzielen. Der permanente Film-Split erhält denselben Toolbarinhalt als generischen Wert: breit liegt er im Detail, kompakt in der tatsächlich angezeigten Sammlung beziehungsweise im gewählten Detail. Stabile ToolbarItem-IDs und ein einzelner Split-Eigentümer vermeiden konkurrierende globale Aktionssätze. Der weiterhin vorhandene Einstellungs-Menüeintrag trägt separat `shell.global.settings.menu`.
- Die vollständige SettingsView bleibt erhalten. `SettingsSyncSnapshot` ist eine rein lesende Präsentationsgrenze: Gruppenname und normalisierte Gruppen-ID stammen aus dem aktuellen MovieStore; Mitgliederfehler, Zähler und Zeitangaben werden nur bei passender UserStore-Gruppe zugerechnet. Die bisherige CloudSyncStatusSummary berechnet unverändert die Summen. Vorhandene Fehlermeldungen werden ohne Dreizeilenbegrenzung und auswählbar angezeigt. Der bestehende Retrycode wurde nicht verändert.
- Die echte isolierte Shell-Fixture verwendet für Editor-Tests einen ausschließlich im DEBUG-Testmodus gesetzten Callback auf dieselbe geschützte Settings-Präsentation. Neue UI-Regressionen ergänzen direkte Erreichbarkeit, erhaltene Navigation/Suchen/Filmauswahl, breite/schmale Fenster, große Schrift und erfolgreiche/fehlgeschlagene Handoffs einschließlich neuer Eingaben während angehaltener Speicherbereinigung. Reine Präsentationstests sichern den aktuellen Gruppenbezug ab.
- Dieser PR verändert keine CloudKit-Gruppenerkennung, Start-/Refresh-/Retrylogik, Domain-Stores, Persistenzformate, Bewertungsregeln, Projektdateien oder Deployment-/Concurrency-/Signing-Einstellungen. Diese Synchronisierungsthemen bleiben PR 2 und 3. Hier fehlen Swift/Xcode: tatsächlich ausgeführte statische, Installer- und Paketprüfungen sind von den lokal noch auszuführenden Swift-/UI-Tests und der iPhone-/iPad-Abnahme im Änderungspaket getrennt dokumentiert.

## TMC-CLUB-PR 6/6 – Adaptive Navigation und konkrete Push-Ziele

- Der bestehende `TabView` nutzt nativ `.sidebarAdaptable`. `club`, `movies`, `discover` und `stats`, die fensterbezogene Shell und die einmaligen app-eigenen Domain-Stores bleiben dieselben. Es gibt keine zweite iPad-Hauptnavigation.
- Filme verwendet eine dauerhaft eingebundene `NavigationSplitView`. Verfügbare Breite, skalierte Mindestbreiten für Sammlung/Detail und Accessibility-Schrift entscheiden über zwei Spalten beziehungsweise die native kompakte Darstellung. `moviesPath` und `AppMovieSelection` bleiben die einzige Film-/Aktivierungsauswahl. Breiten-, Schrift- und Orientierungswechsel tauschen keine Featurewurzeln aus. Systemrückmeldungen zur sichtbaren Kompaktspalte dürfen keine Auswahl löschen; die beschriftete Zurück-Aktion verwendet den bestehenden Bewertungscheckpoint.
- Ein Detailhost löst den Film weiterhin aus dem aktuellen Store auf. Entfernte/fremde Ziele erhalten einen nicht verfügbaren Zustand; Backlog bleibt an dieselben Bewertungsregeln gebunden. Bewertungsaktionen des Hauptdetails öffnen die vorhandene Shell-Präsentation statt eines zweiten lokalen Editors. Dadurch bleibt auch bei externer Filmentfernung der offene Host mit seinem Entwurf erhalten; nach dem Schließen wird die lesende Entwurfsanzeige erneuert. Eigenständige bisherige Detailhosts behalten ihren lokalen Modalweg. Die UX-Detailgestaltung bleibt bestehen; Club, Suche und Statistik begrenzen ihre Lesebreite innerhalb ihrer bestehenden Inhalte.
- Der Push-Router übernimmt ausschließlich tatsächlich vorhandene gültige UUIDs für `movieId`, `eventId` und `reviewerId`, einschließlich expliziter CloudKit-Recordfelder. Ohne bestimmte Ziel-ID geht es zur vollständigen Aktivität. Film führt zum aktuellen Detail, Bewertung bei Gesehen zu `MovieRatingFlowHost` mit `.allRatings` (kompatible Schreibweise des bestehenden `.groupRatings`-Einstiegs), Backlog-Bewertung zum normalen Detail und `movieNightActivity` zum bestehenden Filmabenddetail. Reviewer bleibt gelesener Kontext und wählt kein fremdes Editorprofil.
- Vor einem Gruppenwechsel prüft ein lesender Resolver den tatsächlichen Zugriff auf den Gruppen-Root in der privaten/geteilten Zone. Fehlende Kontexte werden nur aus bereits zugänglichen Zonen ermittelt. Es gibt keinen Public-DB-Fallback, Gruppenbeitritt oder Subscription-/Berechtigungsumbau. Verifiziertes Routing wird erst nach gültiger Anfrage-/Aktivierungsprüfung übernommen. Unbekannte/unzugängliche Gruppen erhalten eine verständliche Meldung, entfernte Einzelziele bei gültiger Gruppe den Aktivitätsfallback.
- Die bestehende Inbox beansprucht weiterhin jeden Auftrag einmal prozessweit. Splash und Quickstart halten ihn zurück. Anfragegeneration und vollständige Aktivierung entwerten verspätete Ergebnisse einschließlich A→B→A. Pushs warten ausdrücklich auf laufende Movie-/Mitglieder-/Filmabendrefreshes und den anschließenden angeforderten Refresh; gewöhnliche Aufrufer behalten ihre bisherige Refreshpolitik. Ein zusätzlicher UserStore-Aktivierungstoken schützt auch verspätete Mitgliederantworten.
- Vor der asynchronen Auflösung sowie erneut unmittelbar vor Aktivierung und abschließender Navigation werden die vorhandenen fensterübergreifenden Checkpoint-/Close-Verträge durchlaufen. Auch zwischenzeitlich neu geöffnete Editoren müssen erfolgreich sichern und tatsächlich verschwinden. Fehler lassen den Editor geöffnet; abgebrochene Aufträge bleiben zur ausdrücklichen Wiederaufnahme gepuffert. Es gibt keine automatische Bewertungsabgabe.
- Die echte isolierte Shell-Fixture injiziert lokale Pushdienste, Payloads und freigebbare Refresh-/Entwurfsoperationen. Neue Unit-/UI-Regressionen decken Breiten, große Schrift, echte iPad-Rotation, Auswahl-/Such-/Entwurfserhalt, Detailinstanzen, entfernte Ziele, Zielgruppen, Bereitschaft/Quickstart, einmalige Verarbeitung und geschützte Handoffs ab. Bestehende RatingDraft-, RatingSync-, Berechnungs-, Listen- und Detailtests bleiben erhalten; Accessibility verwendet weiterhin den eigenen Override. Hier fehlen Swift und Xcode. Ausgeführte statische/Paket-/Installerprüfungen stehen getrennt von der lokal noch auszuführenden iPhone-/iPad-Abnahme im Änderungspaket.
- Keine Änderungen an `.xcodeproj`, Deployment-/Concurrency-Einstellungen, Persistenzformaten oder fachlichen Bewertungsregeln. Neue Dateien verwenden die vorhandenen synchronisierten Projektordner.

## TMC-CLUB-PR 5/6 – Persönliche Club-Startseite und direkte Aktionen

- `ClubHomeView` zeigt nach der weiterhin bedarfsabhängigen Onboarding-Checkliste den nächsten Filmabend als wichtigste Inhaltsfläche. Darunter stehen persönliche Bewertungs- und Antwortaufgaben, die letzten drei gemeinsamen Aktivitäten, das Filmjahr und höchstens eine gültige Geschmacks-Erkenntnis. Kalender und Roulette sind beschriftete native Aktionen; die übrigen Inhalte bilden keine gleichgewichtige Kachelwand.
- Die reine PR-4-Projektion liefert zusätzlich eigene Antwortlage, alle offenen kommenden Filmabende, sämtliche fehlenden Film-IDs, Sammlungsumfang, Filme ohne Sehdatum und Datenverfügbarkeit. Die Views formatieren diese Werte; Termin-, Mitgliedschafts-, Antwort-, Bewertungs- und Erkenntnisregeln bleiben ausschließlich in der Projektion. Keine neuen Domain-Stores, Datenformate oder schreibenden Home-Aktionen.
- Jeder Home-Auftrag erfasst den vollständigen `ClubHomeContext`. Eine lokale persönliche Aktivierungs-ID wird bereits bei Profil-/Mitgliederpublikationen erneuert; damit kann auch Profil A→B→A einen alten Auftrag nicht reaktivieren. Gruppenaktivierungen behalten ihren bestehenden `MovieRatingWriteContext`. Die Shell prüft den Kontext vor dem Entwurfshandoff und löst nach dessen tatsächlichem Abschluss aktuelle Film-/Termin-IDs erneut auf. Entfernte, vergangene oder inzwischen erledigte Ziele erhalten eine verständliche Meldung.
- `ClubHomeActionRequest` erweitert die typisierte PR-3-Navigation; es entsteht kein zweiter Router. Einzelne Bewertungen öffnen `MovieRatingFlowHost` mit `.ownRating` und dem erfassten Schreibkontext. Filmabenddetails bleiben `MovieNightDetailSheet` mit Gruppen-/Event-ID; Antworten und Statusänderungen existieren weiterhin nur dort. `MovieNightMovieRef` bleibt reine Anzeige. Alle offenen Antworten sind eine Club-Unteransicht derselben Projektion, mit Rückweg aus den Details in diese Liste.
- Alle fehlenden Bewertungen wählen Filme/Gesehen, entfernen bewusst nur Gesehen-Suche und Personenfilter, setzen `missingOwnRating` und navigieren ausdrücklich an den Bibliotheksanfang. Backlog-Suche, Sortierungen und Darstellung bleiben bestehen. Aktivitäten öffnen den gemeinsamen vollständigen Feed, Jahresziel die bestehenden Ziele und Erkenntnisse die bestehende Geschmacksdynamik in Statistik.
- Pull-to-refresh und App-/Gruppenaktivierung teilen den bestehenden app-eigenen `AppRefreshCoordinator`. Ein manuelles Refresh wartet das echte Ende der koordinierten Kaskade ab; es gibt keine Karten-Fetches. Home markiert keine Aktivität gelesen und ändert weder Sehdatum noch Antworten, Ziele oder Entwürfe. Lade-/Sync-/Cachefehler, fehlendes Profil, leere Mitglieder/Sammlung und fehlende Sehdatumszuordnung werden ausdrücklich und ohne erfundene Nullleistung dargestellt.
- Kleine Präsentationsmodule verwenden `DisplaySettings` für Dichte, Akzent, Schrift und Rundungen. Inhalte besitzen natürliche Höhen, kombinierte VoiceOver-Beschriftungen und native Buttons; semantische deckende Flächen funktionieren auch bei Dark Mode und reduzierter Transparenz. Es entstehen keine eigenen Animationen und keine Schreibzugriffe auf schreibgeschützte Accessibility-Systemwerte. Die vorhandenen `MovieDetailAccessibility`-Overrides bleiben unverändert.
- Die echte isolierte Shell-Fixture besitzt einen optionalen deterministischen Club-Datensatz mit injizierter Uhr, kommenden Terminen, Antworten, Jahresziel, Aktivität und ausreichender Erkenntnisbasis. Neue Projektions-, Aktions-, Refresh- und UI-Regressionen ergänzen den bisherigen Bewertungs-/Entwurfs-/Listenbestand. Hier fehlen Swift und Xcode: ausgeführt wurden ausschließlich die im Änderungspaket dokumentierten statischen sowie Installer-/Paketprüfungen. Build, Swift-/UI-Tests und visuelle Geräteabnahme bleiben lokal erforderlich.
- `.xcodeproj`, Deployment-/Concurrency-Einstellungen, Persistenzformate, Ratingberechnung und Rating-Sync bleiben unverändert. Neue Dateien werden über die vorhandenen `PBXFileSystemSynchronizedRootGroup`-Ordner eingebunden.

## TMC-CLUB-PR 4/6 – Club-Projektion und gemeinsame Aktivitäten

- `ClubHomeSnapshotBuilder` erstellt ausschließlich Wert-Snapshots aus der aktuellen Store-Projektion. Die unveränderlichen Sendable-Eingaben enthalten Gruppe samt `ratingWriteContext.activationID`, den vollständigen `ContentPersonalRatingContext`, gesehene Filme, kopierte Filmabend-/Antwortwerte, Jahresziele, die gemeinsame Aktivität sowie injizierte Zeit, Kalender und Zeitzone. Es entstehen keine neuen Domain-Entitäten, Speicherdateien oder CloudKit-Records.
- Das fensterbezogene `ClubHomeModel` beobachtet die vorhandenen gemeinsamen Stores. Berechnungen laufen detached; Generation, Cancellation und eine zusätzliche Live-Kontextprüfung verhindern verspätete Übernahmen. Der Snapshot-Lesegate blendet alte persönliche und gruppenabhängige Inhalte schon vor dem nächsten Observercallback aus. Auch A→B→A, Mitgliederentfernung oder Umbenennung bei gleichbleibender Profil-ID benötigen einen passenden neuen Snapshot.
- Der nächste Filmabend ist der früheste nicht abgesagte Termin mit `proposedStart >= now`, danach entscheidet die UUID. Offen bleibt ausdrücklich „Vorschlag“, geplant bleibt „Geplant“; verstrichene Termine werden nicht umgeschrieben. Fehlende eigene Antwort und `.pending` zählen, auch für Vorschlagende; `.accepted` und `.declined` nicht. Zusagen werden ausschließlich für derzeit vorhandene Mitglieder gezählt, historische Antworten bleiben erhalten.
- Fehlende Beiträge verwenden unverändert `ContentPersonalRatingContext` und `OwnMovieRatingResolver`. Nur `.missing` in der Gesehen-Sammlung zählt; mehrdeutige/ungültige Zuordnung bleibt neutral. Gespeicherte reine Texte zählen, Entwürfe nicht. Lokal angenommene Offline-Abgabe und Löschung wirken über `MovieStore.movies`, ohne zusätzliche Journal- oder Entwurfsdateizugriffe. Die Vorschau enthält maximal drei Filme, nach Sehdatum absteigend, fehlenden Daten zuletzt, Titel und UUID.
- Das gemeinsame `ContentActivityPreviewModel` gehört pro Fenster zur Shell und wird über `clubActivityModel` an Club-Projektion, Kontextindikator und vollständigen Feed gereicht. Der alte eigenständige `ContentView` besitzt entsprechend eine gemeinsame Instanz; isolierte Einzelansichten haben einen lokalen Fallback. Die vorhandenen Unified-/Snapshot-Regeln bleiben maßgeblich, `items` enthält drei Vorschauen, `allItems` den vollständigen verfügbaren Feed. Der vollständige Feed berechnet keinen zweiten Bestand im Renderpfad.
- Ausschließlich der vollständige Feed behält seine bisherigen Gelesen-Aktionen beim Öffnen und Profilwechsel. Home, Vorschau, Indikator und Builder markieren nichts als gelesen. Eine Benachrichtigung nach dem bestehenden `markViewed` aktualisiert die sichtbaren Indikatoren, auch in weiteren Fenstern; gespeicherte Gelesen-Formate bleiben unverändert.
- Der gemeinsame `GoalsStore` bleibt alleiniger Zielbesitzer. Das aktuelle Kalenderjahr und die Jahreszahl von `watchedDate` bestimmen den Fortschritt wie in Goals. Ohne ausdrücklichen Jahreswert ist 50 ausschließlich ein gekennzeichneter Vorschlag; das Lesen speichert ihn nicht. Ziel-Refreshes laufen bei App-/Gruppenaktivierung über den bestehenden `AppRefreshCoordinator`, nicht über Tabwechsel oder den Builder.
- `ClubHomeInsightBuilder` verwendet ausschließlich die vorhandene reine `computeTasteDynamics`-Berechnung mit unveränderten Mindestmengen. Ein stabiler Kalendertagesindex wählt höchstens einen verfügbaren Kandidaten aus Geschmackszwillingen, Reibungspaar, strengstem/großzügigstem Mitglied und Hot-Take samt Stichprobe. Keine Zufallswahl, kein Swift-Hasher, kein zusätzlicher `StatsViewModel` oder Personenpopularitätsabruf.
- Eine abbrechbare Einmalplanung aktualisiert nach dem nächsten relevanten Terminbeginn oder zur lokalen Mitternacht. App-Aktivierung, Kalender-/Zeitzonen-/signifikante Uhrzeitänderungen und relevante Store-Publikationen projizieren neu. Kein sekündliches Polling und kein zusätzlicher Netzwerkabruf durch gewöhnliche Tabwechsel. Die bisherigen Club-Zugänge bleiben bestehen; nur Terminuntertitel und fehlende Anzahl nutzen bereits die neue Datenbasis. Das vollständige Dashboard bleibt PR 5.
- Neue reine, Modell-, Aktivitäts- und echte Offline-Store-Regressionen ergänzen den Bestand. Hier fehlen Swift/Xcode: kein iOS-Build und kein Swift-/UI-Testlauf. Tatsächlich ausgeführte statische Integritäts-/Installer-/Paketprüfungen und die noch lokal erforderliche Abnahme sind im Änderungspaket getrennt dokumentiert. `.xcodeproj`, Deployment-/Concurrency-Einstellungen, Persistenzformate, Bewertungsberechnung, Rating-Sync und Entwurfsverträge bleiben unverändert.

## TMC-CLUB-PR 3/6 – Zentrale App-Shell und endgültige Hauptbereiche

- `FilmfreaksLiveAppRoot` zeigt `AppShellView`. Der native `TabView` verwendet die stabilen `AppTab`-Identitäten `club`, `movies`, `discover`, `stats` und vier dauerhaft identifizierte Inhalte. Es gibt keinen tababhängigen Inhaltstausch und keine Tab-`.id`. Domain-Stores bleiben ausschließlich in der vorhandenen `FilmfreaksLiveAppEnvironment`; jede Shell besitzt nur ihre Fenster-Navigation, Featuremodelle, Präsentationen und den Bewertungsübergabekoordinator.
- Club enthält die bestehende Onboarding-Checkliste sowie echte Zugänge zu Kalender, Roulette, vollständiger Aktivität und fehlenden eigenen Bewertungen. Filme verwendet die bestehende Bibliothek samt Listen/Grid/Karten, beiden Suchen, Filtern und Sortierungen. Entdecken verwendet das in PR 2 vorbereitete langlebige Modell und die aktuelle Sammlungsgrenze. Statistik behält sämtliche bisherigen Karten und Filter; Timeline und Ziele liegen im selben Navigationskontext als sekundäre Ziele. Geschmacksdynamik und Übersicht scrollen die vorhandene Statistik, statt eine zweite Statistikinstanz zu öffnen.
- `AppNavigationIntent` und die fensterbezogene `appNavigation`-Umgebung verbinden die Bereiche. Ziele tragen Film-/Event-IDs; `AppMovieSelection` und `AppMovieNightSelection` enthalten zusätzlich ursprüngliche Gruppe und Aktivierungs-ID. Details lösen aktuelle Filme per ID auf. Die Statistik benutzt `NavigationPath`, damit bestehende Timeline-Filmziele denselben Stack verwenden können. Kalender-/Roulette-/Aktivitätsinhalte bleiben einbettbar; Filmabenddetails besitzen einen expliziten eingebetteten Modus.
- Normale Tabwechsel behalten Pfade und Featurezustände. Die Bibliothek besitzt getrennte Scrollanker für Gesehen/Backlog. Gruppenaktivierungen leeren gruppenabhängige Pfade, Auswahlziele, Suchtexte und Präsentationen auch nach A→B→A; Hauptsektion, Bibliotheksmodus, Sortierung, Ansichtsart und neutrale Statistikzeitwahl bleiben bestehen. Persönliche Filter projizieren Profilwechsel neu. Kalender, Filmabendaktionen, Vorschläge und Roulette prüfen Originalaktivierungen unmittelbar vor Mutationen; alte Spins/Präsentationen werden entwertet.
- Die vorhandene getrennte Kontextzeile steht genau einmal oberhalb aller Tabs. Gruppen-/Profilwahl, Aktivitäten, Einstellungen und weitere Ziele sind überall erreichbar. „Film suchen“ und Quickstart-/Checklistenaktionen wählen Entdecken. Quickstart verwendet weiterhin `Onboarding_HasSeenQuickStart` und bestehende Fortschrittsregeln; eine prozessweite Besitzkoordination verhindert gleichzeitige Erststartpräsentationen mehrerer Fenster. Neue Fenster starten im Club, bestehende Fenster behalten ihre Sektion.
- `PushDeepLinkRouter` legt Absichten vor NotificationCenter-Zustellung in `AppPushInbox` ab. Die Shell hört oberhalb der Tabs zu, wartet auf Splash-/Quickstart-Bereitschaft und beansprucht jede Absicht exklusiv für ein Fenster. Eine geschlossene Shell gibt unverarbeitete Ansprüche zurück. Zielgruppenauflösung und Aktivität bleiben der vorhandene Vertrag; genauere Film-/Event-Payloads folgen in PR 6. Refresh-Fortsetzungen prüfen die ursprüngliche Aktivierung nach jedem Await.
- `AppRatingHandoffCoordinator` wartet auf den bestehenden Close-/Checkpoint-Vertrag und tatsächliches Verschwinden des registrierten `MovieRatingFlowHost`. Alle produktiven Hostwege erben denselben Fensterkoordinator. `AppWindowRatingHandoffs` koordiniert zusätzlich alle geöffneten Fenstereditoren vor einem Push-bedingten oder ausdrücklich angeforderten Gruppenwechsel; die Sammlung wird erst nach deren erfolgreichen Checkpoints und Schließbestätigungen umgeschaltet. Die Session sichert bis zur letzten sichtbaren Revision; es entsteht kein zweiter Editor und keine automatische Bewertungsabgabe. Fehler lassen Editor und Auftrag offen. Wiederholen/Hierbleiben bleiben im Editor erreichbar. Abgebrochene oder ersetzte Push-Aufträge werden zurückgegeben und prozessweit bis „Mitteilung öffnen“ angehalten. Ein anderes Fenster kann damit keinen abgebrochenen Push sofort erneut übernehmen.
- Die explizite DEBUG-Fixture `-app-shell-ui-test` verwendet dieselbe produktive Shell, eigene lokale Movie-/User-/MovieNight-/Goals-Abhängigkeiten, isolierte Defaults, einen lokalen Push-Puffer und Offline-Suchantworten. `DataSafetyRuntime` verhindert Live-CloudKit/TMDb. Bestehende RatingDraft-Fixture und ihre Tests bleiben verfügbar. Neue Unit-/UI-Regressionen prüfen Besitz, Ziele, erhaltene Zustände, A→B→A, mehrere Fensteransprüche, Bereitschaft/Quickstart und sichere Bewertungshandoffs.
- Keine Änderungen an `.xcodeproj`, Deployment-/Concurrency-Einstellungen, Persistenzformaten, Ratingberechnung oder Rating-Sync. Hier sind Swift und Xcode nicht installiert: kein iOS-Build und kein Swift-/UI-Testlauf ausgeführt. Statische Quell-/Integritätsprüfungen sowie Installer-/Paketprüfungen sind von der noch lokal erforderlichen Abnahme getrennt in `VALIDATION.md` und `LOCAL_CHECKLIST.md` des Pakets dokumentiert.

## TMC-CLUB-PR 2/6 – Dauerhafter und kontextsicherer Entdecken-Bereich

- `MovieSearchView` ist einbettbarer Inhalt ohne Wurzel-Stack oder Abbrechen-Aktion. `MovieSearchSheetView` besitzt ausschließlich den bisherigen modalen Navigationsrahmen. `ContentRoutingModifier` hält das gemeinsame Suchmodell auch bei geschlossenem Sheet; der Inhalt verwendet dieselbe Instanz als StateObject. Die vier Hauptbereiche werden weiterhin erst in PR 3 eingeführt.
- Suchtext, abgegebene Suchanfrage, Ergebnisse, Pagination, neutrale Sortierung und Scrollanker für Treffer, Discovery und einzelne horizontale Regale bleiben bei gewöhnlichem Schließen erhalten. Die vorhandenen Result-/Idle-/Shelf-Komponenten registrieren ihre stabilen IDs als Scrollziele. Eine noch nicht abgeschickte Texteingabe wird durch die Wiederaufnahme nicht überschrieben; weitere Seiten gehören immer zur tatsächlich abgeschickten Anfrage.
- `MovieSearchCollection` liest Sammlung und `MovieRatingWriteContext` direkt aus dem Store und reicht das echte `MovieStoreAddResult?` weiter. Store-Publikationen aktualisieren Mitgliedschaft und Discovery-Eingaben; es gibt keine optimistischen lokalen Mitgliedschaftssets. Suchdetails, Filmreihen und Empfehlungen verwenden dieselbe aktuelle Sammlung und die bestehenden Matchingregeln. Bereits gesehene Filme erhalten keine unwirksame Backlog-Aktion. Der bestehende Metadaten-Hinzufügenpfad aus Sammlungsdetails behält seine automatische Sehdatumsoption.
- Jede Such-/Pagination-/Discovery-Anfrage prüft Anfragekennung und ursprüngliche Gruppe samt Aktivierungs-ID. Ein Live-Kontextprovider schützt bereits vor dem nächsten SwiftUI-Observer. Scanner, Kandidatenwahl, verzögerter Fokus, Details und Toastrücknahme erfassen dieselbe Aktivierungsgrenze. Nach A→B→A kann keine alte Präsentation oder Antwort erneut schreiben. Neue Aktivierungen verwerfen Suchtext, Ergebnisse, Seiten und gruppenabhängige Präsentationen; globale Historie und neutrale Sortierung bleiben erhalten.
- `suspend` bereinigt alle drei Ladeflags sofort, entwertet Tasks und merkt ausschließlich unterbrochene Arbeit. `resume` wiederholt nur diese Such-/Seitenanfrage; abgeschlossene Seiten werden nicht erneut geladen. Discovery dedupliziert unveränderte Eingaben und berücksichtigt bestehende Cachefristen. Unterbrochene Cache-Revalidierung bleibt wiederaufnehmbar. Der Service beendet nach Cancellation weitere Regale/Seeds, ohne neue Algorithmen oder Datenquellen einzuführen.
- Discovery-Signaturen enthalten aktuelle Mitgliedschaften/IDs, die tatsächlich verwendeten geordneten Seeds, Land und bevorzugte Anbieter. Ratingänderungen invalidieren nur bei geänderter vorhandener Seedauswahl. Anbieteränderungen werden im offenen Inhalt und beim nächsten Öffnen erkannt, auch wenn Discovery gerade von einer Suche verdeckt ist. Die bestehende Cache- und Hintergrundrevalidierung bleibt zuständig.
- Suchdetail-Metadaten besitzen zusätzlich Anfragegenerationen und eine Aktivierungsprüfung, einschließlich Cache-Revalidierung und Länderwechsel. Unterbrochene Verbraucher bereinigen ihre Ladeflags, ohne gemeinsam genutzte Repository-Anfragen anderer Verbraucher zu stoppen.
- 20 neue deterministische Unit-Regressionen ergänzen Suche/Discovery, aktuelle Detailmitgliedschaft und Metadaten. Die bestehende Detail-UI-Abnahme erwartet nun korrekt die deaktivierte Backlog-Aktion für gesehene Filme. Hier wurden statische Konsistenz-, Paket- und Installerprüfungen ausgeführt; Swift/Xcode fehlen. Build, Swift-/UI-Tests und echte Scroll-/Scannerabnahme müssen lokal ausgeführt werden; die konkrete Liste steht im Änderungspaket.
- Keine Änderungen an `.xcodeproj`, Deployment Target, Persistenzformaten, Ratingberechnung, Rating-Sync oder Entwurfsverträgen.

## TMC-DATASAFETY-PR 1 – Testfix 3: gemeinsame Testkoordination und vollständige Wartepfadprüfung

- Das erneut beigefügte Projekt entspricht in Quellen/Testcode dem gelieferten Testfix 2. Nur Xcodes persönliche Workspace-Ansicht unterscheidet sich. Die neuen Fehlermeldungen betreffen weitere bislang nicht korrigierte Testwartepfade; mehrere Assertions sind Folgefehler desselben simulierten Schreibabbruchs.
- `RatingDraftTestFileAccess` signalisierte bisher den Start und brach den absichtlich angehaltenen Dateivorgang nach zwei Sekunden mit `CancellationError` ab. Gleichzeitig blockierten die Testbeobachter kooperative Swift-Worker mit Semaphore-Waits in `Task.detached`. Eine verspätete Testfortsetzung konnte deshalb `writes == 0`, fehlende Neustartentwürfe und einen korrekt verweigerten Profilwechsel erzeugen. Der Persistence-Test besaß dasselbe Zwei-Sekunden-Muster; der private Editor-Test ein Fünf-Sekunden-Muster. Die vorherigen Nachträge hatten diesen gemeinsamen Helfer nicht erfasst.
- `TestEventCounter` beobachtet Start/Abschluss suspendierend, behält früh gesendete Ereignisse als Zähler und beendet Beobachter bei Cancellation oder Fristablauf ohne doppeltes Resume. `TestFileOperationGate` hält ausschließlich den tatsächlichen synchronen Dateiworker an. Seine einmalige Freigabe bleibt für spät startende Arbeit erhalten. `whileHeld` gibt im Erfolgs-/Fehlerpfad frei und wartet den zugehörigen Task vor Fixture-Cleanup ab. Beobachterfrist (10 s) und separate Worker-Notfrist (20 s, eigener Fehler) sind getrennt; es wurden nicht lediglich alte Sleeps verlängert.
- Alle Verbraucher des Draft-Datei-Fakes sowie der private Editor-Removal-Test sind migriert. Der Persistence-Test ruft die synchrone API über eine echte GCD-Brücke auf; auch `queue.sync` darf keinen kooperativen Swift-Worker als aufrufenden Thread blockieren. Beide Schreibaufträge werden vor dem Entfernen ihrer Ressourcen beendet. Die bisherigen Assertions zu Revisionen, Rohtext, Profil-/Gruppenwechsel, zwei Writes, Neustart, Fehlerinjektion und Off-Main-Dateiarbeit bleiben erhalten.
- Die vollständige Wartepfadprüfung ersetzt zusätzlich feste Fertigstellungssleeps in Statistik, Timeline, Aktivität und Suche durch tatsächliche Veröffentlichung/Taskabschlüsse. Eine bewusst kurze simulierte Rechenlatenz bleibt im synchronen Aktivitäts-Builder erhalten; Start und Ende werden nun ereignisbezogen beobachtet. Bewusst verspätete asynchrone Statistik-/Timeline-/Suchantworten bleiben kontrolliert gehalten. Kurze Yield-Budgets in Rating-/Goals-Helpern werden durch die vorhandene monotone Zustandserwartung ersetzt. Goals-Enrichment und Personen-Fakes geben auch spät registrierende Arbeit bei Cleanup frei.
- Sechs neue Gate-Regressionen prüfen 64 gleichzeitig suspendierte Beobachter und unabhängigen Fortschritt, Cancellation bei Registrierung, Timeout mit spätem Ereignis, frühe/idempotente Freigabe, Fehlerpfad-Drain und die unterscheidbare Worker-Notfrist. Derzeit nur statisch geprüft: Swift/Xcode sind hier weiterhin nicht verfügbar. Keine Änderung an App-Code, Persistenz, Wiederherstellung, Rating-/Entwurfsverträgen, `.xcodeproj` oder Concurrency-Einstellungen. Lokale gezielte Abnahme und anschließender paralleler Gesamtlauf bleiben erforderlich.

## TMC-DATASAFETY-PR 1 – Testfix 2: Snapshot-Abschluss und eigene Defaults-Domain

- Nach Testfix 1 bestätigt der Nutzer einen kompilierenden/laufenden App-Stand und einen endenden Testlauf. Verbleibende Fehlermeldungen betreffen zu frühe Listen-Snapshot-Assertions sowie den Vergleich geerbter System-Defaults.
- `ContentMovieItemsModelTests` wartet in allen asynchronen Modelltests auf `!isBuilding` mit der vorhandenen monotonen Fehlerfrist. Die früheren festen 60–120 ms sind keine Fertigstellungsbedingung. Der Veröffentlichungstest verwendet den regulären Standardbuilder. Der Supersession-Test hält den alten Build asynchron bis nach Veröffentlichung des neuen Snapshots an und gibt ihn auch im Fehlerpfad frei.
- Der Arrival-/Roulette-Isolationstest vergleicht weiterhin sämtliche fremden Cache-Dateien bytegenau und nun die vollständige persistente Domain der fremden Suite. Er verlangt eine vorhandene Domain und prüft die gesetzten Gruppen-/Sentinelwerte. `dictionaryRepresentation()` enthielt zusätzlich von iOS nachgeladene Textsystem-Defaults; im vollständigen Vergleich des gelieferten Fehlerprotokolls kamen ausschließlich `NSHyphenatesAsLastResort`, `NSUsesCFStringTokenizerForLineBreaks` und `NSUsesTextStylesForLineBreaks` hinzu. Diese geerbten Suchwerte sind keine von der Fixture besessenen Einstellungen.
- Ausschließlich zwei vorhandene Testdateien und Projektnotizen geändert. App-Code, Wiederherstellung, Persistenz-/Sync-/Rating-/Entwurfsverträge sowie `.xcodeproj` bleiben bytegleich mit Testfix 1. Kein neuer Xcode-Testlauf hier: Swift/Xcode sind nicht verfügbar; die Lieferung trennt statische/Installer-Prüfungen von der lokalen Abnahme.

## TMC-DATASAFETY-PR 1 – Testfix 1: fortschreitende Tests und isolierte Checkpoints

- Der lokale App-Build und die Wiederherstellung wurden vom Nutzer als funktionsfähig bestätigt. Dieser Nachtrag betrifft hängende Testabläufe und unzulässige UIKit-Nebeneffekte im Testhost; Wiederherstellung, Datenformate und Syncverträge bleiben erhalten.
- `RatingDraftLifecycleCheckpoint` prüft die vorhandene Runtime-Grenze vor jedem Zugriff auf UIKit-Hintergrundzeit. Unit-Tests, explizite UI-Fixtures und Previews führen weiterhin den echten injizierten Entwurfs-Flush aus, erwerben aber keine Plattform-Hintergrundaufgabe. Live-Leases enden bei Abschluss oder Ablauf idempotent. Geplante Checkpoints liefern einen verwaltbaren Task für deterministische Tests zurück.
- Statistik-, Timeline- und Content-Snapshot-Tests blockierten zuvor detached Swift-Worker mit `NSCondition.wait()`. Die injizierbaren Builder akzeptieren jetzt asynchrone Closures innerhalb derselben detached Berechnung. Ein gemeinsamer asynchroner Test-Gate hält verspätete Ergebnisse an, ohne Worker-Threads zu belegen; Aktivierungs-/Generationsschutz und unveränderte Standardberechnung bleiben erhalten. Parallel auftretender Executor-Stillstand ist damit strukturell vermieden; die vorliegenden Logs allein benennen keinen eindeutig hängenden Einzeltest.
- Recovery-Testhandshakes haben monotone Fehlerfristen und Cancellation; Fixture-Cleanup pausiert Writer vor dem Löschen isolierter Ressourcen. Das gehaltene Entwurfs-Removal-Gate hat ebenfalls eine Fehlerfrist. Ausbleibende Testereignisse dürfen nicht unbegrenzt auf ihren eigenen späteren Cleanup warten.
- Die gemeldeten `RecoveryFaultFileAccess`-/`PersistenceCheckpointTestFileAccess`-Fehler sowie Migration-Logs stammen aus beabsichtigten Fehler-/Migrationstests und werden nicht unterdrückt. Neue Regressionen prüfen Plattform-Leases, wirkliche Entwurfssicherung, parallelen Snapshot-Fortschritt und Freigabe abgebrochener Test-Reads. Hier sind Swift/Xcode nicht verfügbar; tatsächliche statische/Installer-Prüfungen und lokale Testliste stehen im Korrekturpaket.

## TMC-DATASAFETY-PR 1 – Testisolation und kontrollierter Cache-Wiederaufbau

- Ursache: `MovieStore(useCloud: false)` und `MovieNightStore(useCloud: false)` deaktivierten CloudKit, verwendeten ohne injizierte Ressourcen aber echte Speicherdateien und Einstellungen. Der Arrival-Bewertungstest und Roulette-Preset-Tests konnten dadurch App-Daten überschreiben. `useCloud` bleibt eine Cloud-Option; regulärer lokaler Betrieb speichert weiterhin dauerhaft.
- `DataSafetyRuntime` erkennt gehostetes XCTest/Swift Testing, explizite UI-Fixtures und Previews vor Live-App-Initialisierung. App-Delegate, Sharing, Push, automatische Cloud-Dienste und TMDb-Netzwerkzugriffe sind dort deaktiviert. Standardpfade und Einstellungen erhalten zusätzlich eine isolierte Rückfallebene. Explizite Testhelfer und Preview-Fabriken besitzen jeweils eigene Ressourcen; Fixtures leeren und beenden Dateiarbeit vor dem Aufräumen. Die vorhandene Entwurfs-UI-Fixture behält ihre Sitzung über Neustarts.
- Gruppenaktivierungen wechseln Kennung, Aktivierung, lokale Sammlung und Queue gemeinsam, einschließlich direkter ID-Zuweisung und Deep-Link-Fallback. Movie-Queues erfassen ursprüngliche Gruppe und Aktivierung, trennen gleiche Film-UUIDs je Gruppe und prüfen Generationen vor Versand und ACK. Abgebrochene Debounces dürfen keine Ersatzaufträge starten. Rating-ACKs persistieren weiterhin im ursprünglichen Gruppenkontext; ein alter Sendeabschluss verändert nach A→B→A keine sichtbaren Filme oder Synczeit der neuen Aktivierung.
- Strikte Cache-/Journalfehler sind keine leeren Baselines. Normale Mutationen und Cloud-Adoption überschreiben solche Originale nicht. Beschädigte Gruppen blockieren ihre Movie-/Rating-Writes, ohne gesunde Gruppen global anzuhalten. Legacy-Migration importiert nur tatsächlich fehlende Dateien. Späte Quick-Add-/Detail-Metadaten prüfen Aktivierung und Filmidentität.
- Einstellungen → „Sammlung wiederherstellen“ liest Filme und Bewertungen vollständig und zunächst ohne Upload, Löschung oder Bootstrap. Der Abruf pausiert neue Movie-/Rating-Sends und wartet auf bereits laufende Abschlüsse. Zone-Seiten beginnen mit einem anfragelokalen nil-Token; gespeicherte Tokens bleiben bis zur ausdrücklichen Übernahme unverändert. Legacy-Abfragen umgehen schreibende Migrationen und behandeln NULL/Leerstring getrennt.
- Erst die Übernahme ersetzt die lokalen Listen. Vorher entsteht `FilmFreaks/recovery-backups/<Gruppenordner>/<UUID>/` mit überprüften Originaldateien, bestehenden Gruppenressourcen und Sync-Metadaten. Ein enger Checkpoint für die beiden bestehenden JSON-Dateien rollt unterbrochene Übernahmen vor dem nächsten Movie-Zugriff zurück. Cloud-Tokens werden erst nach dauerhaftem Abschluss beider Dateien übernommen; es gibt kein neues allgemeines Offlinejournal.
- Ausstehende Movie-Saves/Tombstones, Bewertungen und Entwürfe bleiben erhalten. Am Abrufbeginn vorhandene und zwischenzeitlich bestätigte Intentionen werden geschützt; gültige lokale Bearbeitungen während der Vorschau werden bei der Übernahme erneut berücksichtigt. Ein erfolgreicher leerer Cloud-Bestand bleibt gültig. Filmabendverweise werden nicht als vollständige Sicherung interpretiert.
- Keine automatische Testdatenbereinigung, keine Änderung an `.xcodeproj`, Deployment Target, bestehenden Payloads, Ratingberechnung oder Entwurfsverträgen. Wiederherstellbar sind nur weiterhin verfügbare Cloud-Daten beziehungsweise vorhandene Sicherungen. Die Reparatur wurde hier nicht gegen Live-CloudKit ausgeführt.
- Neue deterministische Tests decken Isolation, ursprüngliche Arrival-/Roulette-Pfade, Neustart, Gruppenwechsel, Queue-/ACK-/Drain-Rennen, Teilfehler, Tokens, Sicherung/Rollback und beschädigte Journale ab. Swift/Xcode fehlen hier; Build und Swift-/UI-Tests müssen lokal gemäß `LOCAL_CHECKLIST.md` ausgeführt werden. Syntax-, Paket- und Installerprüfungen sind getrennt dokumentiert.

## TMC-CLUB-PR 1/6 – Einbettbare Feature-Ansichten und sichere gemeinsame Zustände

- Die sichtbare Hauptnavigation bleibt beim bisherigen `ContentView`-NavigationStack und zentralen Sheet-Router. `MovieLibraryView` besitzt als einbettbare Ansicht genau ein `ContentMovieItemsModel`, Gesehen/Backlog, beide Suchtexte und Sortierungen, Personen-/persönlichen Filter und den unveränderten `ContentView_ViewStyle`-Wert. Sie verwendet weiterhin `ContentHeaderView` und `ContentMainAreaView`; es gibt keine zweite Listenimplementierung. Die bisherigen `ContentView+MovieItems/PersonalRatings/Sorting/Filtering/DerivedState`-Dateien erweitern jetzt die Bibliothek.
- `MovieLibraryAction` meldet Suche, Mitglieder, Gruppen und den unveränderten Bewertungsrequest an den App-Host. App-Präsentationen, Toolbar, Quickstart, Onboarding-Koordination, Push-Verarbeitung und der bestehende gemeinsame Pull-to-refresh bleiben in `ContentView`. Nur die Bibliothek beobachtet Listeninputs; Modell-Deduplizierung und persönliche Kontextgates bleiben erhalten.
- `ClubContextHeaderView` trennt die unverändert gezeichnete Gruppen-/Profil-/Aktivitätszeile von filmspezifischen Controls. Ihre eine Activity-Projektion lebt je `ratingWriteContext.activationID`; eine alte Aktivierung kann auch nach A→B→A kein neues Header-Modell befüllen. Onboarding steht weiterhin an derselben Position zwischen Kontext und Filmsteuerung. Die isolierte Rating-UI-Fixture komponiert dieselben bestehenden UI-Module und erhält keine Live-App-Umgebung.
- `StatsView`, `TimelineView`, `GoalsView`, `MovieNightPlanningView` und `GroupActivityListView` sind einbettbare Inhalte ohne eigenen Wurzel-NavigationStack und ohne bedingungslosen Schließen-Button. Die jeweiligen `*SheetView`-Wrapper besitzen den Stack und das Schließen; Inhalte besitzen ihren Titel und Feature-Aktionen. Bestehende Detail-/Editor-/Antwort-Sheets bleiben erhalten. `MovieNightPlanningView(initialSection:)` und sein Wrapper akzeptieren ausdrücklich `.calendar` oder `.roulette`; der bisherige Menüeinstieg startet Kalender. `MovieSearchView` bleibt unverändert.
- `FilmfreaksLiveAppEnvironment` besitzt einen gemeinsamen injizierbaren `GoalsStore`. Die Live-Umgebung reicht den aktuellen `MovieRatingWriteContext` als Provider weiter und aktiviert den Store ohne zweiten Cloud-Refresh. Goals-Ansichten erzeugen keine eigene Instanz. Tests und Preview injizieren einen lokalen Mock statt Live-CloudKit.
- Goals-Fetches und Saves erfassen ursprüngliche Gruppe und Aktivierungsrevision. Ergebnisse, Synczähler und Persistenz verwenden ausschließlich den passenden ursprünglichen Kontext; eine neue Aktivierung verwirft alte Abschlusswirkungen. Gleichzeitige identische Refresh-Anfragen teilen sich einen Task. Revisionen lokaler Änderungen verhindern zusätzlich, dass ein früher gestarteter Fetch eine spätere Zieleingabe überschreibt. Editoraktionen tragen Kontext und Kennung ihrer Präsentation. Bereits lokal angenommene Saves behalten auch bei spätem Taskstart ihre ursprüngliche Gruppe und ihren Payload; eine flüchtige Reihenfolge pro bestehendem Cloud-Record verhindert überholende Writes. Noch laufende Writes schützen akzeptierte lokale Werte auch nach Reaktivierung vor älteren Fetch-Ergebnissen.
- Goals-Metadatenanreicherung prüft nach asynchroner Arbeit die ursprüngliche Aktivierung und vor jeder Übernahme Film-ID, TMDb-ID und Filmgruppe. Sie ergänzt nur die angefragten Matching-Felder im neuesten Film und respektiert zwischenzeitlich geänderte Metadaten, Bewertungen und persönliche Felder. Entfernte Filme werden nicht wieder angelegt.
- Statistik- und Timeline-Snapshotinputs und Ergebnisübernahme enthalten die volle Gruppenaktivierung. Synchrone Lesegates unterdrücken alte Daten bereits vor den nächsten SwiftUI-Lifecycle-Callbacks. Statistik verwirft gruppenspezifische Orts-/Drilldown-/Personenauswahl; neutrale Zeitraumwahl bleibt erhalten. Personenabfragen prüfen Anfrage, Person und aktuelle Aktivierung. Timeline-Ziele enthalten stabile Film-UUID plus Aktivierung; ihre Bindings lösen den Film aktuell per ID auf und weisen veraltete Schreibzugriffe zurück.
- Neue gezielte Tests verwenden kontrolliert verspätete Statistik-, Personen-, Timeline-, Goals- und Enrichment-Abschlüsse sowie A→B→A. Bestehende Goals-Migrations-/Payload-/Regeltests und Timeline-Tests bleiben erhalten. Kein neues Goals-Offlinejournal, keine Änderung an CloudKit-Schema, Speicherpfaden, Migrationen, Ratingberechnung, Rating-Sync oder Entwurfsverträgen.
- `.xcodeproj`, Deployment Target und Concurrency-Einstellungen bleiben bytegleich; neue Dateien verwenden die synchronisierten Projektgruppen. Swift und Xcode fehlen hier. Tatsächlich ausgeführte statische und Installer-Prüfungen sowie die lokale Build-/Test-/Gerätecheckliste stehen im Änderungspaket.

## TMC-UX-PR 5 – Buildfix 1: schreibgeschützte Accessibility-Werte

- SwiftUIs `accessibilityReduceMotion` und `accessibilityReduceTransparency` werden ausschließlich gelesen. Fixture und Hero-Hostingtest dürfen diese schreibgeschützten Systemwerte nicht mit `.environment` setzen.
- `MovieDetailAccessibility` liest produktiv die beiden echten Systemwerte. Nur isolierte Tests/Previews können über den eigenen schreibbaren `movieDetailAccessibilityOverride` explizite Werte vorgeben; der Standardwert ist nil. Alle betroffenen Detail-/Rezensionsansichten verwenden denselben DynamicProperty-Zugriff, sodass die vorhandenen Testflags weiterhin die tatsächliche Darstellung steuern.
- Der Fix umfasst auch den bisher identischen fehlerhaften Zugriff im Hero-Hostingtest. Keine Änderungen an Rating-, Entwurfs-, Sync-, Persistenz- oder Projekteinstellungen. Statisch geprüft; mangels Xcode/Swift kein Build oder Swift-Testlauf ausgeführt.

## TMC-UX-PR 5 – Filmdetails klar priorisieren und adaptiv gestalten

- Sammlung und TMDb-Suchergebnis besitzen nur noch den gemeinsamen Hero als großen Titel-/Jahres-/Wertungsbereich. Der Navigationstitel bleibt zur Orientierung. Tagline folgt als Text; Originaltitel, Originalsprache und Veröffentlichungsinformationen bleiben zusammen mit den übrigen Fakten im Bereich „Weitere Fakten“ erhalten.
- Direkt unter dem Sammlungs-Hero stehen eigene Bewertungsaktion und „Alle Bewertungen“ gemeinsam. Beide verwenden unverändert denselben `MovieRatingFlowHost` und dieselbe Session. Die lesende Entwurfsprojektion bleibt am Kopf sichtbar; der zweite große Bewertungsteaser am Seitenende entfällt. Backlog und entfernte Filme zeigen dort ihren gesperrten beziehungsweise nicht verfügbaren Zustand. Gruppenwerte werden im Backlog nicht freigeschaltet.
- Handlung startet kompakt und bleibt aufklappbar. Danach folgen Streaming-Verfügbarkeit und persönliche Angaben; Länderwahl bleibt auch mit vorhandenen Anbietern bedienbar. Sehdatum, Ort, Vorschlagender und „Als gesehen markieren“ behalten ihre vorhandenen Schreibaktionen. Aufklappzustände sind reine UI-State-Werte und lösen keine zusätzlichen Film-, Rating- oder Entwurfsänderungen aus. Bestehende Detail-Metadatenanreicherung und das bisherige automatische Sehdatum beim Öffnen eines gesehenen Films ohne Datum bleiben unverändert.
- Regie, Genres und Laufzeit sind kurze sichtbare Kerninformationen; Trailer bleibt ein ausdrücklich benannter eigener Bereich mit Wiedergabe und externem YouTube-Link. Fakten, vollständige verfügbare Besetzung und Keywords sind getrennte Aufklappbereiche. Personenansichten, Trailer-Fallback, Filmreihen und Empfehlungen bleiben verfügbar. Bei Suchergebnissen stehen Mitgliedschaft und Hinzufügen zu Gesehen/Backlog unmittelbar am Kopf; nicht hinzugefügte Ergebnisse erhalten keinen schreibenden Ratingzugang.
- `MovieMetadataHeroHeaderView` verwendet natürliche Höhe statt 320-Punkte-Rahmen. Titel werden weder auf zwei Zeilen begrenzt noch verkleinert. Verfügbare Breite und Dynamic Type bestimmen die Anordnung; Poster bleiben 2:3, Lade-/Fehler-/Fallbackbilder verändern keine Bedienflächen. TMDb- und Gruppenwerte bleiben eindeutig benannt. Eine dunkle Bildunterlage beziehungsweise eine opake Fläche bei reduzierter Transparenz erhält den Textkontrast.
- Kleine gemeinsame Module unter `MovieMetadata` übernehmen Hero, lesbare Inhaltsbreite, adaptive Spalten sowie Kerninfos, zusätzliche Fakten, Besetzung, Keywords und Trailer. Breite Fenster können zwei Inhaltsbereiche nebeneinander zeigen; schmale Fenster, große Accessibility-Schrift und fehlende Zusatzinhalte fallen auf volle einspaltige Breite zurück. Entscheidungen hängen von tatsächlicher Breite und Schriftgröße ab. DisplaySettings für Schrift, Dichte, Farben und Rundungen bleiben erhalten.
- Handlung und neue Disclosure-Bereiche respektieren „Bewegung reduzieren“. Der vollständige Rezensionen-Reader bleibt im vorhandenen Navigationsstack; bei reduzierter Bewegung entfallen Zoom und zugehörige Transitionquelle. Rezensionenflächen verwenden bei reduzierter Transparenz opake Systemfarben. Keine zusätzlichen dekorativen Materialkarten über nativen Aktionen.
- Die isolierte DEBUG-Fixture erweitert den bisherigen Entwurfs-Testpfad um einen ausdrücklich aktivierten Detailbereich mit injiziertem Metadatenkoordinator, langen Titeln, fehlenden Daten und kontrollierten Ladefehlern. Personen-/Trailer-Präsentationen und externe Links sind für diese Tests lokal ersetzt; normale Starts verwenden unverändert die bisherigen Ziele. UI-Tests prüfen Kopfaktionen, Gruppen-/Rezensionsnavigation, Entwurfserhalt, inhaltsneutrales Aufklappen, persönliche Angaben, Suchergebnisaktionen, schmale Breite, große Schrift und Orientierung. Hosting-/Präsentationstests ergänzen Hero- und Faktenregeln. Der ursprüngliche Close-/Reopen-/Relaunch-Entwurfstest bleibt unverändert.
- Keine Änderung an `.xcodeproj`, Deployment Target, Concurrency, DisplaySettings-Rohwerten, JSON-Formaten, Ratingberechnung oder produktiven Speicher-/Sync-/Entwurfsverträgen. Neue Dateien verwenden die vorhandenen `PBXFileSystemSynchronizedRootGroup`-Gruppen. Swift/Xcode fehlen hier; keine Builds oder Swift-/UI-Tests ausgeführt. `LOCAL_CHECKLIST.md` der Lieferung enthält die konkrete lokale Abnahme einschließlich iPhone Hoch-/Querformat, breiter/schmaler iPad-Fenster, VoiceOver, reduzierter Bewegung/Transparenz und visueller Prüfung.

## TMC-UX-PR 4 – Filmlisten kompakt und verständlich bedienen

- Der Content-Kopf zeigt den Gruppen-/Mitgliedskontext auch in der lokalen Sammlung. Native Auswahlaktionen behalten ausreichende Bedienflächen, lange Namen sind auf zwei sichtbare Zeilen begrenzt und für Accessibility vollständig beschriftet. Adaptive Anordnung erhält den Aktivitätszugang bei schmaler Breite und großer Schrift.
- „Gesehen/Backlog“ steht mit einer Ergebnisanzahl über der Steuerung. Ohne Einschränkung erscheint die aktive Gesamtzahl, mit Suche/Personen-/persönlichem Filter „X von Y“. Ein angewendeter Query-Snapshot einschließlich Quellanzahlen schützt vor alten Zahlen bei geänderten Filtern, Profilen oder Sortierungen; während der Berechnung erscheint ein Ladehinweis. Ohne gültigen persönlichen Kontext wird keine Ergebniszahl erfunden.
- Das native Menü „Filter & Sortierung“ enthält den modeabhängigen Personenfilter, in Gesehen „Meine Bewertung fehlt“ und die jeweilige Sortierung. Ein separates Symbolmenü wählt die Ansicht. Aktive Einschränkungen bleiben außerhalb sichtbar und einzeln entfernbar. Onboarding, bestehende Suche, Pull-to-refresh und zentraler Bewertungsablauf bleiben erhalten. Die kompaktere Syncdarstellung zeigt auch offline/während Sync ausstehende Änderungen und vollständige Fehlermeldungen.
- Gesehen und Backlog halten getrennte Sortierzustände. Gesehen behält Sehdatum/Bewertung/Titel; Backlog verwendet zusätzlich echte `addedAt`-Sortierungen „Neu hinzugefügt“/„Zuerst hinzugefügt“ und ausdrücklich benannte Erscheinungsjahrsortierungen. Jahreswerte werden numerisch verglichen, fehlende Datums-/Jahreswerte bleiben in beiden Richtungen am Ende. Titel und UUID lösen Gleichstände deterministisch auf. Legacy-Filme erhalten kein künstliches Hinzufügedatum.
- `ContentMovieSortRules` ist die gemeinsame reine Sortierregel des ausgelagerten SnapshotBuilders. Inputs und Signaturen enthalten beide Sortierungen sowie `Movie.addedAt`; reine Hinzufügedatumsänderungen lösen einen neuen Snapshot aus. Abbruch und Generationsschutz sowie der persönliche Kontextgate aus UX-PR 3 bleiben erhalten.
- `ContentRatingValuePresentation` und `ContentRatingValueView` verbinden optionalen Zahlenwert mit tatsächlicher Quelle für alle drei Stile: Gruppe/Kriterien, Gruppe/Fazit, Kriterien-Fallback im Fazitmodus oder TMDb. Ratingmodus, `showRatings`, `showTMDbRatingsInLists` und bestehende Badge-Stile bleiben maßgeblich. Textbeiträge und persönliche Beitragsstatus bleiben unabhängig von Zahlen; fehlende Werte erscheinen nicht als Null.
- Das adaptive Poster-Grid verwendet durchgängig 2:3-Poster. Dichte bestimmt weiterhin Mindestbreite/Abstand; große Accessibility-Schrift erhält breitere Spalten. Titel, Jahr, Status und optionale Quelle/Zahl stehen unterhalb des Posters. Navigation, Bewertung und bestätigtes Löschen bleiben über stabile Film-IDs getrennt. `ContentView_ViewStyle`-Rohwerte und sämtliche gespeicherten DisplaySettings-Werte bleiben unverändert.
- Ergänzte reine Tests prüfen Sortieroptionen, Datums-/Jahres-/Gleichstandsregeln, Zahlenquellen/Sichtbarkeit und Ergebniszahlen; Modelltests prüfen addedAt-only-Aktualisierung, getrennte Sortierungen und verspätete Ergebnisse. Die isolierte DEBUG-UI-Fixture nutzt den produktiven Header/MainArea für Menü-, Zähl-, Ansichts-, Schrift-/Breiten- und Aktionsprüfungen. Bestehende RatingDraft-/RatingSync-/Berechnungstests bleiben erhalten.
- Keine Änderung an `.xcodeproj`, Deployment Target, Concurrency, JSON-Formaten, Ratingberechnungen oder produktiven Speicher-/Sync-/Entwurfspfaden. Neue Dateien werden durch die vorhandenen `PBXFileSystemSynchronizedRootGroup`-Gruppen aufgenommen. Hier fehlen Swift und Xcode; keine Builds oder Swift-/UI-Tests ausgeführt. Tatsächliche statische Paket-/Installerprüfungen und konkrete lokale Abnahme stehen in der Lieferung.

## TL;DR

**TMC - The Movie Club** ist eine SwiftUI-App für iPhone und iPad zum Verwalten gemeinsamer Filmlisten, Backlog, Bewertungen, Filmabend-Planung, Ziele, Statistiken und TMDb-basierter Filmsuche. Das Xcode-Projekt setzt projektweit `IPHONEOS_DEPLOYMENT_TARGET = 26.0`, nutzt `iphoneos` und `iphonesimulator` sowie `TARGETED_DEVICE_FAMILY = 1,2`. Es wurde kein SwiftData, CoreData, `@Model`, `ModelContainer` oder `NSPersistentContainer` gefunden. Persistenz läuft über Codable-JSON in Application Support, kleine Metadaten in UserDefaults und CloudKit für Sync, Sharing und Gruppen.

## Key Concepts / Domänenbegriffe

- **Group / Gruppe**: Arbeitskontext für Filme, Mitglieder, Filmabende und Ziele. Moderne Gruppen sind UUID-basierte CloudKit-Sharing-Gruppen mit eigener Record Zone.
- **GroupContext**: Persistierte Routing-Metadaten aus `filmfreaks/GroupContext.swift`: `id`, `name`, `scope`, `zoneName`, `ownerName`. Andere Stores nutzen das, um private oder shared CloudKit DB plus Zone zu wählen.
- **Local / Legacy Group**: Ohne Gruppe oder mit nicht UUID-artigem Invite-Code fällt CloudKit bewusst auf den Public-DB-Pfad zurück. UUID-Gruppen dürfen ohne `GroupContext` nicht in Public DB fallen.
- **Watched / Backlog**: Zwei `Movie`-Arrays in `filmfreaks/MovieStore/MovieStore.swift`, lokal getrennt als `movies_watched.json` und `movies_backlog.json`.
- **Movie**: Codable-Domain-Entity in `filmfreaks/Movie.swift`. Enthält TMDb-Metadaten, lokale eingebettete Ratings, Cast, Directors, Genres, Keywords und Gruppenfelder.
- **Rating**: Per-Reviewer-Bewertung in `filmfreaks/Movie.swift`. Lokal in `Movie.ratings`, in CloudKit aber separat als `MovieRating`-Record gespeichert.
- **Rating Draft / Bewertungsentwurf**: Noch nicht abgegebene Eingaben mit eigener lokaler JSON-Persistenz unter `filmfreaks/RatingDrafts`. Entwürfe gehören zu Gruppe, Film und stabiler Mitglieds-ID und sind keine `Rating`-Beiträge.
- **Member / User**: Gruppenmitglied in `filmfreaks/Users+Store/User.swift`, CloudKit-RecordType `GroupMember`.
- **Movie Night**: Filmabend-Vorschlag mit Event, Responses, Activity und Roulette-Presets unter `filmfreaks/MovieNights`.
- **Goals**: Jahresziel und Custom Goals. Jahresziele sind `ViewingGoal`-Records, Custom Goals sind ein versioniertes Payload `ViewingCustomGoals` pro Gruppe.
- **Dirty Journal**: Dauerhaftes Retry-Log für noch nicht hochgeladene Movie-, MovieRating-, Mitglieder- und MovieNight-Änderungen.
- **Zone Change Token**: In UserDefaults gespeicherter CloudKit-Token für inkrementelle Zone-Changes pro Namespace, Scope und Zone.
- **TMDb**: Externe Movie-Datenquelle unter `filmfreaks/TMDbAPI`. API-Key wird aus Environment oder Info.plist gelesen.

## Architecture Map

- **App Shell**
  - `filmfreaks/filmfreaksApp.swift`
  - `FilmfreaksAppState` hält die Live-Stores weiterhin auf App-Ebene; `FilmfreaksLiveAppRoot` erhält diese gemeinsame Umgebung für Splash und ScenePhase-Refresh. CloudKit Share Delegate und URLCache bleiben am App-Einstieg.
  - Ein ausdrücklich aktivierter DEBUG-UI-Testpfad lädt stattdessen eine isolierte lokale Entwurfs-Fixture ohne Live-Stores; normale Debug- und alle Release-Starts verwenden die Live-Umgebung.
  - Injiziert `MovieStore`, `MovieNightStore`, `UserStore`, `CloudKitGroupStore`, `NetworkMonitor`, `DisplaySettings` als EnvironmentObjects.
- **Root UI und Navigation**
  - `filmfreaks/Content/ContentView.swift`
  - Ein zentraler `NavigationStack`; Hauptnavigation über Sheets in `filmfreaks/Content/ContentRouting.swift`.
- **Domain Stores**
  - `MovieStore`, `MovieNightStore`, `UserStore`, `GoalsStore`, `DisplaySettings`.
  - Stores sind überwiegend `@MainActor ObservableObject` und publizieren UI-State.
- **Local Persistence**
  - `filmfreaks/PersistenceManager.swift`: Movies, Backlog und Users als group-scoped JSON in Application Support.
  - `filmfreaks/RatingDrafts`: Versionierte, atomare JSON-Dateien je Entwurf, serialisierte Dateiarbeit außerhalb des MainActor und explizite Lebenszyklus-Checkpoints.
  - `filmfreaks/MovieNights/MovieNightLocalPersistence.swift`: ein Snapshot für alle Filmabend-Daten.
  - `filmfreaks/GroupScopedStorage.swift`: Pfade und UserDefaults-Keys.
- **CloudKit Sync Layer**
  - Routing: `filmfreaks/CloudKitRouting.swift`.
  - Groups: `filmfreaks/CloudKitGroupStore`.
  - Movies: `filmfreaks/CloudKitMovieStore` plus `filmfreaks/MovieCloudSyncCoordinator.swift`.
  - Ratings: `filmfreaks/RatingSync` und die produktive Anbindung unter `filmfreaks/MovieStore`; CloudKit-Zugriff über `filmfreaks/CloudKitRatingStore`.
  - Users: `filmfreaks/CloudKitUserStore.swift`.
  - Goals: `filmfreaks/CloudKitGoalStore.swift`.
  - Movie Nights: `filmfreaks/CloudKitMovieNightStore` plus `filmfreaks/MovieNights/MovieNightCloudSyncCoordinator.swift`.
- **External Services und Caches**
  - `filmfreaks/TMDbAPI` für TMDb HTTP API.
  - `filmfreaks/CachedAsyncImage.swift`, `URLCache.shared`, `RecommendationsCacheManager`, `SearchHistoryManager`, `PersonPopularityStore`.
- **Tests**
  - Unit-Tests unter `filmfreaksTests`, einschließlich isolierter Rating-Sync-Integrationstests, plus UI-Tests unter `filmfreaksUITests`.

Dependency-Richtung in Textform:

`SwiftUI Views -> Stores/ViewModels -> Local Persistence + CloudKit Stores -> CloudKit/TMDb/FileManager/UserDefaults`

Views sollten nicht direkt CloudKit oder Dateisystem schreiben. Der aktuelle Code hält diese Trennung überwiegend ein.

## Folder Map

- `filmfreaks/` root files: Domain-Modelle, Shared Utilities, CloudKit-Fassaden, Caches, App Entry Point.
- `filmfreaks/CloudKit`: Subscriptions, Push-Fetch, Remote-Notification-Debugging.
- `filmfreaks/CloudKitGroupStore`: Owned und shared Groups, Zone-Fetch, Sharing, Subscriptions.
- `filmfreaks/CloudKitMovieStore`: Movie Record Schema, Query, Modify, Merge, Routing, Zone Changes.
- `filmfreaks/CloudKitRatingStore`: MovieRating Schema, Query, Modify, Zone Changes.
- `filmfreaks/CloudKitMovieNightStore`: MovieNight Record Types, Snapshot, Modify, Routing, Zone Changes.
- `filmfreaks/Content`: Root UI, Header, Main Area, routing, derived list/activity snapshots.
- `filmfreaks/MovieStore`: MovieStore Lifecycle, Persistence, Cloud Sync, Mutations, Selections.
- `filmfreaks/Users+Store`: UserStore, selection, Cloud refresh, sync status, mutations.
- `filmfreaks/MovieNights`: MovieNight domain, store, calendar, planning, roulette, sheets und UI.
- `filmfreaks/MovieSearch`: TMDb-Suche, Empfehlungen, Scanner, ViewModel, Result-Komponenten.
- `filmfreaks/SearchResultDetail`: Detailansicht für TMDb-Suchergebnis und Add-to-list Flow.
- `filmfreaks/MovieDetail`: Movie-Detail, Ratings-Sheet, Metadata Load Coordinator; `RatingFlow` separates presentation request, single-editor session, submission, host and read-only detail draft status.
- `filmfreaks/RatingDrafts`: Entwurfsmodell, Identitätsauflösung, Editorzustand und getrennte lokale Persistenz.
- `filmfreaks/Testing`: Ausdrücklich aktivierte DEBUG-Fixture für den iCloud-unabhängigen Entwurfs-UI-Test.
- `filmfreaks/Goals`: Ziele, Custom Goals, GoalsStore, Goal UI.
- `filmfreaks/Stats`: StatsView, SnapshotBuilder, Karten und Drilldowns.
- `filmfreaks/Timeline`: Timeline ViewModel und UI.
- `filmfreaks/Settings`: Settings, Gruppenverwaltung, Appearance und Display Settings.
- `filmfreaks/TMDbAPI`: API-Fassade, Networking, Search, Details, People und Models.
- `filmfreaks/Notifications`: Push Deep Links, Local Notification State, Permission und User Identity.

## Data Model Map

### Movie und Rating

- `filmfreaks/Movie.swift`
- `Movie`
  - Identity: `id: UUID`
  - Display: `title`, `year`, `posterPath`, `tmdbRating`
  - TMDb: `tmdbId`, `genres`, `genreIds`, `keywords`, `keywordIds`, `cast`, `directors`
  - List state: `watchedDate`, `watchedLocation`, `suggestedBy`, `addedAt`, `addedById`, `addedByName`
  - Group: `groupId`, `groupName`
  - Embedded local ratings: `ratings: [Rating]`
- `Rating`
  - Identity: `id: UUID`, `reviewerId: UUID?`, `reviewerName`
  - Scores: `[RatingCriterion: Int]`, `comment`, `fazitScore`, `updatedAt`
  - Computed: optional average stars and normalized 0 to 10 score; nil without assigned criteria.
  - Pure calculations: `filmfreaks/Ratings/RatingCalculation.swift`; zero criteria are absent, not numeric zero ratings.
- `CastMember`
  - `personId`, `name`
  - Used for cast and directors.
- Codable migration exists for legacy `cast: [String]` to `[CastMember]` with temporary negative person IDs.

### Users and Groups

- `filmfreaks/Users+Store/User.swift`
  - `User`: `id`, `name`
- `filmfreaks/GroupContext.swift`
  - `GroupContext`: `id`, `name`, `scope`, `zoneName`, `ownerName`
  - Stored in UserDefaults key `GroupContextsById`
- `filmfreaks/MovieStore/MovieStore.swift`
  - `GroupInfo`: local list of known groups.

### Movie Nights

- `filmfreaks/MovieNights/MovieNightEvent.swift`
  - `MovieNightEvent`: group, start, created/updated date, proposer, optional movie ref, note, status.
- `filmfreaks/MovieNights/MovieNightResponse.swift`
  - `MovieNightResponse`: eventId, userId, userName, decision, respondedAt.
- `filmfreaks/MovieNights/MovieNightActivityEvent.swift`
  - Activity feed events: proposed, responded, statusChanged, deleted.
- `filmfreaks/MovieNights/MovieNightMovieRef.swift`
  - Snapshot of movieId, title, year, posterPath and tmdbId.
- `filmfreaks/MovieNights/Roulette/MovieRoulettePreset.swift`
  - Presets with selected movie refs for roulette.

### Goals

- `filmfreaks/ViewingCustomGoal.swift`
  - Types: decade, person, director, genre, keyword.
  - Rule plus target, createdAt, startYear, durationYears and semantic `uniqueKey`.
- `filmfreaks/ViewingCustomGoalsPayload.swift`
  - Versioned custom-goal payload.
- `filmfreaks/Goals/GoalsStore.swift`
  - Yearly goals as `[Int: Int]` and Custom Goals as `[ViewingCustomGoal]`.

### Settings and Caches

- `filmfreaks/Settings/DisplaySettings/DisplaySettings.swift`: appearance, layout, rating display mode and watch-provider settings.
- `filmfreaks/SearchHistoryManager.swift`: recent search queries in UserDefaults.
- `filmfreaks/RecommendationsCacheManager.swift`: recommendation cache in UserDefaults.
- `filmfreaks/PersonPopularityStore.swift`: popularity cache for person sorting.
- `filmfreaks/CachedAsyncImage.swift`: image cache helper.

## Sync/Storage

### Local Storage

- No SwiftData/CoreData stack was found.
- `filmfreaks/PersistenceManager.swift`
  - Base directory: Application Support via `GroupScopedStorage.applicationSupportRootURL()`.
  - Group directory: `FilmFreaks/groups/<safeGroupFolderName>`.
  - Files: `movies_watched.json`, `movies_backlog.json`, `users.json`.
  - Debounced writes: 0.55 seconds on serial queue `filmfreaks.persistence`.
  - Atomic writes are used.
  - Rating admission, acknowledgements and Cloud refresh use throwing immediate checkpoints. Strict reads drain newer deferred writes and report corrupt/unreadable JSON instead of accepting an empty baseline.
  - `PersistenceFileAccess` and `PersistenceWriteCoordinator` keep disk access injectable and serialize delayed writes with immediate checkpoints.
  - Migration from older UserDefaults keys exists and old keys are intentionally kept for rollback.
- `filmfreaks/MovieNights/MovieNightLocalPersistence.swift`
  - Stores all events, responses, activity and presets in one `movieNights.json` snapshot.
  - Schema version 3 with backwards-compatible decoding.
- `filmfreaks/RatingDrafts/RatingDraftStore.swift`
  - Separate draft files use schema version 1 and `GroupScopedStorage.ratingDraftURL`: `groups/<group>/rating_drafts/<local|group>/<movieId>/<reviewerId>.json` beneath the existing Application Support root.
  - `nil`/empty group IDs identify the standard context; UUID group IDs use lowercase canonical form. The `local`/`group` component keeps the standard context distinct from a named legacy group `default`.
  - Raw comment text, paragraphs, all criteria, optional Fazit, edit timestamp, draft/revision IDs and the complete original submitted rating are retained. No Movie cache or CloudKit record is written by draft editing.
  - Writes debounce for 0.3 seconds by default; explicit close/navigation/context/scene checkpoints drain captured pending snapshots. Filesystem and timing dependencies are injectable. Corrupt files and unknown versions remain errors instead of being overwritten.
- UserDefaults stores small state: current group, known groups, group contexts, selected user, goals, sync metadata, zone tokens and caches.

### CloudKit Routing

- `filmfreaks/CloudKitRouting.swift`
  - No groupId: public database.
  - GroupContext exists: private or shared database plus zone.
  - UUID-like groupId without GroupContext: throws `groupContextNotReady` and prevents unsafe public fallback.
  - Non-UUID groupId: legacy public database.

### CloudKit Record Types

- Groups: `FFGroup` in `filmfreaks/CloudKitGroupStore/CloudKitGroupStore.swift`.
- Movies: `Movie` with encoded `Movie` payload, `isBacklog`, `updatedAt`, `groupId`.
- Ratings: `MovieRating` with encoded `Rating` payload, `movieId`, `groupId`, `reviewerId`, `reviewerName`, `updatedAt`.
- Members: `GroupMember` with `groupId`, `memberId`, `name`, `updatedAt`.
- Goals: `ViewingGoal` and `ViewingCustomGoals`.
- Movie Nights: `MovieNightEvent`, `MovieNightResponse`, `MovieNightActivity`, `MovieRoulettePreset`.

### Sync Flow

- `filmfreaks/filmfreaksApp.swift` refreshes on scene active through `AppRefreshCoordinator`.
- `filmfreaks/Content/ContentView+Refresh.swift` performs pull-to-refresh for movies, users and movie nights in parallel.
- Movie and rating sync:
  - `MovieStore+CloudSync.swift` owns existing Movie queue triggers; `MovieStore+CloudRefresh.swift` loads movies and ratings through `MovieStoreCloudLoading`.
  - Zone groups use incremental changes with `CloudKitZoneChanges` and `CloudKitZoneChangeTokenStore`.
  - Public/legacy groups use query snapshots.
  - Full rating snapshots replace the remote baseline, including actual remote deletions; deltas apply changes and delete keys. Pending mutations and revisions newer than the fetch start protect local edits and deletes.
  - Local Movie changes are journaled by `filmfreaks/MovieCloudDirtyJournal.swift` and flushed by `MovieCloudSyncCoordinator`.
  - Rating changes use `RatingCloudDirtyJournal` and `RatingCloudSyncCoordinator`. The local authoritative cache is durably checkpointed before acknowledgement removes the matching journal generation. Movie payloads remain separate from MovieRating payloads.
  - Zone tokens fetched for Movies and Ratings are committed only after the merged local baseline is durable. Failed or discarded refreshes invalidate the fetched baseline.
- MovieNight sync:
  - `filmfreaks/MovieNights/MovieNightStore/MovieNightStore+CloudRefresh.swift` merges snapshots or zone changes.
  - Writes are queued and journaled through `MovieNightCloudSyncCoordinator` and `MovieNightCloudDirtyJournal`.
- User sync:
  - `filmfreaks/Users+Store/UserStore+CloudRefresh.swift` fetches `GroupMember` records.
  - Local users seed CloudKit if the remote group is empty.
- Goals sync:
  - `filmfreaks/Goals/GoalsStore.swift` persists to UserDefaults and writes to `CloudKitGoalStore`.

### Offline Behavior

- Movies, ratings and MovieNight writes are local-first and have durable dirty journals for later retry.
- Rating saves first commit the previous movie baseline and the new journal intention, then update the UI. Offline acceptance is a successful save with pending synchronization. `useCloud: false` commits the changed cache immediately without a cloud queue.
- Users have `MemberCloudDirtyJournal` and `UserCloudSyncCoordinator`. Goals remain without an equivalent durable retry journal.
- App activation, group activation, reconnect and available GroupContext resume eligible pending ratings, including restored journals of inactive groups. Permanent errors and exhausted retries require explicit retry; unresolved conflicts remain retained.

### CloudKit Sharing

- Sharing entry points: `filmfreaks/CloudKitShareAppDelegate.swift`, `CloudKitShareSceneDelegate.swift`, `CloudKitShareCoordinator.swift`, `CloudKitGroupStore+Sharing.swift`.
- `CloudKitGroupStore+Sharing.swift` creates a `CKShare` for the group root record.
- Group-related records should be children of the root record via `record.parent` for record sharing.
- One-time share hierarchy repair currently covers `Movie`, `MovieRating`, `GroupMember`, `ViewingGoal`, `ViewingCustomGoals`.

## UI Map

### Root

- `filmfreaks/filmfreaksApp.swift`
  - `WindowGroup` with `ContentView`, `ToastHost` and `SplashView` overlay.
- `filmfreaks/Content/ContentView.swift`
  - Main `NavigationStack`.
  - Header via `ContentHeaderView`.
  - Body via `ContentMainAreaView`.
  - No main `TabView` in the root. `TabView` appears only in `QuickStartView`.

### Main Screens and Sheets

- `filmfreaks/Content/ContentRouting.swift` centralizes sheet routes:
  - `.settings` -> `SettingsView`
  - `.quickStart` -> `QuickStartView`
  - `.movieSearch` -> `MovieSearchView`
  - `.users` -> `UsersView`
  - `.stats` -> `StatsView`
  - `.timeline` -> `TimelineView`
  - `.calendar` -> `MovieNightPlanningView`
  - `.activity` -> `GroupActivityListView`
  - `.goals` -> `GoalsView`
  - `.groupSettings` -> `NavigationStack { GroupSettingsView }`
  - `.movieRating(request)` -> `MovieRatingFlowHost`, owned above list rows and poster cells.

### Primary Flows

- Main list and backlog:
  - `ContentView` uses `MovieListMode.watched` and `.backlog`.
  - View styles: cards, compact list, poster grid via `ContentView_ViewStyle` AppStorage.
  - Derived list/grid items are built outside body by `ContentMovieItemsModel`. „Gesehen“ supports the personal „Meine Bewertung fehlt“ restriction in AND combination with search and the existing person filter; personal statuses come from saved MovieStore contributions, never draft files or per-cell journals.
- Search and add:
  - `MovieSearchView` -> TMDb search -> `SearchResultDetailView` -> add to watched or backlog through closures in `ContentRouting`.
- Movie detail:
  - `MovieDetailView` loads extra metadata through `MovieDetailLoadCoordinator`; its own/group rating entries present the shared `MovieRatingFlowHost`. Direct Content entries present that same host without entering detail.
  - `RatingDraftEditor` owns unsubmitted input. Matching drafts restore on entry; opening an unchanged editor creates no draft. The shared sheet has the areas „Meine Bewertung“ and „Gruppe“, with compact Fazit/comment input, locally remembered criteria expansion and a keyboard-aware save inset. Draft/conflict controls remain available.
  - Only an explicit rating save calls the PR-3 admission API. `.saved` and `.savedPendingSync` remove only the submitted draft revision; local failure and newer typing preserve the draft.
- Group settings:
  - `GroupSettingsView` creates, activates, shares, deletes and leaves CloudKit groups.
- Movie nights:
  - `MovieNightPlanningView`, calendar views, proposal sheets and roulette flows under `filmfreaks/MovieNights`.
- Push deep links:
  - `PushDeepLinkRouter` posts `.pushDeepLinkRequested`.
  - `ContentView+DeepLink.swift` switches group context, refreshes stores and opens `.activity`.

## Build & Configuration

- Xcode project: `filmfreaks.xcodeproj/project.pbxproj`
- Targets:
  - `filmfreaks`
  - `filmfreaksTests`
  - `filmfreaksUITests`
- Bundle ID: `de.marcfechner.filmfreaks`
- Display name: `TMC - The Movie Club`
- Marketing version: `1.5`
- Current project version: `3`
- Swift version setting: `SWIFT_VERSION = 5.0`
- Concurrency-related build settings:
  - `SWIFT_APPROACHABLE_CONCURRENCY = YES`
  - `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`
  - `SWIFT_UPCOMING_FEATURE_MEMBER_IMPORT_VISIBILITY = YES`
- Entitlements: `filmfreaks/filmfreaks.entitlements`
  - iCloud CloudKit container `iCloud.de.marcfechner.filmfreaks`
  - `aps-environment = development`
- Info.plist: `filmfreaks/Info.plist`
  - `CKSharingSupported = true`
  - `TMDB_API_KEY = $(TMDB_API_KEY)`
  - `UIBackgroundModes = remote-notification`
- Config files:
  - `filmfreaks/Debug.xcconfig` includes `Secrets.xcconfig`.
  - `filmfreaks/Release.xcconfig` includes `Secrets.xcconfig`.
  - `filmfreaks/Secrets.xcconfig` contains a concrete TMDb key in the uploaded project. Do not reproduce it. Rotate it and replace with local or CI-injected secrets.
- SPM:
  - No package product dependencies were found in the project file.

## Conventions

- Use SwiftUI Views plus `@MainActor ObservableObject` stores.
- Keep CloudKit access inside CloudKit store types or sync coordinators, not in Views.
- Use `GroupContext` and `CloudKitRouting` for every CloudKit route decision.
- For UUID-like groups, never fall back to public DB without `GroupContext`.
- Persist local state before or independently of CloudKit so the UI remains local-first.
- For large derived data, prefer snapshot/view models like `ContentMovieItemsModel`, `ContentActivityPreviewModel`, `StatsViewModel`.
- Store large arrays in Application Support JSON, not UserDefaults.
- Keep record sharing children attached to the group root record with `record.parent`.
- Prefer deterministic record names for idempotent CloudKit writes.
- Prefer tests around pure builders and merge logic. Existing tests already cover Content, Stats, Persistence, MovieNights, CloudRouting and UserStore.

## How to work on this project

### Setup Steps

1. Open `filmfreaks.xcodeproj`.
2. Ensure signing team and iCloud container match your Apple Developer account.
3. Replace `filmfreaks/Secrets.xcconfig` with a local untracked file or CI-provided config.
4. Set `TMDB_API_KEY` via xcconfig or environment. The app reads Environment first, then Info.plist.
5. Run unit tests under `filmfreaksTests`, especially Persistence, CloudRouting, MovieNights, Content and Stats after sync changes.
6. Test CloudKit on real devices for private/shared database behavior. Simulator is not enough for all sharing and push flows.

### Where to start as a new dev

- Entry point: `filmfreaks/filmfreaksApp.swift`.
- Root UI and sheet routing: `filmfreaks/Content/ContentView.swift` and `filmfreaks/Content/ContentRouting.swift`.
- Movie domain and sync: `filmfreaks/Movie.swift`, `filmfreaks/MovieStore`, `filmfreaks/CloudKitMovieStore`, `filmfreaks/CloudKitRatingStore`.
- Group and sharing: `filmfreaks/GroupContext.swift`, `filmfreaks/CloudKitRouting.swift`, `filmfreaks/CloudKitGroupStore`.
- MovieNight sync: `filmfreaks/MovieNights/MovieNightStore`, `filmfreaks/MovieNights/MovieNightCloudSyncCoordinator.swift`, `filmfreaks/CloudKitMovieNightStore`.
- Stats performance: `filmfreaks/Stats/StatsViewModel.swift`, `filmfreaks/Stats/StatsSnapshotBuilder.swift` and extensions.

### Feature Workflow

- Add or update the Codable domain model first.
- Decide storage scope: file JSON, UserDefaults, CloudKit record, or cache.
- Add local persistence and migration before CloudKit sync.
- Route CloudKit through `CloudKitRouting` and set parent root for shared zones.
- Add store mutation API, then UI route or ViewModel.
- Add tests for model decoding, merge behavior, sync routing, and derived snapshots.
- Check large derived work is not in a SwiftUI body.

## Quick Wins

1. Rotate the TMDb key and remove `filmfreaks/Secrets.xcconfig` from versioned artifacts or replace it with a template plus local override.
2. Use `CloudKitUserStore.upsertMembersBatch` in `UserStore+CloudRefresh.swift` initial seeding instead of one CloudKit save per user.
3. Add a concurrency limit to `MovieStore+Mutations.swift` cast migration. The current `withTaskGroup` creates one child task per target movie.
4. Move MovieStore diffing and zone-change apply to dictionary-based merge helpers to reduce MainActor O(n) work.
5. Include MovieNight record types in `CloudKitGroupStore+Sharing.swift` share hierarchy repair if older movie-night records need to become visible in existing shares.
6. Add durable retry or explicit sync-failed UX for goals; preserve the existing Movie, Rating and member queue contracts.
7. Replace broad `print` calls in CloudKit paths with `Logger` categories and structured sync events.
8. Replace full-array equality/signature checks in Content and Stats with revision-based invalidation.
9. Add a small CloudKit schema note or fixture documenting queryable fields and required indexes.
10. Review `CloudKitActivityPushFetchCoordinator.swift` because its record fetch and local notification handling are gated behind `#if DEBUG`.

## TMC-RATINGS-PR 1 – Bewertungsberechnung und fehlende Werte (historischer Änderungsstand)

- `Rating.averageStars` und `averageScoreNormalizedTo10` liefern `Double?`. Ohne positive Kriterien ist das Ergebnis `nil`.
- `RatingCalculation` ist `nonisolated` und verwendet nur Eingabewerte. Modell, Bewertungsübersicht, Aktivitäten und Statistiken verwenden die gemeinsame Logik.
- `Movie.averageRating` mittelt ausschließlich vorhandene Personen-Kriterienwerte. Jede Person zählt gleich, auch bei unterschiedlich vielen ausgefüllten Kriterien. Text- und reine Fazitbeiträge senken den Kriterienwert nicht mehr.
- `Movie.averageFazit` berücksichtigt weiterhin gespeicherte Fazitwerte. Im Fazit-Anzeigemodus gilt zuerst der Film-Fazitdurchschnitt, nur bei dessen Fehlen der Kriterien-Gruppendurchschnitt. Der separat einstellbare TMDb-Fallback bleibt erhalten.
- Einzelkarten, Rezensionen und Vorschau zeigen fehlende Kriterien als „Nicht vergeben“. Beiträge und numerische Wertungen werden in Gruppenübersicht und Statistik separat gezählt. Reiner Text bleibt als Rezension, Mitgliederbeitrag und Aktivität erhalten.
- Benachrichtigungstexte ohne numerischen Wert enthalten keinen künstlichen `0/10`-Zusatz. Die bestehende DEBUG-/Release-Aktivierung der Push-Verarbeitung ist unverändert.
- Gespeicherte Felder, Kriterien, IDs, Kommentare, Codable-Formate, JSON-Persistenz und CloudKit-Schreibpfade sind unverändert. Keine Datenmigration und kein pauschales Neuschreiben erforderlich. Die Backlog-Bewertungssperre bleibt bestehen.
- Gewichtungsdetails und Prüfpunkte stehen im Abschnitt „Rating calculation contract“ der `ARCHITECTURE_NOTES.md`. Neue Regressionstests liegen unter `filmfreaksTests/Ratings`, `MovieDetail`, `Content`, `Notifications`, `MovieSearch/Discovery` und `Stats`.
- Validierungsgrenze dieser Umsetzung: Linux-Umgebung ohne Xcode und Swift-Compiler; kein iOS-Build und kein Swift-Testlauf ausgeführt. Die mitgelieferte lokale Prüfliste beschreibt die noch ausstehenden Xcode-Prüfungen.

## TMC-RATINGS-PR 2 – Dauerhafte Bewertungswarteschlange als Grundlage (historischer Änderungsstand)

- Neue Komponenten liegen unter `filmfreaks/RatingSync`: stabile Mutationen und Schlüssel, einmalige Legacy-Auflösung, injizierbares Dateisystem, versioniertes Journal, reine Queue-Projektion, Zeitabstraktion, Retry-Policy, Ereignisse und Coordinator.
- Der Schlüssel ist `(groupId?, movieId, reviewerId)`. Mutations-ID und vollständiger vorbereiteter Payload werden vor einem Versand atomar gespeichert. Neue lokale Absichten ersetzen ältere für denselben Schlüssel; eine Bestätigung gilt ausschließlich für die passende Mutations-ID.
- Journaldateien liegen in den bestehenden Application-Support-Gruppenordnern. Der Standardkontext bleibt `nil` und routet weiterhin wie bisher; sein separater Dateiname vermeidet eine Kollision mit einer ausdrücklich `default` genannten Legacy-Gruppe.
- Lesefehler, beschädigtes JSON, fremde Schemaversionen und Schreibfehler werden weitergegeben. Es gibt keinen automatischen Reset beschädigter Daten. Fehlgeschlagene Speicherung erlaubt keinen Versand.
- Wiederherstellung, begrenzte gleichzeitige Übertragungen, zusammengefasste Flush-Auslösung, gespeicherter Backoff, CloudKit-Retry-Hinweise und blockierte Zustände sind vorbereitet. Fehlender GroupContext, Berechtigungsfehler und Konflikte lösen keine automatische Endlosschleife aus.
- `CloudKitRatingStore` bleibt für vorhandene Aufrufer direkt verwendbar. Die Schreibpfade erhalten nun Zeitstempel, prüfen Fetch-Fehler, setzen/reparieren Parent-Referenzen, behandeln bereits fehlende Records beim Löschen als Erfolg und liefern Konflikte statt veraltete Inhalte blind zu überschreiben.
- Es bleibt bei `MovieRating` und dem vorhandenen Record-ID-Format. UUID-Gruppen ohne GroupContext gelangen nicht in die Public DB. Private-, Shared-, Legacy- und Standardkontext bleiben erhalten.
- Noch keine produktive Anbindung der neuen Queue: MovieStore, App-Lebenszyklus, Refresh, Netzwerkbeobachter und Oberfläche bleiben in diesem PR unverändert. Die PR-1-Berechnungen und deren Testkorrektur sind im Ausgangsprojekt enthalten und bleiben erhalten.
- Schnittstellen, Garantien, Konfliktregel, Grenzen und konkrete PR-3-Schritte stehen im neuen Abschnitt „Rating sync foundation“ der `ARCHITECTURE_NOTES.md`.
- Validierung: statische Code-/Aufruferprüfung und Paket-/Installer-Prüfungen. Xcode und Swift fehlen in dieser Umgebung; kein iOS-Build und kein Swift-Testlauf ausgeführt. Die Lieferung enthält eine konkrete lokale Prüfliste.

## TMC-RATINGS-PR 3 – Produktiver dauerhafter Bewertungssync

- `MovieStore+RatingMutations.swift` ersetzt direkte produktive Bewertungsaufrufe. `MovieRatingWriteContext` bindet Zielgruppe und Aktivierung; Movie-ID und stabile Reviewer-ID werden vor asynchroner Arbeit erfasst. Ein A→B→A-Gruppenwechsel ist eine neue Aktivierung.
- Ein angenommener Cloud-Speichervorgang besitzt eine synchron geschriebene Movie-Baseline und eine atomar gespeicherte vollständige Rating-Absicht. Erst danach ändert sich die lokale Ansicht. Vor Journalbereinigung schreibt `MovieStore+RatingCheckpoint.swift` den bestätigten maßgeblichen Stand synchron; beim inaktiven Gruppenkontext werden dessen eigene Caches strikt gelesen. Dadurch übersteht auch ein bereits bestätigter Upload einen anschließenden Offline-Neustart.
- `MovieRatingSaveResult` unterscheidet `.saved`, `.savedPendingSync`, `.localFailure(message:)` und `.notAllowed(message:)`. Lokaler Fehler lässt die Eingaben ungespeichert; ausstehender Cloud-Sync ist ein lokal erfolgreicher Speichervorgang. Der Editor prüft zusätzlich Gruppe, Aktivierung, Film, Profil und eine bei jeder Eingabe erneuerte Entwurfsrevision, bevor ein Abschluss den Entwurf als gespeichert markiert.
- Wiederherstellung erfolgt vor dem ersten Cloud-Abgleich. Journal-Erkennung berücksichtigt gespeicherte Gruppen unabhängig von der aktuellen Gruppenliste. Fehlerhafte Journale oder Movie-Caches werden erhalten und als Fehler sichtbar; ein anderer Gruppenbestand kann unabhängig verarbeitet werden.
- Pending-Upserts schützen den lokalen Payload; Pending-Deletes verhindern Wiederauftauchen. `MovieRatingRefreshState` schützt auch schon bestätigte Änderungen gegen früher gestartete Abfragen. `MoviePresenceRefreshState` schützt parallel lokale Filmänderungen und -löschungen. Vollabfragen und Deltas übernehmen echte Remote-Löschungen; Zone-Tokens werden erst nach dauerhaftem Merge bestätigt.
- Initialupload verwendet den zum Uploadzeitpunkt aktuellen lokalen Stand und übernimmt vorhandene Rating-Absichten. Vorgemerkte Löschungen werden nicht durch die Migration eingebetteter Ratings rückgängig gemacht. Nach bereits bekannter Cloud-Baseline bedeutet eine leere Vollabfrage eine echte leere Bibliothek. Rating-Overlays erzeugen niemals einen Film; nach dauerhaft gespeicherter Filmabwesenheit werden verbliebene Aufträge generationstreu verworfen.
- Temporäre Fehler folgen dem gespeicherten Backoff und maximal fünf Versuchen. Fehlender GroupContext und behebbarer Journalfehler werden gezielt erneut freigegeben. Dauerhafte Fehler und ausgeschöpftes Budget bleiben bis zum ausdrücklichen Wiederholen in den Einstellungen stehen. Ein eindeutig neuerer Server-Payload wird dauerhaft übernommen; gleiche oder unbekannte Konfliktzeitpunkte bleiben blockiert und können durch eine neue Bearbeitung oder `acceptServerRating(key:matchingMutationID:)` aufgelöst werden.
- `pendingCloudChangesCount` enthält Movie- plus Rating-Aufträge genau einmal. `pendingRatingChangesCount` ist dessen Rating-Anteil. Content und Einstellungen addieren ausschließlich den unabhängigen Mitgliederstatus. Erfolgreicher Movie-Fetch löscht keine offenen Rating-Fehler.
- Berechnungslogik aus PR 1, Textbeiträge, Backlog-Sperre, Movie/MovieRating-Trennung, JSON- und CloudKit-Routing bleiben erhalten. Neue Dateien nutzen die vorhandenen synchronisierten PBX-Gruppen. `.xcodeproj`, Deployment Target, Concurrency-Einstellungen und DEBUG-/Release-Push-Aktivierung bleiben unverändert.
- Neue isolierte Integrations- und Regressionstests verwenden temporäre Persistenz, Fake-Cloud, kontrollierte Fortsetzungen und künstliche Zeit. Diese Linux-Umgebung enthält weder Swift noch Xcode; hier wurde kein iOS-Build und kein Swift-Test ausgeführt. Debug-/Release-Build, sämtliche Unit-Tests und reale Private-/Shared-iCloud-Prüfungen sind anhand der Prüfliste der Lieferung lokal auszuführen.

## TMC-RATINGS-PR 3 – Buildfix 1

- `CloudKitMoviePayloadError.malformedRecord` ist in `CloudKitMovieStore+Schema.swift` zentral als `nonisolated`-Fehlertyp definiert. Die drei PR-3-Verwendungen in Vollabfrage, Legacy-Auflösung und Zone-Delta hatten diesen Typ bereits verwendet; die Deklaration fehlte im gelieferten Paket.
- Der Fix ergänzt ausschließlich die fehlende Deklaration. Fehlerhafte Movie-Payloads bleiben Fehler statt vermeintlicher Remote-Löschungen. Routing, Persistenz, Retry-Logik und Projekteinstellungen bleiben unverändert.
- Statische Prüfung der drei Verwendungen sowie Paket-/Installer-Prüfung; mangels Swift/Xcode kein Build oder Swift-Testlauf in dieser Umgebung.

## TMC-RATINGS-PR 4 – Bewertungsentwürfe zuverlässig sichern und fortsetzen

- `RatingDraftKey` verwendet kanonischen Gruppenkontext, Movie-ID und stabile ausgewählte Mitglieds-ID. Anzeigenamen ändern den Schlüssel nicht. Ohne gültig ausgewähltes Mitglied derselben Gruppe entsteht kein bearbeitbarer Entwurfskontext. Eine eindeutige bestehende Legacy-Bewertung kann weiterhin über Namen oder ihre im Entwurf bewahrte Rating-ID aufgelöst werden.
- `RatingDraft` speichert Schema 1, Entwurfs-ID, bei jeder Bearbeitung neue Revision, alle Kriterien, optionales Fazit, den unbearbeiteten Kommentar, Änderungszeit und die vollständige ursprüngliche abgegebene Bewertung. Erst `beginSubmission()` erzeugt den normalisierten Rating-Payload; Entwurfsabsätze und Eingaben bleiben bis dahin unverändert.
- `RatingDraftStore` hält Eingaben sofort unter ihrem bestehenden Schlüssel vor. `RatingDraftDiskStorage` serialisiert JSON-Arbeit und atomare Dateischreibvorgänge außerhalb des MainActor. Der Standard-Debounce beträgt 0,3 Sekunden; Generationen verhindern, dass alte Schreib- oder Löschabschlüsse neuere Eingaben entfernen oder einen verworfenen Entwurf wiederherstellen.
- Beim Profil-/Gruppen-/Filmwechsel werden bereits unter dem alten Schlüssel vorgemerkte Eingaben vor dem Laden des neuen Kontextes abgeschlossen. Detailnavigation, Sheet-Schließen und inaktive/Hintergrund-Szenen lösen Checkpoints mit kurzer iOS-Hintergrundzeit aus. Der Schließen-Button wartet auf den Checkpoint und hält das Sheet bei Fehler offen; interaktives Schließen erhält ebenfalls einen Checkpoint. Die Lösung benötigt keinen App-Beenden-Callback.
- Bloßes Öffnen oder programmgesteuertes Aktualisieren erzeugt keine Bearbeitung und keine Datei. Vorhandene Entwürfe erscheinen dezent als „Entwurf“. Eine inzwischen geänderte oder gelöschte abgegebene Bewertung verlangt „Entwurf fortsetzen“ oder „Aktuelle Bewertung laden“. Fortsetzen übernimmt bewusst die aktuelle Bewertung als neue Ausgangsfassung; Laden verwirft den Entwurf ausdrücklich. Reine Änderungen an Namen, Record-ID oder Cloud-Zeitstempel erzeugen keinen künstlichen Inhaltskonflikt.
- „Entwurf verwerfen“ entfernt nur die passende Revision und lädt die zuletzt ausdrücklich gespeicherte Bewertung. Fehlende Filme werden als nicht mehr verfügbar dargestellt; der Entwurf bleibt lokal erhalten und kann keinen Movie anlegen. Backlog bleibt gesperrt.
- `.saved` und `.savedPendingSync` aus PR 3 gelten als dauerhaft lokal angenommene Bewertung. Nur deren übergebene Entwurfsrevision wird bereinigt, auch bei nachfolgendem Profil-/Gruppenwechsel. Während des Speicherns neuere Eingaben bleiben roh und ungespeichert erhalten und werden auf die angenommene Bewertung bezogen. `.localFailure` oder `.notAllowed` erhalten den Entwurf. Überholte Abschlüsse verändern weder fremde Eingaben noch deren Speicherkennzeichnung.
- Entwürfe bleiben vollständig außerhalb von `Movie.ratings`, Rating-Journal, MovieRating-CloudKit-Records, Durchschnitten, Statistiken, Aktivitäten und Benachrichtigungen. Vorhandene JSON-Modelle, Bewertungsskalen, Reviewer-Identitäten und die PR-1-/PR-2-/PR-3-Sync-Garantien bleiben bestehen. Die Projektdatei sowie Deployment- und Concurrency-Einstellungen sind unverändert; neue Dateien nutzen vorhandene synchronisierte PBX-Gruppen.
- Neue Tests unter `filmfreaksTests/RatingDrafts` verwenden temporäre Dateien, kontrollierte Zeit, Dateifehler und Fake-Cloud. Sie prüfen Wiederherstellung, Identität, Kontextwechsel, Konflikte, Verwerfen, Generationen, PR-3-Annahme und die Trennung von abgegebenen Ratings. `RatingDraftUITests` schreibt im echten Editor, schließt und öffnet ihn erneut und setzt den Entwurf nach App-Neustart fort; sein DEBUG-Testmodus besitzt eigene Persistenz und benötigt keine echte iCloud-Verbindung.
- Validierungsgrenze: In dieser Linux-Umgebung sind weder Xcode noch Swift verfügbar. Es wurden hier kein iOS-Build, keine Swift-Unit-Tests und kein UI-Test ausgeführt. Die lokale Prüfliste der Lieferung beschreibt Debug-/Release-Build, vollständige Tests und manuelle Entwurfsprüfungen mit Profil-/Gruppenwechsel, Hintergrund und Offline-Speichern.

## TMC-UX-PR 1 – Gemeinsamer Bewertungsablauf und direkte Bewertungszugänge

- `MovieRatingFlowRequest` erfasst Film-ID, ursprünglichen `MovieRatingWriteContext` einschließlich Aktivierungs-ID und Einstieg `.ownRating` oder `.groupRatings`. Eine Präsentations-ID unterscheidet neu geöffnete Abläufe. Kein Listenindex und kein alter Movie-Snapshot dient als Schreibquelle.
- `MovieRatingFlowSession` besitzt genau einen `RatingDraftEditor`. Sie löst den aktuellen Movie nach ID im Store auf und übernimmt Kontextprüfung, Aktivierung, Legacy-Auflösung nach geladenem `baselineRatingID`, Verfügbarkeit, `beginSubmission`, PR-3-Aufruf und `completeSubmission`. Die Submission liegt in einer eigenen kleinen Extension. Späte Abschlüsse bereinigen weiterhin ausschließlich die ursprüngliche Entwurfsrevision, auch wenn die Präsentation bereits geschlossen wurde.
- `MovieRatingFlowHost` bindet den gemeinsamen Ablauf an das bestehende Formular und die vollständige Rezensionsnavigation. Speicherfeedback bleibt im sichtbaren Ablauf stehen und wird bei neuer Eingabe gelöscht. Ein Mitgliedswechsel sichert den bisherigen Schlüssel und lädt den neuen; Umbenennung ändert weder Eingaben noch Revision. Gruppen-/Aktivierungswechsel sichert den alten Entwurf, sperrt den alten Kontext und schließt die Präsentation.
- Der eigene Zugang steht direkt unter dem Filmkopf: „Jetzt bewerten“ oder „Bewertung bearbeiten“. Der bisherige Gruppenzugang startet denselben Ablauf bei „Alle Bewertungen“. Karten und kompakte Liste besitzen separate Buttons neben der Filmnavigation und eine führende Swipe-Aktion ohne Full-Swipe. Poster besitzen Kontextmenü- und Accessibility-Aktion. Löschbestätigungen und normale Navigation bleiben bestehen.
- Content hält `.movieRating(request)` im bestehenden zentralen Sheet-Routing oberhalb der Zeilen und Zellen. Filter, Sortierung, Refresh und eine verschwundene Ausgangszeile zerstören weder Session noch Speicherabschluss. Ein tatsächlich entfernter Film wird als nicht verfügbar angezeigt und nicht wiederangelegt. Direkte Zugänge erzeugen keine Detailansicht und starten deshalb keine Detail-Metadatenabfrage, kein Detail-Onboarding und keine automatische Sehdatumsbelegung.
- `OwnMovieRatingResolver` ist gemeinsame reine Logik für gespeicherte eigene Beiträge. Stabile Reviewer-ID hat Vorrang, ein erinnerter Legacy-Baseline-Datensatz bleibt zugeordnet, Namensfallback verlangt sowohl einen eindeutigen Legacy-Beitrag ohne Reviewer-ID als auch ein eindeutig passendes Mitglied. Text- und reine Fazitbeiträge zählen als vorhanden. Die Logik kann im nachfolgenden UX-PR 3 wiederverwendet werden.
- Detail hält für sein Entwurfskennzeichen ausschließlich `MovieRatingDraftStatusProjection`: gezieltes Lesen beim Kontextwechsel und nach dem Sheet-Schließen, kein zweiter editierbarer Editor. Keine Entwurfsdateiabfrage pro Listenzeile. Der injizierte `draftStore` wird bis zum gemeinsamen Host und zur normalen Detailnavigation weitergereicht.
- Die DEBUG-UI-Fixture verwendet weiterhin isolierte JSON-Dateien und Defaults, jetzt mit echten Karten-/Listen-/Grid-Komponenten und gemeinsamen Flow. Testaktionen erlauben Sortieren, Refresh, Ausblenden/Entfernen, Profil-/Gruppenwechsel und Umbenennen bei offenem Ablauf. Test-only UserStore-Instanzen unterdrücken Änderungen an globaler Mitgliedspersistenz und Benachrichtigungsidentität. Lokale Schreibfehler und pending Sync werden ohne echte Cloud-Anfragen injiziert.
- Ergänzt sind Session-, Identitäts-, Statusprojektions- und UI-Regressionstests. Die vorhandenen RatingDraft-, RatingSync- und Berechnungstests bleiben erhalten. Die Projektdatei ist bytegleich; Deployment Target, Concurrency, JSON-Formate und CloudKit-Schreib-/Routingmodule wurden nicht verändert. Neue Dateien nutzen bestehende `PBXFileSystemSynchronizedRootGroup`-Gruppen.
- Validierungsgrenze: In dieser Linux-Umgebung fehlen Swift und Xcode. Kein iOS-Build, kein Swift-Unit-Test und kein UI-Test wurde hier ausgeführt. `LOCAL_CHECKLIST.md` der Lieferung beschreibt die ausstehenden lokalen Builds, vollständigen Testläufe und Geräteprüfungen. Tatsächlich ausgeführte statische Paket-/Installerprüfungen stehen in `VALIDATION.md`.

## TMC-UX-PR 2 – Bewerten kompakt und Speichern jederzeit erreichbar machen

- `MovieRatingsSheetView` verwendet weiterhin genau den gemeinsamen Ablauf aus UX-PR 1. Ein gemeinsamer `NavigationStack` enthält die Bereiche „Meine Bewertung“ und „Gruppe“ sowie den vollständigen Rezensionen-Reader. `MovieRatingFlowRequest.entry` setzt den anfänglichen Bereich. Gruppenbeiträge bleiben unabhängig von einer eigenen Abgabe erreichbar.
- „Meine Bewertung“ zeigt einen kleinen Filmkopf mit Poster, Titel und Jahr sowie das aktive Mitglied. Danach folgen das optionale Fazit und der optionale Kommentar. Alle sieben Einzelkriterien stehen in der aufklappbaren Gruppe „Kriterien“ mit „X von 7 bewertet“. Der zuvor große Kopf und der Speicherbutton am Formularende entfallen.
- `MovieRatingCriteriaSectionView` merkt ausschließlich seine Darstellung in `UserDefaults` unter `MovieRatingCriteriaExpanded`; bei fehlender Einstellung beginnt sie eingeklappt. Auf-/Zuklappen ändert keine Editor-Bindings, legt keinen Entwurf an und gibt nichts ab. Ausgeblendete gespeicherte Kriterien bleiben bei Fazit-/Textänderungen im vollständigen Payload erhalten.
- Kriterien verwenden unverändert 0 für nicht vergeben und die bestehenden drei Stufen. Das Fazit verwendet weiter 1 bis 10, UI-0 wird auf `nil` abgebildet. Reine Text-, Fazit- und Kriterienbeiträge bleiben möglich; Berechnungslogik und Datenformate sind unverändert.
- `MovieRatingSaveBar` liegt als `safeAreaInset(edge: .bottom)` außerhalb des scrollenden Formulars und folgt der Keyboard-Safe-Area. Nur im eigenen Bereich und auf der Navigationswurzel ist sie sichtbar. Sie verwendet `canSubmit`/`isSaving`, verhindert doppelte Abgaben und zeigt die lokale Annahme beziehungsweise pending Sync an. Lange Rückmeldungen sind in der Leiste auf drei Zeilen begrenzt und vollständig per Accessibility verfügbar; vollständige Editorfehler bleiben zusätzlich im scrollbaren Entwurfsstatus erreichbar.
- Die tatsächlichen Eingabefelder bleiben während `isSaving` anhand `canEdit` bearbeitbar. Neue Eingaben erzeugen weiterhin eigene Revisionen; der bestehende `completeSubmission`-Vertrag verhindert deren Bereinigung oder gespeicherten Kennzeichnung durch einen alten Abschluss. Entwurfs-Verwerfen/Konfliktaktionen sind während einer laufenden Abgabe vorübergehend gesperrt.
- Der Profilzugang öffnet ein natives Menü mit aktuellen Mitgliedern derselben Gruppe. `MovieRatingFlowSession.selectMember` sichert vor einer ausdrücklich gewählten Änderung den bisherigen Entwurf, prüft danach ursprüngliche Aktivierung/Kontext und aktuelles Zielmitglied und ändert erst dann `UserStore.selectedUser`. Ein Flush-Fehler erhält Auswahl, Kontext und Inhalt und zeigt den Fehler. Auch ein fehlendes Profil kann hier gewählt werden. Während dieses expliziten Wechsels sind Eingabe/Abgabe und Schließen kurz gesperrt; externe Gruppen-/Profilwechsel bleiben weiterhin über den vorhandenen Host abgesichert.
- Der neue rein lesende `RatingDraftEditor.draftRevision` erlaubt, eine während eines suspendierten Checkpoints noch eingetroffene letzte Eingabe ebenfalls vor dem Wechsel zu sichern. Die Session prüft die Revision nach dem Flush erneut. JSON-Persistenz, Generationenschutz, CloudKit-Routing und PR-3-Annahme wurden nicht verändert.
- Präsentation beginnt direkt bei `.large`, Formular und Speicherbereich verwenden eine maximale Inhaltsbreite von 660 Punkten. Interaktives Tastaturschließen, Dynamic Type und native Bedienflächen bleiben erhalten; keine Keyboard-Safe-Area wird ignoriert. Der gemeinsame Slider besitzt direkte Accessibility-Identifier und mindestens 44 Punkte Bedienhöhe.
- Kleine UI-Module unter `MovieDetail/RatingFlow` trennen Filmkopf, Kriterien, Mitgliedsmenü, Speicherleiste und Rezensionenziel. Der injizierbare `uiDefaults`-Store wird auch über Detail an den Host gereicht, damit die isolierte UI-Fixture keine globalen Darstellungspräferenzen liest oder schreibt.
- Neue Unit-/Integrationstests prüfen Profilcheckpoint/Reihenfolge/Fehler, alte und neue Kontexte, letzte Eingabe während Flush, Kriterienerhalt und neue Entwurfsrevision während Save. Dreizehn neue UI-Tests prüfen Erstzugriff, Aufklappung ohne Entwurf, alle Beitragsarten, Tastatur/große Schrift, Gruppen-/Reader-Navigation und echte Mitgliedsauswahl. Der vorhandene Close-/Reopen-/Relaunch-Test und die RatingDraft-/RatingSync-/Berechnungstests bleiben erhalten. Teststeuerung, Dateifehler und künstliche Verzögerung sind ausschließlich DEBUG und ohne echte iCloud-/TMDb-Anfragen.
- Projektdatei, Deployment Target und Concurrency-Einstellungen bleiben bytegleich. Neue Dateien werden über bestehende `PBXFileSystemSynchronizedRootGroup`-Gruppen aufgenommen. Hier fehlen Swift und Xcode: keine Builds oder Swift-/UI-Tests ausgeführt. `LOCAL_CHECKLIST.md` der Lieferung enthält die konkrete lokale Abnahme, `VALIDATION.md` die tatsächlich ausgeführten Prüfungen.

## TMC-UX-PR 3 – Fehlende eigene Bewertungen gezielt finden

- `ContentPersonalRatingContext` erfasst aktuelle Movie-/User-Gruppe, ausgewähltes Mitglied, Mitgliederbestand und den unveränderten `MovieRatingWriteContext` einschließlich Aktivierung. Die Kontextvalidierung verwendet `RatingDraftContextResolver`; ohne gültiges aktuelles Mitglied entsteht kein verfügbarer persönlicher Status. Bereits bekannte Ausgangs-Rating-IDs können als optionale reine Kontextwerte übergeben werden; Listen laden dafür keine Entwürfe.
- `OwnMovieRatingResolver.resolution` erweitert die bestehende gemeinsame Zuordnung um nachvollziehbare Ergebnisse: abgegebener Beitrag, fehlend, mehrdeutig und nicht verfügbar. Die vorhandenen `rating`-Schnittstellen delegieren dorthin. Stabile IDs haben Vorrang, bekannte fremde IDs werden nie durch gleiche Namen übernommen; Namensfallback benötigt eindeutige Legacy-Beiträge und eindeutige tatsächliche Mitglieder. Unbekannte historische Umbenennungen werden nicht geraten. Vorhandene Beiträge zählen auch bei leerem Inhalt oder ausschließlich Text/Fazit; Durchschnittswerte entscheiden nicht über Vorhandensein.
- Der persönliche Filter „Meine Bewertung fehlt“ erscheint ausschließlich unter „Gesehen“. Er nimmt nur eindeutig fehlende Beiträge auf; mehrdeutige ältere Beiträge bleiben neutral und werden in der ungefilterten Ansicht als „Eigene Zuordnung unklar“ gekennzeichnet. Ohne gültige Person zeigt der aktive Filter den gemeinsamen Zustand mit „Mitglied auswählen“, nicht die gesamte Sammlung als fehlend.
- Die Filterwahl ruht im Backlog und gilt bei Rückkehr erneut für das aktuelle Mitglied. Ein Profilwechsel innerhalb derselben Gruppe behält sie; jede neue Gruppenaktivierung setzt sie auf „Alle“ zurück. Suche, bisheriger Personenfilter und persönlicher Filter werden mit UND verbunden. Der Backlog verwendet weiterhin „Vorgeschlagen von“. Aktive Einschränkungen haben einzelne Rücksetzaktionen; keine Aktion entfernt beiläufig die anderen Einschränkungen.
- `ContentMovieFilterRules` ersetzt die doppelten Personenregeln in View und SnapshotBuilder. Für Legacy-Personenzuordnung werden tatsächliche Mitglieder benötigt; es werden keine künstlichen Mitgliedslisten aus einem Filterwert erzeugt. Stabile historische Reviewer-IDs bleiben im Personenfilter nutzbar.
- Persönlicher Kontext und Filter fließen vollständig durch `ContentMovieItemsModel.Inputs`, die ausgelagerte `ContentMovieItemsInputSignature` und den SnapshotBuilder. Signaturen beachten Profil-/Mitglieder-/Namens-/Aktivierungsänderungen und Rating-ID/Kommentar. Snapshotberechnung bleibt detached, abbrechbar und generationsgeprüft. Ein Lesegate im Content-View unterdrückt alte persönliche Ergebnisse bereits vor dem nächsten Lifecycle-Update; Kontextwechsel zeigen einen Ladezustand bis zum passenden angewendeten Snapshot.
- Lifecycle-Änderungen erfassen den bereits angewendeten Store-Zustand über `onChange`. Ein gemeinsamer `updateMovieItemsModel`-Pfad erfasst alle Inputs und startet die Modellberechnung; es gibt keine zweite unvollständige Aktualisierung mit Standard-Personenkontext. Die Activity-Koordination bleibt separat bestehen.
- `ContentMovieItem.ownRatingStatus` ist eine reine Snapshot-Projektion. Kartenliste, kompakte Liste und Poster-Grid verwenden dieselbe dezente textliche Anzeige, unabhängig vom numerischen Gruppenwert. Entwürfe und Rating-Journale werden weder pro Zeile noch beim Rendern gelesen. Gruppenwert, Navigation, direkte Bewertungszugänge und Löschbestätigungen bleiben erhalten.
- Gemeinsame Leerzustände unterscheiden leere Ausgangsliste, erfolglose Kombination, keine fehlenden eigenen Beiträge, fehlendes gültiges Mitglied und Aktualisierung. Einzelnes Zurücksetzen erhält die übrigen Einschränkungen. Mehrdeutige Legacy-Beiträge werden im Filter-Leerzustand verständlich erläutert.
- Lokal angenommene Upserts/Deletes ändern den persönlichen Status über die bereits projizierten `MovieStore.movies`. Pending Sync zählt nicht als fehlgeschlagene Abgabe; lokaler Annahmefehler verändert den vorherigen Status nicht. Ein neuer Entwurf bleibt fehlend, ein Entwurf über einem abgegebenen Beitrag lässt diesen abgegeben. Der Root-Sheet-Router liegt weiterhin oberhalb der Ergebniszeilen: Nach Abgabe kann der Film verschwinden, während sein Editor mit richtigem Feedback geöffnet bleibt. Es gibt keinen automatischen Wechsel zum nächsten Film.
- Ergänzt sind reine Status-/Filtertests, Modelltests mit angehaltenen alten Snapshots und reale Offline-Mutationsintegration. Die isolierte DEBUG-UI-Fixture verwendet jetzt die produktive Snapshotberechnung, Filtersteuerung, Status- und Leeransichten; zusätzliche UI-Szenarien decken offenen Editor, Profilwechsel, Entwürfe, Fehler, Suche/Personenfilter, Backlog und Gruppenwechsel ab. Keine echten iCloud-/TMDb-Abhängigkeiten. Vorhandene RatingDraft-/RatingSync-/Berechnungs- und UI-Tests bleiben erhalten.
- Die Projektdatei, Deployment-/Concurrency-Einstellungen, Rating-Datenmodelle, Berechnungen sowie produktive Speicher-, Sync- und Entwurfsverträge bleiben unverändert. Neue Dateien verwenden bestehende synchronisierte PBX-Gruppen. In dieser Umgebung fehlen Xcode und Swift; keine Builds oder Swift-/UI-Tests ausgeführt. Lokale Abnahme und tatsächlich ausgeführte statische Paket-/Installerprüfungen stehen in `LOCAL_CHECKLIST.md` und `VALIDATION.md` der Lieferung.

## Open Questions

- **UNKNOWN**: Is `IPHONEOS_DEPLOYMENT_TARGET = 26.0` intentional for production, or a local Xcode 26 default?
- **UNKNOWN**: Should legacy public DB groups remain supported long-term?
- **UNKNOWN**: What is the expected offline guarantee for goals? The rating guarantee is specified above; members already have their own durable queue.
- **UNKNOWN**: Are CloudKit Dashboard indexes deployed for every queried field such as `groupId`, `movieId`, `memberId`, `updatedAt`, `year`?
- **UNKNOWN**: Is production APNs configured separately from the uploaded development entitlement?
- **UNKNOWN**: Are MovieNight records already shared in production data, or do old records need hierarchy repair?
