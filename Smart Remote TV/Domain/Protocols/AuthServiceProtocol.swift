//
//  AuthServiceProtocol.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 13/4/26.
//

import Foundation

protocol AuthServiceProtocol {
    func signIn(username: String, password: String) throws -> AuthSession
    func signUp(username: String, password: String, confirmPassword: String) throws
    func signOut() throws
    func currentSession() -> AuthSession?
}
