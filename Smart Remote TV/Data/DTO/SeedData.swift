import Foundation

enum SeedData {
    static let devices: [TVDevice] = [
        TVDevice(
            stableKey: "seed-living-room-samsung",
            name: "Living Room TV",
            brand: .samsung,
            model: "QLED Q80",
            ipAddress: "192.168.1.21",
            port: 8001,
            isOnline: true,
            lastConnectedAt: Date().addingTimeInterval(-3600),
            supportedRemoteTypes: [.basic, .smart, .full],
            connectionState: .found,
            isSaved: true,
            isFavorite: true,
            alias: "Living Room",
            controlProtocol: .samsungRemote
        ),
        TVDevice(
            stableKey: "seed-master-bedroom-lg",
            name: "Master Bedroom TV",
            brand: .lg,
            model: "OLED C3",
            ipAddress: "192.168.1.22",
            port: 3000,
            isOnline: true,
            lastConnectedAt: Date().addingTimeInterval(-7200),
            supportedRemoteTypes: [.basic, .smart, .full],
            connectionState: .disconnected,
            controlProtocol: .lgWebOS
        ),
        TVDevice(
            stableKey: "seed-family-roku",
            name: "Family Roku TV",
            brand: .roku,
            model: "Roku TV",
            ipAddress: "192.168.1.23",
            port: 8060,
            isOnline: true,
            supportedRemoteTypes: [.basic, .full],
            connectionState: .found,
            controlProtocol: .rokuECP
        )
    ]

    static let shortcuts: [AppShortcut] = [
        AppShortcut(title: "Netflix", icon: "play.tv.fill"),
        AppShortcut(title: "YouTube", icon: "play.rectangle.fill"),
        AppShortcut(title: "Prime Video", icon: "tv.fill"),
        AppShortcut(title: "Browser", icon: "globe"),
        AppShortcut(title: "Settings", icon: "gearshape.fill")
    ]
}
