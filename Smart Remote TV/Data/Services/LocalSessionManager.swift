//
//  LocalSessionManager.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 13/4/26.
//

import Foundation

final class LocalSessionManager: SessionManagerProtocol {
    private let key = "local.auth.session"
    private let defaults = UserDefaults.standard

    var session: AuthSession? {
        restore()
    }

    func restore() -> AuthSession? {
        guard let data = defaults.data(forKey: key),
              let session = try? JSONDecoder().decode(AuthSession.self, from: data) else {
            return nil
        }
        return session
    }

    func update(session: AuthSession?) throws {
        if let session {
            let data = try JSONEncoder().encode(session)
            defaults.set(data, forKey: key)
        } else {
            defaults.removeObject(forKey: key)
        }
    }
}
