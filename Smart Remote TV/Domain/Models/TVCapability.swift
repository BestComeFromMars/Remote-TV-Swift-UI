import Foundation

enum TVCapability: String, Codable, CaseIterable, Hashable {
    case media
    case volume
    case channel
    case apps
    case power
    case source
    case microphone
}
