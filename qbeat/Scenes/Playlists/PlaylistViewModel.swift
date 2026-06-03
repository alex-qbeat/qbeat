//
//  PlaylistViewModel.swift
//  qbeat
//

import Foundation
import Combine

@MainActor
final class PlaylistViewModel: ObservableObject {

    @Published private(set) var playlist: PlaylistModel
    @Published private(set) var resolvedTracks: [TrackModel] = []
    @Published var showingTrackPicker = false

    private let playlistStore: PlaylistStore
    private let libraryManager: LibraryManager
    private let playerService: AudioPlayerService
    private let artworkCache: ArtworkCacheService
    private var cancellables = Set<AnyCancellable>()

    init(
        playlist: PlaylistModel,
        playlistStore: PlaylistStore,
        libraryManager: LibraryManager,
        playerService: AudioPlayerService,
        artworkCache: ArtworkCacheService
    ) {
        self.playlist = playlist
        self.playlistStore = playlistStore
        self.libraryManager = libraryManager
        self.playerService = playerService
        self.artworkCache = artworkCache
        bindStore()
        bindTracks()
    }

    // MARK: - Reactive Bindings

    /// Keeps `playlist` in sync with store mutations (name, trackIDs, etc.).
    private func bindStore() {
        playlistStore.$playlists
            .compactMap { [weak self] playlists -> PlaylistModel? in
                guard let self else { return nil }
                return playlists.first { $0.id == self.playlist.id }
            }
            .receive(on: RunLoop.main)
            .sink { [weak self] updated in self?.playlist = updated }
            .store(in: &cancellables)
    }

    /// Re-resolves trackIDs → TrackModel whenever the store or library changes.
    private func bindTracks() {
        Publishers.CombineLatest(playlistStore.$playlists, libraryManager.$tracks)
            .map { [weak self] playlists, allTracks -> [TrackModel] in
                guard let self,
                      let current = playlists.first(where: { $0.id == self.playlist.id })
                else { return [] }
                return current.trackIDs.compactMap { id in allTracks.first { $0.id == id } }
            }
            .receive(on: RunLoop.main)
            .assign(to: &$resolvedTracks)
    }

    // MARK: - Computed

    /// Cover image data. Starts as nil and is populated by `loadArtwork()` via the view's `.task`.
    @Published private(set) var artworkData: Data?

    /// All library tracks — shown in the track picker.
    var allTracks: [TrackModel] {
        libraryManager.tracks
    }

    // MARK: - Actions

    /// Loads the library and playlist cover art — call from `.task` in the view.
    func load() async {
        await libraryManager.loadLibrary()
        artworkData = await playlistStore.artworkDataAsync(for: playlist)
    }

    func selectTrack(_ track: TrackModel) {
        playerService.play(track: track, queue: resolvedTracks)
    }

    func addTracks(ids: [String]) {
        ids.forEach { playlistStore.addTrack($0, to: playlist.id) }
    }

    func removeTrack(at index: Int) {
        playlistStore.removeTrack(at: index, from: playlist.id)
    }

    // MARK: - Artwork (async, for track rows)

    func artwork(for track: TrackModel) async -> Data? {
        await artworkCache.artwork(for: track)
    }
}
