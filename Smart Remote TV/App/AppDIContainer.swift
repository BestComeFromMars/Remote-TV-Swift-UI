import Foundation

final class AppDIContainer {
    private lazy var credentialStore = TVCredentialStore.shared

    lazy var sessionManager: SessionManagerProtocol = LocalSessionManager()
    lazy var authService: AuthServiceProtocol = LocalAuthService(sessionManager: sessionManager)
    lazy var discoveryService: DeviceDiscoveryServiceProtocol = LANDeviceDiscoveryService(credentialStore: credentialStore)
    lazy var deviceStorageService: DeviceStorageServiceProtocol = UserDefaultsDeviceStorageService()
    lazy var connectionService: LANDeviceConnectionService = LANDeviceConnectionService(credentialStore: credentialStore)
    lazy var historyService: HistoryServiceProtocol = UserDefaultsHistoryService()
    lazy var remoteActionService: RemoteActionServiceProtocol = LANRemoteActionService(connectionService: connectionService)
}
