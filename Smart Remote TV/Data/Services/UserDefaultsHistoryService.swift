//
//  UserDefaultsHistoryService.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 13/4/26.
//

import Foundation

final class UserDefaultsHistoryService: HistoryServiceProtocol {
    private let key = "device.connection.history"
    private let defaults = UserDefaults.standard

    func loadHistory() throws -> [ConnectionHistory] {
        guard let data = defaults.data(forKey: key) else { return [] }
        return try JSONDecoder().decode([ConnectionHistory].self, from: data)
    }

    func append(_ record: ConnectionHistory) throws {
        var current = try loadHistory()
        current.insert(record, at: 0)
        let data = try JSONEncoder().encode(Array(current.prefix(100)))
        defaults.set(data, forKey: key)
    }

    func clear() throws {
        defaults.removeObject(forKey: key)
    }
}
