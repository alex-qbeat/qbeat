//
//  AlbumsViewModel.swift
//  qbeat
//

import Foundation
import Combine

@MainActor
final class AlbumsViewModel: ObservableObject {

    // MARK: - Display Mode

    enum DisplayMode: String {
        case grid, list
    }

    // MARK: - Published State

    @Published var searchText = ""
    @Published var displayMode: DisplayMode = .grid
    @Published private(set) var albums: [AlbumModel] = []

    // MARK: - Filter

    let artistFilter: String?
    var navigationTitle: String { artistFilter ?? "Albums" }

    // MARK: - Dependencies

    private let libraryManager: LibraryManager
    private let playerService: AudioPlayerService
    private let artworkCache: ArtworkCacheService
    private let customArtworkStore: CustomArtworkStore

    // MARK: - Init

    init(
        libraryManager: LibraryManager,
        playerService: AudioPlayerService,
        artworkCache: ArtworkCacheService,
        customArtworkStore: CustomArtworkStore,
        artistFilter: String? = nil
    ) {
        self.libraryManager = libraryManager
        self.playerService = playerService
        self.artworkCache = artworkCache
        self.customArtworkStore = customArtworkStore
        self.artistFilter = artistFilter
        bindLibrary()
    }

    // MARK: - Data Binding

    private func bindLibrary() {
        let artist = artistFilter
        libraryManager.$tracks
            .combineLatest($searchText)
            .map { tracks, query in
                var grouped = Self.groupIntoAlbums(tracks)
                if let artist {
                    let loweredArtist = artist.lowercased()
                    grouped = grouped.filter {
                        $0.artist?.lowercased() == loweredArtist
                    }
                }
                guard !query.isEmpty else { return grouped }
                let lowered = query.lowercased()
                return grouped.filter {
                    $0.title.lowercased().contains(lowered)
                    || ($0.artist?.lowercased().contains(lowered) ?? false)
                }
            }
            .receive(on: RunLoop.main)
            .assign(to: &$albums)
    }

    // MARK: - Grouping

    private static func groupIntoAlbums(_ tracks: [TrackModel]) -> [AlbumModel] {
        let grouped = Dictionary(grouping: tracks) { track -> String in
            track.albumTitle ?? "Unknown Album"
        }
        return grouped
            .map { title, tracks in
                let sorted = tracks.sorted { $0.trackNumber < $1.trackNumber }
                let artist = sorted.first?.artist
                let id = "\(title)_\(artist ?? "")"
                return AlbumModel(id: id, title: title, artist: artist, tracks: sorted)
            }
            .sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
    }

    // MARK: - Actions

    func loadLibrary() async {
        await libraryManager.loadLibrary()
    }

    func playAlbum(_ album: AlbumModel) {
        guard let first = album.tracks.first else { return }
        playerService.play(track: first, queue: album.tracks)
    }

    func selectTrack(_ track: TrackModel, in album: AlbumModel) {
        playerService.play(track: track, queue: album.tracks)
    }

    func toggleDisplayMode() {
        displayMode = displayMode == .grid ? .list : .grid
    }

    // MARK: - Artwork

    /// Loads artwork with full album context, enabling custom overrides and iTunes fallback.
    func artwork(for album: AlbumModel) async -> Data? {
        guard let track = album.representativeTrack else { return nil }
        return await artworkCache.artwork(
            for: track,
            albumID: album.id,
            artist: album.artist,
            albumTitle: album.title
        )
    }

    /// Saves a user-selected image as the album artwork and invalidates the cache.
    func saveAlbumArtwork(_ imageData: Data, for album: AlbumModel) async {
        await customArtworkStore.save(imageData, forKey: album.id)
        // Invalidate memory/disk cache so the next load picks up the custom image
        if let track = album.representativeTrack {
            artworkCache.memoryCache.removeObject(forKey: track.id as NSString)
        }
    }
}
