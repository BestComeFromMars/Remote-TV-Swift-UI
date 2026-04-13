import SwiftUI

struct AppCoordinator: View {
    let container: AppDIContainer
    @State private var route: AppRoute = .main

    var body: some View {
        NavigationStack {
            switch route {
            case .welcome:
                WelcomeView(
                    viewModel: WelcomeViewModel(
                        onSignIn: { route = .signIn },
                        onSignUp: { route = .signUp }
                    )
                )
            case .signIn:
                LoginView(
                    viewModel: LoginViewModel(
                        authService: container.authService,
                        onSuccess: { route = .main },
                        onSignUp: { route = .signUp }
                    )
                )
            case .signUp:
                RegisterView(
                    viewModel: RegisterViewModel(
                        authService: container.authService,
                        onSuccess: { route = .main },
                        onSignIn: { route = .signIn }
                    )
                )
            case .main:
                MainTabView(
                    viewModel: MainTabViewModel(),
                    homeViewModel: HomeViewModel(
                        authService: container.authService,
                        discoveryService: container.discoveryService,
                        deviceStorageService: container.deviceStorageService
                    ),
                    controlViewModel: ControlViewModel(
                        discoveryService: container.discoveryService,
                        connectionService: container.connectionService,
                        deviceStorageService: container.deviceStorageService,
                        remoteActionService: container.remoteActionService,
                        historyService: container.historyService
                    ),
                    devicesViewModel: DevicesViewModel(
                        discoveryService: container.discoveryService,
                        deviceStorageService: container.deviceStorageService
                    ),
                    profileViewModel: ProfileViewModel(
                        authService: container.authService,
                        historyService: container.historyService,
                        onLogout: { route = .welcome }
                    )
                )
            }
        }
    }
}
