//
//  RootCoordinator.swift
//  qbeat
//

import SwiftUI
import Combine

final class RootCoordinator: ObservableObject {

    @Published var showingNowPlaying = false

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

    @MainActor
    func makeView() -> some View {
        RootContentView(coordinator: self)
    }
}

// MARK: - Content View

private struct RootContentView: View {
    @StateObject var coordinator: RootCoordinator
    @StateObject private var miniPlayerVM: MiniPlayerViewModel

    init(coordinator: RootCoordinator) {
        _coordinator = StateObject(wrappedValue: coordinator)
        _miniPlayerVM = StateObject(wrappedValue: MiniPlayerViewModel(
            playerService: coordinator.container.audioPlayerService,
            artworkCache: coordinator.container.artworkCacheService
        ))
    }

    var body: some View {
        NavigationView {
            RootView(
                playlistsDestination: PlaylistsCoordinator(container: coordinator.container).makeView(),
                artistsDestination: ArtistsCoordinator(container: coordinator.container).makeView(),
                albumsDestination: AlbumsCoordinator(container: coordinator.container).makeView(),
                songsDestination: SongsCoordinator(container: coordinator.container).makeView()
            )
        }
        .navigationViewStyle(.stack)
        .safeAreaInset(edge: .bottom) {
            if let track = miniPlayerVM.currentTrack {
                MiniPlayerView(
                    track: track,
                    isPlaying: miniPlayerVM.isPlaying,
                    artworkData: miniPlayerVM.artworkData,
                    onTap: { coordinator.openNowPlaying() },
                    onPlayPause: { miniPlayerVM.togglePlayPause() },
                    onNext: { miniPlayerVM.nextTrack() }
                )
            }
        }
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
