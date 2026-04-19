//
//  TrackModel.swift
//  qbeat
//

import Foundation

struct TrackModel: Identifiable {
    let id: String
    let title: String
    let artist: String?
    let albumTitle: String?
    let duration: TimeInterval
    let genre: String?
    let trackNumber: Int
    let source: TrackSource
}

// MARK: - Equatable (exclude artworkProvider)

extension TrackModel: Equatable {}
