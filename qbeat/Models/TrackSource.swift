//
//  TrackSource.swift
//  qbeat
//

import Foundation

enum TrackSource: Equatable {
    case mediaLibrary(persistentID: UInt64)
    case fileImport(relativePath: String)
}
