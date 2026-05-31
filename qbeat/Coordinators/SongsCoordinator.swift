//
//  SongsCoordinator.swift
//  qbeat
//

import SwiftUI

final class SongsCoordinator {

    let container: DependencyContainer

    init(container: DependencyContainer) {
        self.container = container
    }

    @MainActor
    func makeView() -> some View {
        SongsView(
            viewModel: SongsViewModel(
                libraryManager: self.container.libraryManager,
                playerService: self.container.audioPlayerService,
                artworkCache: self.container.artworkCacheService
            )
        )
    }
}
