//
//  DependencyContainer.swift
//  qbeat
//

import Foundation

final class DependencyContainer {
    let mediaLibraryImporter: MediaLibraryImporter
    let fileImporter: FileImporter
    let libraryManager: LibraryManager
    let audioPlayerService: AudioPlayerService
    let customArtworkStore: CustomArtworkStore
    let iTunesArtworkService: ITunesArtworkService
    let artworkCacheService: ArtworkCacheService
    let playlistStore: PlaylistStore

    init() {
        mediaLibraryImporter = MediaLibraryImporter()
        fileImporter = FileImporter()
        libraryManager = LibraryManager(
            mediaImporter: mediaLibraryImporter,
            fileImporter: fileImporter
        )
        audioPlayerService = AudioPlayerService(libraryManager: libraryManager)
        customArtworkStore = CustomArtworkStore()
        iTunesArtworkService = ITunesArtworkService()
        artworkCacheService = ArtworkCacheService(
            customArtworkStore: customArtworkStore,
            iTunesService: iTunesArtworkService
        )
        playlistStore = PlaylistStore()
    }
}
