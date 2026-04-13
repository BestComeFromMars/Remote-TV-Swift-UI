//
//  WelcomeView.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 13/4/26.
//

import SwiftUI

struct WelcomeView: View {
    @StateObject var viewModel: WelcomeViewModel

    var body: some View {
        ZStack {
            AppGradients.hero.ignoresSafeArea()

            VStack(spacing: 24) {
                Spacer()

                Circle()
                    .fill(Color.white.opacity(0.14))
                    .frame(width: 96, height: 96)
                    .overlay {
                        Image(systemName: "tv.fill")
                            .font(.system(size: 34, weight: .bold))
                            .foregroundStyle(.white)
                    }

                Text("Smart Remote TV")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)

                Text("Control your smart TV smoothly and beautifully")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.82))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)

                Spacer()

                VStack(spacing: 12) {
                    Button("Sign In") {
                        viewModel.goToSignIn()
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.white)
                    .foregroundStyle(AppColors.primary)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

                    Button("Sign Up") {
                        viewModel.goToSignUp()
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.white.opacity(0.12))
                    .foregroundStyle(.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(Color.white.opacity(0.22), lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 28)
            }
        }
    }
}
