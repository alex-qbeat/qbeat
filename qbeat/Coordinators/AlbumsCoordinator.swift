//
//  AlbumsCoordinator.swift
//  qbeat
//

import SwiftUI

final class AlbumsCoordinator {

    let container: DependencyContainer
    let artistFilter: String?

    init(container: DependencyContainer, artistFilter: String? = nil) {
        self.container = container
        self.artistFilter = artistFilter
    }

    @MainActor
    func makeView() -> some View {
        AlbumsView(
            viewModel: AlbumsViewModel(
                libraryManager: self.container.libraryManager,
                playerService: self.container.audioPlayerService,
                artworkCache: self.container.artworkCacheService,
                customArtworkStore: self.container.customArtworkStore,
                artistFilter: self.artistFilter
            )
            // FIX: why we need self?
        )
    }
}
