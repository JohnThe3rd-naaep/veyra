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

    private var hasLoaded = false

    func loadIfNeeded() async {
        if hasLoaded { return }
        await load(showLoader: true)
    }

    func refresh() async {
        await load(showLoader: false)
    }

    private func load(showLoader: Bool) async {
        if showLoader && trending.isEmpty {
            isLoading = true
        }
        errorMessage = nil

        let current = SeasonHelper.current()
        seasonalLabel = "\(SeasonHelper.displayName(for: current.season)) \(current.year)"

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
        isLoading = false
    }
}

// MARK: - Home

struct HomeView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var library: LibraryStore
    @StateObject private var viewModel = HomeViewModel()

    var body: some View {
        NavigationStack {
            ZStack {
                VioletBackground()

                ScrollView(showsIndicators: false) {
                    LazyVStack(alignment: .leading, spacing: 26) {
                        topBar
                        content
                    }
                    .padding(.top, 6)
                    .padding(.bottom, 30)
                }
                .refreshable {
                    await viewModel.refresh()
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Media.self) { media in
                AnimeDetailView(media: media)
            }
        }
        .task {
            await viewModel.loadIfNeeded()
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
                .background(Color.vSurface.opacity(0.9), in: Capsule())
                .overlay(Capsule().strokeBorder(Color.vStrokeStrong, lineWidth: 1))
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
                Task { await viewModel.loadIfNeeded() }
            }
            .padding(.top, 30)
        } else if let featured = viewModel.trending.first {
            HeroBanner(media: featured)
                .padding(.horizontal, 18)

            if !library.continueWatching.isEmpty {
                continueSection
            }

            if !viewModel.trending.isEmpty {
                rail(title: "Trending Now", subtitle: "What everyone is watching", items: viewModel.trending)
            }

            if !viewModel.seasonal.isEmpty {
                let label = viewModel.seasonalLabel.isEmpty ? "This Season" : viewModel.seasonalLabel
                rail(title: "Popular in \(label)", subtitle: "Fresh from the current season", items: viewModel.seasonal)
            }

            if !viewModel.popular.isEmpty {
                rail(title: "All-Time Popular", subtitle: "The hall of fame", items: viewModel.popular)
            }

            if !viewModel.topRated.isEmpty {
                rail(title: "Top Rated", subtitle: "Highest scored on AniList", items: viewModel.topRated)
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

    private var footer: some View {
        VStack(spacing: 6) {
            Text("Metadata & artwork by AniList")
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.vTextTertiary)
            Text("Violet doesn't host or scrape streams. Watch through official services or links you're allowed to use.")
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(Color.vTextTertiary.opacity(0.85))
                .multilineTextAlignment(.center)
                .lineSpacing(2)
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

                RemoteImage(url: media.bannerURL ?? media.coverURL)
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
                            text: media.seasonYear.map(String.init) ?? media.formatText,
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
            RemoteImage(url: item.entry.media.bannerURL ?? item.entry.media.coverURL)
                .frame(width: cardWidth, height: cardHeight)

            LinearGradient(
                colors: [Color.black.opacity(0.05), Color.black.opacity(0.86)],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(width: cardWidth, height: cardHeight)

            VStack(alignment: .leading, spacing: 5) {
                Text("EPISODE \(item.progress.episode)")
                    .font(.system(size: 9, weight: .heavy, design: .rounded))
                    .kerning(1.2)
                    .foregroundStyle(Color.vLilac)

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
