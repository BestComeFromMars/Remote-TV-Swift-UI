//
//  MockRemoteActionService.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 13/4/26.
//

import Foundation

enum RemoteActionError: LocalizedError {
    case unsupportedRemoteType
    case deviceOffline

    var errorDescription: String? {
        switch self {
        case .unsupportedRemoteType:
            return "Remote type hiện tại không hỗ trợ lệnh này"
        case .deviceOffline:
            return "Thiết bị đang offline"
        }
    }
}

final class MockRemoteActionService: RemoteActionServiceProtocol {
    func send(command: RemoteCommand, to device: TVDevice) async throws {
        guard device.isOnline else {
            throw RemoteActionError.deviceOffline
        }
        try await Task.sleep(nanoseconds: 80_000_000)
        print("Mock send command \(command.rawValue) to \(device.displayName)")
    }
    func sendText(_ text: String, to device: TVDevice) async throws {
        guard device.isOnline else {
            throw RemoteActionError.deviceOffline
        }
        _ = text
        try await Task.sleep(nanoseconds: 80_000_000)
        print("Mock send text to \(device.displayName)")
    }

}
