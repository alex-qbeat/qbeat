//
//  MediaLibraryImporter.swift
//  qbeat
//

import Foundation
import MediaPlayer

final class MediaLibraryImporter {

    enum AuthorizationError: Error, LocalizedError {
        case denied
        case restricted

        var errorDescription: String? {
            switch self {
            case .denied: return "Media library access was denied."
            case .restricted: return "Media library access is restricted."
            }
        }
    }

    // MARK: - Authorization

    func requestAuthorization() async throws -> MPMediaLibraryAuthorizationStatus {
        let status = MPMediaLibrary.authorizationStatus()
        switch status {
        case .authorized:
            return .authorized
        case .notDetermined:
            return await withCheckedContinuation { continuation in
                MPMediaLibrary.requestAuthorization { newStatus in
                    continuation.resume(returning: newStatus)
                }
            }
        case .denied:
            throw AuthorizationError.denied
        case .restricted:
            throw AuthorizationError.restricted
        @unknown default:
            throw AuthorizationError.denied
        }
    }

    // MARK: - Import

    /// Queries the device media library and returns all songs as `TrackModel` values.
    func importTracks() async throws -> [TrackModel] {
        let status = try await requestAuthorization()
        guard status == .authorized else { throw AuthorizationError.denied }

        let query = MPMediaQuery.songs()
        query.addFilterPredicate(
            MPMediaPropertyPredicate(
                value: false,
                forProperty: MPMediaItemPropertyIsCloudItem
            )
        )

        guard let items = query.items else { return [] }

        return items.compactMap { item in
            guard let title = item.title, !title.isEmpty else { return nil }

            let persistentID = item.persistentID

            return TrackModel(
                id: "media_\(persistentID)",
                title: title,
                artist: item.artist,
                albumTitle: item.albumTitle,
                duration: item.playbackDuration,
                genre: item.genre,
                trackNumber: item.albumTrackNumber,
                source: .mediaLibrary(persistentID: persistentID)
            )
        }
    }
}
