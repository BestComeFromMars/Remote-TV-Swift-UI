//
//  UserDefaultsDeviceStorageService.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 13/4/26.
//

import Foundation

final class UserDefaultsDeviceStorageService: DeviceStorageServiceProtocol {
    private let preferencesKey = "device.preferences"
    private let recentsKey = "device.recents"
    private let defaults = UserDefaults.standard

    func loadPreferences() throws -> [UUID: DevicePreference] {
        guard let data = defaults.data(forKey: preferencesKey) else { return [:] }
        return try JSONDecoder().decode([UUID: DevicePreference].self, from: data)
    }

    func savePreference(_ preference: DevicePreference) throws {
        var all = try loadPreferences()
        all[preference.id] = preference
        let data = try JSONEncoder().encode(all)
        defaults.set(data, forKey: preferencesKey)
    }

    func removePreference(for deviceID: UUID) throws {
        var all = try loadPreferences()
        all.removeValue(forKey: deviceID)
        let data = try JSONEncoder().encode(all)
        defaults.set(data, forKey: preferencesKey)
    }

    func recentDeviceIDs() throws -> [UUID] {
        guard let data = defaults.data(forKey: recentsKey) else { return [] }
        return try JSONDecoder().decode([UUID].self, from: data)
    }

    func setRecentDeviceIDs(_ ids: [UUID]) throws {
        let unique = Array(NSOrderedSet(array: ids)) as? [UUID] ?? ids
        let data = try JSONEncoder().encode(Array(unique.prefix(20)))
        defaults.set(data, forKey: recentsKey)
    }
}
