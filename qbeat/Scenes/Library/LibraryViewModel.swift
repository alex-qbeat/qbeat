//
//  LibraryViewModel.swift
//  qbeat
//

import Foundation
import Combine

@MainActor
final class LibraryViewModel: ObservableObject {

    @Published var searchText = ""
    @Published var showFileImporter = false
    @Published private(set) var tracks: [TrackModel] = []

    private let libraryManager: LibraryManager
    private let playerService: AudioPlayerService
    let artworkCache: ArtworkCacheService
    private let coordinator: LibraryCoordinator
    private var cancellables = Set<AnyCancellable>()

    init(
        libraryManager: LibraryManager,
        playerService: AudioPlayerService,
        artworkCache: ArtworkCacheService,
        coordinator: LibraryCoordinator
    ) {
        self.libraryManager = libraryManager
        self.playerService = playerService
        self.artworkCache = artworkCache
        self.coordinator = coordinator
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
        coordinator.openNowPlaying()
    }

    func importFromFiles() {
        showFileImporter = true
    }

    func handleFileSelection(urls: [URL]) async {
        guard !urls.isEmpty else { return }
        try? await libraryManager.importFiles(urls: urls)
    }

    // MARK: - Player State (for mini player)

    var currentTrack: TrackModel? { playerService.currentTrack }
    var isPlaying: Bool { playerService.playbackState == .playing }

    func togglePlayPause() {
        playerService.togglePlayPause()
    }

    func openNowPlaying() {
        coordinator.openNowPlaying()
    }
}
