//
//  DeviceDiscoveryServiceProtocol.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 13/4/26.
//

import Foundation

protocol DeviceDiscoveryServiceProtocol {
    func scanDevices() async throws -> [TVDevice]
    func permissionState() -> DiscoveryPermissionState
}
