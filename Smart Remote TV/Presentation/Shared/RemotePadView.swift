//
//  RemotePadView.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 12/4/26.
//

import SwiftUI

struct RemotePadView: View {
    let action: (TVCommand) -> Void
    
    var body: some View {
        VStack(spacing: 12) {
            Button { action(.up) } label: {
                Image(systemName: "chevron.up")
                    .font(.title2)
                    .frame(width: 56, height: 56)
            }
            HStack(spacing: 30) {
                Button { action(.left) } label: {
                    Image(systemName: "chevron.left")
                        .font(.title2)
                        .frame(width: 56, height: 56)
                }
                Button { action(.ok) } label: {
                    Circle()
                        .fill(.thinMaterial)
                        .frame(width: 96, height: 96)
                        .overlay(Text("OK").font(.headline))
                }
                Button { action(.right) } label: {
                    Image(systemName: "chevron.right")
                        .font(.title2)
                        .frame(width: 56, height: 56)
                }
            }
            Button { action(.down) } label: {
                Image(systemName: "chevron.down")
                    .font(.title2)
                    .frame(width: 56, height: 56)
            }
        }
    }
}
