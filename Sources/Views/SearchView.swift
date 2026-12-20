import SwiftUI

enum CatalogFilter: String, CaseIterable, Identifiable {
    case all = "All"
    case anime = "Anime"
    case movies = "Movies"
    case series = "Series"
    case free = "Free"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .all: return "square.grid.2x2.fill"
        case .anime: return "sparkles.tv.fill"
        case .movies: return "film.fill"
        case .series: return "tv.fill"
        case .free: return "archivebox.fill"
        }
    }
}

// MARK: - View model

final class SearchViewModel: ObservableObject {
    @Published var results: [Media] = []
    @Published var isLoading = false
    @Published var isLoadingMore = false
    @Published var errorMessage: String?
    @Published var needsTMDBKey = false

    private var currentQuery: String = ""
    private var currentGenre: String? = nil
    private var currentFilter: CatalogFilter = .all
    private var currentKey: String = ""
    private var page = 1
    private var hasNextPage = false

    private struct PageOutcome {
        let items: [Media]
        let hasNext: Bool
        let needsTMDBKey: Bool
    }

    func search(query: String, genre: String?, filter: CatalogFilter, tmdbKey: String) async {
        currentQuery = query
        currentGenre = genre
        currentFilter = filter
        currentKey = tmdbKey
        page = 1
        hasNextPage = false
        isLoading = true
        isLoadingMore = false
        errorMessage = nil
        needsTMDBKey = false

        do {
            let outcome = try await fetchPage(page: 1)
            guard !Task.isCancelled else { return }
            results = outcome.items
            hasNextPage = outcome.hasNext
            needsTMDBKey = outcome.needsTMDBKey
        } catch {
            guard !Task.isCancelled else { return }
            results = []
            errorMessage = error.localizedDescription
        }

        if !Task.isCancelled {
            isLoading = false
        }
    }

    func loadMoreIfNeeded(currentItem: Media) async {
        guard let last = results.last, last.uid == currentItem.uid else { return }
        guard hasNextPage, !isLoading, !isLoadingMore else { return }
        await loadMore()
    }

    private func loadMore() async {
        guard hasNextPage, !isLoadingMore, !isLoading else { return }
        isLoadingMore = true
        let nextPage = page + 1
        do {
            let outcome = try await fetchPage(page: nextPage)
            guard !Task.isCancelled else {
                isLoadingMore = false
                return
            }
            let existing = Set(results.map { $0.uid })
            results.append(contentsOf: outcome.items.filter { !existing.contains($0.uid) })
            page = nextPage
            hasNextPage = outcome.hasNext
        } catch {
            // Keep the existing results; scrolling to the end again retries.
        }
        isLoadingMore = false
    }

    // MARK: Sources

    private func fetchPage(page: Int) async throws -> PageOutcome {
        let q = currentQuery.isEmpty ? nil : currentQuery
        let genre = currentFilter == .anime ? currentGenre : nil
        let key = currentKey.trimmingCharacters(in: .whitespacesAndNewlines)
        let perPage = currentFilter == .all ? 20 : 24

        switch currentFilter {
        case .anime:
            let result = try await AniListService.shared.search(query: q, genre: genre, page: page, perPage: perPage)
            return PageOutcome(items: result.items, hasNext: result.hasNextPage, needsTMDBKey: false)

        case .movies:
            guard !key.isEmpty else {
                return PageOutcome(items: [], hasNext: false, needsTMDBKey: true)
            }
            let result: TMDBPage
            if let q = q {
                result = try await TMDBService.shared.searchMovies(apiKey: key, query: q, page: page)
            } else {
                result = try await TMDBService.shared.fetchPopularMovies(apiKey: key, page: page)
            }
            return PageOutcome(items: result.items, hasNext: result.hasNext, needsTMDBKey: false)

        case .series:
            guard !key.isEmpty else {
                return PageOutcome(items: [], hasNext: false, needsTMDBKey: true)
            }
            let result: TMDBPage
            if let q = q {
                result = try await TMDBService.shared.searchSeries(apiKey: key, query: q, page: page)
            } else {
                result = try await TMDBService.shared.fetchPopularSeries(apiKey: key, page: page)
            }
            return PageOutcome(items: result.items, hasNext: result.hasNext, needsTMDBKey: false)

        case .free:
            let result = try await ArchiveService.shared.searchFreeFilms(query: currentQuery, page: page, rows: perPage)
            return PageOutcome(items: result.items, hasNext: result.hasNext, needsTMDBKey: false)

        case .all:
            var animeItems: [Media] = []
            var animeHasNext = false
            var animeError: Error?
            do {
                let result = try await AniListService.shared.search(query: q, genre: genre, page: page, perPage: perPage)
                animeItems = result.items
                animeHasNext = result.hasNextPage
            } catch {
                animeError = error
            }

            var tmdbItems: [Media] = []
            var tmdbHasNext = false
            var tmdbError: Error?
            if !key.isEmpty {
                do {
                    let result: TMDBPage
                    if let q = q {
                        result = try await TMDBService.shared.searchMulti(apiKey: key, query: q, page: page)
                    } else {
                        result = try await TMDBService.shared.fetchTrending(apiKey: key, page: page)
                    }
                    // In "All", TMDB anime titles are skipped because AniList already covers anime.
                    tmdbItems = result.items.filter { !$0.looksLikeAnimeDuplicate }
                    tmdbHasNext = result.hasNext
                } catch {
                    tmdbError = error
                }
            }

            // Free catalog: public-domain / Creative Commons films from the Internet Archive.
            var archiveItems: [Media] = []
            var archiveHasNext = false
            do {
                let result = try await ArchiveService.shared.searchFreeFilms(query: currentQuery, page: page, rows: perPage)
                archiveItems = result.items
                archiveHasNext = result.hasNext
            } catch {
                archiveItems = []
            }

            if animeItems.isEmpty && tmdbItems.isEmpty && archiveItems.isEmpty {
                if let tmdbError = tmdbError { throw tmdbError }
                if let animeError = animeError { throw animeError }
            }

            // Spread the three catalogs evenly: [anime, tmdb, anime, tmdb, …] interleaved with free films.
            let merged = interleave(interleave(animeItems, tmdbItems), archiveItems)
            let hasMore = animeHasNext || tmdbHasNext || archiveHasNext
            return PageOutcome(items: merged, hasNext: hasMore, needsTMDBKey: false)
        }
    }

    private func interleave(_ first: [Media], _ second: [Media]) -> [Media] {
        var output: [Media] = []
        var seen = Set<String>()
        let maxCount = max(first.count, second.count)
        for index in 0..<maxCount {
            if index < first.count {
                let item = first[index]
                if seen.insert(item.uid).inserted { output.append(item) }
            }
            if index < second.count {
                let item = second[index]
                if seen.insert(item.uid).inserted { output.append(item) }
            }
        }
        return output
    }
}

// MARK: - Search screen

struct SearchView: View {
    @EnvironmentObject private var appState: AppState
    @AppStorage("tmdbAPIKey") private var tmdbAPIKey = ""
    @StateObject private var viewModel = SearchViewModel()

    @State private var query = ""
    @State private var debouncedQuery = ""
    @State private var selectedFilter: CatalogFilter = .all
    @State private var selectedGenre: String? = nil

    private let genres = [
        "Action", "Adventure", "Comedy", "Drama", "Fantasy", "Horror", "Mystery",
        "Romance", "Sci-Fi", "Slice of Life", "Sports", "Supernatural", "Thriller"
    ]

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    private var trimmedKey: String {
        tmdbAPIKey.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var searchKey: String {
        "\(debouncedQuery)|\(selectedGenre ?? "")|\(selectedFilter.rawValue)|\(trimmedKey)"
    }

    var body: some View {
        NavigationStack {
            ZStack {
                VeyraBackground()

                VStack(spacing: 0) {
                    ScreenHeader(
                        title: appState.searchMode == .anime ? "Search" : "Open a Link",
                        subtitle: appState.searchMode == .anime
                            ? "Anime, movies & series in one place"
                            : "Legal streaming sites & direct links you can use"
                    )

                    modePicker

                    if appState.searchMode == .anime {
                        catalogContent
                    } else {
                        LinkCenterView()
                    }
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Media.self) { media in
                AnimeDetailView(media: media)
            }
        }
    }

    // MARK: Mode picker

    private var modePicker: some View {
        HStack(spacing: 6) {
            modeButton(title: "Catalog", icon: "square.grid.2x2.fill", mode: .anime)
            modeButton(title: "Open a Link", icon: "link", mode: .link)
        }
        .padding(4)
        .background(Color.vSurface.opacity(0.85), in: Capsule())
        .overlay(Capsule().strokeBorder(Color.vStroke, lineWidth: 1))
        .padding(.horizontal, 18)
        .padding(.top, 14)
    }

    private func modeButton(title: String, icon: String, mode: SearchMode) -> some View {
        let isSelected = appState.searchMode == mode
        return Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                appState.searchMode = mode
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 11, weight: .bold))
                Text(title)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
            }
            .foregroundStyle(isSelected ? Color.white : Color.vTextSecondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 9)
            .background {
                if isSelected {
                    Capsule()
                        .fill(VGradient.accentHorizontal)
                        .shadow(color: Color.vPurple.opacity(0.5), radius: 10, x: 0, y: 4)
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    // MARK: Catalog

    private var catalogContent: some View {
        VStack(spacing: 0) {
            searchField
                .padding(.horizontal, 18)
                .padding(.top, 16)

            typeScroll
                .padding(.top, 12)

            if selectedFilter == .anime {
                genreScroll
                    .padding(.top, 10)
            }

            resultsArea
        }
        .task(id: query) {
            let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed == debouncedQuery { return }
            try? await Task.sleep(nanoseconds: 350_000_000)
            if Task.isCancelled { return }
            debouncedQuery = trimmed
        }
        .task(id: searchKey) {
            await viewModel.search(
                query: debouncedQuery,
                genre: selectedGenre,
                filter: selectedFilter,
                tmdbKey: tmdbAPIKey
            )
        }
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.vLilac)

            TextField(
                "",
                text: $query,
                prompt: Text(searchPrompt).foregroundColor(Color.vTextTertiary)
            )
            .font(.system(size: 15, weight: .medium, design: .rounded))
            .foregroundStyle(Color.vText)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled(true)
            .submitLabel(.search)

            if !query.isEmpty {
                Button {
                    query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Color.vTextTertiary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Color.vSurface.opacity(0.92), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.vStrokeStrong, lineWidth: 1)
        )
    }

    private var searchPrompt: String {
        switch selectedFilter {
        case .all: return "Search anime, movies, series & free films"
        case .anime: return "Search anime, e.g. Frieren"
        case .movies: return "Search movies, e.g. Inception"
        case .series: return "Search series, e.g. Breaking Bad"
        case .free: return "Search free films, e.g. His Girl Friday"
        }
    }

    private var typeScroll: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(CatalogFilter.allCases) { filter in
                    Button {
                        selectedFilter = filter
                    } label: {
                        Chip(title: filter.rawValue, isSelected: selectedFilter == filter, icon: filter.icon)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 2)
        }
    }

    private var genreScroll: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Button {
                    selectedGenre = nil
                } label: {
                    Chip(title: "All genres", isSelected: selectedGenre == nil)
                }
                .buttonStyle(.plain)

                ForEach(genres, id: \.self) { genre in
                    Button {
                        selectedGenre = genre
                    } label: {
                        Chip(title: genre, isSelected: selectedGenre == genre)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 2)
        }
    }

    private var resultsArea: some View {
        ScrollView(showsIndicators: false) {
            LazyVStack(alignment: .leading, spacing: 14) {
                if viewModel.isLoading && viewModel.results.isEmpty {
                    LoadingIndicator(label: "Searching…")
                        .padding(.top, 50)
                } else if viewModel.needsTMDBKey && viewModel.results.isEmpty {
                    EmptyStateView(
                        icon: "key.fill",
                        title: "Add your TMDB key",
                        message: "Movies & series come from TMDB. Add your free API key (or Read Access Token) in Settings → Movies & Series to turn this on. Anime search works without any key.",
                        actionTitle: "Open Settings",
                        action: { appState.openSettings() }
                    )
                } else if let message = viewModel.errorMessage, viewModel.results.isEmpty {
                    ErrorStateView(message: message) {
                        Task {
                            await viewModel.search(
                                query: debouncedQuery,
                                genre: selectedGenre,
                                filter: selectedFilter,
                                tmdbKey: tmdbAPIKey
                            )
                        }
                    }
                    .padding(.top, 24)
                } else if viewModel.results.isEmpty && !viewModel.isLoading {
                    EmptyStateView(
                        icon: "magnifyingglass",
                        title: "No results",
                        message: emptyMessage
                    )
                } else if !viewModel.results.isEmpty {
                    Text(resultTitle)
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .kerning(1.2)
                        .foregroundStyle(Color.vTextTertiary)
                        .padding(.horizontal, 18)

                    LazyVGrid(columns: columns, spacing: 16) {
                        ForEach(viewModel.results) { media in
                            NavigationLink(value: media) {
                                PosterTile(media: media)
                            }
                            .buttonStyle(.plain)
                            .task {
                                await viewModel.loadMoreIfNeeded(currentItem: media)
                            }
                        }
                    }
                    .padding(.horizontal, 18)

                    if viewModel.isLoadingMore {
                        LoadingIndicator()
                            .padding(.vertical, 4)
                    }
                }
            }
            .padding(.top, 16)
            .padding(.bottom, 28)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var emptyMessage: String {
        switch selectedFilter {
        case .anime:
            return "Try a different title or clear the genre filter."
        case .movies:
            return "Try a different movie title."
        case .series:
            return "Try a different series title."
        case .free:
            return "Try another title. Free results are public-domain and Creative Commons films from the Internet Archive."
        case .all:
            return "Try a different title. " + (trimmedKey.isEmpty ? "Add a TMDB key in Settings to search movies and series too." : "Check the spelling or try another search.")
        }
    }

    private var resultTitle: String {
        if debouncedQuery.isEmpty {
            switch selectedFilter {
            case .all:
                return trimmedKey.isEmpty ? "POPULAR ANIME & FREE FILMS" : "TRENDING ACROSS ANIME, MOVIES, SERIES & FREE FILMS"
            case .anime:
                if let genre = selectedGenre {
                    return "POPULAR \(genre.uppercased()) ANIME"
                }
                return "POPULAR ANIME RIGHT NOW"
            case .movies:
                return "POPULAR MOVIES"
            case .series:
                return "POPULAR SERIES"
            case .free:
                return "FREE PUBLIC DOMAIN & CREATIVE COMMONS FILMS"
            }
        }
        return "RESULTS"
    }
}
