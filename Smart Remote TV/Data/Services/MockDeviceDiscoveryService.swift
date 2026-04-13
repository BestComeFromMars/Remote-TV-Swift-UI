//
//  MockDeviceDiscoveryService.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 13/4/26.
//

import Foundation

final class MockDeviceDiscoveryService: DeviceDiscoveryServiceProtocol {
    func scanDevices() async throws -> [TVDevice] {
        try await Task.sleep(nanoseconds: 800_000_000)
        return SeedData.devices
    }

    func permissionState() -> DiscoveryPermissionState {
        .granted
    }
}
