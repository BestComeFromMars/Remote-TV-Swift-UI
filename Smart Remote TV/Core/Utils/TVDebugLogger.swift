import Foundation

enum TVDebugLogger {
    static var isEnabled = true

    private static let formatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    static func log(_ message: String, function: String = #function) {
        guard isEnabled else { return }
        let timestamp = formatter.string(from: Date())
        print("[SmartRemoteTV][\(timestamp)][\(function)] \(message)")
    }

    static func error(_ message: String, error: Error? = nil, function: String = #function) {
        guard isEnabled else { return }
        if let error {
            log("ERROR: \(message) | \(error.localizedDescription)", function: function)
        } else {
            log("ERROR: \(message)", function: function)
        }
    }
}
