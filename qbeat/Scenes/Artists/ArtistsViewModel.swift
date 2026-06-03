//
//  ArtistsViewModel.swift
//  qbeat
//

import Foundation
import Combine

@MainActor
final class ArtistsViewModel: ObservableObject {

    // MARK: - Published State

    @Published var searchText = ""
    @Published private(set) var artists: [ArtistModel] = []

    // MARK: - Dependencies

    let container: DependencyContainer
    private let libraryManager: LibraryManager
    private let artworkCache: ArtworkCacheService
    private let customArtworkStore: CustomArtworkStore

    // MARK: - Init

    init(container: DependencyContainer) {
        self.container = container
        self.libraryManager = container.libraryManager
        self.artworkCache = container.artworkCacheService
        self.customArtworkStore = container.customArtworkStore
        bindLibrary()
    }

    // MARK: - Data Binding

    private func bindLibrary() {
        libraryManager.$tracks
            .combineLatest($searchText)
            .map { tracks, query in
                let grouped = Self.groupIntoArtists(tracks)
                guard !query.isEmpty else { return grouped }
                let lowered = query.lowercased()
                return grouped.filter {
                    $0.name.lowercased().contains(lowered)
                }
            }
            .receive(on: RunLoop.main)
            .assign(to: &$artists)
    }

    // MARK: - Grouping

    private static func groupIntoArtists(_ tracks: [TrackModel]) -> [ArtistModel] {
        let grouped = Dictionary(grouping: tracks) { track -> String in
            track.artist ?? "Unknown Artist"
        }
        return grouped
            .map { name, tracks in
                ArtistModel(id: name, name: name, tracks: tracks)
            }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    // MARK: - Actions

    func loadLibrary() async {
        await libraryManager.loadLibrary()
    }

    // MARK: - Artwork

    /// Loads the user-provided artist photo, if one exists.
    func artwork(for artist: ArtistModel) async -> Data? {
        await artworkCache.artwork(forArtistID: artist.id)
    }

    /// Saves a user-selected image as the artist's photo and invalidates the cache.
    func saveArtistPhoto(_ imageData: Data, for artist: ArtistModel) async {
        await customArtworkStore.save(imageData, forKey: artist.id)
        await artworkCache.invalidateArtistCache(forArtistID: artist.id)
    }
}
