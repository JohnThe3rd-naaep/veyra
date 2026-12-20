import SwiftUI

// MARK: - View model

final class HomeViewModel: ObservableObject {
    @Published var trending: [Media] = []
    @Published var seasonal: [Media] = []
    @Published var popular: [Media] = []
    @Published var topRated: [Media] = []
    @Published var seasonalLabel: String = ""
    @Published var isLoading = false
    @Published var errorMessage: String?

    // Movies & series (TMDB)
    @Published var trendingMovies: [Media] = []
    @Published var topMovies: [Media] = []
    @Published var popularSeries: [Media] = []
    @Published var topSeries: [Media] = []
    @Published var tmdbMessage: String?

    // Free catalog (Internet Archive — public domain & Creative Commons)
    @Published var freeFilms: [Media] = []

    private var lastKey: String?
    private var hasLoaded = false

    func loadIfNeeded(tmdbKey: String) async {
        if hasLoaded && tmdbKey == lastKey { return }
        await load(showLoader: true, tmdbKey: tmdbKey)
    }

    func refresh(tmdbKey: String) async {
        await load(showLoader: false, tmdbKey: tmdbKey)
    }

    private func load(showLoader: Bool, tmdbKey: String) async {
        lastKey = tmdbKey
        if showLoader && trending.isEmpty {
            isLoading = true
        }
        errorMessage = nil
        tmdbMessage = nil

        let current = SeasonHelper.current()
        seasonalLabel = "\(SeasonHelper.displayName(for: current.season)) \(current.year)"

        // Anime (AniList)
        do {
            async let trendingRequest = AniListService.shared.fetchTrending()
            async let seasonalRequest = AniListService.shared.fetchSeasonal()
            async let popularRequest = AniListService.shared.fetchPopular()
            async let topRequest = AniListService.shared.fetchTopRated()

            let trendingItems = try await trendingRequest
            let seasonalItems = try? await seasonalRequest
            let popularItems = try? await popularRequest
            let topItems = try? await topRequest

            trending = trendingItems
            seasonal = seasonalItems ?? []
            popular = popularItems ?? []
            topRated = topItems ?? []
            hasLoaded = true
        } catch {
            if trending.isEmpty {
                errorMessage = error.localizedDescription
            }
        }

        // Movies & series (TMDB, optional key)
        let key = tmdbKey.trimmingCharacters(in: .whitespacesAndNewlines)
        if key.isEmpty {
            trendingMovies = []
            topMovies = []
            popularSeries = []
            topSeries = []
        } else {
            do {
                async let moviesRequest = TMDBService.shared.fetchPopularMovies(apiKey: key)
                async let topMoviesRequest = TMDBService.shared.fetchTopRatedMovies(apiKey: key)
                async let seriesRequest = TMDBService.shared.fetchPopularSeries(apiKey: key)
                async let topSeriesRequest = TMDBService.shared.fetchTopRatedSeries(apiKey: key)

                let moviesPage = try await moviesRequest
                let topMoviesPage = try await topMoviesRequest
                let seriesPage = try await seriesRequest
                let topSeriesPage = try await topSeriesRequest

                trendingMovies = moviesPage.items
                topMovies = topMoviesPage.items
                popularSeries = seriesPage.items
                topSeries = topSeriesPage.items
            } catch {
                trendingMovies = []
                topMovies = []
                popularSeries = []
                topSeries = []
                if !Task.isCancelled {
                    tmdbMessage = error.localizedDescription
                }
            }
        }

        // Free catalog (Internet Archive, key-free). Failures are silent: the rail just hides.
        do {
            let archivePage = try await ArchiveService.shared.fetchFreeFilms(page: 1, rows: 20)
            freeFilms = archivePage.items
        } catch {
            freeFilms = []
        }

        if !Task.isCancelled {
            isLoading = false
        }
    }
}

// MARK: - Home

struct HomeView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var library: LibraryStore
    @AppStorage("tmdbAPIKey") private var tmdbAPIKey = ""
    @StateObject private var viewModel = HomeViewModel()

    private var trimmedKey: String {
        tmdbAPIKey.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                VeyraBackground()

                ScrollView(showsIndicators: false) {
                    LazyVStack(alignment: .leading, spacing: 26) {
                        topBar
                        content
                    }
                    .padding(.top, 6)
                    .padding(.bottom, 30)
                }
                .refreshable {
                    await viewModel.refresh(tmdbKey: tmdbAPIKey)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Media.self) { media in
                AnimeDetailView(media: media)
            }
        }
        .task(id: tmdbAPIKey) {
            await viewModel.loadIfNeeded(tmdbKey: tmdbAPIKey)
        }
    }

    // MARK: Pieces

    private var topBar: some View {
        HStack(spacing: 12) {
            BrandMark()
            Spacer(minLength: 0)
            Button {
                appState.openLinkMode()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "link")
                        .font(.system(size: 11, weight: .bold))
                    Text("Open Link")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                }
                .foregroundStyle(Color.vLavender)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(
                    Capsule().strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.48), Color.white.opacity(0.08), Color.vPurple.opacity(0.35)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
                )
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 18)
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.isLoading && viewModel.trending.isEmpty {
            SkeletonRail()
            SkeletonRail()
        } else if let message = viewModel.errorMessage, viewModel.trending.isEmpty {
            ErrorStateView(message: message) {
                Task { await viewModel.loadIfNeeded(tmdbKey: tmdbAPIKey) }
            }
            .padding(.top, 30)
        } else if let featured = viewModel.trending.first {
            HeroBanner(media: featured)
                .padding(.horizontal, 18)

            if !library.continueWatching.isEmpty {
                continueSection
            }

            if !viewModel.trending.isEmpty {
                rail(title: "Trending Anime", subtitle: "What everyone is watching", items: viewModel.trending)
            }

            if let tmdbMessage = viewModel.tmdbMessage {
                tmdbNoticeCard(tmdbMessage)
            } else if trimmedKey.isEmpty {
                tmdbPromoCard
            }

            if !viewModel.freeFilms.isEmpty {
                rail(
                    title: "Free Public Domain Films",
                    subtitle: "Legal free streams & downloads from the Internet Archive",
                    items: viewModel.freeFilms
                )
            }

            if !viewModel.trendingMovies.isEmpty {
                rail(title: "Popular Movies", subtitle: "Trending films from TMDB", items: viewModel.trendingMovies)
            }

            if !viewModel.popularSeries.isEmpty {
                rail(title: "Popular Series", subtitle: "Binge-worthy TV from TMDB", items: viewModel.popularSeries)
            }

            if !viewModel.seasonal.isEmpty {
                let label = viewModel.seasonalLabel.isEmpty ? "This Season" : viewModel.seasonalLabel
                rail(title: "Popular in \(label)", subtitle: "Fresh from the current anime season", items: viewModel.seasonal)
            }

            if !viewModel.topMovies.isEmpty {
                rail(title: "Top Rated Movies", subtitle: "Highest rated films on TMDB", items: viewModel.topMovies)
            }

            if !viewModel.popular.isEmpty {
                rail(title: "All-Time Popular Anime", subtitle: "The hall of fame", items: viewModel.popular)
            }

            if !viewModel.topSeries.isEmpty {
                rail(title: "Top Rated Series", subtitle: "Highest rated TV on TMDB", items: viewModel.topSeries)
            }

            if !viewModel.topRated.isEmpty {
                rail(title: "Top Rated Anime", subtitle: "Highest scored on AniList", items: viewModel.topRated)
            }

            footer
        }
    }

    private var continueSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Continue Watching", subtitle: "Pick up where you left off")
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: 12) {
                    ForEach(library.continueWatching) { item in
                        NavigationLink(value: item.entry.media) {
                            ContinueWatchingCard(item: item)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 2)
            }
        }
    }

    private func rail(title: String, subtitle: String, items: [Media]) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: title, subtitle: subtitle)
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: 14) {
                    ForEach(items) { media in
                        NavigationLink(value: media) {
                            PosterCard(media: media)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 2)
            }
        }
    }

    // MARK: TMDB prompts

    private var tmdbPromoCard: some View {
        GlowCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    ZStack {
                        Circle()
                            .fill(VGradient.accent)
                            .frame(width: 34, height: 34)
                            .violetGlow(radius: 10, opacity: 0.5)
                        Image(systemName: "film.fill")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.white)
                    }
                    Text("Movies & series, too")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.vText)
                }

                Text("Anime and the free public-domain films below work out of the box. Add your free TMDB API key in Settings to also unlock new-release movie and TV series rails, search, details and season-aware episode tracking.")
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(Color.vTextSecondary)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)

                Button {
                    appState.openSettings()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "key.fill")
                        Text("Add TMDB Key in Settings")
                    }
                }
                .buttonStyle(SecondaryButtonStyle())
            }
        }
        .padding(.horizontal, 18)
    }

    private func tmdbNoticeCard(_ message: String) -> some View {
        GlowCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color.vGold)
                    Text("Movies & series couldn't load")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.vText)
                }
                Text(message)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.vTextSecondary)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
                Button {
                    appState.openSettings()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "gearshape.fill")
                        Text("Open Settings")
                    }
                }
                .buttonStyle(SecondaryButtonStyle())
            }
        }
        .padding(.horizontal, 18)
    }

    // MARK: Footer & credits

    private var footer: some View {
        VStack(spacing: 10) {
            Link(destination: URL(string: "https://github.com/JohnThe3rd-naaep")!) {
                HStack(spacing: 6) {
                    Image(systemName: "person.fill")
                        .font(.system(size: 9, weight: .bold))
                    Text("Created by @JohnThe3rd-naaep")
                        .font(.system(size: 11.5, weight: .bold, design: .rounded))
                }
                .foregroundStyle(Color.vLilac)
                .padding(.horizontal, 13)
                .padding(.vertical, 8)
                .background(Color.vPurple.opacity(0.16), in: Capsule())
                .overlay(Capsule().strokeBorder(Color.vPurple.opacity(0.3), lineWidth: 1))
            }

            Text("Metadata & artwork by AniList & TMDB")
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.vTextTertiary)

            Text("Veyra doesn't host or scrape streams. Watch through official services or links you're allowed to use.")
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(Color.vTextTertiary.opacity(0.85))
                .multilineTextAlignment(.center)
                .lineSpacing(2)

            Text("This product uses the TMDB API but is not endorsed or certified by TMDB.")
                .font(.system(size: 9.5, weight: .medium))
                .foregroundStyle(Color.vTextTertiary.opacity(0.7))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 30)
        .padding(.top, 8)
    }
}

// MARK: - Hero banner

struct HeroBanner: View {
    let media: Media

    var body: some View {
        NavigationLink(value: media) {
            ZStack(alignment: .bottomLeading) {
                Color.vSurface

                BackdropImage(bannerURL: media.bannerURL, fallbackURL: media.coverURL)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                LinearGradient(
                    stops: [
                        .init(color: Color.vBackground.opacity(0.10), location: 0.0),
                        .init(color: Color.vBackground.opacity(0.35), location: 0.40),
                        .init(color: Color.vBackground.opacity(0.88), location: 0.78),
                        .init(color: Color.vBackground, location: 1.0)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                VStack(alignment: .leading, spacing: 11) {
                    HStack(spacing: 6) {
                        Image(systemName: "flame.fill")
                            .font(.system(size: 10, weight: .bold))
                        Text("#1 TRENDING")
                            .font(.system(size: 10, weight: .heavy, design: .rounded))
                            .kerning(1.4)
                    }
                    .foregroundStyle(Color.vLilac)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.vPurple.opacity(0.22), in: Capsule())
                    .overlay(Capsule().strokeBorder(Color.vPurple.opacity(0.5), lineWidth: 1))

                    Text(media.displayTitle)
                        .font(.system(size: 32, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(3)
                        .minimumScaleFactor(0.65)
                        .shadow(color: Color.vPurple.opacity(0.55), radius: 18, x: 0, y: 6)

                    HStack(spacing: 8) {
                        if let score = media.scoreText {
                            pill(icon: "star.fill", text: score, tint: Color.vGold)
                        }
                        pill(icon: "rectangle.stack.fill", text: media.episodesText, tint: Color.vLilac)
                        pill(
                            icon: "calendar",
                            text: media.year.map(String.init) ?? media.formatText,
                            tint: Color.vLilac
                        )
                    }

                    Text(media.cleanDescription)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Color.vTextSecondary)
                        .lineLimit(3)
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)

                    HStack(spacing: 7) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 11, weight: .black))
                        Text("View Details")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 11)
                    .background(VGradient.accentHorizontal, in: Capsule())
                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.2), lineWidth: 1))
                    .violetGlow(radius: 14, opacity: 0.55)
                    .padding(.top, 2)
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 430)
            .clipped()
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .strokeBorder(Color.vPurple.opacity(0.28), lineWidth: 1)
            )
            .shadow(color: Color.vPurple.opacity(0.28), radius: 26, x: 0, y: 14)
        }
        .buttonStyle(.plain)
    }

    private func pill(icon: String, text: String, tint: Color) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(tint)
            Text(text)
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundStyle(Color.vText)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(Color.black.opacity(0.45), in: Capsule())
        .overlay(Capsule().strokeBorder(Color.white.opacity(0.08), lineWidth: 1))
    }
}

// MARK: - Continue watching card

struct ContinueWatchingCard: View {
    let item: ContinueItem

    private let cardWidth: CGFloat = 248
    private let cardHeight: CGFloat = 140

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            BackdropImage(bannerURL: item.entry.media.bannerURL, fallbackURL: item.entry.media.coverURL)
                .frame(width: cardWidth, height: cardHeight)

            LinearGradient(
                colors: [Color.black.opacity(0.05), Color.black.opacity(0.86)],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(width: cardWidth, height: cardHeight)

            VStack(alignment: .leading, spacing: 5) {
                Text(item.progress.badgeText(for: item.entry.media))
                    .font(.system(size: 9, weight: .heavy, design: .rounded))
                    .kerning(1.2)
                    .foregroundStyle(Color.vLilac)
                    .lineLimit(1)

                Text(item.entry.media.displayTitle)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.18))
                        Capsule()
                            .fill(VGradient.accentHorizontal)
                            .frame(width: max(geo.size.width * CGFloat(item.progress.fraction), 4))
                    }
                }
                .frame(height: 4)
            }
            .padding(12)
            .frame(width: cardWidth, alignment: .leading)

            Image(systemName: "play.fill")
                .font(.system(size: 15, weight: .black))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(Color.black.opacity(0.45), in: Circle())
                .overlay(Circle().strokeBorder(Color.white.opacity(0.25), lineWidth: 1))
                .frame(width: cardWidth, height: cardHeight)
        }
        .frame(width: cardWidth, height: cardHeight)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.vStroke, lineWidth: 1)
        )
        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
