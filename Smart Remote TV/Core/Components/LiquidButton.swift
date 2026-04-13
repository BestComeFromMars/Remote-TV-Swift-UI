import SwiftUI

struct LiquidButton: View {
    let icon: String
    let title: String?
    var tint: LinearGradient? = nil
    var isCircular = false
    var dark = false
    var action: () -> Void

    var body: some View {
        Button {
            HapticsManager.impact(.light)
            action()
        } label: {
            Group {
                if isCircular {
                    Image(systemName: icon)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle((tint != nil || dark) ? .white : .primary)
                        .frame(width: 56, height: 56)
                } else {
                    VStack(spacing: 6) {
                        Image(systemName: icon)
                            .font(.system(size: 18, weight: .semibold))
                        if let title {
                            Text(title)
                                .font(AppTypography.caption)
                                .lineLimit(1)
                        }
                    }
                    .foregroundStyle((tint != nil || dark) ? .white : .primary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                }
            }
            .background(
                RoundedRectangle(cornerRadius: isCircular ? 28 : 20, style: .continuous)
                    .fill(backgroundFill)
                    .overlay(
                        RoundedRectangle(cornerRadius: isCircular ? 28 : 20, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
                    )
            )
            .shadow(color: .black.opacity((tint != nil || dark) ? 0.12 : 0.05), radius: 8, x: 0, y: 4)
        }
        .buttonStyle(PressableScaleStyle())
        .hoverLift()
    }

    private var backgroundFill: LinearGradient {
        if let tint { return tint }
        if dark { return AppGradients.darkCTA }
        return LinearGradient(
            colors: [Color.white.opacity(0.42), Color.white.opacity(0.24)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}
