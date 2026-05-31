//
//  MiniPlayerViewModel.swift
//  qbeat
//

import Foundation
import Combine

@MainActor
final class MiniPlayerViewModel: ObservableObject {

    let observer: PlayerStateObserver
    private var cancellables = Set<AnyCancellable>()

    var currentTrack: TrackModel? { observer.currentTrack }
    var isPlaying: Bool { observer.isPlaying }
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
}
