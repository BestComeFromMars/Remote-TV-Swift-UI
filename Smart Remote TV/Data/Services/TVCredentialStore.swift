import Foundation

final class TVCredentialStore {
    static let shared = TVCredentialStore()

    private let defaults = UserDefaults.standard
    private let samsungTokenPrefix = "tv.samsung.token."
    private let samsungRoutePrefix = "tv.samsung.route."
    private let lgPrefix = "tv.lg.clientKey."
    private let discoveryIPsKey = "tv.discovery.recentIPs"

    private init() {}

    func samsungToken(for deviceID: UUID) -> String? {
        defaults.string(forKey: samsungTokenPrefix + deviceID.uuidString)
    }

    func saveSamsungToken(_ token: String, for deviceID: UUID) {
        defaults.set(token, forKey: samsungTokenPrefix + deviceID.uuidString)
    }

    func samsungRoute(for deviceID: UUID) -> SamsungTransportRoute? {
        guard let data = defaults.data(forKey: samsungRoutePrefix + deviceID.uuidString) else {
            return nil
        }
        return try? JSONDecoder().decode(SamsungTransportRoute.self, from: data)
    }

    func saveSamsungRoute(_ route: SamsungTransportRoute, for deviceID: UUID) {
        guard let data = try? JSONEncoder().encode(route) else { return }
        defaults.set(data, forKey: samsungRoutePrefix + deviceID.uuidString)
    }

    func lgClientKey(for deviceID: UUID) -> String? {
        defaults.string(forKey: lgPrefix + deviceID.uuidString)
    }

    func saveLGClientKey(_ clientKey: String, for deviceID: UUID) {
        defaults.set(clientKey, forKey: lgPrefix + deviceID.uuidString)
    }

    func cachedDiscoveryIPs() -> [String] {
        (defaults.stringArray(forKey: discoveryIPsKey) ?? []).filter { !$0.isEmpty }
    }

    func rememberDiscoveryIPs(_ ips: [String]) {
        var seen = Set<String>()
        var ordered: [String] = []

        for ip in ips where !ip.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            if seen.insert(ip).inserted {
                ordered.append(ip)
            }
        }

        defaults.set(Array(ordered.prefix(48)), forKey: discoveryIPsKey)
    }

}
