import Foundation

protocol DeviceConnectionServiceProtocol {
    func connect(to device: TVDevice) async throws -> TVDevice
    func disconnect(from device: TVDevice) async throws -> TVDevice
    func connectedDevices() -> [TVDevice]
    func isConnected(_ device: TVDevice) -> Bool
}
