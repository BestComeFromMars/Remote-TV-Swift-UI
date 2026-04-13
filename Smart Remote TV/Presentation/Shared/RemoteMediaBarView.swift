//
//  RemoteMediaBarView.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 12/4/26.
//

import SwiftUI

struct RemoteMediaBarView: View {
    let action: (TVCommand) -> Void

    var body: some View {
        HStack(spacing: 14) {
            LiquidButton(icon: "backward.fill", title: nil) { action(.previous) }
            LiquidButton(icon: "playpause.fill", title: nil) { action(.playPause) }
            LiquidButton(icon: "forward.fill", title: nil) { action(.next) }
        }
    }
}
