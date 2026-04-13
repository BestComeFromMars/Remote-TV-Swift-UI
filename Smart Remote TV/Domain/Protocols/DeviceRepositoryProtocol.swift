//
//  DeviceRepositoryProtocol.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 12/4/26.
//

import Foundation

protocol DeviceRepositoryProtocol {
    func fetchDevices() -> [TVDevice]
    func fetchPrimaryDevice() -> TVDevice?
    func fetchAppShortcuts() -> [AppShortcut]
}
