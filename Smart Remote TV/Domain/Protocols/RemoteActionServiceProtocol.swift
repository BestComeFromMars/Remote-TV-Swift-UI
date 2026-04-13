//
//  emoteActionServiceProtocol.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 13/4/26.
//

import Foundation

protocol RemoteActionServiceProtocol {
    func send(command: RemoteCommand, to device: TVDevice) async throws
    func sendText(_ text: String, to device: TVDevice) async throws
}
