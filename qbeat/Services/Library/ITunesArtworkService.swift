//
//  ITunesArtworkService.swift
//  qbeat
//

import Foundation

/// Fetches album artwork from the iTunes Search API as a last-resort fallback.
/// No API key required.
actor ITunesArtworkService {

    // MARK: - In-flight coalescing

    private var inFlightTasks: [String: Task<Data?, Never>] = [:]

    // MARK: - Public API

    /// Searches for album artwork by artist and album title.
    /// Returns JPEG data if found, `nil` otherwise.
    func fetchArtwork(artist: String?, albumTitle: String) async -> Data? {
        let key = "\(artist ?? "")_\(albumTitle)"

        if let existing = inFlightTasks[key] {
            return await existing.value
        }

        let task = Task<Data?, Never> {
            defer { inFlightTasks.removeValue(forKey: key) }
            return await performSearch(artist: artist, albumTitle: albumTitle)
        }

        inFlightTasks[key] = task
        return await task.value
    }

    // MARK: - Private

    private func performSearch(artist: String?, albumTitle: String) async -> Data? {
        var terms = albumTitle
        if let artist, !artist.isEmpty {
            terms = "\(artist) \(albumTitle)"
        }

        var components = URLComponents(string: "https://itunes.apple.com/search")
        components?.queryItems = [
            URLQueryItem(name: "term", value: terms.trimmingCharacters(in: .whitespaces)),
            URLQueryItem(name: "entity", value: "album"),
            URLQueryItem(name: "limit", value: "1")
        ]
        guard let url = components?.url else { return nil }

        guard let (data, response) = try? await URLSession.shared.data(from: url),
              let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200
        else { return nil }

        guard let result = try? JSONDecoder().decode(ITunesSearchResponse.self, from: data),
              let artworkURLString = result.results.first?.artworkUrl100
        else { return nil }

        // Replace 100x100bb with 600x600bb for higher resolution
        let highRes = artworkURLString.replacingOccurrences(of: "100x100bb", with: "600x600bb")

        guard let imageURL = URL(string: highRes),
              let (imageData, imageResponse) = try? await URLSession.shared.data(from: imageURL),
              let imageHTTP = imageResponse as? HTTPURLResponse,
              imageHTTP.statusCode == 200
        else { return nil }

        return imageData
    }
}

// MARK: - Response Model

private nonisolated struct ITunesSearchResponse: Decodable, Sendable {
    let resultCount: Int
    let results: [ITunesAlbumResult]
}

private struct ITunesAlbumResult: Decodable, Sendable {
    let artworkUrl100: String?
}
