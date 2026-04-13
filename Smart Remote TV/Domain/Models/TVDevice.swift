import Foundation

struct TVDevice: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var brand: TVBrand
    var model: String
    var ipAddress: String
    var port: Int?
    var serviceName: String?
    var serviceLocation: String?
    var isOnline: Bool
    var lastConnectedAt: Date?
    var supportedRemoteTypes: [RemoteType]
    var connectionState: ConnectionState
    var isSaved: Bool
    var isFavorite: Bool
    var alias: String?
    var controlProtocol: TVControlProtocolKind

    init(
        id: UUID,
        name: String,
        brand: TVBrand,
        model: String,
        ipAddress: String,
        port: Int? = nil,
        serviceName: String? = nil,
        serviceLocation: String? = nil,
        isOnline: Bool,
        lastConnectedAt: Date? = nil,
        supportedRemoteTypes: [RemoteType],
        connectionState: ConnectionState = .disconnected,
        isSaved: Bool = false,
        isFavorite: Bool = false,
        alias: String? = nil,
        controlProtocol: TVControlProtocolKind = .unsupported
    ) {
        self.id = id
        self.name = name
        self.brand = brand
        self.model = model
        self.ipAddress = ipAddress
        self.port = port
        self.serviceName = serviceName
        self.serviceLocation = serviceLocation
        self.isOnline = isOnline
        self.lastConnectedAt = lastConnectedAt
        self.supportedRemoteTypes = supportedRemoteTypes
        self.connectionState = connectionState
        self.isSaved = isSaved
        self.isFavorite = isFavorite
        self.alias = alias
        self.controlProtocol = controlProtocol
    }

    init(
        stableKey: String,
        name: String,
        brand: TVBrand,
        model: String,
        ipAddress: String,
        port: Int? = nil,
        serviceName: String? = nil,
        serviceLocation: String? = nil,
        isOnline: Bool,
        lastConnectedAt: Date? = nil,
        supportedRemoteTypes: [RemoteType],
        connectionState: ConnectionState = .disconnected,
        isSaved: Bool = false,
        isFavorite: Bool = false,
        alias: String? = nil,
        controlProtocol: TVControlProtocolKind = .unsupported
    ) {
        self.init(
            id: .stable(for: stableKey),
            name: name,
            brand: brand,
            model: model,
            ipAddress: ipAddress,
            port: port,
            serviceName: serviceName,
            serviceLocation: serviceLocation,
            isOnline: isOnline,
            lastConnectedAt: lastConnectedAt,
            supportedRemoteTypes: supportedRemoteTypes,
            connectionState: connectionState,
            isSaved: isSaved,
            isFavorite: isFavorite,
            alias: alias,
            controlProtocol: controlProtocol
        )
    }

    var displayName: String {
        alias?.isEmpty == false ? alias! : name
    }

    var brandModelText: String {
        if model.isEmpty {
            return brand.displayName
        }
        return "\(brand.displayName) • \(model)"
    }

    var networkEndpointText: String {
        if let port {
            return "\(ipAddress):\(port)"
        }
        return ipAddress
    }

    var connectionHint: String {
        switch controlProtocol {
        case .samsungRemote:
            return "Cần xác nhận trên TV Samsung khi ghép nối lần đầu"
        case .lgWebOS:
            return "Bật LG Connect Apps / Mobile TV On để ghép nối"
        case .rokuECP:
            return "Điều khiển trực tiếp qua LAN, không cần ghép nối"
        case .sonyBravia:
            return "Bật BRAVIA IP Control / Remote Start nếu TV yêu cầu"
        case .androidTVBridge:
            return "Android TV cần hiện mã ghép nối nếu hỗ trợ remote service"
        case .unsupported:
            return "Đã tìm thấy TV trong LAN nhưng chưa có driver điều khiển"
        }
    }

    var isConnectable: Bool {
        isOnline && controlProtocol != .unsupported && connectionState != .unsupported
    }
}
