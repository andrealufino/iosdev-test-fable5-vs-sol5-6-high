//
//  JSONFileStorage.swift
//  Patera
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import Foundation

/// Reads and writes one Codable value using atomic JSON file replacement.
struct JSONFileStorage<Value: Codable & Sendable>: Sendable {
    let fileURL: URL

    /// Loads a stored value when its file exists.
    ///
    /// - Returns: The decoded value, or `nil` when nothing has been stored.
    /// - Throws: A file-system or decoding error for an unreadable existing file.
    func load() throws -> Value? {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return nil }
        let data = try Data(contentsOf: fileURL)
        return try JSONDecoder().decode(Value.self, from: data)
    }

    /// Encodes and atomically saves a value.
    ///
    /// - Parameter value: The value to persist.
    /// - Throws: A file-system or encoding error when persistence fails.
    func save(_ value: Value) throws {
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        try encoder.encode(value).write(to: fileURL, options: .atomic)
    }
}

extension JSONFileStorage {
    /// Creates app support storage for a named JSON file.
    ///
    /// - Parameter filename: The storage filename without a directory component.
    /// - Returns: Storage rooted in the app's Application Support directory.
    static func applicationSupport(filename: String) -> JSONFileStorage<Value> {
        let baseURL = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first ?? FileManager.default.temporaryDirectory
        return JSONFileStorage(fileURL: baseURL.appending(path: filename))
    }
}

