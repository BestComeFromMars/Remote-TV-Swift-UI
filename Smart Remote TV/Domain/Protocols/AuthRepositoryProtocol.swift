//
//  Untitled.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 12/4/26.
//

import Foundation

protocol AuthRepositoryProtocol {
    func login(username: String, password: String) throws -> UserAccount
    func register(username: String, password: String, age: Int) throws -> UserAccount
}
