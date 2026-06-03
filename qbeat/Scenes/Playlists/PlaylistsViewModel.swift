//
//  PlaylistsViewModel.swift
//  qbeat
//

import Foundation
import Combine

@MainActor
final class PlaylistsViewModel: ObservableObject {

    @Published private(set) var playlists: [PlaylistModel] = []
    @Published var showingCreation = false

    private let playlistStore: PlaylistStore
    private let libraryManager: LibraryManager
    private let playerService: AudioPlayerService
    private let artworkCache: ArtworkCacheService
    private var cancellables = Set<AnyCancellable>()
    /// In-memory cache for playlist cover images — avoids repeated disk reads per render.
    private var coverCache: [UUID: Data] = [:]

    init(
        playlistStore: PlaylistStore,
        libraryManager: LibraryManager,
        playerService: AudioPlayerService,
        artworkCache: ArtworkCacheService
    ) {
        self.playlistStore = playlistStore
        self.libraryManager = libraryManager
        self.playerService = playerService
        self.artworkCache = artworkCache

        playlistStore.$playlists
            .receive(on: RunLoop.main)
            .assign(to: &$playlists)
    }

    // MARK: - Actions

    func createPlaylist(name: String, imageData: Data?) {
        playlistStore.create(name: name, imageData: imageData)
    }

    func deletePlaylist(_ playlist: PlaylistModel) {
        playlistStore.delete(playlist)
    }

    func loadArtwork(for playlist: PlaylistModel) async -> Data? {
        if let cached = coverCache[playlist.id] { return cached }
        let data = await playlistStore.artworkDataAsync(for: playlist)
        if let data { coverCache[playlist.id] = data }
        return data
    }

    // MARK: - Factory

    func makePlaylistViewModel(for playlist: PlaylistModel) -> PlaylistViewModel {
        PlaylistViewModel(
            playlist: playlist,
            playlistStore: playlistStore,
            libraryManager: libraryManager,
            playerService: playerService,
            artworkCache: artworkCache
        )
    }
}
