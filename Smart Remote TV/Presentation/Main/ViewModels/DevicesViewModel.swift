import Foundation
internal import Combine

@MainActor
final class DevicesViewModel: ObservableObject {
    @Published private(set) var devices: [TVDevice] = []
    @Published var searchText = ""
    @Published var selectedFilter: DeviceListFilter = .all
    @Published var isGridMode = false
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let discoveryService: DeviceDiscoveryServiceProtocol
    private let deviceStorageService: DeviceStorageServiceProtocol
    private var hasPerformedInitialLoad = false

    init(
        discoveryService: DeviceDiscoveryServiceProtocol,
        deviceStorageService: DeviceStorageServiceProtocol
    ) {
        self.discoveryService = discoveryService
        self.deviceStorageService = deviceStorageService
    }

    func load() {
        guard hasPerformedInitialLoad == false else { return }
        hasPerformedInitialLoad = true
        Task { await refresh() }
    }

    func refresh() async {
        if isLoading { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let scanned = try await discoveryService.scanDevices()
            let prefs = try deviceStorageService.loadPreferences()

            devices = scanned.map { device in
                guard let pref = prefs[device.id] else { return device }
                var updated = device
                updated.alias = pref.alias
                updated.isSaved = pref.isSaved
                updated.isFavorite = pref.isFavorite
                return updated
            }
            .sorted {
                if $0.isConnectable != $1.isConnectable {
                    return $0.isConnectable && !$1.isConnectable
                }
                return $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending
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

        if !searchText.isEmpty {
            result = result.filter {
                $0.displayName.localizedCaseInsensitiveContains(searchText)
                || $0.brand.displayName.localizedCaseInsensitiveContains(searchText)
                || $0.model.localizedCaseInsensitiveContains(searchText)
            }
        }

        return result
    }
}
