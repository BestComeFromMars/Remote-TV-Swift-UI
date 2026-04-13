import SwiftUI

struct AppShortcutsView: View {
    let shortcuts: [AppShortcut]

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 14) {
                ForEach(shortcuts) { item in
                    LiquidCard(padding: 12) {
                        VStack(spacing: 10) {
                            Circle()
                                .fill(AppGradients.action)
                                .frame(width: 50, height: 50)
                                .overlay {
                                    Image(systemName: item.icon)
                                        .foregroundStyle(.white)
                                }
                            Text(item.title)
                                .font(.caption.weight(.semibold))
                                .multilineTextAlignment(.center)
                                .lineLimit(2)
                        }
                        .frame(width: 92, height: 112)
                    }
                    .hoverLift()
                }
            }
            .padding(.horizontal, 2)
        }
    }
}
