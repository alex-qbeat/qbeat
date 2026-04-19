//
//  LibraryCoordinator.swift
//  qbeat
//

import SwiftUI
import Combine

final class LibraryCoordinator: ObservableObject {

    @Published var showingNowPlaying = false
    @Published var showingFileImporter = false

    let container: DependencyContainer

    init(container: DependencyContainer) {
        self.container = container
    }

    func openNowPlaying() {
        showingNowPlaying = true
    }

    func dismissNowPlaying() {
        showingNowPlaying = false
    }

    func openFileImporter() {
        showingFileImporter = true
    }
}

// MARK: - Coordinator View

struct LibraryCoordinatorView: View {
    @StateObject var coordinator: LibraryCoordinator

    var body: some View {
        NavigationView {
            LibraryView(
                viewModel: LibraryViewModel(
                    libraryManager: coordinator.container.libraryManager,
                    playerService: coordinator.container.audioPlayerService,
                    artworkCache: coordinator.container.artworkCacheService,
                    coordinator: coordinator
                )
            )
        }
        .navigationViewStyle(.stack)
        .sheet(isPresented: $coordinator.showingNowPlaying) {
            NowPlayingView(
                viewModel: NowPlayingViewModel(
                    playerService: coordinator.container.audioPlayerService,
                    artworkCache: coordinator.container.artworkCacheService
                )
            )
        }
    }
}
