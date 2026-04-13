//
//  LocalAuthService.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 13/4/26.
//

import Foundation
import CryptoKit

final class LocalAuthService: AuthServiceProtocol {
    private struct StoredUser: Codable {
        let username: String
        let passwordHash: String
    }

    private let usersKey = "local.auth.users"
    private let sessionManager: SessionManagerProtocol
    private let defaults = UserDefaults.standard

    init(sessionManager: SessionManagerProtocol) {
        self.sessionManager = sessionManager
    }

    func signIn(username: String, password: String) throws -> AuthSession {
        let username = username.trimmingCharacters(in: .whitespacesAndNewlines)
        let password = password.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !username.isEmpty else { throw ValidationError.invalidInput("Username không được để trống") }
        guard !password.isEmpty else { throw ValidationError.invalidInput("Password không được để trống") }
        guard password.count >= 6 else { throw ValidationError.invalidInput("Password phải từ 6 ký tự") }

        let users = loadUsers()
        let passwordHash = hash(password)

        guard users.contains(where: { $0.username.lowercased() == username.lowercased() && $0.passwordHash == passwordHash }) else {
            throw ValidationError.invalidInput("Sai tài khoản hoặc mật khẩu")
        }

        let session = AuthSession(username: username, loggedInAt: Date())
        try sessionManager.update(session: session)
        return session
    }

    func signUp(username: String, password: String, confirmPassword: String) throws {
        let username = username.trimmingCharacters(in: .whitespacesAndNewlines)
        let password = password.trimmingCharacters(in: .whitespacesAndNewlines)
        let confirmPassword = confirmPassword.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !username.isEmpty else { throw ValidationError.invalidInput("Username không được để trống") }
        guard username.count >= 4 else { throw ValidationError.invalidInput("Username phải từ 4 ký tự") }
        guard !password.isEmpty else { throw ValidationError.invalidInput("Password không được để trống") }
        guard password.count >= 6 else { throw ValidationError.invalidInput("Password phải từ 6 ký tự") }
        guard password == confirmPassword else { throw ValidationError.invalidInput("Confirm password không khớp") }

        var users = loadUsers()
        guard users.contains(where: { $0.username.lowercased() == username.lowercased() }) == false else {
            throw ValidationError.invalidInput("Username đã tồn tại")
        }

        users.append(StoredUser(username: username, passwordHash: hash(password)))
        saveUsers(users)
    }

    func signOut() throws {
        try sessionManager.update(session: nil)
    }

    func currentSession() -> AuthSession? {
        sessionManager.restore()
    }

    private func loadUsers() -> [StoredUser] {
        guard let data = defaults.data(forKey: usersKey),
              let users = try? JSONDecoder().decode([StoredUser].self, from: data) else {
            return [StoredUser(username: "admin", passwordHash: hash("123456"))]
        }
        return users
    }

    private func saveUsers(_ users: [StoredUser]) {
        let data = try? JSONEncoder().encode(users)
        defaults.set(data, forKey: usersKey)
    }

    private func hash(_ password: String) -> String {
        let digest = SHA256.hash(data: Data(password.utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }
}
