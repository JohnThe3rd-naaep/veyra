import SwiftUI

enum AppTab: Hashable {
    case home
    case search
    case library
    case downloads
    case settings
}

enum SearchMode: Hashable {
    case anime
    case link
}

final class AppState: ObservableObject {
    @Published var selectedTab: AppTab = .home
    @Published var searchMode: SearchMode = .anime

    func openLinkMode() {
        searchMode = .link
        selectedTab = .search
    }

    func openAnimeSearch() {
        searchMode = .anime
        selectedTab = .search
    }

    func openSettings() {
        selectedTab = .settings
    }
}

struct RootTabView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var downloads: DownloadManager
    @AppStorage("showLaunchScreen") private var showLaunchScreen = true
    @State private var showLaunchOverlay = false

    var body: some View {
        ZStack {
            TabView(selection: $appState.selectedTab) {
                HomeView()
                    .tabItem {
                        Label("Home", systemImage: "house.fill")
                    }
                    .tag(AppTab.home)

                SearchView()
                    .tabItem {
                        Label("Search", systemImage: "magnifyingglass")
                    }
                    .tag(AppTab.search)

                LibraryView()
                    .tabItem {
                        Label("Library", systemImage: "rectangle.stack.fill")
                    }
                    .tag(AppTab.library)

                DownloadsView()
                    .tabItem {
                        Label("Downloads", systemImage: "arrow.down.circle.fill")
                    }
                    .badge(downloads.activeCount)
                    .tag(AppTab.downloads)

                SettingsView()
                    .tabItem {
                        Label("Settings", systemImage: "gearshape.fill")
                    }
                    .tag(AppTab.settings)
            }
            .tint(Color.vLilac)

            if showLaunchOverlay {
                LaunchOverlayView {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        showLaunchOverlay = false
                    }
                }
                .transition(.opacity)
                .zIndex(5)
            }
        }
        .onAppear {
            if showLaunchScreen && !showLaunchOverlay {
                showLaunchOverlay = true
            }
        }
    }
}
