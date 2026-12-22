//
//  TMDbAttributionPrivacyView.swift
//  filmfreaks
//
//  Created by Marc Fechner on 16.01.26.
//

internal import SwiftUI
internal import UIKit

/// TMDB verlangt eine gut sichtbare Attribution im „About/Credits“-Bereich.
/// Quelle (Stand Anfang 2026): https://developer.themoviedb.org/docs/faq
///
/// ✅ Wichtig:
/// - Hinterlege idealerweise ein *offizielles/approved* TMDB-Logo in den Assets.
/// - Lege es als Bild mit dem Namen **tmdb_logo** ab.
/// - Ohne Asset zeigt die View automatisch einen Text-Fallback.
struct TMDbAttributionPrivacyView: View {
    @MovieDetailTheme private var theme
    @Environment(\.dynamicTypeSize) private var size

    @MovieDetailAccessibility private var accessibility

    private var noticeSurface: AnyShapeStyle {
        if let palette = theme.palette { return AnyShapeStyle(palette.inset) }
        if accessibility.reduceTransparency || accessibility.increasedContrast {
            return AnyShapeStyle(Color(.tertiarySystemBackground))
        }
        return AnyShapeStyle(.thinMaterial)
    }

    private enum Constants {
        static let tmdbHome = URL(string: "https://www.themoviedb.org")!
        static let tmdbDocs = URL(string: "https://developer.themoviedb.org")!
        static let tmdbFaq = URL(string: "https://developer.themoviedb.org/docs/faq")!
        static let tmdbTerms = URL(string: "https://www.themoviedb.org/terms-of-use")!
        static let tmdbPrivacy = URL(string: "https://www.themoviedb.org/privacy-policy")!

        // TMDB-Required Notice (bitte wörtlich so lassen)
        static let requiredNotice = "This product uses the TMDB API but is not endorsed or certified by TMDB."
    }

    var body: some View {
        List {
            SettingsSection("Attribution") {
                VStack(alignment: .leading, spacing: 12) {
                    let heading = size.isAccessibilitySize
                        ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                        : AnyLayout(HStackLayout(spacing: 12))
                    heading {
                        TMDbLogoMark()
                        VStack(alignment: .leading, spacing: 2) {
                            Text("The Movie Database")
                                .font(.headline)
                                .foregroundStyle(theme.text)
                            Text("Datenquelle für Filme, Bilder & Streaming-Verfügbarkeit")
                                .font(.subheadline)
                                .foregroundStyle(theme.metadata)
                        }
                        Spacer(minLength: 0)
                    }

                    Text("In TMC - The Movie Club stammen Filminfos (Titel, Beschreibung, Cast/Crew, Poster/Backdrops) sowie Streaming-Anbieter aus der TMDB-API.")
                        .font(.footnote)
                        .foregroundStyle(theme.metadata)

                    // Required notice — gut sichtbar.
                    Text(Constants.requiredNotice)
                        .font(.footnote.weight(.semibold))
                        .padding(.vertical, 10)
                        .padding(.horizontal, 12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .foregroundStyle(theme.text)
                        .background(noticeSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .accessibilityLabel(Constants.requiredNotice)
                }
                .padding(.vertical, 4)
            }

            SettingsSection("Links") {
                Link(destination: Constants.tmdbHome) {
                    Label("TMDB Website", systemImage: "link")
                }

                Link(destination: Constants.tmdbDocs) {
                    Label("TMDB API Dokumentation", systemImage: "book")
                }

                Link(destination: Constants.tmdbFaq) {
                    Label("Attribution-Anforderungen (FAQ)", systemImage: "checkmark.seal")
                }

                Link(destination: Constants.tmdbTerms) {
                    Label("TMDB Terms of Use", systemImage: "doc.text")
                }

                Link(destination: Constants.tmdbPrivacy) {
                    Label("TMDB Privacy Policy", systemImage: "hand.raised")
                }
            }

            SettingsSection("Datenschutz – kurz erklärt") {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Wenn du Filmseiten öffnest oder suchst, ruft die App Daten bei TMDB ab. Dabei werden technisch notwendige Verbindungsdaten (z. B. IP-Adresse) an TMDB übertragen.")
                        .font(.footnote)
                        .foregroundStyle(theme.metadata)

                    Text("Dein Filmjahr wird auf diesem Gerät ausgewertet. Der Rückblick zeigt zunächst nur lokal verfügbare Bilder. Wenn du „Fehlende Bilder laden“ antippst, können bis zu fünf öffentliche Posterpfade der sichtbaren Seite und Verbindungsdaten wie deine IP-Adresse an TMDB gehen.")
                        .font(.footnote)
                        .foregroundStyle(theme.metadata)

                    Text("Im Abspann kann die App damit auch Porträts von bis zu drei sichtbaren Personen aus Besetzung oder Regie laden. Fehlt der Bildpfad, fragt die App ihn über die jeweilige TMDB-Personen-ID ab. Die betroffenen IDs siehst du vor dem Laden. Die Freigabe gilt nur für diesen Abruf. Die App sendet dabei keine Namen, Bewertungen oder Kommentare an TMDB.")
                        .font(.footnote)
                        .foregroundStyle(theme.metadata)

                    Text("TMC - The Movie Club nutzt keinen TMDB-Login. Es werden keine TMDB-Konten verknüpft und keine persönlichen Profile bei TMDB erstellt.")
                        .font(.footnote)
                        .foregroundStyle(theme.metadata)

                    Text("Details dazu findest du in der TMDB Privacy Policy.")
                        .font(.footnote)
                        .foregroundStyle(theme.metadata)
                }
                .padding(.vertical, 2)
            }

            SettingsSection("Hinweis zu Inhalten") {
                Text("Bilder und Inhalte in der TMDB-API können urheberrechtlich geschützt sein. Rechte liegen bei den jeweiligen Rechteinhabern. Diese App zeigt die Inhalte nur an und beansprucht keine Eigentumsrechte.")
                    .font(.footnote)
                    .foregroundStyle(theme.metadata)
            }
        }
        .settingsSurface()
        .navigationTitle("TMDB & Datenschutz")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Logo

private struct TMDbLogoMark: View {
    @MovieDetailTheme private var theme

    private var hasAssetLogo: Bool {
        UIImage(named: "tmdb_logo") != nil
    }

    var body: some View {
        Group {
            if hasAssetLogo {
                Image("tmdb_logo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 44, height: 44)
                    .accessibilityHidden(true)
            } else {
                Text("TMDB")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(theme.metadata)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(5)
                    .frame(minWidth: 44, minHeight: 44)
                    .background(theme.palette?.inset ?? Color.secondary.opacity(0.12),
                                in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
        }
    }
}
