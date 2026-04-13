//
//  TVRemoteServiceProtocol.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 12/4/26.
//

import Foundation

protocol TVRemoteServiceProtocol {
    func send(command: TVCommand)
}
