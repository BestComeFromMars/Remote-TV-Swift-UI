import Foundation

enum ConnectionState: String, Codable, Equatable {
    case searching
    case found
    case connecting
    case paired
    case connected
    case disconnected
    case failed
    case unsupported

    var isConnectedLike: Bool {
        self == .connected || self == .paired
    }
}
