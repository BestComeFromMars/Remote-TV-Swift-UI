import Foundation

final class LGWebOSTVControlClient: TVControlClient, @unchecked Sendable {
    var device: TVDevice

    private let credentialStore: TVCredentialStore
    private let session: URLSession
    private var mainSocket: URLSessionWebSocketTask?
    private var pointerSocket: URLSessionWebSocketTask?
    private var mainReceiveTask: Task<Void, Never>?
    private var pointerReceiveTask: Task<Void, Never>?
    private var isConnected = false
    private var connectContinuation: CheckedContinuation<Void, Error>?
    private var pendingConnectionError: Error?

    init(
        device: TVDevice,
        credentialStore: TVCredentialStore = .shared,
        session: URLSession? = nil
    ) {
        self.device = device
        self.credentialStore = credentialStore
        self.session = session ?? Self.makeSession()
    }

    func connect() async throws {
        if isConnected { return }

        var lastError: Error = TVControlError.invalidResponse
        for candidate in candidateURLs() {
            cleanupSockets(closeCode: .goingAway)
            TVDebugLogger.log("Trying LG websocket candidate: \(candidate.absoluteString)")

            let task = session.webSocketTask(with: candidate)
            mainSocket = task
            task.resume()
            startMainReceiveLoop(task)

            do {
                try await sendRegister(on: task)
                try await waitForRegistration(timeoutNanoseconds: 8_000_000_000)
                TVDebugLogger.log("LG websocket connected successfully: \(candidate.absoluteString)")
                return
            } catch {
                lastError = error
                TVDebugLogger.error("LG websocket candidate failed: \(candidate.absoluteString)", error: error)
            }
        }

        throw lastError
    }

    func disconnect() async {
        cleanupSockets(closeCode: .normalClosure)
    }

    func send(_ command: RemoteCommand) async throws {
        if !isConnected {
            try await connect()
        }

        switch command {
        case .power:
            try await sendRequest(uri: "ssap://system/turnOff")
        case .volumeUp:
            try await sendRequest(uri: "ssap://audio/volumeUp")
        case .volumeDown:
            try await sendRequest(uri: "ssap://audio/volumeDown")
        case .mute:
            try await sendRequest(uri: "ssap://audio/setMute", payload: ["mute": true])
        case .channelUp:
            try await sendRequest(uri: "ssap://tv/channelUp")
        case .channelDown:
            try await sendRequest(uri: "ssap://tv/channelDown")
        case .play:
            try await sendPointerButton("PLAY")
        case .pause:
            try await sendPointerButton("PAUSE")
        case .rewind:
            try await sendPointerButton("REWIND")
        case .fastForward:
            try await sendPointerButton("FASTFORWARD")
        case .home:
            try await sendPointerButton("HOME")
        case .back:
            try await sendPointerButton("BACK")
        case .menu:
            try await sendPointerButton("MENU")
        case .up:
            try await sendPointerButton("UP")
        case .down:
            try await sendPointerButton("DOWN")
        case .left:
            try await sendPointerButton("LEFT")
        case .right:
            try await sendPointerButton("RIGHT")
        case .ok:
            try await sendPointerClick()
        case .settings:
            try await sendPointerButton("MENU")
        case .number0:
            try await sendPointerButton("0")
        case .number1:
            try await sendPointerButton("1")
        case .number2:
            try await sendPointerButton("2")
        case .number3:
            try await sendPointerButton("3")
        case .number4:
            try await sendPointerButton("4")
        case .number5:
            try await sendPointerButton("5")
        case .number6:
            try await sendPointerButton("6")
        case .number7:
            try await sendPointerButton("7")
        case .number8:
            try await sendPointerButton("8")
        case .number9:
            try await sendPointerButton("9")
        case .exit:
            try await sendPointerButton("EXIT")
        case .info:
            try await sendPointerButton("INFO")
        case .stop:
            try await sendPointerButton("STOP")
        case .next, .previous, .source, .netflix, .youtube, .primeVideo, .browser, .voice, .subtitle, .guide:
            throw TVControlError.commandNotSupported
        }
    }

    func sendText(_ text: String) async throws {
        let trimmed = text.trimmingCharacters(in: .newlines)
        guard !trimmed.isEmpty else { return }
        if !isConnected {
            try await connect()
        }
        try await sendRequest(
            uri: "ssap://com.webos.service.ime/insertText",
            payload: [
                "text": trimmed,
                "replace": 0
            ]
        )
    }

    private func candidateURLs() -> [URL] {
        var urls: [URL] = []

        func append(_ value: String) {
            guard let url = URL(string: value), urls.contains(url) == false else { return }
            urls.append(url)
        }

        if let port = device.port {
            switch port {
            case 3001:
                append("wss://\(device.ipAddress):3001/")
                append("ws://\(device.ipAddress):3001/")
            default:
                append("ws://\(device.ipAddress):\(port)/")
                append("wss://\(device.ipAddress):\(port)/")
            }
        }

        append("ws://\(device.ipAddress):3000/")
        append("wss://\(device.ipAddress):3001/")
        append("ws://\(device.ipAddress):3001/")

        return urls
    }

    private func sendRegister(on task: URLSessionWebSocketTask) async throws {
        let registerPayload = makeRegisterPayload()
        let data = try JSONSerialization.data(withJSONObject: registerPayload)
        guard let json = String(data: data, encoding: .utf8) else {
            throw TVControlError.invalidResponse
        }
        try await task.send(.string(json))
    }

    private func waitForRegistration(timeoutNanoseconds: UInt64) async throws {
        if isConnected { return }
        if let pendingConnectionError { throw pendingConnectionError }

        try await withThrowingTaskGroup(of: Void.self) { group in
            group.addTask { [weak self] in
                try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                    guard let self else {
                        continuation.resume(throwing: TVControlError.invalidResponse)
                        return
                    }
                    if self.isConnected {
                        continuation.resume()
                        return
                    }
                    if let error = self.pendingConnectionError {
                        continuation.resume(throwing: error)
                        return
                    }
                    self.connectContinuation = continuation
                }
            }

            group.addTask {
                try await Task.sleep(nanoseconds: timeoutNanoseconds)
                throw TVControlError.pairingRejected
            }

            let value = try await group.next()
            group.cancelAll()
            return value ?? ()
        }
    }

    private func startMainReceiveLoop(_ task: URLSessionWebSocketTask) {
        mainReceiveTask?.cancel()
        mainReceiveTask = Task { [weak self] in
            guard let self else { return }
            while !Task.isCancelled {
                do {
                    let message = try await task.receive()
                    guard task === self.mainSocket else { break }
                    if let text = Self.text(from: message) {
                        self.handleMain(text: text)
                    }
                } catch {
                    guard task === self.mainSocket else { break }
                    let wrapped = TVControlError.networkFailure(error.localizedDescription)
                    self.isConnected = false
                    self.pendingConnectionError = wrapped
                    self.connectContinuation?.resume(throwing: wrapped)
                    self.connectContinuation = nil
                    TVDebugLogger.error("LG websocket receive failed for \(self.device.networkEndpointText)", error: wrapped)
                    break
                }
            }
        }
    }

    private func startPointerReceiveLoop(_ task: URLSessionWebSocketTask) {
        pointerReceiveTask?.cancel()
        pointerReceiveTask = Task {
            while !Task.isCancelled {
                do {
                    _ = try await task.receive()
                } catch {
                    break
                }
            }
        }
    }

    private func handleMain(text: String) {
        TVDebugLogger.log("LG websocket message: \(text)")

        guard let data = text.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return
        }

        if let payload = json["payload"] as? [String: Any],
           let clientKey = payload["client-key"] as? String,
           !clientKey.isEmpty {
            credentialStore.saveLGClientKey(clientKey, for: device.id)
        }

        if let type = json["type"] as? String, type == "registered" {
            isConnected = true
            pendingConnectionError = nil
            connectContinuation?.resume()
            connectContinuation = nil

            Task { [weak self] in
                guard let self else { return }
                try? await self.requestPointerSocketIfNeeded()
            }
            return
        }

        if let type = json["type"] as? String, type == "error" {
            let payload = json["payload"] as? [String: Any]
            let message = (payload?["errorText"] as? String) ?? (payload?["message"] as? String) ?? "LG TV từ chối kết nối"
            let error: Error = message.localizedCaseInsensitiveContains("pair") ? TVControlError.pairingRejected : TVControlError.networkFailure(message)
            pendingConnectionError = error
            connectContinuation?.resume(throwing: error)
            connectContinuation = nil
            return
        }

        if let id = json["id"] as? String, id == "pointer_socket",
           let payload = json["payload"] as? [String: Any],
           let socketPath = payload["socketPath"] as? String,
           let url = URL(string: socketPath) {
            let pointerTask = session.webSocketTask(with: url)
            pointerSocket = pointerTask
            pointerTask.resume()
            startPointerReceiveLoop(pointerTask)
        }
    }

    private func requestPointerSocketIfNeeded() async throws {
        if pointerSocket != nil { return }
        try await sendRequest(
            uri: "ssap://com.webos.service.networkinput/getPointerInputSocket",
            requestID: "pointer_socket"
        )

        for _ in 0..<15 {
            if pointerSocket != nil { return }
            try await Task.sleep(nanoseconds: 100_000_000)
        }

        throw TVControlError.commandNotSupported
    }

    private func sendRequest(uri: String, payload: [String: Any]? = nil, requestID: String = UUID().uuidString) async throws {
        guard let mainSocket else { throw TVControlError.notConnected }

        var request: [String: Any] = [
            "id": requestID,
            "type": "request",
            "uri": uri
        ]
        if let payload {
            request["payload"] = payload
        }

        let data = try JSONSerialization.data(withJSONObject: request)
        guard let text = String(data: data, encoding: .utf8) else {
            throw TVControlError.invalidResponse
        }

        try await mainSocket.send(.string(text))
    }

    private func sendPointerClick() async throws {
        try await requestPointerSocketIfNeeded()
        guard let pointerSocket else { throw TVControlError.commandNotSupported }
        try await pointerSocket.send(.string("type:click\n\n"))
    }

    private func sendPointerButton(_ name: String) async throws {
        try await requestPointerSocketIfNeeded()
        guard let pointerSocket else { throw TVControlError.commandNotSupported }
        try await pointerSocket.send(.string("type:button\nname:\(name)\n\n"))
    }

    private func makeRegisterPayload() -> [String: Any] {
        var payload: [String: Any] = [
            "forcePairing": false,
            "pairingType": "PROMPT",
            "manifest": [
                "manifestVersion": 1,
                "appVersion": "1.0",
                "signed": [
                    "created": "2026-04-13T00:00:00Z",
                    "appId": "smart.remote.tv"
                ],
                "permissions": [
                    "ssap://api/getServiceList",
                    "ssap://audio/getVolume",
                    "ssap://audio/volumeUp",
                    "ssap://audio/volumeDown",
                    "ssap://audio/setMute",
                    "ssap://tv/channelUp",
                    "ssap://tv/channelDown",
                    "ssap://system/turnOff",
                    "ssap://com.webos.service.networkinput/getPointerInputSocket",
                    "ssap://com.webos.service.ime/sendEnterKey"
                ],
                "signatures": [[
                    "signatureVersion": 1,
                    "signature": "smart-remote-tv-local-network"
                ]]
            ]
        ]

        if let clientKey = credentialStore.lgClientKey(for: device.id) {
            payload["client-key"] = clientKey
        }

        return [
            "id": "register_0",
            "type": "register",
            "payload": payload
        ]
    }

    private func cleanupSockets(closeCode: URLSessionWebSocketTask.CloseCode) {
        isConnected = false
        pendingConnectionError = nil
        connectContinuation = nil

        mainReceiveTask?.cancel()
        pointerReceiveTask?.cancel()
        mainReceiveTask = nil
        pointerReceiveTask = nil

        pointerSocket?.cancel(with: closeCode, reason: nil)
        mainSocket?.cancel(with: closeCode, reason: nil)
        pointerSocket = nil
        mainSocket = nil
    }

    private static func text(from message: URLSessionWebSocketTask.Message) -> String? {
        switch message {
        case .string(let value):
            return value
        case .data(let data):
            return String(data: data, encoding: .utf8)
        @unknown default:
            return nil
        }
    }

    private static func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.waitsForConnectivity = true
        configuration.timeoutIntervalForRequest = 6
        configuration.timeoutIntervalForResource = 10
        return URLSession(configuration: configuration)
    }
}
