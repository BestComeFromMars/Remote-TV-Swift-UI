import SwiftUI

struct DeviceCardView: View {
    let device: TVDevice

    var body: some View {
        LiquidCard(padding: 16) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top, spacing: 14) {
                    DeviceAvatarView()

                    VStack(alignment: .leading, spacing: 6) {
                        Text(device.displayName)
                            .font(.headline)
                            .lineLimit(2)

                        Text(device.brandModelText)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    statusPill
                }

                HStack(spacing: 8) {
                    chip(text: device.controlProtocol.displayName, tint: AppColors.cyan.opacity(0.18))
                    chip(text: device.networkEndpointText, tint: Color.white.opacity(0.14))
                }

                Text(device.connectionHint)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var statusPill: some View {
        Text(statusText)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(statusColor.opacity(0.15))
            .foregroundStyle(statusColor)
            .clipShape(Capsule())
    }

    private var statusText: String {
        switch device.connectionState {
        case .connected, .paired:
            return "Đã kết nối"
        case .connecting:
            return "Đang kết nối"
        case .unsupported:
            return "Chưa hỗ trợ"
        case .failed:
            return "Lỗi"
        default:
            return device.isOnline ? "Trực tuyến" : "Ngoại tuyến"
        }
    }

    private var statusColor: Color {
        switch device.connectionState {
        case .connected, .paired:
            return AppColors.success
        case .connecting, .found, .searching:
            return AppColors.warning
        case .unsupported, .failed:
            return AppColors.danger
        case .disconnected:
            return device.isOnline ? AppColors.warning : AppColors.danger
        }
    }

    private func chip(text: String, tint: Color) -> some View {
        Text(text)
            .font(.caption.weight(.medium))
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(tint)
            .clipShape(Capsule())
    }
}
