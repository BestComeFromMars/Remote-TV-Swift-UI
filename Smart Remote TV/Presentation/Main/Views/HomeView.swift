import SwiftUI

struct HomeView: View {
    @StateObject var viewModel: HomeViewModel
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            AppGradients.background(for: colorScheme)
                .ignoresSafeArea()

            AppGradients.glow
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    heroHeader
                    statsSection

                    HStack {
                        Text("TV trong cùng mạng")
                            .font(AppTypography.title)
                        Spacer()
                        Button {
                            Task { await viewModel.scanDevices() }
                        } label: {
                            Label(viewModel.isScanning ? "Đang quét" : "Quét lại", systemImage: "arrow.clockwise")
                                .font(.subheadline.weight(.semibold))
                        }
                        .disabled(viewModel.isScanning)
                    }

                    SearchBar(text: $viewModel.searchText)

                    if let errorMessage = viewModel.errorMessage {
                        LiquidCard {
                            Text(errorMessage)
                                .foregroundStyle(AppColors.danger)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }

                    if viewModel.filteredDevices.isEmpty {
                        EmptyStateView(title: "Chưa thấy TV nào", subtitle: viewModel.emptyMessage ?? "Kiểm tra lại Wi‑Fi và bật tính năng điều khiển LAN trên TV")
                    } else {
                        LazyVStack(spacing: 12) {
                            ForEach(viewModel.filteredDevices.prefix(6)) { device in
                                DeviceCardView(device: device)
                            }
                        }
                    }
                }
                .padding(20)
                .padding(.bottom, 30)
            }
        }
        .task {
            viewModel.onAppear()
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    private var heroHeader: some View {
        LiquidCard(padding: 20) {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Xin chào, \(viewModel.username) 👋")
                            .font(.system(size: 30, weight: .bold, design: .rounded))
                        Text("Remote TV LAN • kết nối nhiều TV trong cùng mạng")
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Circle()
                        .fill(AppGradients.hero)
                        .frame(width: 52, height: 52)
                        .overlay {
                            Image(systemName: "tv.badge.wifi")
                                .font(.title3.weight(.bold))
                                .foregroundStyle(.white)
                        }
                }
            }
        }
    }

    private var statsSection: some View {
        HStack(spacing: 12) {
            metricCard(title: "Hỗ trợ điều khiển", value: "\(viewModel.supportedCount)", icon: "dot.radiowaves.left.and.right")
            metricCard(title: "Chỉ phát hiện", value: "\(viewModel.unsupportedCount)", icon: "tv")
        }
    }

    private func metricCard(title: String, value: String, icon: String) -> some View {
        LiquidCard {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(AppGradients.action)
                Text(value)
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
