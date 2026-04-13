//
//  LoadDevicesUseCase.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 12/4/26.
//

import Foundation

struct LoadDevicesUseCase {
    let deviceRepository: DeviceRepositoryProtocol

    func execute() -> [TVDevice] {
        deviceRepository.fetchDevices()
    }
}
