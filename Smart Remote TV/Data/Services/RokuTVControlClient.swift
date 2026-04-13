import Foundation

final class RokuTVControlClient: TVControlClient {
    var device: TVDevice
    private let session: URLSession

    init(device: TVDevice, session: URLSession = .shared) {
        self.device = device
        self.session = session
    }

    func connect() async throws {
        guard let url = URL(string: "http://\(device.ipAddress):8060/query/device-info") else {
            throw TVControlError.invalidResponse
        }

        var request = URLRequest(url: url)
        request.timeoutInterval = 3
        let (_, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, 200..<300 ~= http.statusCode else {
            throw TVControlError.networkFailure("Không thể xác thực Roku TV trên cổng 8060")
        }
    }

    func disconnect() async {
        // Roku ECP không cần giữ socket mở.
    }

    func send(_ command: RemoteCommand) async throws {
        guard let key = map(command) else {
            throw TVControlError.commandNotSupported
        }
        guard let url = URL(string: "http://\(device.ipAddress):8060/keypress/\(key)") else {
            throw TVControlError.invalidResponse
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = Data()
        request.timeoutInterval = 3
        let (_, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, 200..<300 ~= http.statusCode else {
            throw TVControlError.networkFailure("Gửi lệnh Roku thất bại")
        }
    }

    func sendText(_ text: String) async throws {
        let sanitized = text.trimmingCharacters(in: .newlines)
        guard !sanitized.isEmpty else { return }

        for character in sanitized {
            let encoded = String(character).addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? ""
            guard let url = URL(string: "http://\(device.ipAddress):8060/keypress/Lit_\(encoded)") else {
                throw TVControlError.invalidResponse
            }
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.httpBody = Data()
            request.timeoutInterval = 3
            let (_, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse, 200..<300 ~= http.statusCode else {
                throw TVControlError.networkFailure("Gửi văn bản tới Roku thất bại")
            }
        }
    }

    private func map(_ command: RemoteCommand) -> String? {
        switch command {
        case .power: return "PowerOff"
        case .volumeUp: return "VolumeUp"
        case .volumeDown: return "VolumeDown"
        case .channelUp: return "ChannelUp"
        case .channelDown: return "ChannelDown"
        case .mute: return "VolumeMute"
        case .home: return "Home"
        case .back: return "Back"
        case .menu: return "Info"
        case .source: return "InputHDMI1"
        case .up: return "Up"
        case .down: return "Down"
        case .left: return "Left"
        case .right: return "Right"
        case .ok: return "Select"
        case .subtitle: return nil
        case .info: return "Info"
        case .guide: return nil
        case .exit: return "Back"
        case .play: return "Play"
        case .pause: return "Play"
        case .stop: return nil
        case .next: return "Fwd"
        case .previous: return "Rev"
        case .rewind: return "Rev"
        case .fastForward: return "Fwd"
        case .netflix: return nil
        case .youtube: return nil
        case .primeVideo: return nil
        case .browser: return nil
        case .settings: return "Info"
        case .voice: return "Search"
        case .number0: return "Lit_0"
        case .number1: return "Lit_1"
        case .number2: return "Lit_2"
        case .number3: return "Lit_3"
        case .number4: return "Lit_4"
        case .number5: return "Lit_5"
        case .number6: return "Lit_6"
        case .number7: return "Lit_7"
        case .number8: return "Lit_8"
        case .number9: return "Lit_9"
        }
    }
}
