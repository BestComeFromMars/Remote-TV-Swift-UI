import SwiftUI

struct ProfileView: View {
    @StateObject var viewModel: ProfileViewModel
    @EnvironmentObject private var themeManager: ThemeManager
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            AppGradients.background(for: colorScheme).ignoresSafeArea()
            AppGradients.glow.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    HStack {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Cá nhân")
                                .font(AppTypography.hero)
                            Text("Giao diện, lịch sử kết nối và ghi chú cấu hình LAN")
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    }

                    AdvancedInfoSection(session: viewModel.currentSession)

                    LiquidCard {
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Giao diện")
                                .font(AppTypography.title)

                            Picker("Theme", selection: $themeManager.mode) {
                                ForEach(ThemeMode.allCases) { mode in
                                    Text(mode.rawValue.capitalized).tag(mode)
                                }
                            }
                            .pickerStyle(.segmented)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    LiquidCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Lưu ý kết nối")
                                .font(AppTypography.title)

                            noteRow("Tất cả TV và iPhone/iPad phải cùng mạng Wi‑Fi.")
                            noteRow("Samsung và LG có thể yêu cầu xác nhận ghép nối trên TV khi kết nối lần đầu.")
                            noteRow("Roku điều khiển trực tiếp qua cổng 8060, thường không cần ghép nối.")
                            noteRow("Có thể giữ nhiều TV đang kết nối và đổi nhanh trong tab Điều khiển.")
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    LiquidCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Lịch sử kết nối")
                                .font(AppTypography.title)

                            if viewModel.history.isEmpty {
                                Text("Chưa có lịch sử kết nối")
                                    .foregroundStyle(.secondary)
                            } else {
                                ForEach(viewModel.history.prefix(6)) { item in
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(item.deviceName)
                                            .font(.subheadline.weight(.semibold))

                                        Text(item.timestamp.formatted(date: .abbreviated, time: .shortened))
                                            .font(.caption)
                                            .foregroundStyle(.secondary)

                                        Text(item.wasSuccessful ? "Thành công" : "Thất bại")
                                            .font(.caption)
                                            .foregroundStyle(item.wasSuccessful ? AppColors.success : AppColors.danger)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.vertical, 4)
                                }
                            }
                        }
                    }

                    LiquidCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Tác vụ nhanh")
                                .font(AppTypography.title)

                            HStack(spacing: 12) {
                                LiquidButton(icon: "trash", title: "Xóa lịch sử") {
                                    viewModel.clearHistory()
                                }

                                LiquidButton(icon: "arrow.backward.circle.fill", title: "Đăng xuất", dark: true) {
                                    viewModel.logout()
                                }
                            }
                        }
                    }
                }
                .padding(20)
                .padding(.bottom, 24)
            }
        }
        .preferredColorScheme(themeManager.colorScheme)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func noteRow(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Circle()
                .fill(AppColors.cyan)
                .frame(width: 8, height: 8)
                .padding(.top, 6)

            Text(text)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
