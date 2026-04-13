//
//  AuthSession.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 13/4/26.
//

import Foundation

struct AuthSession: Codable, Equatable {
    let username: String
    let loggedInAt: Date
}
