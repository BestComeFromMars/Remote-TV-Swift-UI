import Foundation

struct SignUpUseCase {
    let authRepository: AuthRepositoryProtocol

    func execute(username: String, password: String, confirmPassword: String, ageText: String) throws {
        if let error = Validators.validateUsername(username) {
            throw ValidationError.invalidInput(error)
        }
        if let error = Validators.validatePassword(password) {
            throw ValidationError.invalidInput(error)
        }
        if let error = Validators.validateConfirmPassword(password, confirmPassword) {
            throw ValidationError.invalidInput(error)
        }
        if let error = Validators.validateAge(ageText) {
            throw ValidationError.invalidInput(error)
        }
        _ = try authRepository.register(username: username, password: password, age: Int(ageText) ?? 0)
    }
}
