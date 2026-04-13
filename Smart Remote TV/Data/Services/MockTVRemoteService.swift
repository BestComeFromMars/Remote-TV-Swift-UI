//
//  MockTVRemoteService.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 12/4/26.
//

import Foundation

final class MockTVRemoteService: TVRemoteServiceProtocol {
    func send(command: TVCommand) {
        print("Mock send command: \(command.rawValue)")
    }
}
