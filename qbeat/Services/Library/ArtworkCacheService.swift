//
//  ArtworkCacheService.swift
//  qbeat
//

import UIKit
import MediaPlayer
import AVFoundation

/// Thread-safe artwork cache backed by `NSCache` (memory) and the Caches directory (disk).
///
/// Declared as an `actor` so that `inFlightTasks` mutation is race-free — no concurrent
/// request can corrupt the coalescing dictionary. `NSCache` is already thread-safe and is
/// exposed via `nonisolated let` so callers can do a synchronous memory-only check without
/// paying an actor-hop.
actor ArtworkCacheService {

    // MARK: - Memory Cache
    // NSCache is thread-safe; `nonisolated(unsafe)` tells the compiler we accept
    // responsibility for thread safety (NSCache is internally synchronized).
    nonisolated(unsafe) let memoryCache = NSCache<NSString, NSData>()

    // MARK: - Disk Cache
    nonisolated let diskCacheURL: URL

    // MARK: - External Services
    private let customArtworkStore: CustomArtworkStore
    private let iTunesService: ITunesArtworkService

    // MARK: - In-flight task coalescing (actor-isolated — mutation is race-free)
    private var inFlightTasks: [String: Task<Data?, Never>] = [:]

    // MARK: - Limits
    private static let diskCacheSizeLimit = 100 * 1024 * 1024  // 100 MB

    // MARK: - Init

    init(
        customArtworkStore: CustomArtworkStore,
        iTunesService: ITunesArtworkService
    ) {
        self.customArtworkStore = customArtworkStore
        self.iTunesService = iTunesService

        let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        let dir = caches.appendingPathComponent("Artwork", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        diskCacheURL = dir

        memoryCache.countLimit = 80
        memoryCache.totalCostLimit = 40 * 1024 * 1024  // 40 MB

        Task { await self.evictDiskCacheIfNeeded() }
        Task { await self.observeMediaLibraryChanges() }
    }

    // MARK: - Public API

    /// Returns artwork for the given track. Checks memory → disk → source → iTunes, in order.
    func artwork(for track: TrackModel) async -> Data? {
        await artwork(for: track,
                      albumID: "\(track.albumTitle ?? "")_\(track.artist ?? "")",
                      artist: track.artist,
                      albumTitle: track.albumTitle)
    }

    /// Returns artwork for a track within an album context.
    /// Checks: custom override → memory → disk → embedded source → iTunes Search API.
    func artwork(
        for track: TrackModel,
        albumID: String?,
        artist: String?,
        albumTitle: String?
    ) async -> Data? {
        // 0. Custom artwork override (keyed by album ID)
        // FIX store custom artwork in cache
        if let albumID,
           let data = await customArtworkStore.load(forKey: albumID) {
            return data
        }

        let key = track.id

        // 1. Memory cache — synchronous, NSCache is thread-safe
        if let data = memoryCache.object(forKey: key as NSString) {
            return data as Data
        }

        // 2. Disk cache — offloaded to a background thread
        if let data = await loadFromDisk(key: key) {
            memoryCache.setObject(data as NSData, forKey: key as NSString, cost: data.count)
            return data
        }

        // 3. Coalesce concurrent requests for the same track
        if let existing = inFlightTasks[key] {
            return await existing.value
        }

        // 4. Fetch from embedded source, then fall back to iTunes Search API
        let task = Task<Data?, Never> {
            var data = await self.fetchArtwork(for: track)

            // 5. iTunes Search API fallback
            if data == nil, let albumTitle, !albumTitle.isEmpty {
                data = await self.iTunesService.fetchArtwork(
                    artist: artist,
                    albumTitle: albumTitle
                )
            }

            if let data {
                self.memoryCache.setObject(data as NSData, forKey: key as NSString, cost: data.count)
                self.saveToDisk(data: data, key: key)
            }
            self.inFlightTasks.removeValue(forKey: key)
            return data
        }

        inFlightTasks[key] = task
        return await task.value
    }

    /// Returns custom artwork for an artist, if the user has set one.
    /// Artist photos come exclusively from user selection (via WebImagePickerView);
    /// embedded track artwork and iTunes results are album covers, not artist photos.
    func artwork(forArtistID artistID: String) async -> Data? {
        await customArtworkStore.load(forKey: artistID)
    }

    /// Invalidates cached artist artwork so the next load picks up a new custom image.
    func invalidateArtistCache(forArtistID artistID: String) {
        let cacheKey = "artist_\(artistID)"
        memoryCache.removeObject(forKey: cacheKey as NSString)
        let url = diskPath(for: cacheKey)
        Task.detached(priority: .background) {
            try? FileManager.default.removeItem(at: url)
        }
    }

    /// Synchronous memory-only lookup. Safe to call without an actor hop from any context.
    nonisolated func cachedArtwork(for trackID: String) -> Data? {
        memoryCache.object(forKey: trackID as NSString) as Data?
    }

    /// Clears memory cache. Disk cache survives and repopulates memory on the next access.
    func clearMemoryCache() {
        memoryCache.removeAllObjects()
    }

    // MARK: - Fetch from source

    private func fetchArtwork(for track: TrackModel) async -> Data? {
        switch track.source {
        case .mediaLibrary(let persistentID):
            return await fetchMediaLibraryArtwork(persistentID: persistentID)
        case .fileImport(let relativePath):
            return await fetchFileArtwork(relativePath: relativePath)
        }
    }

    /// `MPMediaQuery` performs a SQLite lookup — offloaded to a utility thread so it never
    /// blocks the actor or the cooperative thread pool.
    private func fetchMediaLibraryArtwork(persistentID: UInt64) async -> Data? {
        await Task.detached(priority: .utility) {
            let predicate = MPMediaPropertyPredicate(
                value: persistentID,
                forProperty: MPMediaItemPropertyPersistentID
            )
            let query = MPMediaQuery.songs()
            query.addFilterPredicate(predicate)
            guard let artwork = query.items?.first?.artwork else { return nil }
            let size = CGSize(width: 300, height: 300)
            return artwork.image(at: size)?.jpegData(compressionQuality: 0.8)
        }.value
    }

    private func fetchFileArtwork(relativePath: String) async -> Data? {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let fileURL = docs
            .appendingPathComponent("ImportedTracks", isDirectory: true)
            .appendingPathComponent(relativePath)

        let asset = AVURLAsset(url: fileURL)
        let metadata = (try? await asset.load(.commonMetadata)) ?? []

        if let item = AVMetadataItem.metadataItems(
            from: metadata,
            filteredByIdentifier: .commonIdentifierArtwork
        ).first, let data = try? await item.load(.dataValue) {
            return data
        }

        // Fallback: full metadata scan for format-specific artwork tags
        let allMetadata = (try? await asset.load(.metadata)) ?? []
        for item in allMetadata {
            guard let key = item.identifier?.rawValue,
                  key.contains("artwork") || key.contains("APIC") || key.contains("coverArt")
            else { continue }
            if let data = try? await item.load(.dataValue) { return data }
        }

        return nil
    }

    // MARK: - Disk I/O

    private func diskPath(for key: String) -> URL {
        diskCacheURL.appendingPathComponent(key.replacingOccurrences(of: "/", with: "_"))
    }

    /// Disk read offloaded to a utility thread — avoids blocking the actor on file I/O.
    private func loadFromDisk(key: String) async -> Data? {
        let url = diskPath(for: key)
        return await Task.detached(priority: .utility) {
            try? Data(contentsOf: url)
        }.value
    }

    /// Fire-and-forget disk write on a background thread.
    private func saveToDisk(data: Data, key: String) {
        let url = diskPath(for: key)
        Task.detached(priority: .background) {
            try? data.write(to: url, options: .atomic)
        }
    }

    // MARK: - Disk Cache LRU Eviction

    /// Trims the disk cache to `diskCacheSizeLimit` by deleting oldest files first.
    private func evictDiskCacheIfNeeded() async {
        let dir = diskCacheURL
        let limit = Self.diskCacheSizeLimit
        await Task.detached(priority: .background) {
            let fm = FileManager.default
            let keys: Set<URLResourceKey> = [.fileSizeKey, .contentModificationDateKey]
            guard let files = try? fm.contentsOfDirectory(
                at: dir, includingPropertiesForKeys: Array(keys), options: .skipsHiddenFiles
            ) else { return }

            var totalSize = 0
            var infos: [(url: URL, size: Int, date: Date)] = []
            for file in files {
                let res = try? file.resourceValues(forKeys: keys)
                let size = res?.fileSize ?? 0
                let date = res?.contentModificationDate ?? .distantPast
                totalSize += size
                infos.append((url: file, size: size, date: date))
            }

            guard totalSize > limit else { return }
            infos.sort { $0.date < $1.date }  // oldest first
            for info in infos {
                guard totalSize > limit else { break }
                try? fm.removeItem(at: info.url)
                totalSize -= info.size
            }
        }.value
    }

    // MARK: - Media Library Change Observation

    /// Clears memory + media-library disk entries whenever the system media library changes
    /// (e.g. user edits album art in Apple Music).
    private func observeMediaLibraryChanges() async {
        await MainActor.run {
            MPMediaLibrary.default().beginGeneratingLibraryChangeNotifications()
        }
        for await _ in NotificationCenter.default.notifications(named: .MPMediaLibraryDidChange) {
            memoryCache.removeAllObjects()
            await clearMediaLibraryDiskEntries()
        }
    }

    private func clearMediaLibraryDiskEntries() async {
        let dir = diskCacheURL
        await Task.detached(priority: .background) {
            let fm = FileManager.default
            guard let files = try? fm.contentsOfDirectory(
                at: dir, includingPropertiesForKeys: nil, options: .skipsHiddenFiles
            ) else { return }
            // Media library track IDs are prefixed "media_" — safe to identify without extra metadata
            for file in files where file.lastPathComponent.hasPrefix("media_") {
                try? fm.removeItem(at: file)
            }
        }.value
    }
}
