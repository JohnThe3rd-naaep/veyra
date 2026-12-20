import Foundation
import Combine

final class DownloadManager: NSObject, ObservableObject {
    static let shared = DownloadManager()

    @Published private(set) var items: [DownloadItem] = []
    @Published var lastError: String?

    private let fileManager = FileManager.default
    private let baseDirectory: URL
    let downloadsDirectory: URL
    private let storeURL: URL
    private var session: URLSession!

    private let metaLock = NSLock()
    private var fileNames: [UUID: String] = [:]
    /// taskIdentifier of the URLSession task that is currently authoritative for an item.
    /// A value of -1 means the item was deleted; callbacks for its tasks are ignored.
    private var activeTaskIDs: [UUID: Int] = [:]
    private var pausingIDs = Set<UUID>()
    private var resumeDataStore: [UUID: Data] = [:]

    // MARK: - Init

    private override init() {
        let fm = FileManager.default
        let base = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first ?? fm.temporaryDirectory
        let baseDir = base.appendingPathComponent("Veyra", isDirectory: true)
        baseDirectory = baseDir
        downloadsDirectory = baseDir.appendingPathComponent("Downloads", isDirectory: true)
        storeURL = baseDir.appendingPathComponent("downloads.json")
        super.init()

        try? fm.createDirectory(at: downloadsDirectory, withIntermediateDirectories: true)
        var dir = downloadsDirectory
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? dir.setResourceValues(values)

        loadItems()

        let identifier = (Bundle.main.bundleIdentifier ?? "com.example.veyra") + ".downloads"
        let config = URLSessionConfiguration.background(withIdentifier: identifier)
        config.sessionSendsLaunchEvents = true
        config.isDiscretionary = false
        config.httpMaximumConnectionsPerHost = 3
        config.timeoutIntervalForRequest = 60 * 60
        config.timeoutIntervalForResource = 60 * 60 * 24 * 7

        session = URLSession(configuration: config, delegate: self, delegateQueue: nil)
        // Only reconcile downloads that were already persisted at launch.
        reattachTasks(loadedIDs: Set(items.map { $0.id }))
    }

    // MARK: - Derived state

    var activeCount: Int {
        items.filter { $0.state == .downloading || $0.state == .queued }.count
    }

    var completedCount: Int {
        items.filter { $0.state == .completed }.count
    }

    var totalBytesOnDisk: Int64 {
        items.filter { $0.state == .completed }.reduce(0) { $0 + $1.bytesReceived }
    }

    func localURL(for item: DownloadItem) -> URL {
        downloadsDirectory.appendingPathComponent(item.fileName)
    }

    func fileExists(for item: DownloadItem) -> Bool {
        fileManager.fileExists(atPath: localURL(for: item).path)
    }

    // MARK: - Enqueue

    @discardableResult
    func enqueue(
        media: Media?,
        linkTitle: String? = nil,
        remoteURL: URL,
        episodeNumber: Int,
        episodeTitle: String,
        seasonNumber: Int? = nil,
        isMovie: Bool = false
    ) -> UUID {
        let id = UUID()
        let ext = DownloadManager.fileExtension(for: remoteURL)
        let title = media?.displayTitle ?? linkTitle ?? remoteURL.deletingPathExtension().lastPathComponent
        let baseName = DownloadManager.sanitize(title)

        var episodePart = ""
        if episodeNumber > 0 {
            if let seasonNumber = seasonNumber, seasonNumber > 0 {
                episodePart = "-S\(String(format: "%02d", seasonNumber))E\(String(format: "%02d", episodeNumber))"
            } else {
                episodePart = "-E\(String(format: "%02d", episodeNumber))"
            }
        }
        let shortID = String(id.uuidString.prefix(6))
        let fileName = "\(baseName)\(episodePart)-\(shortID).\(ext)"

        let item = DownloadItem(
            id: id,
            mediaId: media?.id ?? 0,
            animeTitle: media?.displayTitle ?? linkTitle ?? "Linked video",
            coverURL: media?.coverURL?.absoluteString,
            episodeNumber: episodeNumber,
            episodeTitle: episodeTitle,
            remoteURL: remoteURL,
            fileName: fileName,
            state: .queued,
            progress: 0,
            bytesReceived: 0,
            totalBytes: 0,
            createdAt: Date(),
            completedAt: nil,
            errorMessage: nil,
            seasonNumber: seasonNumber,
            isMovie: isMovie
        )

        metaLock.lock()
        fileNames[id] = fileName
        metaLock.unlock()

        items.insert(item, at: 0)
        persist()
        startDownload(for: id)
        return id
    }

    // MARK: - Controls

    func resume(_ id: UUID) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        let state = items[index].state
        guard state == .paused || state == .failed else { return }
        items[index].errorMessage = nil
        startDownload(for: id)
    }

    func pause(_ id: UUID) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        let state = items[index].state
        guard state == .downloading || state == .queued else { return }

        metaLock.lock()
        pausingIDs.insert(id)
        metaLock.unlock()

        let description = id.uuidString
        session.getTasksWithCompletionHandler { [weak self] _, _, downloadTasks in
            guard let self = self else { return }
            if let task = downloadTasks.first(where: { $0.taskDescription == description }) {
                task.cancel { resumeData in
                    if let resumeData = resumeData {
                        self.storeResumeData(resumeData, for: id)
                    }
                    DispatchQueue.main.async {
                        guard let idx = self.items.firstIndex(where: { $0.id == id }) else { return }
                        if self.items[idx].state == .downloading || self.items[idx].state == .queued {
                            self.items[idx].state = .paused
                            self.persist()
                        }
                    }
                }
            } else {
                DispatchQueue.main.async {
                    if let idx = self.items.firstIndex(where: { $0.id == id }) {
                        if self.items[idx].state == .downloading || self.items[idx].state == .queued {
                            self.items[idx].state = .paused
                            self.persist()
                        }
                    }
                    self.removePausingFlag(id)
                }
            }
        }
    }

    func delete(_ id: UUID) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        let item = items[index]
        let wasActive = item.state == .downloading || item.state == .queued

        // Tombstone the item first so any late callbacks for its task are ignored.
        metaLock.lock()
        activeTaskIDs[id] = -1
        pausingIDs.remove(id)
        fileNames.removeValue(forKey: id)
        metaLock.unlock()

        if wasActive {
            let description = id.uuidString
            session.getTasksWithCompletionHandler { _, _, downloadTasks in
                if let task = downloadTasks.first(where: { $0.taskDescription == description }) {
                    task.cancel()
                }
            }
        }

        items.remove(at: index)
        clearResumeData(for: id)

        let url = downloadsDirectory.appendingPathComponent(item.fileName)
        try? fileManager.removeItem(at: url)
        persist()
    }

    func clearCompleted() {
        let completedIDs = items.filter { $0.state == .completed }.map { $0.id }
        for id in completedIDs {
            delete(id)
        }
    }

    func deleteAll() {
        let allIDs = items.map { $0.id }
        for id in allIDs {
            delete(id)
        }
    }

    // MARK: - Download lifecycle

    private func startDownload(for id: UUID) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        let url = items[index].remoteURL

        items[index].state = .downloading
        items[index].errorMessage = nil

        let task: URLSessionDownloadTask
        if let data = takeResumeData(for: id) {
            task = session.downloadTask(withResumeData: data)
        } else {
            items[index].bytesReceived = 0
            items[index].progress = 0
            var request = URLRequest(url: url)
            request.setValue("Veyra/1.0 (iOS)", forHTTPHeaderField: "User-Agent")
            task = session.downloadTask(with: request)
        }

        task.taskDescription = id.uuidString
        metaLock.lock()
        activeTaskIDs[id] = task.taskIdentifier
        pausingIDs.remove(id)
        metaLock.unlock()
        persist()
        task.resume()
    }

    private func reattachTasks(loadedIDs: Set<UUID>) {
        session.getAllTasks { [weak self] tasks in
            guard let self = self else { return }
            var map: [UUID: Int] = [:]
            for task in tasks {
                guard let description = task.taskDescription,
                      let id = UUID(uuidString: description),
                      loadedIDs.contains(id) else { continue }
                map[id] = task.taskIdentifier
            }
            DispatchQueue.main.async {
                var changed = false
                for index in self.items.indices {
                    let itemID = self.items[index].id
                    guard loadedIDs.contains(itemID) else { continue }
                    let state = self.items[index].state
                    guard state == .downloading || state == .queued else { continue }

                    if let taskID = map[itemID] {
                        self.metaLock.lock()
                        self.activeTaskIDs[itemID] = taskID
                        self.metaLock.unlock()
                    } else {
                        self.items[index].state = .paused
                        changed = true
                    }
                }
                if changed {
                    self.persist()
                }
            }
        }
    }

    // MARK: - Persistence

    private func loadItems() {
        guard let data = try? Data(contentsOf: storeURL),
              let decoded = try? JSONDecoder().decode([DownloadItem].self, from: data) else { return }

        let existing = decoded.filter { item in
            if item.state == .completed {
                return fileManager.fileExists(atPath: downloadsDirectory.appendingPathComponent(item.fileName).path)
            }
            return true
        }

        items = existing.sorted { $0.createdAt > $1.createdAt }

        metaLock.lock()
        for item in existing {
            fileNames[item.id] = item.fileName
        }
        metaLock.unlock()
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(items) else { return }
        try? data.write(to: storeURL, options: .atomic)
    }

    // MARK: - Thread-safe helpers

    private func storeResumeData(_ data: Data, for id: UUID) {
        metaLock.lock()
        resumeDataStore[id] = data
        metaLock.unlock()
    }

    private func takeResumeData(for id: UUID) -> Data? {
        metaLock.lock()
        defer { metaLock.unlock() }
        return resumeDataStore.removeValue(forKey: id)
    }

    private func clearResumeData(for id: UUID) {
        metaLock.lock()
        resumeDataStore.removeValue(forKey: id)
        metaLock.unlock()
    }

    private func removePausingFlag(_ id: UUID) {
        metaLock.lock()
        pausingIDs.remove(id)
        metaLock.unlock()
    }

    private func checkoutPausingFlag(for id: UUID) -> Bool {
        metaLock.lock()
        defer { metaLock.unlock() }
        return pausingIDs.remove(id) != nil
    }

    private func taskID(for task: URLSessionTask) -> UUID? {
        guard let description = task.taskDescription else { return nil }
        return UUID(uuidString: description)
    }

    /// True while this task is still the one that owns the item. Stale tasks (an old
    /// task that was paused and resumed, or an item that was deleted) return false.
    /// When ownership hasn't been recorded yet (e.g. right after relaunch), it allows the callback.
    private func isCurrentTask(_ task: URLSessionTask, for id: UUID) -> Bool {
        metaLock.lock()
        defer { metaLock.unlock() }
        guard let current = activeTaskIDs[id] else { return true }
        return current == task.taskIdentifier
    }

    // MARK: - File helpers

    static func fileExtension(for url: URL) -> String {
        let ext = url.pathExtension.lowercased()
        if ["mp4", "m4v", "mov"].contains(ext) {
            return ext
        }
        return "mp4"
    }

    static func sanitize(_ name: String) -> String {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: " -_"))
        var cleaned = name.components(separatedBy: allowed.inverted).joined(separator: " ")
        cleaned = cleaned.replacingOccurrences(of: " {2,}", with: " ", options: .regularExpression)
        cleaned = cleaned.replacingOccurrences(of: " ", with: "-")
        cleaned = cleaned.trimmingCharacters(in: CharacterSet(charactersIn: "-_"))
        if cleaned.isEmpty {
            cleaned = "video"
        }
        return String(cleaned.prefix(60))
    }
}

// MARK: - URLSession delegates

extension DownloadManager: URLSessionDownloadDelegate {
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        guard let id = taskID(for: downloadTask), isCurrentTask(downloadTask, for: id) else { return }

        metaLock.lock()
        let fileName = fileNames[id]
        metaLock.unlock()

        guard let fileName = fileName else { return }
        let destination = downloadsDirectory.appendingPathComponent(fileName)

        do {
            if fileManager.fileExists(atPath: destination.path) {
                try fileManager.removeItem(at: destination)
            }
            try fileManager.moveItem(at: location, to: destination)

            let attributes = try? fileManager.attributesOfItem(atPath: destination.path)
            let size = (attributes?[.size] as? NSNumber)?.int64Value ?? 0

            DispatchQueue.main.async {
                guard let index = self.items.firstIndex(where: { $0.id == id }) else { return }
                self.items[index].state = .completed
                self.items[index].progress = 1
                self.items[index].completedAt = Date()
                self.items[index].bytesReceived = size
                self.items[index].totalBytes = max(self.items[index].totalBytes, size)
                self.items[index].errorMessage = nil
                self.clearResumeData(for: id)
                self.persist()
            }
        } catch {
            DispatchQueue.main.async {
                guard let index = self.items.firstIndex(where: { $0.id == id }) else { return }
                self.items[index].state = .failed
                self.items[index].errorMessage = "Couldn't save the file: \(error.localizedDescription)"
                self.persist()
            }
        }
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64, totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        guard let id = taskID(for: downloadTask), isCurrentTask(downloadTask, for: id) else { return }

        DispatchQueue.main.async {
            guard let index = self.items.firstIndex(where: { $0.id == id }) else { return }
            let state = self.items[index].state
            guard state == .downloading || state == .queued else { return }

            self.items[index].state = .downloading
            self.items[index].bytesReceived = totalBytesWritten

            if totalBytesExpectedToWrite > 0 {
                self.items[index].totalBytes = totalBytesExpectedToWrite
                let fraction = Double(totalBytesWritten) / Double(totalBytesExpectedToWrite)
                self.items[index].progress = min(max(fraction, 0), 1)
            }
        }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard let id = taskID(for: task), isCurrentTask(task, for: id) else { return }
        guard let error = error else { return }

        let nsError = error as NSError
        let wasPausing = checkoutPausingFlag(for: id)
        let wasCancelled = nsError.code == NSURLErrorCancelled

        // Keep resume data only for pauses/cancellations; a genuine failure restarts cleanly next time.
        if (wasPausing || wasCancelled),
           let resumeData = nsError.userInfo[NSURLSessionDownloadTaskResumeData] as? Data {
            storeResumeData(resumeData, for: id)
        } else {
            clearResumeData(for: id)
        }

        DispatchQueue.main.async {
            guard let index = self.items.firstIndex(where: { $0.id == id }) else { return }
            if self.items[index].state == .completed { return }

            if wasPausing || wasCancelled {
                self.items[index].state = .paused
                self.persist()
                return
            }

            self.items[index].state = .failed
            self.items[index].errorMessage = error.localizedDescription
            self.persist()
        }
    }

    func urlSessionDidFinishEvents(forBackgroundURLSession session: URLSession) {
        DispatchQueue.main.async {
            if let handler = AppDelegate.backgroundCompletionHandler {
                AppDelegate.backgroundCompletionHandler = nil
                handler()
            }
        }
    }
}
