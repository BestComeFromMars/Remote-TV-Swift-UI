import Foundation

struct SignInUseCase {
    let authRepository: AuthRepositoryProtocol
    let sessionRepository: SessionRepositoryProtocol

    func execute(username: String, password: String) throws {
        if let error = Validators.validateUsername(username) {
            throw ValidationError.invalidInput(error)
        }
        if let error = Validators.validatePassword(password) {
            throw ValidationError.invalidInput(error)
        }
        let user = try authRepository.login(username: username, password: password)
        sessionRepository.saveCurrentUser(user)
    }
}
