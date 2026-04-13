import Foundation
internal import Combine

@MainActor
final class ControlViewModel: ObservableObject {
    @Published var selectedDevice: TVDevice?
    @Published var selectedRemoteType: RemoteType = .basic
    @Published private(set) var devices: [TVDevice] = []
    @Published private(set) var connectedDevices: [TVDevice] = []
    @Published private(set) var favoriteCommands: [RemoteCommand] = DevicePreference.defaultFavoriteCommands
    @Published var isBusy = false
    @Published var isScanning = false
    @Published var errorMessage: String?
    @Published var successMessage: String?

    private let discoveryService: DeviceDiscoveryServiceProtocol
    private let connectionService: DeviceConnectionServiceProtocol
    private let deviceStorageService: DeviceStorageServiceProtocol
    private let remoteActionService: RemoteActionServiceProtocol
    private let historyService: HistoryServiceProtocol
    private var hasPerformedInitialLoad = false

    init(
        discoveryService: DeviceDiscoveryServiceProtocol,
        connectionService: DeviceConnectionServiceProtocol,
        deviceStorageService: DeviceStorageServiceProtocol,
        remoteActionService: RemoteActionServiceProtocol,
        historyService: HistoryServiceProtocol
    ) {
        self.discoveryService = discoveryService
        self.connectionService = connectionService
        self.deviceStorageService = deviceStorageService
        self.remoteActionService = remoteActionService
        self.historyService = historyService
    }

    func onAppear() {
        guard hasPerformedInitialLoad == false else { return }
        hasPerformedInitialLoad = true
        Task { await refreshDevices() }
    }

    func refreshDevices() async {
        if isScanning { return }
        isScanning = true
        errorMessage = nil
        successMessage = nil
        defer { isScanning = false }

        do {
            let discovered = try await discoveryService.scanDevices()
            let merged = try mergePreferencesAndConnections(into: discovered)
            devices = merged
            connectedDevices = connectionService.connectedDevices()

            if let currentSelection = selectedDevice {
                selectedDevice = merged.first(where: { $0.id == currentSelection.id }) ?? connectedDevices.first ?? merged.first
            } else {
                selectedDevice = connectedDevices.first ?? merged.first
            }

            syncSelectionState()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func setDevice(_ device: TVDevice) {
        selectedDevice = device
        syncSelectionState(clearMessages: true)
    }

    func connectSelectedDevice() {
        guard let device = selectedDevice else { return }
        connect(device)
    }

    func connect(_ device: TVDevice) {
        Task {
            isBusy = true
            errorMessage = nil
            successMessage = nil
            defer { isBusy = false }

            do {
                let connected = try await connectionService.connect(to: device)
                selectedDevice = connected
                updateLocal(device: connected)
                connectedDevices = connectionService.connectedDevices()
                syncSelectionState()
                try persistRecent(deviceID: connected.id)
                try historyService.append(
                    ConnectionHistory(
                        deviceID: connected.id,
                        deviceName: connected.displayName,
                        remoteType: selectedRemoteType,
                        wasSuccessful: true
                    )
                )
                successMessage = connected.connectionHint
            } catch {
                errorMessage = error.localizedDescription
                try? historyService.append(
                    ConnectionHistory(
                        deviceID: device.id,
                        deviceName: device.displayName,
                        remoteType: selectedRemoteType,
                        wasSuccessful: false
                    )
                )
            }
        }
    }

    func disconnectSelectedDevice() {
        guard let device = selectedDevice else { return }
        disconnect(device)
    }

    func disconnect(_ device: TVDevice) {
        Task {
            isBusy = true
            errorMessage = nil
            defer { isBusy = false }

            do {
                let disconnected = try await connectionService.disconnect(from: device)
                updateLocal(device: disconnected)
                if selectedDevice?.id == disconnected.id {
                    selectedDevice = disconnected
                }
                connectedDevices = connectionService.connectedDevices()
                syncSelectionState()
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    func changeRemoteType(_ type: RemoteType) {
        guard let device = selectedDevice else { return }
        guard device.supportedRemoteTypes.contains(type) else {
            errorMessage = "Thiết bị không hỗ trợ remote type này"
            return
        }
        selectedRemoteType = type
        savePreference(for: device, remoteType: type)
    }

    func updateFavoriteCommands(_ commands: [RemoteCommand]) {
        favoriteCommands = commands
        guard let device = selectedDevice else { return }
        savePreference(for: device, favoriteCommands: commands)
    }

    func send(_ command: RemoteCommand) {
        guard let device = selectedDevice else {
            errorMessage = "Hãy chọn TV trước"
            return
        }

        Task {
            do {
                try await remoteActionService.send(command: command, to: device)
                successMessage = nil
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    func sendText(_ text: String) {
        guard let device = selectedDevice else {
            errorMessage = "Hãy chọn TV trước"
            return
        }

        Task {
            do {
                try await remoteActionService.sendText(text, to: device)
                successMessage = nil
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    private func mergePreferencesAndConnections(into devices: [TVDevice]) throws -> [TVDevice] {
        let preferences = try deviceStorageService.loadPreferences()
        let connected = connectionService.connectedDevices()
        let connectedMap = Dictionary(uniqueKeysWithValues: connected.map { ($0.id, $0) })

        var merged = devices.map { device in
            var updated = connectedMap[device.id] ?? device

            if let preference = preferences[device.id] {
                updated.alias = preference.alias
                updated.isSaved = preference.isSaved
                updated.isFavorite = preference.isFavorite
            }

            return updated
        }

        for device in connected where merged.contains(where: { $0.id == device.id }) == false {
            var updated = device
            if let preference = preferences[device.id] {
                updated.alias = preference.alias
                updated.isSaved = preference.isSaved
                updated.isFavorite = preference.isFavorite
            }
            merged.append(updated)
        }

        return merged.sorted {
            if $0.connectionState.isConnectedLike != $1.connectionState.isConnectedLike {
                return $0.connectionState.isConnectedLike && !$1.connectionState.isConnectedLike
            }
            if $0.isConnectable != $1.isConnectable {
                return $0.isConnectable && !$1.isConnectable
            }
            return $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending
        }
    }

    private func preferredRemoteType(for device: TVDevice) -> RemoteType {
        if let pref = try? deviceStorageService.loadPreferences()[device.id],
           device.supportedRemoteTypes.contains(pref.defaultRemoteType) {
            return pref.defaultRemoteType
        }
        if device.supportedRemoteTypes.contains(device.brand.suggestedRemoteType) {
            return device.brand.suggestedRemoteType
        }
        return device.supportedRemoteTypes.first ?? .basic
    }

    private func favoriteCommands(for device: TVDevice) -> [RemoteCommand] {
        if let pref = try? deviceStorageService.loadPreferences()[device.id], !pref.favoriteCommands.isEmpty {
            return pref.favoriteCommands
        }
        return DevicePreference.defaultFavoriteCommands
    }

    private func savePreference(
        for device: TVDevice,
        remoteType: RemoteType? = nil,
        favoriteCommands: [RemoteCommand]? = nil
    ) {
        let existing = (try? deviceStorageService.loadPreferences()[device.id])
        let preference = DevicePreference(
            id: device.id,
            alias: device.alias ?? existing?.alias,
            isSaved: device.isSaved,
            isFavorite: device.isFavorite,
            defaultRemoteType: remoteType ?? existing?.defaultRemoteType ?? selectedRemoteType,
            favoriteCommands: favoriteCommands ?? existing?.favoriteCommands ?? self.favoriteCommands
        )
        try? deviceStorageService.savePreference(preference)
    }

    private func updateLocal(device: TVDevice) {
        if let index = devices.firstIndex(where: { $0.id == device.id }) {
            devices[index] = device
        } else {
            devices.append(device)
        }
        devices.sort {
            if $0.connectionState.isConnectedLike != $1.connectionState.isConnectedLike {
                return $0.connectionState.isConnectedLike && !$1.connectionState.isConnectedLike
            }
            return $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending
        }
    }

    private func persistRecent(deviceID: UUID) throws {
        let old = try deviceStorageService.recentDeviceIDs().filter { $0 != deviceID }
        try deviceStorageService.setRecentDeviceIDs([deviceID] + old)
    }

    private func syncSelectionState(clearMessages: Bool = false) {
        if clearMessages {
            successMessage = nil
            errorMessage = nil
        }

        guard let selectedDevice else {
            selectedRemoteType = .basic
            favoriteCommands = DevicePreference.defaultFavoriteCommands
            return
        }

        selectedRemoteType = preferredRemoteType(for: selectedDevice)
        favoriteCommands = favoriteCommands(for: selectedDevice)
    }
}
