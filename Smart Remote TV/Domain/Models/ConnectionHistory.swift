//
//  ConnectionHistory.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 13/4/26.
//

import Foundation

struct ConnectionHistory: Identifiable, Codable, Equatable {
    let id: UUID
    let deviceID: UUID
    let deviceName: String
    let remoteType: RemoteType
    let wasSuccessful: Bool
    let timestamp: Date

    init(
        id: UUID = UUID(),
        deviceID: UUID,
        deviceName: String,
        remoteType: RemoteType,
        wasSuccessful: Bool,
        timestamp: Date = Date()
    ) {
        self.id = id
        self.deviceID = deviceID
        self.deviceName = deviceName
        self.remoteType = remoteType
        self.wasSuccessful = wasSuccessful
        self.timestamp = timestamp
    }
}
