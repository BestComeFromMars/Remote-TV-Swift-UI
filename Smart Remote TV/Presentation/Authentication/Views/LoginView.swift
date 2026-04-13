import SwiftUI

struct LoginView: View {
    @StateObject var viewModel: LoginViewModel

    var body: some View {
        ZStack {
            AppGradients.hero
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 20) {
                    Spacer(minLength: 20)

                    Text("Remote Control")
                        .font(AppTypography.hero)

                    Text("Đăng nhập để tiếp tục")
                        .foregroundStyle(.secondary)

                    LiquidCard {
                        VStack(spacing: 16) {
                            FormTextField(title: "Tài khoản", text: $viewModel.username)

                            FormTextField(
                                title: "Mật khẩu",
                                text: $viewModel.password,
                                isSecure: true
                            )

                            if let errorMessage = viewModel.errorMessage {
                                Text(errorMessage)
                                    .font(.caption)
                                    .foregroundStyle(.red)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }

                            Button("Đăng nhập") {
                                viewModel.signIn()
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(AppGradients.action)
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

                            Button("Tạo tài khoản") {
                                viewModel.goToSignUp()
                            }
                            .foregroundStyle(AppColors.primary)
                        }
                    }
                }
                .padding()
            }
        }
    }
}
