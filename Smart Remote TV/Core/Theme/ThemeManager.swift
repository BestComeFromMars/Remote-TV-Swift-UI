import SwiftUI
internal import Combine

final class ThemeManager: ObservableObject {
    @Published var mode: ThemeMode = .system

    var colorScheme: ColorScheme? {
        switch mode {
        case .system:
            return nil
        case .light:
            return .light
        case .dark:
            return .dark
        }
    }
}
