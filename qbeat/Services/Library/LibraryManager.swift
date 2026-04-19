//
//  LibraryManager.swift
//  qbeat
//

import Foundation
import Combine

final class LibraryManager: ObservableObject {

    // MARK: - Published State

    @Published private(set) var tracks: [TrackModel] = []
    @Published private(set) var isLoading = false

    // MARK: - Dependencies

    private let mediaImporter: MediaLibraryImporter
    private let fileImporter: FileImporter

    private static let hasCompletedOnboardingKey = "qbeat_hasCompletedOnboarding"

    // MARK: - Init

    init(mediaImporter: MediaLibraryImporter, fileImporter: FileImporter) {
        self.mediaImporter = mediaImporter
        self.fileImporter = fileImporter
    }

    // MARK: - First Launch

    var isFirstLaunch: Bool {
        !UserDefaults.standard.bool(forKey: Self.hasCompletedOnboardingKey)
    }

    func markOnboardingComplete() {
        UserDefaults.standard.set(true, forKey: Self.hasCompletedOnboardingKey)
    }

    // MARK: - Full Library Load

    /// Loads tracks from both sources and merges them into the in-memory array.
    /// Skips if tracks are already loaded.
    @MainActor
    func loadLibrary() async {
        guard tracks.isEmpty else { return }

        isLoading = true
        defer { isLoading = false }

        async let mediaTracks = loadMediaTracks()
        async let fileTracks = fileImporter.scanImportedTracks()

        let media = await mediaTracks
        let files = await fileTracks

        tracks = media + files
    }

    // MARK: - Media Library

    @MainActor
    func importMediaLibrary() async throws {
        let mediaTracks = try await mediaImporter.importTracks()
        replaceMediaTracks(with: mediaTracks)
    }

    /// Re-queries the media library and swaps the media-library portion of `tracks`.
    @MainActor
    func syncMediaLibrary() async {
        guard let mediaTracks = try? await mediaImporter.importTracks() else { return }
        replaceMediaTracks(with: mediaTracks)
    }

    // MARK: - File Import

    /// Copies files into the sandbox, rescans, and updates the in-memory array.
    @MainActor
    func importFiles(urls: [URL]) async throws {
        _ = try fileImporter.copyFiles(from: urls)
        let fileTracks = await fileImporter.scanImportedTracks()
        replaceFileTracks(with: fileTracks)
    }

    // MARK: - Private Helpers

    private func loadMediaTracks() async -> [TrackModel] {
        (try? await mediaImporter.importTracks()) ?? []
    }

    @MainActor
    private func replaceMediaTracks(with newTracks: [TrackModel]) {
        var current = tracks.filter { isFileTrack($0) }
        current.append(contentsOf: newTracks)
        tracks = current
    }

    @MainActor
    private func replaceFileTracks(with newTracks: [TrackModel]) {
        var current = tracks.filter { !isFileTrack($0) }
        current.append(contentsOf: newTracks)
        tracks = current
    }

    private func isFileTrack(_ track: TrackModel) -> Bool {
        if case .fileImport = track.source { return true }
        return false
    }
}
