import SwiftUI

@main
struct RemoteTVApp: App {
    @StateObject private var themeManager = ThemeManager()
    private let container = AppDIContainer()

    var body: some Scene {
        WindowGroup {
            AppCoordinator(container: container)
                .environmentObject(themeManager)
        }   
    }
}
