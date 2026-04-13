//
//  MockDeviceRepository.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 12/4/26.
//

import Foundation

final class MockDeviceRepository: DeviceRepositoryProtocol {
    func fetchDevices() -> [TVDevice] {
        SeedData.devices
    }

    func fetchPrimaryDevice() -> TVDevice? {
        SeedData.devices.first
    }

    func fetchAppShortcuts() -> [AppShortcut] {
        SeedData.shortcuts
    }
}
