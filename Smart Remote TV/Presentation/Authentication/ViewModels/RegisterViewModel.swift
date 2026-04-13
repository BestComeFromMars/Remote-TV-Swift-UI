import Foundation
internal import Combine

@MainActor
final class RegisterViewModel: ObservableObject {
    @Published var username = ""
    @Published var password = ""
    @Published var confirmPassword = ""
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var successMessage: String?

    private let authService: AuthServiceProtocol
    private let onSuccess: () -> Void
    private let onSignIn: () -> Void

    init(
        authService: AuthServiceProtocol,
        onSuccess: @escaping () -> Void,
        onSignIn: @escaping () -> Void
    ) {
        self.authService = authService
        self.onSuccess = onSuccess
        self.onSignIn = onSignIn
    }

    func signUp() {
        errorMessage = nil
        successMessage = nil
        isLoading = true

        defer { isLoading = false }

        do {
            try authService.signUp(
                username: username,
                password: password,
                confirmPassword: confirmPassword
            )
            successMessage = "Tạo tài khoản thành công"
            onSuccess()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func goToSignIn() {
        onSignIn()
    }
}
