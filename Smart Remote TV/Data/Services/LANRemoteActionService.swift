import Foundation

final class LANRemoteActionService: RemoteActionServiceProtocol {
    private let connectionService: LANDeviceConnectionService

    init(connectionService: LANDeviceConnectionService) {
        self.connectionService = connectionService
    }

    func send(command: RemoteCommand, to device: TVDevice) async throws {
        try await connectionService.send(command: command, to: device)
    }

    func sendText(_ text: String, to device: TVDevice) async throws {
        try await connectionService.send(text: text, to: device)
    }
}
