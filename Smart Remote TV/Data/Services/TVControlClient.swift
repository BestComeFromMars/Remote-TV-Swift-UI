import Foundation
import Darwin

enum TVControlError: LocalizedError {
    case unsupportedDevice
    case notConnected
    case pairingRejected
    case invalidResponse
    case commandNotSupported
    case networkFailure(String)

    var errorDescription: String? {
        switch self {
        case .unsupportedDevice:
            return "TV này chưa có giao thức điều khiển trực tiếp trong ứng dụng."
        case .notConnected:
            return "TV chưa được kết nối. Hãy nhấn Connect trước."
        case .pairingRejected:
            return "TV chưa chấp nhận ghép nối. Hãy xác nhận trên màn hình TV."
        case .invalidResponse:
            return "TV phản hồi không hợp lệ."
        case .commandNotSupported:
            return "Lệnh này chưa được hỗ trợ cho TV đã chọn."
        case .networkFailure(let message):
            return message
        }
    }
}

protocol TVControlClient: AnyObject {
    var device: TVDevice { get set }
    func connect() async throws
    func disconnect() async
    func send(_ command: RemoteCommand) async throws
    func sendText(_ text: String) async throws
}

extension TVControlClient {
    func sendText(_ text: String) async throws {
        _ = text
        throw TVControlError.commandNotSupported
    }
}

final class SonyBraviaTVControlClient: TVControlClient, @unchecked Sendable {
    var device: TVDevice

    private let session: URLSession
    private var isConnected = false
    private var preferredScheme: String = "http"
    private var cachedIRCCCodes: [String: String] = SonyBraviaTVControlClient.defaultIRCCCodes

    init(device: TVDevice, session: URLSession? = nil) {
        self.device = device
        self.session = session ?? Self.makeSession()
    }

    func connect() async throws {
        if isConnected { return }

        var lastError: Error = TVControlError.invalidResponse
        for scheme in candidateSchemes() {
            do {
                if let remoteCodes = try await fetchRemoteControllerInfo(using: scheme) {
                    cachedIRCCCodes.merge(remoteCodes) { current, _ in current }
                }

                _ = try await fetchPowerStatus(using: scheme)
                preferredScheme = scheme
                device.port = scheme == "https" ? 443 : 80
                isConnected = true
                TVDebugLogger.log("Sony BRAVIA connected via \(scheme)://\(device.networkEndpointText)")
                return
            } catch {
                lastError = error
                TVDebugLogger.error("Sony BRAVIA connect probe failed on \(scheme)://\(device.ipAddress)", error: error)
            }
        }

        throw lastError
    }

    func disconnect() async {
        isConnected = false
    }

    func send(_ command: RemoteCommand) async throws {
        if !isConnected {
            try await connect()
        }

        switch command {
        case .volumeUp:
            do {
                try await setAudioVolume(delta: "+1")
            } catch {
                try await sendIRCC(named: "VolumeUp")
            }
        case .volumeDown:
            do {
                try await setAudioVolume(delta: "-1")
            } catch {
                try await sendIRCC(named: "VolumeDown")
            }
        case .mute:
            do {
                try await setAudioMute(true)
            } catch {
                try await sendIRCC(named: "Mute")
            }
        case .power:
            do {
                try await setPowerStatus(false)
            } catch {
                try await sendIRCC(named: "Power")
            }
        case .channelUp:
            try await sendIRCC(named: "ChannelUp")
        case .channelDown:
            try await sendIRCC(named: "ChannelDown")
        case .home:
            try await sendIRCC(named: "Home")
        case .back:
            try await sendIRCC(named: "Back")
        case .menu:
            try await sendIRCC(named: "Options")
        case .source:
            try await sendIRCC(named: "Input")
        case .up:
            try await sendIRCC(named: "Up")
        case .down:
            try await sendIRCC(named: "Down")
        case .left:
            try await sendIRCC(named: "Left")
        case .right:
            try await sendIRCC(named: "Right")
        case .ok:
            try await sendIRCC(named: "Confirm")
        case .subtitle:
            try await sendIRCC(named: "CC")
        case .info:
            try await sendIRCC(named: "Display")
        case .guide:
            try await sendIRCC(named: "Guide")
        case .exit:
            try await sendIRCC(named: "Exit")
        case .play:
            try await sendIRCC(named: "Play")
        case .pause:
            try await sendIRCC(named: "Pause")
        case .stop:
            try await sendIRCC(named: "Stop")
        case .next:
            try await sendIRCC(named: "Next")
        case .previous:
            try await sendIRCC(named: "Prev")
        case .rewind:
            try await sendIRCC(named: "Rewind")
        case .fastForward:
            try await sendIRCC(named: "Forward")
        case .settings:
            try await sendIRCC(named: "Options")
        case .netflix, .youtube, .primeVideo, .browser, .voice:
            throw TVControlError.commandNotSupported
        case .number0:
            try await sendIRCC(named: "Num0")
        case .number1:
            try await sendIRCC(named: "Num1")
        case .number2:
            try await sendIRCC(named: "Num2")
        case .number3:
            try await sendIRCC(named: "Num3")
        case .number4:
            try await sendIRCC(named: "Num4")
        case .number5:
            try await sendIRCC(named: "Num5")
        case .number6:
            try await sendIRCC(named: "Num6")
        case .number7:
            try await sendIRCC(named: "Num7")
        case .number8:
            try await sendIRCC(named: "Num8")
        case .number9:
            try await sendIRCC(named: "Num9")
        }
    }

    private func candidateSchemes() -> [String] {
        if device.port == 443 {
            return ["https", "http"]
        }
        return ["http", "https"]
    }

    private func fetchRemoteControllerInfo(using scheme: String) async throws -> [String: String]? {
        let json = try await postJSONRPC(
            scheme: scheme,
            service: "system",
            body: [
                "method": "getRemoteControllerInfo",
                "id": 54,
                "params": [],
                "version": "1.0"
            ]
        )

        guard let result = json["result"] as? [Any], result.count >= 2 else {
            return nil
        }
        guard let commands = result[1] as? [[String: Any]] else {
            return nil
        }

        var mapped: [String: String] = [:]
        for item in commands {
            guard let name = item["name"] as? String,
                  let value = item["value"] as? String,
                  !name.isEmpty,
                  !value.isEmpty else { continue }
            mapped[name] = value
        }
        return mapped.isEmpty ? nil : mapped
    }

    private func fetchPowerStatus(using scheme: String) async throws -> String {
        let json = try await postJSONRPC(
            scheme: scheme,
            service: "system",
            body: [
                "method": "getPowerStatus",
                "id": 50,
                "params": [],
                "version": "1.0"
            ]
        )

        guard let result = json["result"] as? [[String: Any]],
              let first = result.first,
              let status = first["status"] as? String else {
            throw TVControlError.invalidResponse
        }
        return status
    }

    private func setAudioVolume(delta: String) async throws {
        _ = try await postJSONRPC(
            scheme: preferredScheme,
            service: "audio",
            body: [
                "method": "setAudioVolume",
                "id": 601,
                "params": [[
                    "volume": delta,
                    "target": "speaker",
                    "ui": "on"
                ]],
                "version": "1.2"
            ]
        )
    }

    private func setAudioMute(_ muted: Bool) async throws {
        _ = try await postJSONRPC(
            scheme: preferredScheme,
            service: "audio",
            body: [
                "method": "setAudioMute",
                "id": 602,
                "params": [[
                    "status": muted,
                    "target": "speaker"
                ]],
                "version": "1.0"
            ]
        )
    }

    private func setPowerStatus(_ poweredOn: Bool) async throws {
        _ = try await postJSONRPC(
            scheme: preferredScheme,
            service: "system",
            body: [
                "method": "setPowerStatus",
                "id": 55,
                "params": [["status": poweredOn]],
                "version": "1.0"
            ]
        )
    }

    private func sendIRCC(named name: String) async throws {
        guard let code = cachedIRCCCodes[name] ?? Self.defaultIRCCCodes[name] else {
            throw TVControlError.commandNotSupported
        }

        let envelope = """
        <s:Envelope xmlns:s=\"http://schemas.xmlsoap.org/soap/envelope/\" s:encodingStyle=\"http://schemas.xmlsoap.org/soap/encoding/\">
          <s:Body>
            <u:X_SendIRCC xmlns:u=\"urn:schemas-sony-com:service:IRCC:1\">
              <IRCCCode>\(code)</IRCCCode>
            </u:X_SendIRCC>
          </s:Body>
        </s:Envelope>
        """

        var request = URLRequest(url: endpointURL(scheme: preferredScheme, service: "ircc"))
        request.httpMethod = "POST"
        request.timeoutInterval = 3.0
        request.setValue("text/xml; charset=UTF-8", forHTTPHeaderField: "Content-Type")
        request.setValue("\"urn:schemas-sony-com:service:IRCC:1#X_SendIRCC\"", forHTTPHeaderField: "SOAPACTION")
        request.setValue("*/*", forHTTPHeaderField: "Accept")
        if let psk = sonyPreSharedKey(), !psk.isEmpty {
            request.setValue(psk, forHTTPHeaderField: "X-Auth-PSK")
        }
        request.httpBody = envelope.data(using: .utf8)

        let (_, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw TVControlError.networkFailure("Sony BRAVIA từ chối lệnh IRCC. Hãy bật BRAVIA IP Control / Remote Start và kiểm tra xác thực.")
        }
    }

    private func postJSONRPC(scheme: String, service: String, body: [String: Any]) async throws -> [String: Any] {
        var request = URLRequest(url: endpointURL(scheme: scheme, service: service))
        request.httpMethod = "POST"
        request.timeoutInterval = 3.0
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let psk = sonyPreSharedKey(), !psk.isEmpty {
            request.setValue(psk, forHTTPHeaderField: "X-Auth-PSK")
        }
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw TVControlError.invalidResponse
        }

        guard (200..<300).contains(http.statusCode) else {
            throw TVControlError.networkFailure("Sony BRAVIA phản hồi HTTP \(http.statusCode). Hãy bật BRAVIA IP Control / Simple IP Control.")
        }

        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw TVControlError.invalidResponse
        }

        if let errorInfo = json["error"] as? [Any], errorInfo.count >= 2 {
            let message = String(describing: errorInfo[1])
            throw TVControlError.networkFailure("Sony BRAVIA lỗi: \(message)")
        }

        return json
    }

    private func endpointURL(scheme: String, service: String) -> URL {
        let port = (scheme == "https") ? 443 : 80
        var components = URLComponents()
        components.scheme = scheme
        components.host = device.ipAddress
        components.port = port
        components.path = "/sony/\(service)"
        return components.url ?? URL(string: "http://\(device.ipAddress)/sony/\(service)")!
    }

    private func sonyPreSharedKey() -> String? {
        UserDefaults.standard.string(forKey: "tv.sony.psk.\(device.id.uuidString)")
    }

    private static func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.waitsForConnectivity = false
        configuration.timeoutIntervalForRequest = 3.0
        configuration.timeoutIntervalForResource = 4.0
        return URLSession(configuration: configuration, delegate: LocalNetworkURLSessionDelegate(), delegateQueue: nil)
    }

    private static let defaultIRCCCodes: [String: String] = [
        "Power": "AAAAAQAAAAEAAAAVAw==",
        "Input": "AAAAAQAAAAEAAAAlAw==",
        "Num1": "AAAAAQAAAAEAAAAAAw==",
        "Num2": "AAAAAQAAAAEAAAABAw==",
        "Num3": "AAAAAQAAAAEAAAACAw==",
        "Num4": "AAAAAQAAAAEAAAADAw==",
        "Num5": "AAAAAQAAAAEAAAAEAw==",
        "Num6": "AAAAAQAAAAEAAAAFAw==",
        "Num7": "AAAAAQAAAAEAAAAGAw==",
        "Num8": "AAAAAQAAAAEAAAAHAw==",
        "Num9": "AAAAAQAAAAEAAAAIAw==",
        "Num0": "AAAAAQAAAAEAAAAJAw==",
        "CC": "AAAAAgAAAJcAAAAoAw==",
        "Up": "AAAAAQAAAAEAAAB0Aw==",
        "Down": "AAAAAQAAAAEAAAB1Aw==",
        "Right": "AAAAAQAAAAEAAAAzAw==",
        "Left": "AAAAAQAAAAEAAAA0Aw==",
        "Confirm": "AAAAAQAAAAEAAABlAw==",
        "Display": "AAAAAQAAAAEAAAA6Aw==",
        "Options": "AAAAAgAAAJcAAAA2Aw==",
        "Back": "AAAAAgAAAJcAAAAjAw==",
        "Home": "AAAAAQAAAAEAAABgAw==",
        "VolumeUp": "AAAAAQAAAAEAAAASAw==",
        "VolumeDown": "AAAAAQAAAAEAAAATAw==",
        "Mute": "AAAAAQAAAAEAAAAUAw==",
        "ChannelUp": "AAAAAQAAAAEAAAAQAw==",
        "ChannelDown": "AAAAAQAAAAEAAAARAw==",
        "Play": "AAAAAgAAAJcAAAAaAw==",
        "Pause": "AAAAAgAAAJcAAAAZAw==",
        "Stop": "AAAAAgAAAJcAAAAYAw==",
        "Prev": "AAAAAgAAAJcAAAA8Aw==",
        "Next": "AAAAAgAAAJcAAAA9Aw==",
        "Rewind": "AAAAAgAAAJcAAAAcAw==",
        "Forward": "AAAAAgAAAJcAAAAbAw=="
    ]
}

final class AndroidTVPreviewControlClient: TVControlClient, @unchecked Sendable {
    var device: TVDevice

    private let session: URLSession
    private var isConnected = false

    init(device: TVDevice, session: URLSession? = nil) {
        self.device = device
        self.session = session ?? Self.makeSession()
    }

    func connect() async throws {
        if isConnected { return }

        if let descriptor = try await fetchDescriptor(), !descriptor.isEmpty {
            isConnected = true
            return
        }

        if try await validateRemoteServicePort() {
            isConnected = true
            return
        }

        throw TVControlError.networkFailure("Android TV đã được tìm thấy nhưng chưa mở Android TV Remote Service / Google Cast endpoint phù hợp.")
    }

    func disconnect() async {
        isConnected = false
    }

    func send(_ command: RemoteCommand) async throws {
        _ = command
        if !isConnected { try await connect() }
        throw TVControlError.commandNotSupported
    }

    private func fetchDescriptor() async throws -> String? {
        for path in ["/ssdp/device-desc.xml", "/setup/eureka_info?params=name,device_info"] {
            for port in [8008, 8009] {
                guard let url = URL(string: "http://\(device.ipAddress):\(port)\(path)") else { continue }
                var request = URLRequest(url: url)
                request.timeoutInterval = 1.4
                do {
                    let (data, response) = try await session.data(for: request)
                    guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else { continue }
                    if let text = String(data: data, encoding: .utf8), !text.isEmpty {
                        device.port = port
                        return text
                    }
                } catch {
                    continue
                }
            }
        }
        return nil
    }

    private func validateRemoteServicePort() async throws -> Bool {
        for port in [6467, 6466] {
            guard AndroidTVPreviewControlClient.tcpPortIsOpen(ip: device.ipAddress, port: port, timeoutMilliseconds: 240) else { continue }
            device.port = port
            return true
        }
        return false
    }

    private static func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.waitsForConnectivity = false
        configuration.timeoutIntervalForRequest = 1.8
        configuration.timeoutIntervalForResource = 2.0
        return URLSession(configuration: configuration)
    }

    private static func socketStreamType() -> Int32 {
        #if os(Linux)
        return Int32(SOCK_STREAM.rawValue)
        #else
        return Int32(SOCK_STREAM)
        #endif
    }

    private static func tcpPortIsOpen(ip: String, port: Int, timeoutMilliseconds: Int) -> Bool {
        let socketFD = socket(AF_INET, socketStreamType(), 0)
        guard socketFD >= 0 else { return false }
        defer { close(socketFD) }

        let originalFlags = fcntl(socketFD, F_GETFL, 0)
        _ = fcntl(socketFD, F_SETFL, originalFlags | O_NONBLOCK)

        var address = sockaddr_in()
        address.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        address.sin_family = sa_family_t(AF_INET)
        address.sin_port = in_port_t(UInt16(port).bigEndian)
        let conversionResult = ip.withCString { inet_pton(AF_INET, $0, &address.sin_addr) }
        guard conversionResult == 1 else { return false }

        let connectResult = withUnsafePointer(to: &address) { pointer in
            pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) { sockaddrPointer in
                Darwin.connect(socketFD, sockaddrPointer, socklen_t(MemoryLayout<sockaddr_in>.size))
            }
        }
        if connectResult == 0 { return true }
        if errno != EINPROGRESS { return false }

        var descriptor = pollfd(fd: socketFD, events: Int16(POLLOUT), revents: 0)
        let pollResult = withUnsafeMutablePointer(to: &descriptor) { poll($0, 1, Int32(timeoutMilliseconds)) }
        guard pollResult > 0 else { return false }

        var socketError: Int32 = 0
        var optionLength = socklen_t(MemoryLayout<Int32>.size)
        getsockopt(socketFD, SOL_SOCKET, SO_ERROR, &socketError, &optionLength)
        return socketError == 0
    }
}
