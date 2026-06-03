//
//  PlaylistModel.swift
//  qbeat
//

import Foundation

struct PlaylistModel: Identifiable, Codable, Equatable {
    let id: UUID
    var name: String
    /// Filename (not full path) of the cover image stored in Documents/PlaylistArtwork/.
    var artworkFilename: String?
    /// Ordered list of TrackModel.id values belonging to this playlist.
    var trackIDs: [String]

    init(
        id: UUID = UUID(),
        name: String,
        artworkFilename: String? = nil,
        trackIDs: [String] = []
    ) {
        self.id = id
        self.name = name
        self.artworkFilename = artworkFilename
        self.trackIDs = trackIDs
    }
}
