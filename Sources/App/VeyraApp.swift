import SwiftUI
import UIKit

final class AppDelegate: NSObject, UIApplicationDelegate {
    static var backgroundCompletionHandler: (() -> Void)?

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        _ = DownloadManager.shared
        return true
    }

    func application(
        _ application: UIApplication,
        handleEventsForBackgroundURLSession identifier: String,
        completionHandler: @escaping () -> Void
    ) {
        AppDelegate.backgroundCompletionHandler = completionHandler
        _ = DownloadManager.shared
    }
}

@main
struct VeyraApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var appState = AppState()
    @StateObject private var library = LibraryStore()
    @StateObject private var providers = ProviderStore()
    @StateObject private var extensionRepositories = ExtensionRepositoryManager()
    @StateObject private var extensionManager = ExtensionManager()
    @StateObject private var updateChecker = UpdateChecker()
    @StateObject private var downloads = DownloadManager.shared

    init() {
        VeyraAppearance.configure()
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environmentObject(appState)
                .environmentObject(library)
                .environmentObject(providers)
                .environmentObject(extensionRepositories)
                .environmentObject(extensionManager)
                .environmentObject(updateChecker)
                .environmentObject(downloads)
                .preferredColorScheme(.dark)
                .tint(Color.vLilac)
        }
    }
}
