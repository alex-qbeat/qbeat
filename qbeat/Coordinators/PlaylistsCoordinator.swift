//
//  PlaylistsCoordinator.swift
//  qbeat
//

import SwiftUI

final class PlaylistsCoordinator {

    let container: DependencyContainer

    init(container: DependencyContainer) {
        self.container = container
    }

    @MainActor
    func makeView() -> some View {
        PlaylistsView(
            viewModel: PlaylistsViewModel(
                playlistStore: self.container.playlistStore,
                libraryManager: self.container.libraryManager,
                playerService: self.container.audioPlayerService,
                artworkCache: self.container.artworkCacheService
            )
        )
    }
}
