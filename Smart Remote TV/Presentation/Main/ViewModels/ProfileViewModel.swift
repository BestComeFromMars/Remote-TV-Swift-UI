import Foundation
internal import Combine

@MainActor
final class ProfileViewModel: ObservableObject {
    @Published private(set) var currentSession: AuthSession?
    @Published private(set) var history: [ConnectionHistory] = []
    @Published var errorMessage: String?

    private let authService: AuthServiceProtocol
    private let historyService: HistoryServiceProtocol
    private let onLogout: () -> Void

    init(
        authService: AuthServiceProtocol,
        historyService: HistoryServiceProtocol,
        onLogout: @escaping () -> Void
    ) {
        self.authService = authService
        self.historyService = historyService
        self.onLogout = onLogout
        self.currentSession = authService.currentSession()
        self.history = (try? historyService.loadHistory()) ?? []
    }

    func logout() {
        do {
            try authService.signOut()
            onLogout()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func reloadHistory() {
        history = (try? historyService.loadHistory()) ?? []
    }

    func clearHistory() {
        do {
            try historyService.clear()
            history = []
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
