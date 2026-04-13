//
//  WelcomeViewModel.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 13/4/26.
//

import Foundation
internal import Combine

@MainActor
final class WelcomeViewModel: ObservableObject {
    private let onSignIn: () -> Void
    private let onSignUp: () -> Void

    init(
        onSignIn: @escaping () -> Void,
        onSignUp: @escaping () -> Void
    ) {
        self.onSignIn = onSignIn
        self.onSignUp = onSignUp
    }

    func goToSignIn() {
        onSignIn()
    }

    func goToSignUp() {
        onSignUp()
    }
}
