//
//  LoadRemoteDashboardUseCase.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 12/4/26.
//

import Foundation

struct LoadRemoteDashboardUseCase {
    let deviceRepository: DeviceRepositoryProtocol

    func primaryDevice() -> TVDevice? {
        deviceRepository.fetchPrimaryDevice()
    }

    func shortcuts() -> [AppShortcut] {
        deviceRepository.fetchAppShortcuts()
    }
}
