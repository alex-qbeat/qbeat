//
//  PlaylistStore.swift
//  qbeat
//

import Foundation
import UIKit
import Combine

final class PlaylistStore: ObservableObject {

    // MARK: - Published State

    @Published private(set) var playlists: [PlaylistModel] = []

    // MARK: - Storage URLs

    private let fileURL: URL
    private let artworkDirectory: URL

    // MARK: - Init

    init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        fileURL = docs.appendingPathComponent("playlists.json")
        artworkDirectory = docs.appendingPathComponent("PlaylistArtwork", isDirectory: true)
        try? FileManager.default.createDirectory(at: artworkDirectory, withIntermediateDirectories: true)
        load()
    }

    // MARK: - CRUD

    @discardableResult
    func create(name: String, imageData: Data?) -> PlaylistModel {
        let id = UUID()
        let artworkFilename = imageData.flatMap { saveArtwork($0, id: id) }
        let playlist = PlaylistModel(id: id, name: name, artworkFilename: artworkFilename)
        playlists.append(playlist)
        save()
        return playlist
    }

    func addTrack(_ trackID: String, to playlistID: UUID) {
        guard let idx = playlists.firstIndex(where: { $0.id == playlistID }) else { return }
        guard !playlists[idx].trackIDs.contains(trackID) else { return }
        playlists[idx].trackIDs.append(trackID)
        save()
    }

    func removeTrack(at index: Int, from playlistID: UUID) {
        guard let idx = playlists.firstIndex(where: { $0.id == playlistID }) else { return }
        guard playlists[idx].trackIDs.indices.contains(index) else { return }
        playlists[idx].trackIDs.remove(at: index)
        save()
    }

    func update(_ playlist: PlaylistModel) {
        guard let idx = playlists.firstIndex(where: { $0.id == playlist.id }) else { return }
        playlists[idx] = playlist
        save()
    }

    func delete(_ playlist: PlaylistModel) {
        if let filename = playlist.artworkFilename {
            try? FileManager.default.removeItem(
                at: artworkDirectory.appendingPathComponent(filename)
            )
        }
        playlists.removeAll { $0.id == playlist.id }
        save()
    }

    // MARK: - Artwork

    /// Synchronous read — only for use in contexts where async is unavailable (e.g. artwork saving).
    func artworkData(for playlist: PlaylistModel) -> Data? {
        guard let filename = playlist.artworkFilename else { return nil }
        return try? Data(contentsOf: artworkDirectory.appendingPathComponent(filename))
    }

    /// Async read that offloads disk I/O to a background thread — use from SwiftUI `.task` modifiers.
    func artworkDataAsync(for playlist: PlaylistModel) async -> Data? {
        guard let filename = playlist.artworkFilename else { return nil }
        let url = artworkDirectory.appendingPathComponent(filename)
        return await Task.detached(priority: .utility) {
            try? Data(contentsOf: url)
        }.value
    }

    // MARK: - Private Persistence

    private func saveArtwork(_ data: Data, id: UUID) -> String? {
        let filename = "\(id.uuidString).jpg"
        let url = artworkDirectory.appendingPathComponent(filename)
        guard let uiImage = UIImage(data: data),
              let jpegData = uiImage.jpegData(compressionQuality: 0.8) else { return nil }
        try? jpegData.write(to: url)
        return filename
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(playlists) else { return }
        try? data.write(to: fileURL)
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([PlaylistModel].self, from: data) else { return }
        playlists = decoded
    }
}
