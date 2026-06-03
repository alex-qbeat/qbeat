//
//  ArtistModel.swift
//  qbeat
//

import Foundation

struct ArtistModel: Identifiable, Equatable {
    let id: String
    let name: String
    let tracks: [TrackModel]

    var albumCount: Int {
        Set(tracks.compactMap { $0.albumTitle }).count
    }

    var trackCount: Int { tracks.count }

    /// The first track is used as the representative for artwork loading.
    var representativeTrack: TrackModel? { tracks.first }
}
