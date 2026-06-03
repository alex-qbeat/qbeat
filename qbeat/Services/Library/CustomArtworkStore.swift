//
//  CustomArtworkStore.swift
//  qbeat
//

import UIKit

/// Persists user-provided artwork (album covers, artist photos) in the Documents directory
/// so it survives cache eviction. Keyed by an opaque identifier (album ID or artist ID).
actor CustomArtworkStore {

    // MARK: - Storage

    private let directoryURL: URL

    // MARK: - Init

    init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("CustomArtwork", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        directoryURL = dir
    }

    // MARK: - Public API

    /// Saves JPEG artwork for the given key. Overwrites any existing custom artwork.
    func save(_ imageData: Data, forKey key: String) {
        let url = fileURL(for: key)
        Task.detached(priority: .background) {
            try? imageData.write(to: url, options: .atomic)
        }
    }

    /// Loads custom artwork for the given key, if one exists.
    func load(forKey key: String) async -> Data? {
        let url = fileURL(for: key)
        return await Task.detached(priority: .utility) {
            try? Data(contentsOf: url)
        }.value
    }

    /// Returns `true` if custom artwork exists on disk for the given key.
    func hasCustomArtwork(forKey key: String) -> Bool {
        FileManager.default.fileExists(atPath: fileURL(for: key).path)
    }

    /// Removes custom artwork for the given key.
    func remove(forKey key: String) {
        let url = fileURL(for: key)
        Task.detached(priority: .background) {
            try? FileManager.default.removeItem(at: url)
        }
    }

    // MARK: - Private

    private func fileURL(for albumID: String) -> URL {
        let sanitized = albumID.replacingOccurrences(of: "/", with: "_")
        return directoryURL.appendingPathComponent(sanitized)
    }
}
