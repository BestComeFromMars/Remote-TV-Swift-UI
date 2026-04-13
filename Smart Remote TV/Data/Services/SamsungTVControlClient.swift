import Foundation
#if canImport(Security)
import Security
#endif

final class SamsungTVControlClient: NSObject, TVControlClient, @unchecked Sendable {
    var device: TVDevice

    private let credentialStore: TVCredentialStore
    private let session: URLSession
    private var webSocket: URLSessionWebSocketTask?
    private var listenTask: Task<Void, Never>?
    private var isConnected = false

    init(
        device: TVDevice,
        credentialStore: TVCredentialStore = .shared,
        session: URLSession? = nil
    ) {
        self.device = device
        self.credentialStore = credentialStore

        if let session {
            self.session = session
        } else {
            let configuration = URLSessionConfiguration.ephemeral
            configuration.waitsForConnectivity = false
            configuration.timeoutIntervalForRequest = 8
            configuration.timeoutIntervalForResource = 8
            self.session = URLSession(
                configuration: configuration,
                delegate: LocalNetworkURLSessionDelegate(),
                delegateQueue: nil
            )
        }
    }

    func connect() async throws {
        if isConnected, webSocket != nil {
            TVDebugLogger.log("Samsung client already connected to \(device.networkEndpointText)")
            return
        }

        let routes = candidateRoutes()
        guard !routes.isEmpty else {
            throw TVControlError.invalidResponse
        }

        TVDebugLogger.log("Connecting Samsung TV \(device.displayName) with \(routes.count) route candidate(s)")

        var lastError: Error = TVControlError.networkFailure("Không thể mở kênh điều khiển Samsung")

        for route in routes {
            let url = route.url(host: device.ipAddress, token: credentialStore.samsungToken(for: device.id))
            let task = session.webSocketTask(with: url)
            TVDebugLogger.log("Trying Samsung websocket route \(route.description) -> \(url.absoluteString)")
            task.resume()

            do {
                let handshake = try await awaitHandshake(on: task, timeoutSeconds: 10)
                if let token = handshake.token, !token.isEmpty {
                    credentialStore.saveSamsungToken(token, for: device.id)
                    TVDebugLogger.log("Saved Samsung token for \(device.displayName)")
                }

                credentialStore.saveSamsungRoute(route, for: device.id)
                device.port = route.port
                isConnected = true
                webSocket = task
                listenTask?.cancel()
                listenTask = Task { [weak self] in
                    guard let self else { return }
                    await self.listenLoop(on: task)
                }

                TVDebugLogger.log("Samsung websocket connected successfully using \(route.description)")
                return
            } catch {
                lastError = error
                TVDebugLogger.error("Samsung websocket route failed \(route.description)", error: error)
                task.cancel(with: .goingAway, reason: nil)
            }
        }

        isConnected = false
        webSocket = nil
        throw lastError
    }

    func disconnect() async {
        TVDebugLogger.log("Disconnecting Samsung TV \(device.networkEndpointText)")
        isConnected = false
        listenTask?.cancel()
        listenTask = nil
        webSocket?.cancel(with: .normalClosure, reason: nil)
        webSocket = nil
    }

    func send(_ command: RemoteCommand) async throws {
        guard let key = samsungKey(for: command) else {
            throw TVControlError.commandNotSupported
        }

        if !isConnected || webSocket == nil {
            TVDebugLogger.log("Samsung send requested while disconnected. Auto-connecting first.")
            try await connect()
        }

        let payload = makeRemotePayload(key: key)
        try await sendPayload(payload, retryOnFailure: true)
        TVDebugLogger.log("Samsung key sent successfully: \(key) -> \(device.networkEndpointText)")
    }

    private func sendPayload(_ payload: String, retryOnFailure: Bool) async throws {
        guard let webSocket else {
            throw TVControlError.notConnected
        }

        do {
            try await webSocket.send(.string(payload))
        } catch {
            TVDebugLogger.error("Samsung websocket send failed", error: error)
            isConnected = false
            self.webSocket = nil

            if retryOnFailure {
                TVDebugLogger.log("Retrying Samsung send after reconnect")
                try await connect()
                try await sendPayload(payload, retryOnFailure: false)
            } else {
                throw TVControlError.networkFailure(error.localizedDescription)
            }
        }
    }

    private func candidateRoutes() -> [SamsungTransportRoute] {
        var ordered: [SamsungTransportRoute] = []

        if let saved = credentialStore.samsungRoute(for: device.id) {
            ordered.append(saved)
        }

        if let port = device.port {
            if port == 8002 {
                ordered.append(SamsungTransportRoute(scheme: "wss", port: 8002))
                ordered.append(SamsungTransportRoute(scheme: "ws", port: 8002))
            } else {
                ordered.append(SamsungTransportRoute(scheme: "ws", port: 8001))
                ordered.append(SamsungTransportRoute(scheme: "wss", port: 8001))
            }
        }

        ordered.append(contentsOf: [
            SamsungTransportRoute(scheme: "ws", port: 8001),
            SamsungTransportRoute(scheme: "wss", port: 8002),
            SamsungTransportRoute(scheme: "wss", port: 8001),
            SamsungTransportRoute(scheme: "ws", port: 8002)
        ])

        var unique: [SamsungTransportRoute] = []
        for route in ordered where unique.contains(route) == false {
            unique.append(route)
        }
        return unique
    }

    private func awaitHandshake(on task: URLSessionWebSocketTask, timeoutSeconds: Double) async throws -> SamsungHandshake {
        try await withThrowingTaskGroup(of: SamsungHandshake.self) { group in
            group.addTask { [weak self] in
                guard let self else {
                    throw TVControlError.invalidResponse
                }

                while true {
                    let message = try await task.receive()
                    let text = self.string(from: message)
                    if let text {
                        TVDebugLogger.log("Samsung handshake message: \(text)")
                    }

                    switch self.classifyHandshakeMessage(text) {
                    case .connected(let handshake):
                        return handshake
                    case .unauthorized:
                        throw TVControlError.pairingRejected
                    case .ignored:
                        continue
                    }
                }
            }

            group.addTask {
                try await Task.sleep(nanoseconds: UInt64(timeoutSeconds * 1_000_000_000))
                throw TVControlError.pairingRejected
            }

            guard let result = try await group.next() else {
                throw TVControlError.invalidResponse
            }
            group.cancelAll()
            return result
        }
    }

    private func listenLoop(on task: URLSessionWebSocketTask) async {
        while !Task.isCancelled {
            do {
                let message = try await task.receive()
                guard let text = string(from: message) else { continue }
                TVDebugLogger.log("Samsung websocket message: \(text)")
                handleAsyncMessage(text)
            } catch {
                if Task.isCancelled { return }
                isConnected = false
                webSocket = nil
                TVDebugLogger.error("Samsung websocket closed", error: error)
                return
            }
        }
    }

    private func classifyHandshakeMessage(_ text: String?) -> SamsungHandshakeMessage {
        guard let text,
              let data = text.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return .ignored
        }

        let token = extractToken(from: json)
        if let event = json["event"] as? String {
            if event == "ms.channel.connect" || event == "ms.channel.clientConnect" {
                return .connected(SamsungHandshake(token: token))
            }
            if event == "ms.channel.unauthorized" || event == "ms.error" {
                return .unauthorized
            }
        }

        return .ignored
    }

    private func handleAsyncMessage(_ text: String) {
        guard let data = text.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return
        }

        if let token = extractToken(from: json), !token.isEmpty {
            credentialStore.saveSamsungToken(token, for: device.id)
        }

        if let event = json["event"] as? String,
           event == "ms.channel.unauthorized" || event == "ms.error" {
            isConnected = false
            webSocket?.cancel(with: .goingAway, reason: nil)
            webSocket = nil
            TVDebugLogger.error("Samsung TV reported unauthorized state during active session")
        }
    }

    private func extractToken(from json: [String: Any]) -> String? {
        if let data = json["data"] as? [String: Any] {
            if let token = data["token"] as? String {
                return token
            }
            if let clients = data["clients"] as? [[String: Any]] {
                for client in clients {
                    if let token = client["token"] as? String {
                        return token
                    }
                }
            }
        }
        return nil
    }

    private func string(from message: URLSessionWebSocketTask.Message) -> String? {
        switch message {
        case .string(let value):
            return value
        case .data(let data):
            return String(data: data, encoding: .utf8)
        @unknown default:
            return nil
        }
    }

    private func makeRemotePayload(key: String) -> String {
        let payload: [String: Any] = [
            "method": "ms.remote.control",
            "params": [
                "Cmd": "Click",
                "DataOfCmd": key,
                "Option": "false",
                "TypeOfRemote": "SendRemoteKey"
            ]
        ]

        let data = (try? JSONSerialization.data(withJSONObject: payload)) ?? Data()
        return String(data: data, encoding: .utf8) ?? "{}"
    }

    private func samsungKey(for command: RemoteCommand) -> String? {
        switch command {
        case .power: return "KEY_POWER"
        case .volumeUp: return "KEY_VOLUP"
        case .volumeDown: return "KEY_VOLDOWN"
        case .channelUp: return "KEY_CHUP"
        case .channelDown: return "KEY_CHDOWN"
        case .mute: return "KEY_MUTE"
        case .home: return "KEY_HOME"
        case .back: return "KEY_RETURN"
        case .menu: return "KEY_MENU"
        case .source: return "KEY_SOURCE"
        case .up: return "KEY_UP"
        case .down: return "KEY_DOWN"
        case .left: return "KEY_LEFT"
        case .right: return "KEY_RIGHT"
        case .ok: return "KEY_ENTER"
        case .netflix: return "KEY_NETFLIX"
        case .youtube: return "KEY_YOUTUBE"
        case .primeVideo: return nil
        case .browser: return "KEY_WEB_BROWSER"
        case .settings: return "KEY_SETTINGS"
        case .voice: return "KEY_BT_VOICE"
        case .subtitle: return "KEY_CAPTION"
        case .info: return "KEY_INFO"
        case .guide: return "KEY_GUIDE"
        case .exit: return "KEY_EXIT"
        case .play: return "KEY_PLAY"
        case .pause: return "KEY_PAUSE"
        case .stop: return "KEY_STOP"
        case .next: return "KEY_FF"
        case .previous: return "KEY_REWIND"
        case .rewind: return "KEY_REWIND"
        case .fastForward: return "KEY_FF"
        case .number0: return "KEY_0"
        case .number1: return "KEY_1"
        case .number2: return "KEY_2"
        case .number3: return "KEY_3"
        case .number4: return "KEY_4"
        case .number5: return "KEY_5"
        case .number6: return "KEY_6"
        case .number7: return "KEY_7"
        case .number8: return "KEY_8"
        case .number9: return "KEY_9"
        }
    }
}

struct SamsungTransportRoute: Codable, Equatable {
    let scheme: String
    let port: Int

    var description: String {
        "\(scheme)://:<port \(port)>"
    }

    func url(host: String, token: String?) -> URL {
        var components = URLComponents()
        components.scheme = scheme
        components.host = host
        components.port = port
        components.path = "/api/v2/channels/samsung.remote.control"

        let encodedName = Data("Smart Remote TV".utf8).base64EncodedString()
        var queryItems = [URLQueryItem(name: "name", value: encodedName)]
        if let token, !token.isEmpty {
            queryItems.append(URLQueryItem(name: "token", value: token))
        }
        components.queryItems = queryItems

        return components.url ?? URL(string: "ws://\(host):8001/api/v2/channels/samsung.remote.control?name=\(encodedName)")!
    }
}

private struct SamsungHandshake {
    let token: String?
}

private enum SamsungHandshakeMessage {
    case connected(SamsungHandshake)
    case unauthorized
    case ignored
}

final class LocalNetworkURLSessionDelegate: NSObject, URLSessionDelegate {
    func urlSession(
        _ session: URLSession,
        didReceive challenge: URLAuthenticationChallenge,
        completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
    ) {
        guard challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust else {
            completionHandler(.performDefaultHandling, nil)
            return
        }

        #if canImport(Security)
        guard let trust = challenge.protectionSpace.serverTrust,
              isLocalHost(challenge.protectionSpace.host) else {
            completionHandler(.performDefaultHandling, nil)
            return
        }

        completionHandler(.useCredential, URLCredential(trust: trust))
        #else
        completionHandler(.performDefaultHandling, nil)
        #endif
    }

    private func isLocalHost(_ host: String) -> Bool {
        if host == "localhost" || host == "127.0.0.1" {
            return true
        }

        let parts = host.split(separator: ".")
        guard parts.count == 4 else { return false }
        let octets = parts.compactMap { Int($0) }
        guard octets.count == 4 else { return false }

        if octets[0] == 10 { return true }
        if octets[0] == 172, (16...31).contains(octets[1]) { return true }
        if octets[0] == 192, octets[1] == 168 { return true }
        if octets[0] == 169, octets[1] == 254 { return true }
        return false
    }
}
