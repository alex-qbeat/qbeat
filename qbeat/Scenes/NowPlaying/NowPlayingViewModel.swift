//
//  NowPlayingViewModel.swift
//  qbeat
//

import Foundation
import Combine

@MainActor
final class NowPlayingViewModel: ObservableObject {

    let observer: PlayerStateObserver
    private var cancellables = Set<AnyCancellable>()

    var track: TrackModel? { observer.currentTrack }
    var isPlaying: Bool { observer.isPlaying }
    var currentTime: TimeInterval { observer.currentTime }
    var duration: TimeInterval { observer.duration }
    var artworkData: Data? { observer.artworkData }

    init(playerService: AudioPlayerService, artworkCache: ArtworkCacheService) {
        self.observer = PlayerStateObserver(
            playerService: playerService,
            artworkCache: artworkCache
        )

        observer.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
    }

    func togglePlayPause() { observer.togglePlayPause() }
    func nextTrack() { observer.nextTrack() }
    func previousTrack() { observer.previousTrack() }
    func seek(to time: TimeInterval) { observer.seek(to: time) }
}
