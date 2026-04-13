import SwiftUI

struct DevicesView: View {
    @StateObject var viewModel: DevicesViewModel
    @Environment(\.colorScheme) private var colorScheme

    private let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]

    var body: some View {
        ZStack {
            AppGradients.background(for: colorScheme).ignoresSafeArea()
            AppGradients.glow.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    headerSection

                    HStack(spacing: 12) {
                        SearchBar(text: $viewModel.searchText)

                        LiquidButton(icon: viewModel.isGridMode ? "list.bullet" : "square.grid.2x2", title: nil, isCircular: true) {
                            withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                                viewModel.isGridMode.toggle()
                            }
                        }
                        .frame(width: 56)
                    }

                    filterSection

                    if let errorMessage = viewModel.errorMessage {
                        LiquidCard {
                            Text(errorMessage)
                                .foregroundStyle(AppColors.danger)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }

                    contentSection
                }
                .padding(20)
                .padding(.bottom, 24)
            }
        }
        .task {
            viewModel.load()
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    private var headerSection: some View {
        LiquidCard(padding: 20) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Thiết bị trong LAN")
                            .font(AppTypography.hero)
                        Text("Dò TV trong cùng Wi‑Fi và ưu tiên thiết bị có thể điều khiển trực tiếp")
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Button {
                        Task { await viewModel.refresh() }
                    } label: {
                        Label(viewModel.isLoading ? "Đang quét" : "Quét lại", systemImage: "arrow.clockwise")
                            .font(.subheadline.weight(.semibold))
                    }
                    .disabled(viewModel.isLoading)
                }

                HStack(spacing: 10) {
                    summaryChip(icon: "tv.badge.wifi", text: "\(viewModel.devices.count) TV")
                    summaryChip(icon: "dot.radiowaves.left.and.right", text: "\(viewModel.devices.filter { $0.isConnectable }.count) hỗ trợ")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var filterSection: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                filterChip(title: "Tất cả", isActive: viewModel.selectedFilter == .all) {
                    viewModel.selectedFilter = .all
                }
                filterChip(title: "Trực tuyến", isActive: viewModel.selectedFilter == .sameNetwork) {
                    viewModel.selectedFilter = .sameNetwork
                }
                filterChip(title: "Đã lưu", isActive: viewModel.selectedFilter == .saved) {
                    viewModel.selectedFilter = .saved
                }
                filterChip(title: "Gần đây", isActive: viewModel.selectedFilter == .recent) {
                    viewModel.selectedFilter = .recent
                }
            }
        }
    }

    @ViewBuilder
    private var contentSection: some View {
        if viewModel.isLoading && viewModel.devices.isEmpty {
            LiquidCard {
                ProgressView("Đang tìm TV trong mạng...")
                    .frame(maxWidth: .infinity)
            }
        } else if viewModel.filteredDevices.isEmpty {
            EmptyStateView(
                title: "Không thấy thiết bị phù hợp",
                subtitle: "Hãy kiểm tra TV và điện thoại đang cùng mạng Wi‑Fi, sau đó quét lại."
            )
            .frame(maxWidth: .infinity)
            .padding(.top, 24)
        } else if viewModel.isGridMode {
            LazyVGrid(columns: columns, spacing: 14) {
                ForEach(viewModel.filteredDevices) { device in
                    DeviceGridItemView(device: device)
                        .transition(.scale.combined(with: .opacity))
                }
            }
        } else {
            LazyVStack(spacing: 12) {
                ForEach(viewModel.filteredDevices) { device in
                    DeviceListRow(device: device)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
    }

    private func filterChip(title: String, isActive: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(isActive ? AppGradients.action : LinearGradient(colors: [Color.white.opacity(0.5), Color.white.opacity(0.2)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .foregroundStyle(isActive ? .white : .primary)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func summaryChip(icon: String, text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
            Text(text)
        }
        .font(.caption.weight(.semibold))
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.16))
        .clipShape(Capsule())
    }
}
