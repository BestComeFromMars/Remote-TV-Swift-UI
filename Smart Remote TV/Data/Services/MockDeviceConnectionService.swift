//
//  MockDeviceConnectionService.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 13/4/26.
//

import Foundation

enum DeviceConnectionError: LocalizedError {
    case offline
    case timeout
    case unsupported

    var errorDescription: String? {
        switch self {
        case .offline: return "Thiết bị đang offline"
        case .timeout: return "Kết nối timeout"
        case .unsupported: return "Thiết bị không được hỗ trợ"
        }
    }
}

final class MockDeviceConnectionService: DeviceConnectionServiceProtocol {
    private var connected: [UUID: TVDevice] = [:]

    func connect(to device: TVDevice) async throws -> TVDevice {
        try await Task.sleep(nanoseconds: 700_000_000)

        guard device.connectionState != .unsupported else {
            throw DeviceConnectionError.unsupported
        }

        guard device.isOnline else {
            throw DeviceConnectionError.offline
        }

        var updated = device
        updated.connectionState = .connected
        updated.lastConnectedAt = Date()
        connected[updated.id] = updated
        return updated
    }

    func disconnect(from device: TVDevice) async throws -> TVDevice {
        try await Task.sleep(nanoseconds: 250_000_000)
        var updated = device
        updated.connectionState = .disconnected
        connected.removeValue(forKey: updated.id)
        return updated
    }

    func connectedDevices() -> [TVDevice] {
        Array(connected.values)
    }

    func isConnected(_ device: TVDevice) -> Bool {
        connected[device.id] != nil
    }
}
