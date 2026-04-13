import Foundation

enum TVControlProtocolKind: String, Codable, CaseIterable {
    case samsungRemote
    case lgWebOS
    case rokuECP
    case sonyBravia
    case androidTVBridge
    case unsupported

    var requiresPairing: Bool {
        switch self {
        case .samsungRemote, .lgWebOS:
            return true
        case .rokuECP, .sonyBravia, .androidTVBridge, .unsupported:
            return false
        }
    }

    var displayName: String {
        switch self {
        case .samsungRemote: return "Samsung Remote"
        case .lgWebOS: return "LG webOS"
        case .rokuECP: return "Roku ECP"
        case .sonyBravia: return "Sony BRAVIA"
        case .androidTVBridge: return "Android TV"
        case .unsupported: return "Unsupported"
        }
    }
}
