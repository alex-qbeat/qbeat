//
//  PlayerStateObserver.swift
//  qbeat
//

import Foundation
import Combine

@MainActor
final class PlayerStateObserver: ObservableObject {

    @Published private(set) var currentTrack: TrackModel?
    @Published private(set) var isPlaying = false
    @Published private(set) var currentTime: TimeInterval = 0
    @Published private(set) var duration: TimeInterval = 0
    @Published private(set) var artworkData: Data?

    private let playerService: AudioPlayerService
    private let artworkCache: ArtworkCacheService
    private var cancellables = Set<AnyCancellable>()
    private var artworkTask: Task<Void, Never>?

    init(playerService: AudioPlayerService, artworkCache: ArtworkCacheService) {
        self.playerService = playerService
        self.artworkCache = artworkCache
        bind()
    }

    private func bind() {
        playerService.$currentTrack
            .receive(on: RunLoop.main)
            .sink { [weak self] track in
                self?.currentTrack = track
                self?.loadArtwork(for: track)
            }
            .store(in: &cancellables)

        playerService.$playbackState
            .map { $0 == .playing }
            .receive(on: RunLoop.main)
            .assign(to: &$isPlaying)

        playerService.$currentTime
            .receive(on: RunLoop.main)
            .assign(to: &$currentTime)

        playerService.$duration
            .receive(on: RunLoop.main)
            .assign(to: &$duration)
    }

    // MARK: - Artwork

    private func loadArtwork(for track: TrackModel?) {
        artworkTask?.cancel()
        artworkData = nil
        guard let track else { return }

        if let cached = artworkCache.cachedArtwork(for: track.id) {
            artworkData = cached
            return
        }

        artworkTask = Task { [weak self] in
            guard let self else { return }
            let data = await self.artworkCache.artwork(for: track)
            guard !Task.isCancelled else { return }
            self.artworkData = data
        }
    }

    // MARK: - Controls

    func togglePlayPause() {
        playerService.togglePlayPause()
    }

    func nextTrack() {
        playerService.nextTrack()
    }

    func previousTrack() {
        playerService.previousTrack()
    }

    func seek(to time: TimeInterval) {
        playerService.seek(to: time)
    }
}
