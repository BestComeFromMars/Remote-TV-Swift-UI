import SwiftUI

enum AppGradients {
    static let brand = LinearGradient(
        colors: [AppColors.primary, AppColors.secondary, AppColors.cyan],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let hero = LinearGradient(
        colors: [AppColors.primary, AppColors.primaryDeep],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let action = LinearGradient(
        colors: [AppColors.primary, AppColors.accent],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let danger = LinearGradient(
        colors: [AppColors.danger, Color.red.opacity(0.85)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let darkCTA = LinearGradient(
        colors: [Color(hex: "15171C"), Color(hex: "0F1115")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let glow = RadialGradient(
        colors: [AppColors.cyan.opacity(0.18), .clear],
        center: .topLeading,
        startRadius: 20,
        endRadius: 260
    )

    static func background(for scheme: ColorScheme) -> LinearGradient {
        LinearGradient(
            colors: scheme == .dark
            ? [AppColors.darkTop, AppColors.darkBottom]
            : [AppColors.lightTop, AppColors.lightBottom],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}
