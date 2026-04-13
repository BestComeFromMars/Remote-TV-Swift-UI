import Foundation
internal import Combine

@MainActor
final class LoginViewModel: ObservableObject {
    @Published var username = ""
    @Published var password = ""
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var isSecure = true

    private let authService: AuthServiceProtocol
    private let onSuccess: () -> Void
    private let onSignUp: () -> Void

    init(
        authService: AuthServiceProtocol,
        onSuccess: @escaping () -> Void,
        onSignUp: @escaping () -> Void
    ) {
        self.authService = authService
        self.onSuccess = onSuccess
        self.onSignUp = onSignUp
    }

    func signIn() {
        errorMessage = nil
        isLoading = true

        defer { isLoading = false }

        do {
            _ = try authService.signIn(username: username, password: password)
            onSuccess()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func goToSignUp() {
        onSignUp()
    }

    func toggleSecure() {
        isSecure.toggle()
    }
}
