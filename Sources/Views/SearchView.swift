import SwiftUI

// MARK: - View model

final class SearchViewModel: ObservableObject {
    @Published var results: [Media] = []
    @Published var isLoading = false
    @Published var isLoadingMore = false
    @Published var errorMessage: String?

    private var currentQuery: String = ""
    private var currentGenre: String? = nil
    private var page = 1
    private var hasNextPage = false

    func search(query: String, genre: String?) async {
        currentQuery = query
        currentGenre = genre
        page = 1
        hasNextPage = false
        isLoading = true
        isLoadingMore = false
        errorMessage = nil

        do {
            let result = try await AniListService.shared.search(
                query: query.isEmpty ? nil : query,
                genre: genre,
                page: 1,
                perPage: 24
            )
            guard !Task.isCancelled else { return }
            results = result.items
            hasNextPage = result.hasNextPage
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
        guard let last = results.last, last.id == currentItem.id else { return }
        guard hasNextPage, !isLoading, !isLoadingMore else { return }
        await loadMore()
    }

    private func loadMore() async {
        guard hasNextPage, !isLoadingMore, !isLoading else { return }
        isLoadingMore = true
        let nextPage = page + 1
        do {
            let result = try await AniListService.shared.search(
                query: currentQuery.isEmpty ? nil : currentQuery,
                genre: currentGenre,
                page: nextPage,
                perPage: 24
            )
            guard !Task.isCancelled else {
                isLoadingMore = false
                return
            }
            let existing = Set(results.map { $0.id })
            results.append(contentsOf: result.items.filter { !existing.contains($0.id) })
            page = nextPage
            hasNextPage = result.hasNextPage
        } catch {
            // Keep the existing results; scrolling to the end again retries.
        }
        isLoadingMore = false
    }
}

// MARK: - Search screen

struct SearchView: View {
    @EnvironmentObject private var appState: AppState
    @StateObject private var viewModel = SearchViewModel()

    @State private var query = ""
    @State private var debouncedQuery = ""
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

    private var searchKey: String {
        "\(debouncedQuery)|\(selectedGenre ?? "")"
    }

    var body: some View {
        NavigationStack {
            ZStack {
                VioletBackground()

                VStack(spacing: 0) {
                    ScreenHeader(
                        title: appState.searchMode == .anime ? "Search" : "Open a Link",
                        subtitle: appState.searchMode == .anime
                            ? "Find your next watch on AniList"
                            : "Legal streaming sites & direct links you can use"
                    )

                    modePicker

                    if appState.searchMode == .anime {
                        animeSearchContent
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
            modeButton(title: "Anime", icon: "sparkles.tv.fill", mode: .anime)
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

    // MARK: Anime search

    private var animeSearchContent: some View {
        VStack(spacing: 0) {
            searchField
                .padding(.horizontal, 18)
                .padding(.top, 16)

            genreScroll
                .padding(.top, 12)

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
            await viewModel.search(query: debouncedQuery, genre: selectedGenre)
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
                prompt: Text("Search anime, e.g. Frieren").foregroundColor(Color.vTextTertiary)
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

    private var genreScroll: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Button {
                    selectedGenre = nil
                } label: {
                    Chip(title: "All", isSelected: selectedGenre == nil)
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
                    LoadingIndicator(label: "Searching AniList…")
                        .padding(.top, 50)
                } else if let message = viewModel.errorMessage, viewModel.results.isEmpty {
                    ErrorStateView(message: message) {
                        Task { await viewModel.search(query: debouncedQuery, genre: selectedGenre) }
                    }
                    .padding(.top, 24)
                } else if viewModel.results.isEmpty && !viewModel.isLoading {
                    EmptyStateView(
                        icon: "magnifyingglass",
                        title: "No results",
                        message: "Try a different title or clear the genre filter."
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

    private var resultTitle: String {
        if debouncedQuery.isEmpty && selectedGenre == nil {
            return "POPULAR RIGHT NOW"
        }
        if let genre = selectedGenre, debouncedQuery.isEmpty {
            return "POPULAR IN \(genre.uppercased())"
        }
        return "RESULTS"
    }
}
