import SwiftUI

struct RegisterView: View {
    @StateObject var viewModel: RegisterViewModel

    var body: some View {
        ZStack {
            AppGradients.hero
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 20) {
                    Text("Create account")
                        .font(AppTypography.hero)

                    LiquidCard {
                        VStack(spacing: 16) {
                            FormTextField(title: "Tài khoản", text: $viewModel.username)

                            FormTextField(
                                title: "Mật khẩu",
                                text: $viewModel.password,
                                isSecure: true
                            )

                            FormTextField(
                                title: "Xác nhận mật khẩu",
                                text: $viewModel.confirmPassword,
                                isSecure: true
                            )

                            if let errorMessage = viewModel.errorMessage {
                                Text(errorMessage)
                                    .font(.caption)
                                    .foregroundStyle(.red)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }

                            if let successMessage = viewModel.successMessage {
                                Text(successMessage)
                                    .font(.caption)
                                    .foregroundStyle(.green)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }

                            Button("Đăng ký") {
                                viewModel.signUp()
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(AppGradients.action)
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

                            Button("Đã có tài khoản? Đăng nhập") {
                                viewModel.goToSignIn()
                            }
                            .foregroundStyle(.white.opacity(0.9))
                        }
                    }
                }
                .padding()
            }
        }
    }
}
