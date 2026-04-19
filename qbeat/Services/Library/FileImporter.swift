//
//  FileImporter.swift
//  qbeat
//

import Foundation
import AVFoundation

final class FileImporter {

    private static let importDirectoryName = "ImportedTracks"

    // MARK: - Import Directory

    private var importDirectoryURL: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent(Self.importDirectoryName, isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    // MARK: - Copy Files

    /// Copies the given URLs into the app sandbox. Returns the destination URLs.
    func copyFiles(from urls: [URL]) throws -> [URL] {
        var copied: [URL] = []

        for url in urls {
            let accessing = url.startAccessingSecurityScopedResource()
            defer { if accessing { url.stopAccessingSecurityScopedResource() } }

            let destination = importDirectoryURL.appendingPathComponent(url.lastPathComponent)

            // Overwrite if already exists
            if FileManager.default.fileExists(atPath: destination.path) {
                try FileManager.default.removeItem(at: destination)
            }
            try FileManager.default.copyItem(at: url, to: destination)
            copied.append(destination)
        }

        return copied
    }

    // MARK: - Scan Imported Tracks

    /// Scans the `ImportedTracks` directory and parses metadata for every audio file found.
    func scanImportedTracks() async -> [TrackModel] {
        let dir = importDirectoryURL
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: dir,
            includingPropertiesForKeys: nil,
            options: .skipsHiddenFiles
        ) else { return [] }

        var tracks: [TrackModel] = []

        for fileURL in files {
            if let track = await parseTrack(at: fileURL) {
                tracks.append(track)
            }
        }

        return tracks
    }

    // MARK: - Metadata Parsing

    private func parseTrack(at url: URL) async -> TrackModel? {
        let asset = AVURLAsset(url: url)

        let metadata = (try? await asset.load(.commonMetadata)) ?? []

        let title = await metadataValue(for: .commonIdentifierTitle, in: metadata)
            ?? url.deletingPathExtension().lastPathComponent
        let artist = await metadataValue(for: .commonIdentifierArtist, in: metadata)
        let album = await metadataValue(for: .commonIdentifierAlbumName, in: metadata)
        let genre = await metadataValue(for: .commonIdentifierType, in: metadata)

        let cmTime = (try? await asset.load(.duration)) ?? .zero
        let duration = CMTimeGetSeconds(cmTime)

        let trackNumber = await metadataIntValue(for: .iTunesMetadataTrackNumber, in: metadata) ?? 0

        let relativePath = url.lastPathComponent

        return TrackModel(
            id: "file_\(relativePath)",
            title: title,
            artist: artist,
            albumTitle: album,
            duration: duration.isFinite ? duration : 0,
            genre: genre,
            trackNumber: trackNumber,
            source: .fileImport(relativePath: relativePath)
        )
    }

    private func metadataValue(
        for identifier: AVMetadataIdentifier,
        in metadata: [AVMetadataItem]
    ) async -> String? {
        guard let item = AVMetadataItem.metadataItems(
            from: metadata,
            filteredByIdentifier: identifier
        ).first else { return nil }
        return try? await item.load(.stringValue)
    }

    private func metadataIntValue(
        for identifier: AVMetadataIdentifier,
        in metadata: [AVMetadataItem]
    ) async -> Int? {
        guard let item = AVMetadataItem.metadataItems(
            from: metadata,
            filteredByIdentifier: identifier
        ).first else { return nil }
        return (try? await item.load(.numberValue))?.intValue
    }

}
