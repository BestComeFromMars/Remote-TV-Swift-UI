//
//  SessionRepositoryProtocol.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 12/4/26.
//

import Foundation

protocol SessionRepositoryProtocol {
    func saveCurrentUser(_ user: UserAccount)
    func currentUser() -> UserAccount?
    func clear()
}
