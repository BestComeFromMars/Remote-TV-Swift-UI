import Foundation

final class InMemorySessionRepository: SessionRepositoryProtocol {
    private var user: UserAccount?

    func saveCurrentUser(_ user: UserAccount) {
        self.user = user
    }

    func currentUser() -> UserAccount? {
        user
    }

    func clear() {
        user = nil
    }
}
