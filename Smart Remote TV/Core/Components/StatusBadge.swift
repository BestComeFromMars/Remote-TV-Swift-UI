//
//  StatusBadge.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 12/4/26.
//

import SwiftUI

struct StatusBadge: View {
    let text: String

    var body: some View {
        Text(text)
            .font(AppTypography.caption)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(Color.green.opacity(0.16))
            .clipShape(Capsule())
    }
}
