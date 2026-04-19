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
    let artworkCacheService: ArtworkCacheService

    init() {
        mediaLibraryImporter = MediaLibraryImporter()
        fileImporter = FileImporter()
        libraryManager = LibraryManager(
            mediaImporter: mediaLibraryImporter,
            fileImporter: fileImporter
        )
        audioPlayerService = AudioPlayerService(libraryManager: libraryManager)
        artworkCacheService = ArtworkCacheService()
    }
}
