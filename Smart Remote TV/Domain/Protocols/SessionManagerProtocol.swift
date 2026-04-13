//
//  SessionManagerProtocol.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 13/4/26.
//

import Foundation

protocol SessionManagerProtocol {
    var session: AuthSession? { get }
    func restore() -> AuthSession?
    func update(session: AuthSession?) throws
}
