//
//  SongsViewModel.swift
//  qbeat
//

import Foundation
import Combine

@MainActor
final class SongsViewModel: ObservableObject {

    @Published var searchText = ""
    @Published var showFileImporter = false
    @Published private(set) var tracks: [TrackModel] = []

    private let libraryManager: LibraryManager
    private let playerService: AudioPlayerService
    private let artworkCache: ArtworkCacheService
    private var cancellables = Set<AnyCancellable>()

    init(
        libraryManager: LibraryManager,
        playerService: AudioPlayerService,
        artworkCache: ArtworkCacheService
    ) {
        self.libraryManager = libraryManager
        self.playerService = playerService
        self.artworkCache = artworkCache
        bindLibrary()
    }

    // MARK: - Data Binding

    private func bindLibrary() {
        libraryManager.$tracks
            .combineLatest($searchText)
            .map { tracks, query in
                guard !query.isEmpty else { return tracks }
                let lowered = query.lowercased()
                return tracks.filter {
                    $0.title.lowercased().contains(lowered)
                    || ($0.artist?.lowercased().contains(lowered) ?? false)
                    || ($0.albumTitle?.lowercased().contains(lowered) ?? false)
                }
            }
            .receive(on: RunLoop.main)
            .assign(to: &$tracks)
    }

    // MARK: - Actions

    func loadLibrary() async {
        await libraryManager.loadLibrary()
    }

    func syncOnForeground() async {
        await libraryManager.syncMediaLibrary()
    }

    func selectTrack(_ track: TrackModel) {
        playerService.play(track: track, queue: tracks)
    }

    func importFromFiles() {
        showFileImporter = true
    }

    func handleFileSelection(urls: [URL]) async {
        guard !urls.isEmpty else { return }
        try? await libraryManager.importFiles(urls: urls)
    }

    // MARK: - Artwork

    func artwork(for track: TrackModel) async -> Data? {
        await artworkCache.artwork(for: track)
    }
}
