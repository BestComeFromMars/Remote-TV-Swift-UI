import Foundation
internal import Combine

enum MainTab: Hashable {
    case home
    case control
    case devices
    case profile
}

@MainActor
final class MainTabViewModel: ObservableObject {
    @Published var selectedTab: MainTab = .home
}
