//
//  RemoteNumberPadView.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 12/4/26.
//

import SwiftUI

struct RemoteNumberPadView: View {
    let action: (TVCommand) -> Void

    private let rows: [[(String, TVCommand)]] = [
        [("1", .number1), ("2", .number2), ("3", .number3)],
        [("4", .number4), ("5", .number5), ("6", .number6)],
        [("7", .number7), ("8", .number8), ("9", .number9)],
        [("+", .volumeUp), ("0", .number0), ("CH", .channelUp)]
    ]

    var body: some View {
        VStack(spacing: 12) {
            ForEach(0..<rows.count, id: \.self) { rowIndex in
                HStack(spacing: 12) {
                    ForEach(0..<rows[rowIndex].count, id: \.self) { columnIndex in
                        let item = rows[rowIndex][columnIndex]
                        Button(item.0) { action(item.1) }
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .background(.thinMaterial)
                            .clipShape(Circle())
                    }
                }
            }
        }
    }
}
