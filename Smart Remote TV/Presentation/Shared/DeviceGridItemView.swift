import SwiftUI

struct DeviceGridItemView: View {
    let device: TVDevice

    var body: some View {
        LiquidCard(padding: 16) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    DeviceAvatarView()
                    Spacer()
                    Circle()
                        .fill(statusColor.opacity(0.18))
                        .frame(width: 32, height: 32)
                        .overlay {
                            Image(systemName: device.isConnectable ? "dot.radiowaves.left.and.right" : "wifi.slash")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(statusColor)
                        }
                }

                Spacer(minLength: 0)

                Text(device.displayName)
                    .font(.headline)
                    .lineLimit(2)

                Text(device.brandModelText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                Text(device.networkEndpointText)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: 180)
        }
        .hoverLift()
    }

    private var statusColor: Color {
        device.isConnectable ? AppColors.success : AppColors.danger
    }
}
