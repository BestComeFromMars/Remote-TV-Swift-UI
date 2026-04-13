import Foundation

final class LANDeviceConnectionService: DeviceConnectionServiceProtocol {
    private let credentialStore: TVCredentialStore
    private let lock = NSLock()
    private var clients: [UUID: TVControlClient] = [:]
    private var devices: [UUID: TVDevice] = [:]

    init(credentialStore: TVCredentialStore = .shared) {
        self.credentialStore = credentialStore
    }

    func connect(to device: TVDevice) async throws -> TVDevice {
        TVDebugLogger.log("Connect requested for \(device.displayName) | \(device.networkEndpointText) | protocol=\(device.controlProtocol)")

        var connecting = device
        connecting.connectionState = .connecting
        store(device: connecting)

        do {
            let client = try makeClient(for: device)
            client.device = device
            try await client.connect()

            var connected = client.device
            connected.connectionState = .connected
            connected.lastConnectedAt = Date()
            store(client: client, device: connected)
            TVDebugLogger.log("Connected to \(connected.displayName) | \(connected.networkEndpointText)")
            return connected
        } catch {
            var failed = device
            failed.connectionState = .failed
            store(device: failed)
            TVDebugLogger.error("Connect failed for \(device.displayName) | \(device.networkEndpointText)", error: error)
            throw error
        }
    }

    func disconnect(from device: TVDevice) async throws -> TVDevice {
        TVDebugLogger.log("Disconnect requested for \(device.displayName) | \(device.networkEndpointText)")
        let client = existingClient(for: device.id)
        await client?.disconnect()

        lock.lock()
        clients.removeValue(forKey: device.id)
        var updated = devices[device.id] ?? device
        updated.connectionState = .disconnected
        devices[device.id] = updated
        lock.unlock()
        return updated
    }

    func connectedDevices() -> [TVDevice] {
        lock.lock()
        defer { lock.unlock() }
        return Array(devices.values)
            .filter { $0.connectionState.isConnectedLike }
            .sorted { $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending }
    }

    func isConnected(_ device: TVDevice) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return devices[device.id]?.connectionState.isConnectedLike == true
    }

    func send(command: RemoteCommand, to device: TVDevice) async throws {
        TVDebugLogger.log("Send command \(String(describing: command)) to \(device.displayName) | \(device.networkEndpointText)")
        let client = try await preparedClient(for: device)

        do {
            try await client.send(command)
            var updated = client.device
            updated.connectionState = .connected
            updated.lastConnectedAt = Date()
            store(client: client, device: updated)
        } catch {
            TVDebugLogger.error("Command send failed for \(device.displayName)", error: error)
            throw error
        }
    }

    func send(text: String, to device: TVDevice) async throws {
        TVDebugLogger.log("Send text to \(device.displayName) | \(device.networkEndpointText)")
        let client = try await preparedClient(for: device)

        do {
            try await client.sendText(text)
            var updated = client.device
            updated.connectionState = .connected
            updated.lastConnectedAt = Date()
            store(client: client, device: updated)
        } catch {
            TVDebugLogger.error("Text send failed for \(device.displayName)", error: error)
            throw error
        }
    }

    private func makeClient(for device: TVDevice) throws -> TVControlClient {
        switch device.controlProtocol {
        case .rokuECP:
            return RokuTVControlClient(device: device)
        case .samsungRemote:
            return SamsungTVControlClient(device: device, credentialStore: credentialStore)
        case .lgWebOS:
            return LGWebOSTVControlClient(device: device, credentialStore: credentialStore)
        case .sonyBravia:
            return SonyBraviaTVControlClient(device: device)
        case .androidTVBridge:
            return AndroidTVPreviewControlClient(device: device)
        case .unsupported:
            throw TVControlError.unsupportedDevice
        }
    }


    private func preparedClient(for device: TVDevice) async throws -> TVControlClient {
        if let existing = existingClient(for: device.id) {
            return existing
        }

        let newClient = try makeClient(for: device)
        newClient.device = device
        do {
            try await newClient.connect()
            var connected = newClient.device
            connected.connectionState = .connected
            connected.lastConnectedAt = Date()
            store(client: newClient, device: connected)
            return newClient
        } catch {
            TVDebugLogger.error("Auto-connect before sending command failed for \(device.displayName)", error: error)
            throw error
        }
    }

    private func existingClient(for id: UUID) -> TVControlClient? {
        lock.lock()
        defer { lock.unlock() }
        return clients[id]
    }

    private func store(client: TVControlClient, device: TVDevice) {
        lock.lock()
        clients[device.id] = client
        devices[device.id] = device
        lock.unlock()
    }

    private func store(device: TVDevice) {
        lock.lock()
        devices[device.id] = device
        lock.unlock()
    }
}
