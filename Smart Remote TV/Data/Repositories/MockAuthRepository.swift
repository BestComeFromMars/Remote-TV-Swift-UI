import Foundation

final class MockAuthRepository: AuthRepositoryProtocol {
    private var users: [UserAccount] = [
        .init(username: "admin", password: "123456", age: 18)
    ]

    func login(username: String, password: String) throws -> UserAccount {
        guard let user = users.first(where: { $0.username == username && $0.password == password }) else {
            throw ValidationError.invalidInput("Sai tài khoản hoặc mật khẩu")
        }
        return user
    }

    func register(username: String, password: String, age: Int) throws -> UserAccount {
        if users.contains(where: { $0.username.lowercased() == username.lowercased() }) {
            throw ValidationError.invalidInput("Tài khoản đã tồn tại")
        }
        let user = UserAccount(username: username, password: password, age: age)
        users.append(user)
        return user
    }
}
