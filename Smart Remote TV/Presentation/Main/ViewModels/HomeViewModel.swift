import Foundation
internal import Combine

@MainActor
final class HomeViewModel: ObservableObject {
    @Published private(set) var username: String = "Guest"
    @Published private(set) var devices: [TVDevice] = []
    @Published var searchText = ""
    @Published var selectedFilter: DeviceListFilter = .all
    @Published var isGridMode = false
    @Published var isScanning = false
    @Published var errorMessage: String?
    @Published var emptyMessage: String?

    private let authService: AuthServiceProtocol
    private let discoveryService: DeviceDiscoveryServiceProtocol
    private let deviceStorageService: DeviceStorageServiceProtocol
    private var hasPerformedInitialLoad = false

    init(
        authService: AuthServiceProtocol,
        discoveryService: DeviceDiscoveryServiceProtocol,
        deviceStorageService: DeviceStorageServiceProtocol
    ) {
        self.authService = authService
        self.discoveryService = discoveryService
        self.deviceStorageService = deviceStorageService
        username = authService.currentSession()?.username ?? "Guest"
    }

    func onAppear() {
        guard hasPerformedInitialLoad == false else { return }
        hasPerformedInitialLoad = true
        Task { await scanDevices() }
    }

    func scanDevices() async {
        if isScanning { return }
        isScanning = true
        errorMessage = nil
        emptyMessage = nil
        defer { isScanning = false }

        do {
            let scanned = try await discoveryService.scanDevices()
            let merged = try mergePreferences(into: scanned)
            devices = try applyRecentsOrder(to: merged)
            if devices.isEmpty {
                emptyMessage = "Không tìm thấy TV nào trong mạng LAN"
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    var filteredDevices: [TVDevice] {
        var result = devices

        switch selectedFilter {
        case .saved:
            result = result.filter { $0.isSaved }
        case .nearby, .sameNetwork:
            result = result.filter { $0.isOnline }
        case .connectedRecently, .recent:
            result = result.sorted { ($0.lastConnectedAt ?? .distantPast) > ($1.lastConnectedAt ?? .distantPast) }
        case .brand, .all:
            break
        }

        if !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let keyword = searchText.lowercased()
            result = result.filter {
                $0.displayName.lowercased().contains(keyword)
                || $0.brand.displayName.lowercased().contains(keyword)
                || $0.model.lowercased().contains(keyword)
            }
        }

        return result
    }

    var supportedCount: Int {
        devices.filter { $0.isConnectable }.count
    }

    var unsupportedCount: Int {
        devices.count - supportedCount
    }

    private func mergePreferences(into devices: [TVDevice]) throws -> [TVDevice] {
        let preferences = try deviceStorageService.loadPreferences()

        return devices.map { device in
            guard let preference = preferences[device.id] else { return device }
            var updated = device
            updated.alias = preference.alias
            updated.isSaved = preference.isSaved
            updated.isFavorite = preference.isFavorite
            return updated
        }
    }

    private func applyRecentsOrder(to devices: [TVDevice]) throws -> [TVDevice] {
        let recents = try deviceStorageService.recentDeviceIDs()
        let order = Dictionary(uniqueKeysWithValues: recents.enumerated().map { ($1, $0) })

        return devices.sorted { lhs, rhs in
            let l = order[lhs.id] ?? Int.max
            let r = order[rhs.id] ?? Int.max
            if l != r { return l < r }
            if lhs.isConnectable != rhs.isConnectable { return lhs.isConnectable && !rhs.isConnectable }
            return lhs.displayName.localizedCaseInsensitiveCompare(rhs.displayName) == .orderedAscending
        }
    }
}
