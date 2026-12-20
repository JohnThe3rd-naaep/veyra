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

        if !Task.isCancelled {
            isLoading = false
        }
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
                        .font(.system(size: 12, weight: .bold))
                }
                .foregroundStyle(Color.vLavender)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.white.opacity(0.07), in: Capsule())
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.10), lineWidth: 1))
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
                rail(title: "Trending Anime", subtitle: "What everyone is watching", items: viewModel.trending)
            }

            if !viewModel.seasonal.isEmpty {
                let label = viewModel.seasonalLabel.isEmpty ? "This Season" : viewModel.seasonalLabel
                rail(title: "Popular in \(label)", subtitle: "Fresh from the current anime season", items: viewModel.seasonal)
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

    // MARK: Footer & credits

    private var footer: some View {
        VStack(spacing: 10) {
            Link(destination: URL(string: "https://github.com/JohnThe3rd-naaep")!) {
                HStack(spacing: 6) {
                    Image(systemName: "person.fill")
                        .font(.system(size: 9, weight: .bold))
                    Text("Created by @JohnThe3rd-naaep")
                        .font(.system(size: 11.5, weight: .semibold))
                }
                .foregroundStyle(Color.vLilac)
                .padding(.horizontal, 13)
                .padding(.vertical, 8)
                .background(Color.white.opacity(0.06), in: Capsule())
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.08), lineWidth: 1))
            }

            Text("Metadata & artwork by AniList")
                .font(.system(size: 11, weight: .regular))
                .foregroundStyle(Color.vTextTertiary)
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
                        .init(color: Color.black.opacity(0.05), location: 0.0),
                        .init(color: Color.black.opacity(0.25), location: 0.38),
                        .init(color: Color.vBackground.opacity(0.88), location: 0.74),
                        .init(color: Color.vBackground, location: 1.0)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                VStack(alignment: .leading, spacing: 10) {
                    Text("TRENDING NOW")
                        .font(.system(size: 10, weight: .semibold))
                        .kerning(1.6)
                        .foregroundStyle(Color.vLilac)

                    Text(media.displayTitle)
                        .font(.system(size: 30, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)

                    HStack(spacing: 10) {
                        if let score = media.scoreText {
                            metaItem(icon: "star.fill", text: score, tint: Color.vGold)
                        }
                        metaItem(icon: "rectangle.stack.fill", text: media.episodesText, tint: Color.vLilac)
                        metaItem(
                            icon: "calendar",
                            text: media.year.map(String.init) ?? media.formatText,
                            tint: Color.vLilac
                        )
                    }

                    Text(media.cleanDescription)
                        .font(.system(size: 13, weight: .regular))
                        .foregroundStyle(Color.vTextSecondary)
                        .lineLimit(2)
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)

                    HStack(spacing: 7) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 11, weight: .bold))
                        Text("View Details")
                            .font(.system(size: 14, weight: .semibold))
                    }
                    .foregroundStyle(Color.black)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 11)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .padding(.top, 4)
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 400)
            .clipped()
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.06), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.35), radius: 20, x: 0, y: 10)
        }
        .buttonStyle(.plain)
    }

    private func metaItem(icon: String, text: String, tint: Color) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(tint)
            Text(text)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Color.vText)
        }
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
                    .font(.system(size: 9, weight: .semibold))
                    .kerning(1.2)
                    .foregroundStyle(Color.vLilac)
                    .lineLimit(1)

                Text(item.entry.media.displayTitle)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.18))
                        Capsule()
                            .fill(Color.vPurple)
                            .frame(width: max(geo.size.width * CGFloat(item.progress.fraction), 4))
                    }
                }
                .frame(height: 3.5)
            }
            .padding(12)
            .frame(width: cardWidth, alignment: .leading)

            Image(systemName: "play.fill")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(Color.black.opacity(0.55), in: Circle())
                .overlay(Circle().strokeBorder(Color.white.opacity(0.20), lineWidth: 1))
                .frame(width: cardWidth, height: cardHeight)
        }
        .frame(width: cardWidth, height: cardHeight)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.white.opacity(0.06), lineWidth: 1)
        )
        .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
