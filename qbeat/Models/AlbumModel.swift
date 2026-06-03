//
//  AlbumModel.swift
//  qbeat
//

import Foundation

struct AlbumModel: Identifiable, Equatable {
    let id: String
    let title: String
    let artist: String?
    let tracks: [TrackModel]

    var trackCount: Int { tracks.count }
    var totalDuration: TimeInterval { tracks.reduce(0) { $0 + $1.duration } }

    /// The first track is used as the representative for artwork loading.
    var representativeTrack: TrackModel? { tracks.first }
}
