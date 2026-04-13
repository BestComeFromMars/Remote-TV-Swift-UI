import Foundation
import Darwin

struct SSDPResponse: Hashable {
    let address: String
    let st: String
    let usn: String
    let server: String
    let location: String?
    let rawHeaders: [String: String]
}

final class LANDeviceDiscoveryService: DeviceDiscoveryServiceProtocol, @unchecked Sendable {
    private let session: URLSession
    private let credentialStore: TVCredentialStore
    private let multicastHost = "239.255.255.250"
    private let multicastPort: UInt16 = 1900
    private let searchTargets = [
        "ssdp:all",
        "upnp:rootdevice",
        "urn:schemas-upnp-org:device:MediaRenderer:1",
        "urn:dial-multiscreen-org:service:dial:1",
        "urn:samsung.com:device:RemoteControlReceiver:1",
        "urn:samsung.com:device:MainTVServer2:1",
        "urn:roku-com:device:player:1-0",
        "urn:schemas-sony-com:service:ScalarWebAPI:1",
        "urn:schemas-sony-com:device:ScalarWebAPI:1"
    ]
    private let ssdpReceiveWindowMilliseconds = 3200
    private let subnetSweepConcurrency = 18

    init(
        credentialStore: TVCredentialStore = .shared,
        session: URLSession? = nil
    ) {
        self.credentialStore = credentialStore
        self.session = session ?? Self.makeSession()
    }

    func permissionState() -> DiscoveryPermissionState {
        .unknown
    }

    func scanDevices() async throws -> [TVDevice] {
        TVDebugLogger.log("Starting hybrid LAN scan")

        let searchTargets = self.searchTargets
        let multicastHost = self.multicastHost
        let multicastPort = self.multicastPort
        let receiveWindow = self.ssdpReceiveWindowMilliseconds

        let ssdpTask = Task.detached(priority: .utility) {
            Self.performSSDPDiscovery(
                searchTargets: searchTargets,
                multicastHost: multicastHost,
                multicastPort: multicastPort,
                receiveWindowMilliseconds: receiveWindow
            )
        }

        var devicesByID: [UUID: TVDevice] = [:]
        let cachedIPs = credentialStore.cachedDiscoveryIPs()
        if !cachedIPs.isEmpty {
            TVDebugLogger.log("Probing \(cachedIPs.count) cached IP(s) before broader subnet sweep")
            for device in await probeSpecificIPs(cachedIPs, label: "cached") {
                devicesByID[device.id] = merge(existing: devicesByID[device.id], with: device)
            }
        }

        let ssdpResponses = await ssdpTask.value
        TVDebugLogger.log("SSDP returned \(ssdpResponses.count) raw response(s)")

        for response in ssdpResponses {
            if let device = await resolveDevice(from: response) {
                devicesByID[device.id] = merge(existing: devicesByID[device.id], with: device)
                TVDebugLogger.log("Resolved device from SSDP: \(device.displayName) | \(device.brand.displayName) | \(device.networkEndpointText) | protocol=\(device.controlProtocol)")
            } else {
                TVDebugLogger.log("Ignored SSDP response from \(response.address) | st=\(response.st) | server=\(response.server)")
            }
        }

        if devicesByID.values.contains(where: { $0.isConnectable }) == false {
            let excluded = Set(cachedIPs)
            let sweptDevices = await subnetSweep(excluding: excluded)
            for device in sweptDevices {
                devicesByID[device.id] = merge(existing: devicesByID[device.id], with: device)
            }
        }

        let devices = Array(devicesByID.values)
            .sorted(by: Self.sortDevices)

        credentialStore.rememberDiscoveryIPs(devices.map { $0.ipAddress })

        if devices.isEmpty {
            TVDebugLogger.error("No TVs discovered after hybrid LAN scan. Check Local Network permission, same Wi-Fi, and that the TV is awake.")
        } else {
            TVDebugLogger.log("LAN scan complete. Found \(devices.count) TV device(s).")
        }

        return devices
    }

    private func resolveDevice(from response: SSDPResponse) async -> TVDevice? {
        let xml = await descriptor(at: response.location)

        let manufacturer = extractXMLTag("manufacturer", in: xml)?.lowercased() ?? ""
        let manufacturerURL = extractXMLTag("manufacturerURL", in: xml)?.lowercased() ?? ""
        let modelName = extractXMLTag("modelName", in: xml)?.lowercased() ?? ""
        let friendlyName = extractXMLTag("friendlyName", in: xml)?.lowercased() ?? ""
        let modelDescription = extractXMLTag("modelDescription", in: xml)?.lowercased() ?? ""
        let deviceType = extractXMLTag("deviceType", in: xml)?.lowercased() ?? ""

        let signature = [
            response.server.lowercased(),
            response.st.lowercased(),
            response.usn.lowercased(),
            response.location?.lowercased() ?? "",
            manufacturer,
            manufacturerURL,
            modelName,
            friendlyName,
            modelDescription,
            deviceType
        ].joined(separator: "\n")

        if signature.contains("roku") || signature.contains("roku:ecp") {
            return await makeRokuDevice(from: response, fallbackXML: xml)
        }

        if signature.contains("samsung")
            || signature.contains("multiscreenservice")
            || manufacturer.contains("samsung")
            || manufacturerURL.contains("samsung")
            || modelName.contains("samsung")
            || friendlyName.contains("samsung") {
            return await makeSamsungDevice(from: response, fallbackXML: xml)
        }

        if signature.contains("sony")
            || signature.contains("bravia")
            || manufacturer.contains("sony") {
            return await makeSonyDevice(from: response, fallbackXML: xml)
        }

        if signature.contains("lge") || signature.contains("webos") || manufacturer.contains("lg") || manufacturerURL.contains("lge") {
            return await makeLGDevice(from: response, fallbackXML: xml)
        }

        if signature.contains("google") || signature.contains("android") || signature.contains("dial") || manufacturer.contains("tcl") {
            return await makeAndroidTVDevice(from: response, fallbackXML: xml, signature: signature)
        }

        return nil
    }

    private func makeSamsungDevice(from response: SSDPResponse, fallbackXML: String?) async -> TVDevice? {
        let ip = response.address
        if let probed = await probeSamsung(at: ip, port: 8001, scheme: "http", fallbackName: extractXMLTag("friendlyName", in: fallbackXML), fallbackModel: extractXMLTag("modelName", in: fallbackXML)) {
            return probed.withSSDP(response)
        }

        if let probed = await probeSamsung(at: ip, port: 8002, scheme: "https", fallbackName: extractXMLTag("friendlyName", in: fallbackXML), fallbackModel: extractXMLTag("modelName", in: fallbackXML)) {
            return probed.withSSDP(response)
        }

        return fallbackSamsungDevice(from: response, fallbackXML: fallbackXML)
    }

    private func fallbackSamsungDevice(from response: SSDPResponse, fallbackXML: String?) -> TVDevice {
        let ip = response.address
        let name = extractXMLTag("friendlyName", in: fallbackXML) ?? "Samsung Smart TV"
        let model = extractXMLTag("modelName", in: fallbackXML) ?? "Samsung"

        return TVDevice(
            stableKey: "samsung|\(ip)|\(model)",
            name: name,
            brand: .samsung,
            model: model,
            ipAddress: ip,
            port: 8001,
            serviceName: response.st,
            serviceLocation: response.location,
            isOnline: true,
            supportedRemoteTypes: [.basic, .smart, .full],
            connectionState: .found,
            controlProtocol: .samsungRemote
        )
    }

    private func makeLGDevice(from response: SSDPResponse, fallbackXML: String?) async -> TVDevice? {
        let ip = response.address
        if let probed = await probeLG(at: ip, fallbackName: extractXMLTag("friendlyName", in: fallbackXML), fallbackModel: extractXMLTag("modelName", in: fallbackXML)) {
            return probed.withSSDP(response)
        }

        let name = extractXMLTag("friendlyName", in: fallbackXML) ?? "LG webOS TV"
        let model = extractXMLTag("modelName", in: fallbackXML) ?? "LG"

        return TVDevice(
            stableKey: "lg|\(ip)|\(model)",
            name: name,
            brand: .lg,
            model: model,
            ipAddress: ip,
            port: 3000,
            serviceName: response.st,
            serviceLocation: response.location,
            isOnline: true,
            supportedRemoteTypes: [.basic, .smart, .full],
            connectionState: .found,
            controlProtocol: .lgWebOS
        )
    }

    private func makeRokuDevice(from response: SSDPResponse, fallbackXML: String?) async -> TVDevice? {
        let ip = response.address
        if let probed = await probeRoku(at: ip) {
            return probed.withSSDP(response)
        }

        let manufacturer = extractXMLTag("manufacturer", in: fallbackXML)?.lowercased() ?? ""
        let name = extractXMLTag("friendlyName", in: fallbackXML) ?? "Roku TV"
        let model = extractXMLTag("modelName", in: fallbackXML) ?? "Roku"
        let brand: TVBrand = manufacturer.contains("tcl") || name.lowercased().contains("tcl") ? .tcl : .roku

        return TVDevice(
            stableKey: "roku|\(ip)|\(model)",
            name: name,
            brand: brand,
            model: model,
            ipAddress: ip,
            port: 8060,
            serviceName: response.st,
            serviceLocation: response.location,
            isOnline: true,
            supportedRemoteTypes: [.basic, .smart],
            connectionState: .found,
            controlProtocol: .rokuECP
        )
    }

    private func makeSonyDevice(from response: SSDPResponse, fallbackXML: String?) async -> TVDevice? {
        let ip = response.address
        let fallbackName = extractXMLTag("friendlyName", in: fallbackXML)
        let fallbackModel = extractXMLTag("modelName", in: fallbackXML)

        if let probed = await probeSony(at: ip, scheme: "http", fallbackName: fallbackName, fallbackModel: fallbackModel) {
            return probed.withSSDP(response)
        }

        if let probed = await probeSony(at: ip, scheme: "https", fallbackName: fallbackName, fallbackModel: fallbackModel) {
            return probed.withSSDP(response)
        }

        let name = fallbackName ?? "Sony BRAVIA"
        let model = fallbackModel ?? "BRAVIA"
        return TVDevice(
            stableKey: "sony|\(ip)|\(model)",
            name: name,
            brand: .sony,
            model: model,
            ipAddress: ip,
            port: 80,
            serviceName: response.st,
            serviceLocation: response.location,
            isOnline: true,
            supportedRemoteTypes: [.basic, .smart, .full],
            connectionState: .found,
            controlProtocol: .sonyBravia
        )
    }

    private func makeAndroidTVDevice(from response: SSDPResponse, fallbackXML: String?, signature: String) async -> TVDevice? {
        let ip = response.address
        let fallbackName = extractXMLTag("friendlyName", in: fallbackXML)
        let fallbackModel = extractXMLTag("modelName", in: fallbackXML)
        let fallbackBrand = inferredAndroidBrand(from: fallbackXML, signature: signature)

        if let probed = await probeAndroidTV(at: ip, fallbackName: fallbackName, fallbackModel: fallbackModel, fallbackBrand: fallbackBrand) {
            return probed.withSSDP(response)
        }

        let name = fallbackName ?? defaultName(for: fallbackBrand)
        let model = fallbackModel ?? fallbackBrand.displayName
        return TVDevice(
            stableKey: "android|\(ip)|\(model)",
            name: name,
            brand: fallbackBrand,
            model: model,
            ipAddress: ip,
            port: 6467,
            serviceName: response.st,
            serviceLocation: response.location,
            isOnline: true,
            supportedRemoteTypes: [.basic],
            connectionState: .found,
            controlProtocol: .androidTVBridge
        )
    }

    private func descriptor(at location: String?) async -> String? {
        guard let location, let url = URL(string: location) else { return nil }
        var request = URLRequest(url: url)
        request.timeoutInterval = 1.8
        do {
            let (data, _) = try await session.data(for: request)
            return String(data: data, encoding: .utf8)
        } catch {
            return nil
        }
    }

    private func probeSpecificIPs(_ ips: [String], label: String) async -> [TVDevice] {
        let normalized = uniqueIPs(from: ips)
        guard !normalized.isEmpty else { return [] }

        TVDebugLogger.log("Starting \(label) IP probe for \(normalized.count) candidate(s)")
        return await concurrentProbe(of: normalized)
    }

    private func subnetSweep(excluding excludedIPs: Set<String>) async -> [TVDevice] {
        let interfaces = currentPrivateIPv4Interfaces()
        guard !interfaces.isEmpty else {
            TVDebugLogger.error("Unable to determine a private IPv4 interface for subnet sweep")
            return []
        }

        var allCandidates: [String] = []
        for interface in interfaces {
            allCandidates.append(contentsOf: interface.prioritizedHostCandidates(maxHosts: 192))
        }

        let filtered = uniqueIPs(from: allCandidates).filter { excludedIPs.contains($0) == false }
        guard !filtered.isEmpty else { return [] }

        TVDebugLogger.log("Starting subnet sweep over \(filtered.count) candidate IP(s)")
        return await concurrentProbe(of: filtered)
    }

    private func concurrentProbe(of ips: [String]) async -> [TVDevice] {
        guard !ips.isEmpty else { return [] }

        var discovered: [UUID: TVDevice] = [:]
        var iterator = ips.makeIterator()

        await withTaskGroup(of: TVDevice?.self) { group in
            for _ in 0..<min(subnetSweepConcurrency, ips.count) {
                if let ip = iterator.next() {
                    group.addTask { [self] in
                        await probeKnownDevice(at: ip)
                    }
                }
            }

            while let result = await group.next() {
                if let device = result {
                    discovered[device.id] = merge(existing: discovered[device.id], with: device)
                }

                if let ip = iterator.next() {
                    group.addTask { [self] in
                        await probeKnownDevice(at: ip)
                    }
                }
            }
        }

        let devices = Array(discovered.values).sorted(by: Self.sortDevices)
        TVDebugLogger.log("Concurrent IP probe finished with \(devices.count) device(s)")
        return devices
    }

    private func probeKnownDevice(at ip: String) async -> TVDevice? {
        if Self.tcpPortIsOpen(ip: ip, port: 8001, timeoutMilliseconds: 140) {
            if let samsung = await probeSamsung(at: ip, port: 8001, scheme: "http", fallbackName: nil, fallbackModel: nil) {
                TVDebugLogger.log("Unicast probe matched Samsung at \(samsung.networkEndpointText)")
                return samsung
            }
        }

        if Self.tcpPortIsOpen(ip: ip, port: 8060, timeoutMilliseconds: 140) {
            if let roku = await probeRoku(at: ip) {
                TVDebugLogger.log("Unicast probe matched Roku at \(roku.networkEndpointText)")
                return roku
            }
        }

        if Self.tcpPortIsOpen(ip: ip, port: 80, timeoutMilliseconds: 120) {
            if let sony = await probeSony(at: ip, scheme: "http", fallbackName: nil, fallbackModel: nil) {
                TVDebugLogger.log("Unicast probe matched Sony BRAVIA at \(sony.networkEndpointText)")
                return sony
            }
        }

        if Self.tcpPortIsOpen(ip: ip, port: 8008, timeoutMilliseconds: 120) || Self.tcpPortIsOpen(ip: ip, port: 6467, timeoutMilliseconds: 160) {
            if let android = await probeAndroidTV(at: ip, fallbackName: nil, fallbackModel: nil, fallbackBrand: nil) {
                TVDebugLogger.log("Unicast probe matched Android/Google TV at \(android.networkEndpointText)")
                return android
            }
        }

        if Self.tcpPortIsOpen(ip: ip, port: 3000, timeoutMilliseconds: 120) || Self.tcpPortIsOpen(ip: ip, port: 3001, timeoutMilliseconds: 120) {
            if let lg = await probeLG(at: ip, fallbackName: nil, fallbackModel: nil) {
                TVDebugLogger.log("Unicast probe matched LG webOS at \(lg.networkEndpointText)")
                return lg
            }
        }

        if Self.tcpPortIsOpen(ip: ip, port: 8002, timeoutMilliseconds: 180) {
            if let samsung = await probeSamsung(at: ip, port: 8002, scheme: "https", fallbackName: nil, fallbackModel: nil) {
                TVDebugLogger.log("Secure unicast probe matched Samsung at \(samsung.networkEndpointText)")
                return samsung
            }
        }

        if Self.tcpPortIsOpen(ip: ip, port: 443, timeoutMilliseconds: 140) {
            if let sony = await probeSony(at: ip, scheme: "https", fallbackName: nil, fallbackModel: nil) {
                TVDebugLogger.log("Secure unicast probe matched Sony BRAVIA at \(sony.networkEndpointText)")
                return sony
            }
        }

        return nil
    }

    private func probeSamsung(
        at ip: String,
        port: Int,
        scheme: String,
        fallbackName: String?,
        fallbackModel: String?
    ) async -> TVDevice? {
        guard let url = URL(string: "\(scheme)://\(ip):\(port)/api/v2/") else { return nil }

        var request = URLRequest(url: url)
        request.timeoutInterval = port == 8001 ? 1.2 : 1.6

        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                return nil
            }

            let info = try? JSONDecoder().decode(SamsungAPIResponse.self, from: data)
            let name = info?.device?.name ?? info?.name ?? fallbackName ?? "Samsung Smart TV"
            let model = info?.device?.modelName ?? info?.device?.model ?? fallbackModel ?? "Samsung"
            let uniqueID = info?.device?.duid ?? info?.device?.id ?? info?.id ?? "\(ip)|\(model)"

            return TVDevice(
                stableKey: "samsung|\(uniqueID)",
                name: name,
                brand: .samsung,
                model: model,
                ipAddress: ip,
                port: port,
                serviceName: nil,
                serviceLocation: nil,
                isOnline: true,
                supportedRemoteTypes: [.basic, .smart, .full],
                connectionState: .found,
                controlProtocol: .samsungRemote
            )
        } catch {
            return nil
        }
    }

    private func probeRoku(at ip: String) async -> TVDevice? {
        guard let url = URL(string: "http://\(ip):8060/query/device-info") else { return nil }

        var request = URLRequest(url: url)
        request.timeoutInterval = 1.0

        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                return nil
            }

            let xml = String(data: data, encoding: .utf8)
            let name = extractXMLTag("friendly-device-name", in: xml) ?? "Roku TV"
            let model = extractXMLTag("model-number", in: xml) ?? extractXMLTag("model-name", in: xml) ?? "Roku"
            let vendor = extractXMLTag("vendor-name", in: xml)?.lowercased() ?? ""
            let brand: TVBrand = vendor.contains("tcl") || name.lowercased().contains("tcl") ? .tcl : .roku

            return TVDevice(
                stableKey: "roku|\(ip)|\(model)",
                name: name,
                brand: brand,
                model: model,
                ipAddress: ip,
                port: 8060,
                serviceName: nil,
                serviceLocation: nil,
                isOnline: true,
                supportedRemoteTypes: [.basic, .smart],
                connectionState: .found,
                controlProtocol: .rokuECP
            )
        } catch {
            return nil
        }
    }

    private func probeLG(at ip: String, fallbackName: String?, fallbackModel: String?) async -> TVDevice? {
        let port: Int?
        if Self.tcpPortIsOpen(ip: ip, port: 3000, timeoutMilliseconds: 140) {
            port = 3000
        } else if Self.tcpPortIsOpen(ip: ip, port: 3001, timeoutMilliseconds: 140) {
            port = 3001
        } else {
            port = nil
        }

        guard let port else { return nil }
        let name = fallbackName ?? "LG webOS TV"
        let model = fallbackModel ?? "LG"
        return TVDevice(
            stableKey: "lg|\(ip)|\(model)",
            name: name,
            brand: .lg,
            model: model,
            ipAddress: ip,
            port: port,
            serviceName: nil,
            serviceLocation: nil,
            isOnline: true,
            supportedRemoteTypes: [.basic, .smart, .full],
            connectionState: .found,
            controlProtocol: .lgWebOS
        )
    }

    private func probeSony(at ip: String, scheme: String, fallbackName: String?, fallbackModel: String?) async -> TVDevice? {
        guard let url = URL(string: "\(scheme)://\(ip):\(scheme == "https" ? 443 : 80)/sony/system") else { return nil }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 1.8
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: [
            "method": "getPowerStatus",
            "id": 50,
            "params": [],
            "version": "1.0"
        ])

        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                return nil
            }
            guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let result = json["result"] as? [[String: Any]],
                  let first = result.first,
                  first["status"] as? String != nil else {
                return nil
            }

            let name = fallbackName ?? "Sony BRAVIA"
            let model = fallbackModel ?? "BRAVIA"
            return TVDevice(
                stableKey: "sony|\(ip)|\(model)",
                name: name,
                brand: .sony,
                model: model,
                ipAddress: ip,
                port: scheme == "https" ? 443 : 80,
                serviceName: nil,
                serviceLocation: nil,
                isOnline: true,
                supportedRemoteTypes: [.basic, .smart, .full],
                connectionState: .found,
                controlProtocol: .sonyBravia
            )
        } catch {
            return nil
        }
    }

    private func probeAndroidTV(at ip: String, fallbackName: String?, fallbackModel: String?, fallbackBrand: TVBrand?) async -> TVDevice? {
        let descriptorCandidates = [
            "http://\(ip):8008/ssdp/device-desc.xml",
            "http://\(ip):8009/ssdp/device-desc.xml"
        ]

        for value in descriptorCandidates {
            guard let url = URL(string: value) else { continue }
            var request = URLRequest(url: url)
            request.timeoutInterval = 1.2
            do {
                let (data, response) = try await session.data(for: request)
                guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else { continue }
                let xml = String(data: data, encoding: .utf8)
                let manufacturer = extractXMLTag("manufacturer", in: xml)?.lowercased() ?? ""
                let modelName = extractXMLTag("modelName", in: xml) ?? fallbackModel ?? "Android TV"
                let friendlyName = extractXMLTag("friendlyName", in: xml) ?? fallbackName ?? defaultName(for: fallbackBrand ?? inferredAndroidBrand(from: xml, signature: xml ?? ""))
                let brand = fallbackBrand ?? inferredAndroidBrand(from: xml, signature: manufacturer)
                return TVDevice(
                    stableKey: "android|\(ip)|\(modelName)",
                    name: friendlyName,
                    brand: brand,
                    model: modelName,
                    ipAddress: ip,
                    port: 8008,
                    serviceName: nil,
                    serviceLocation: nil,
                    isOnline: true,
                    supportedRemoteTypes: [.basic],
                    connectionState: .found,
                    controlProtocol: .androidTVBridge
                )
            } catch {
                continue
            }
        }

        if Self.tcpPortIsOpen(ip: ip, port: 6467, timeoutMilliseconds: 180) || Self.tcpPortIsOpen(ip: ip, port: 6466, timeoutMilliseconds: 180) {
            let brand = fallbackBrand ?? .androidTV
            let model = fallbackModel ?? brand.displayName
            return TVDevice(
                stableKey: "android|\(ip)|\(model)",
                name: fallbackName ?? defaultName(for: brand),
                brand: brand,
                model: model,
                ipAddress: ip,
                port: Self.tcpPortIsOpen(ip: ip, port: 6467, timeoutMilliseconds: 100) ? 6467 : 6466,
                serviceName: nil,
                serviceLocation: nil,
                isOnline: true,
                supportedRemoteTypes: [.basic],
                connectionState: .found,
                controlProtocol: .androidTVBridge
            )
        }

        return nil
    }

    private func inferredAndroidBrand(from xml: String?, signature: String) -> TVBrand {
        let manufacturer = extractXMLTag("manufacturer", in: xml)?.lowercased() ?? ""
        let joined = [manufacturer, signature.lowercased(), xml?.lowercased() ?? ""].joined(separator: "\n")
        if joined.contains("tcl") { return .tcl }
        if joined.contains("google") { return .googleTV }
        if joined.contains("sony") || joined.contains("bravia") { return .sony }
        return .androidTV
    }

    private func defaultName(for brand: TVBrand) -> String {
        switch brand {
        case .tcl: return "TCL Android TV"
        case .googleTV: return "Google TV"
        case .sony: return "Sony TV"
        case .androidTV: return "Android TV"
        default: return "Android TV"
        }
    }

    private func merge(existing: TVDevice?, with newDevice: TVDevice) -> TVDevice {
        guard var existing else { return newDevice }

        if existing.name.isEmpty { existing.name = newDevice.name }
        if existing.model.isEmpty { existing.model = newDevice.model }
        if existing.port == nil { existing.port = newDevice.port }
        if existing.serviceLocation == nil { existing.serviceLocation = newDevice.serviceLocation }
        if existing.serviceName == nil { existing.serviceName = newDevice.serviceName }
        existing.isOnline = existing.isOnline || newDevice.isOnline

        if existing.brand == .unknown && newDevice.brand != .unknown {
            existing.brand = newDevice.brand
        }

        if existing.controlProtocol == .unsupported, newDevice.controlProtocol != .unsupported {
            existing.controlProtocol = newDevice.controlProtocol
            existing.connectionState = newDevice.connectionState
            existing.supportedRemoteTypes = newDevice.supportedRemoteTypes
            existing.brand = newDevice.brand
        }

        return existing
    }

    private func uniqueIPs(from values: [String]) -> [String] {
        var seen = Set<String>()
        var result: [String] = []
        result.reserveCapacity(values.count)

        for value in values {
            let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }
            if seen.insert(trimmed).inserted {
                result.append(trimmed)
            }
        }

        return result
    }

    private func currentPrivateIPv4Interfaces() -> [IPv4Interface] {
        var interfaces: [IPv4Interface] = []
        var addressPointer: UnsafeMutablePointer<ifaddrs>?

        guard getifaddrs(&addressPointer) == 0, let first = addressPointer else {
            return []
        }
        defer { freeifaddrs(first) }

        var cursor: UnsafeMutablePointer<ifaddrs>? = first
        while let current = cursor {
            let interface = current.pointee
            defer { cursor = interface.ifa_next }

            guard let address = interface.ifa_addr,
                  address.pointee.sa_family == UInt8(AF_INET),
                  let netmask = interface.ifa_netmask else {
                continue
            }

            let flags = Int32(interface.ifa_flags)
            guard (flags & IFF_UP) != 0,
                  (flags & IFF_RUNNING) != 0,
                  (flags & IFF_LOOPBACK) == 0 else {
                continue
            }

            let hostOrderAddress: UInt32 = withUnsafePointer(to: address.pointee) {
                $0.withMemoryRebound(to: sockaddr_in.self, capacity: 1) { pointer in
                    UInt32(bigEndian: pointer.pointee.sin_addr.s_addr)
                }
            }

            let hostOrderMask: UInt32 = withUnsafePointer(to: netmask.pointee) {
                $0.withMemoryRebound(to: sockaddr_in.self, capacity: 1) { pointer in
                    UInt32(bigEndian: pointer.pointee.sin_addr.s_addr)
                }
            }

            guard Self.isPrivateIPv4(hostOrderAddress) else { continue }
            interfaces.append(IPv4Interface(addressHostOrder: hostOrderAddress, netmaskHostOrder: hostOrderMask))
        }

        return interfaces
    }

    private static func sortDevices(lhs: TVDevice, rhs: TVDevice) -> Bool {
        if lhs.isConnectable != rhs.isConnectable {
            return lhs.isConnectable && !rhs.isConnectable
        }
        return lhs.displayName.localizedCaseInsensitiveCompare(rhs.displayName) == .orderedAscending
    }

    private static func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.waitsForConnectivity = false
        configuration.timeoutIntervalForRequest = 1.8
        configuration.timeoutIntervalForResource = 2.5
        return URLSession(
            configuration: configuration,
            delegate: LocalNetworkURLSessionDelegate(),
            delegateQueue: nil
        )
    }

    private static func performSSDPDiscovery(
        searchTargets: [String],
        multicastHost: String,
        multicastPort: UInt16,
        receiveWindowMilliseconds: Int
    ) -> [SSDPResponse] {
        let socketFD = socket(AF_INET, Self.udpSocketType(), IPPROTO_UDP)
        guard socketFD >= 0 else {
            TVDebugLogger.error("Unable to create UDP socket for SSDP")
            return []
        }
        defer { close(socketFD) }

        var reuse: Int32 = 1
        setsockopt(socketFD, SOL_SOCKET, SO_REUSEADDR, &reuse, socklen_t(MemoryLayout<Int32>.size))

        var receiveTimeout = timeval(
            tv_sec: receiveWindowMilliseconds / 1000,
            tv_usec: __darwin_suseconds_t((receiveWindowMilliseconds % 1000) * 1000)
        )
        setsockopt(socketFD, SOL_SOCKET, SO_RCVTIMEO, &receiveTimeout, socklen_t(MemoryLayout<timeval>.size))

        var destination = sockaddr_in()
        destination.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        destination.sin_family = sa_family_t(AF_INET)
        destination.sin_port = htons(multicastPort)
        _ = multicastHost.withCString { pointer in
            inet_pton(AF_INET, pointer, &destination.sin_addr)
        }

        for target in searchTargets {
            let request = "M-SEARCH * HTTP/1.1\r\nHOST: \(multicastHost):\(multicastPort)\r\nMAN: \"ssdp:discover\"\r\nMX: 2\r\nST: \(target)\r\nUSER-AGENT: iOS/18 UPnP/1.1 SmartRemoteTV/2.0\r\n\r\n"
            let requestBytes = Array(request.utf8)

            let sendResult = requestBytes.withUnsafeBytes { bytes -> ssize_t in
                guard let baseAddress = bytes.baseAddress else { return -1 }
                return withUnsafePointer(to: &destination) { pointer in
                    pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) { sockaddrPointer in
                        sendto(socketFD, baseAddress, bytes.count, 0, sockaddrPointer, socklen_t(MemoryLayout<sockaddr_in>.size))
                    }
                }
            }

            if sendResult < 0 {
                TVDebugLogger.error("Failed to send SSDP M-SEARCH for target \(target)")
            }
        }

        var responses: [SSDPResponse] = []
        var uniqueKeys = Set<String>()

        while true {
            var buffer = [UInt8](repeating: 0, count: 8192)
            var sourceAddress = sockaddr_in()
            var sourceLength = socklen_t(MemoryLayout<sockaddr_in>.size)

            let receivedLength = withUnsafeMutablePointer(to: &sourceAddress) { pointer in
                pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) { sockaddrPointer in
                    recvfrom(socketFD, &buffer, buffer.count, 0, sockaddrPointer, &sourceLength)
                }
            }

            if receivedLength <= 0 { break }

            let packetData = Data(buffer.prefix(Int(receivedLength)))
            let packetText = String(data: packetData, encoding: .utf8)
                ?? String(data: packetData, encoding: .ascii)
                ?? ""
            guard packetText.isEmpty == false else {
                continue
            }

            let response = Self.parseSSDP(packet: packetText, source: sourceAddress)
            let uniqueKey = [response.address, response.st.lowercased(), response.usn.lowercased(), response.location?.lowercased() ?? ""].joined(separator: "|")
            if uniqueKeys.insert(uniqueKey).inserted {
                responses.append(response)
            }
        }

        return responses
    }

    private static func parseSSDP(packet: String, source: sockaddr_in) -> SSDPResponse {
        var headers: [String: String] = [:]
        let lines = packet.components(separatedBy: .newlines)

        for line in lines.dropFirst() {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, let separator = trimmed.firstIndex(of: ":") else { continue }
            let key = trimmed[..<separator].trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let value = trimmed[trimmed.index(after: separator)...].trimmingCharacters(in: .whitespacesAndNewlines)
            headers[key] = value
        }

        var addressBuffer = [CChar](repeating: 0, count: Int(INET_ADDRSTRLEN))
        var sourceCopy = source.sin_addr
        let address = inet_ntop(AF_INET, &sourceCopy, &addressBuffer, socklen_t(INET_ADDRSTRLEN)).map { String(cString: $0) } ?? "0.0.0.0"

        return SSDPResponse(
            address: address,
            st: headers["st"] ?? headers["nt"] ?? "",
            usn: headers["usn"] ?? "",
            server: headers["server"] ?? "",
            location: headers["location"],
            rawHeaders: headers
        )
    }

    private static func isPrivateIPv4(_ addressHostOrder: UInt32) -> Bool {
        let firstOctet = UInt8((addressHostOrder >> 24) & 0xFF)
        let secondOctet = UInt8((addressHostOrder >> 16) & 0xFF)

        if firstOctet == 10 { return true }
        if firstOctet == 172, (16...31).contains(secondOctet) { return true }
        if firstOctet == 192, secondOctet == 168 { return true }
        return false
    }

    private static func tcpPortIsOpen(ip: String, port: Int, timeoutMilliseconds: Int) -> Bool {
        let socketFD = socket(AF_INET, Self.tcpSocketType(), 0)
        guard socketFD >= 0 else { return false }
        defer { close(socketFD) }

        let originalFlags = fcntl(socketFD, F_GETFL, 0)
        _ = fcntl(socketFD, F_SETFL, originalFlags | O_NONBLOCK)

        var address = sockaddr_in()
        address.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        address.sin_family = sa_family_t(AF_INET)
        address.sin_port = htons(UInt16(port))

        let conversionResult = ip.withCString { pointer in
            inet_pton(AF_INET, pointer, &address.sin_addr)
        }
        guard conversionResult == 1 else { return false }

        let connectResult = withUnsafePointer(to: &address) { pointer in
            pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) { sockaddrPointer in
                connect(socketFD, sockaddrPointer, socklen_t(MemoryLayout<sockaddr_in>.size))
            }
        }

        if connectResult == 0 { return true }
        if errno != EINPROGRESS { return false }

        var descriptor = pollfd(fd: socketFD, events: Int16(POLLOUT), revents: 0)
        let pollResult = withUnsafeMutablePointer(to: &descriptor) { pointer in
            poll(pointer, 1, Int32(timeoutMilliseconds))
        }
        guard pollResult > 0 else { return false }

        var socketError: Int32 = 0
        var optionLength = socklen_t(MemoryLayout<Int32>.size)
        getsockopt(socketFD, SOL_SOCKET, SO_ERROR, &socketError, &optionLength)
        return socketError == 0
    }

    private static func udpSocketType() -> Int32 {
        #if os(Linux)
        return Int32(SOCK_DGRAM.rawValue)
        #else
        return Int32(SOCK_DGRAM)
        #endif
    }

    private static func tcpSocketType() -> Int32 {
        #if os(Linux)
        return Int32(SOCK_STREAM.rawValue)
        #else
        return Int32(SOCK_STREAM)
        #endif
    }
}

private struct IPv4Interface {
    let addressHostOrder: UInt32
    let netmaskHostOrder: UInt32

    func prioritizedHostCandidates(maxHosts: Int) -> [String] {
        let network = addressHostOrder & netmaskHostOrder
        let broadcast = network | (~netmaskHostOrder)
        var firstHost = network &+ 1
        var lastHost = broadcast &- 1

        if firstHost > lastHost {
            let mask24: UInt32 = 0xFFFFFF00
            let fallbackNetwork = addressHostOrder & mask24
            firstHost = fallbackNetwork &+ 1
            lastHost = fallbackNetwork &+ 254
        }

        let hostCount = Int(lastHost &- firstHost &+ 1)
        if hostCount > maxHosts {
            let mask24: UInt32 = 0xFFFFFF00
            let fallbackNetwork = addressHostOrder & mask24
            firstHost = fallbackNetwork &+ 1
            lastHost = fallbackNetwork &+ UInt32(maxHosts)
        }

        return prioritizedRange(firstHost...lastHost, around: addressHostOrder)
            .filter { $0 != addressHostOrder }
            .map(Self.ipv4String)
    }

    private func prioritizedRange(_ range: ClosedRange<UInt32>, around center: UInt32) -> [UInt32] {
        var result: [UInt32] = []
        let lowerDistance = center >= range.lowerBound ? Int(center - range.lowerBound) : 0
        let upperDistance = center <= range.upperBound ? Int(range.upperBound - center) : Int(range.upperBound - range.lowerBound)
        let maxDistance = max(lowerDistance, upperDistance)

        result.reserveCapacity(Int(range.upperBound - range.lowerBound + 1))

        for offset in 0...maxDistance {
            if offset == 0 {
                if range.contains(center) { result.append(center) }
                continue
            }

            let lower = center &- UInt32(offset)
            if range.contains(lower) { result.append(lower) }

            let upper = center &+ UInt32(offset)
            if range.contains(upper) { result.append(upper) }
        }

        if result.isEmpty {
            return Array(range)
        }

        return result
    }

    private static func ipv4String(_ hostOrderAddress: UInt32) -> String {
        let octet1 = (hostOrderAddress >> 24) & 0xFF
        let octet2 = (hostOrderAddress >> 16) & 0xFF
        let octet3 = (hostOrderAddress >> 8) & 0xFF
        let octet4 = hostOrderAddress & 0xFF
        return "\(octet1).\(octet2).\(octet3).\(octet4)"
    }
}

private extension TVDevice {
    func withSSDP(_ response: SSDPResponse) -> TVDevice {
        var copy = self
        if copy.serviceName == nil || copy.serviceName?.isEmpty == true {
            copy.serviceName = response.st
        }
        if copy.serviceLocation == nil || copy.serviceLocation?.isEmpty == true {
            copy.serviceLocation = response.location
        }
        return copy
    }
}

private func htons(_ value: UInt16) -> in_port_t {
    value.bigEndian
}

struct SamsungAPIResponse: Decodable {
    let id: String?
    let name: String?
    let device: SamsungDeviceInfo?

    struct SamsungDeviceInfo: Decodable {
        let id: String?
        let duid: String?
        let name: String?
        let model: String?
        let modelName: String?
    }
}

private func extractXMLTag(_ tag: String, in xml: String?) -> String? {
    guard let xml else { return nil }

    let pattern = "<\(tag)>(.*?)</\(tag)>"
    guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
        return nil
    }

    let range = NSRange(xml.startIndex..<xml.endIndex, in: xml)
    guard let match = regex.firstMatch(in: xml, options: [], range: range),
          let valueRange = Range(match.range(at: 1), in: xml) else {
        return nil
    }

    return String(xml[valueRange]).trimmingCharacters(in: .whitespacesAndNewlines)
}
