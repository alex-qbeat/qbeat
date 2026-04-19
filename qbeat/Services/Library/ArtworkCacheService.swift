//
//  ArtworkCacheService.swift
//  qbeat
//

import UIKit
import MediaPlayer
import AVFoundation

final class ArtworkCacheService {

    // MARK: - Memory Cache

    private let memoryCache = NSCache<NSString, NSData>()

    // MARK: - Disk Cache

    private let diskCacheURL: URL = {
        let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        let dir = caches.appendingPathComponent("Artwork", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }()

    // MARK: - In-flight tracking (avoid duplicate loads)

    private var inFlightTasks: [String: Task<Data?, Never>] = [:]

    init() {
        memoryCache.countLimit = 80
        memoryCache.totalCostLimit = 40 * 1024 * 1024 // 40 MB
    }

    // MARK: - Public API

    /// Returns cached artwork immediately if available, otherwise loads asynchronously.
    func artwork(for track: TrackModel) async -> Data? {
        let key = track.id

        // 1. Memory cache
        if let data = memoryCache.object(forKey: key as NSString) {
            return data as Data
        }

        // 2. Disk cache
        if let data = loadFromDisk(key: key) {
            memoryCache.setObject(data as NSData, forKey: key as NSString, cost: data.count)
            return data
        }

        // 3. Coalesce duplicate in-flight requests
        if let existing = inFlightTasks[key] {
            return await existing.value
        }

        let task = Task<Data?, Never> {
            let data = await fetchArtwork(for: track)
            if let data {
                memoryCache.setObject(data as NSData, forKey: key as NSString, cost: data.count)
                saveToDisk(data: data, key: key)
            }
            inFlightTasks.removeValue(forKey: key)
            return data
        }

        inFlightTasks[key] = task
        return await task.value
    }

    /// Synchronous check — returns artwork only if already in memory cache.
    func cachedArtwork(for trackID: String) -> Data? {
        memoryCache.object(forKey: trackID as NSString) as Data?
    }

    /// Preloads artwork for a batch of tracks (e.g. for coverflow prefetch).
    func prefetch(tracks: [TrackModel]) {
        for track in tracks {
            guard cachedArtwork(for: track.id) == nil else { continue }
            Task { _ = await artwork(for: track) }
        }
    }

    /// Clears memory cache (disk cache survives).
    func clearMemoryCache() {
        memoryCache.removeAllObjects()
    }

    // MARK: - Fetch from source

    private func fetchArtwork(for track: TrackModel) async -> Data? {
        switch track.source {
        case .mediaLibrary(let persistentID):
            return fetchMediaLibraryArtwork(persistentID: persistentID)
        case .fileImport(let relativePath):
            return await fetchFileArtwork(relativePath: relativePath)
        }
    }

    private func fetchMediaLibraryArtwork(persistentID: UInt64) -> Data? {
        let predicate = MPMediaPropertyPredicate(
            value: persistentID,
            forProperty: MPMediaItemPropertyPersistentID
        )
        let query = MPMediaQuery.songs()
        query.addFilterPredicate(predicate)
        guard let artwork = query.items?.first?.artwork else { return nil }
        let size = CGSize(width: 300, height: 300)
        return artwork.image(at: size)?.jpegData(compressionQuality: 0.8)
    }

    private func fetchFileArtwork(relativePath: String) async -> Data? {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let fileURL = docs
            .appendingPathComponent("ImportedTracks", isDirectory: true)
            .appendingPathComponent(relativePath)

        let asset = AVURLAsset(url: fileURL)
        let metadata = (try? await asset.load(.commonMetadata)) ?? []

        // Common metadata artwork
        if let item = AVMetadataItem.metadataItems(
            from: metadata,
            filteredByIdentifier: .commonIdentifierArtwork
        ).first, let data = try? await item.load(.dataValue) {
            return data
        }

        // Fallback: full metadata scan for format-specific artwork keys
        let allMetadata = (try? await asset.load(.metadata)) ?? []
        for item in allMetadata {
            guard let key = item.identifier?.rawValue,
                  key.contains("artwork") || key.contains("APIC") || key.contains("coverArt")
            else { continue }
            if let data = try? await item.load(.dataValue) {
                return data
            }
        }

        return nil
    }

    // MARK: - Disk I/O

    private func diskPath(for key: String) -> URL {
        let safeKey = key.replacingOccurrences(of: "/", with: "_")
        return diskCacheURL.appendingPathComponent(safeKey)
    }

    private func loadFromDisk(key: String) -> Data? {
        let url = diskPath(for: key)
        return try? Data(contentsOf: url)
    }

    private func saveToDisk(data: Data, key: String) {
        let url = diskPath(for: key)
        try? data.write(to: url, options: .atomic)
    }
}
