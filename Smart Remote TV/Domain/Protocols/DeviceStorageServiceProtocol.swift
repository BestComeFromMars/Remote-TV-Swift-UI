//
//  DeviceStorageServiceProtocol.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 13/4/26.
//

import Foundation

protocol DeviceStorageServiceProtocol {
    func loadPreferences() throws -> [UUID: DevicePreference]
    func savePreference(_ preference: DevicePreference) throws
    func removePreference(for deviceID: UUID) throws
    func recentDeviceIDs() throws -> [UUID]
    func setRecentDeviceIDs(_ ids: [UUID]) throws
}
