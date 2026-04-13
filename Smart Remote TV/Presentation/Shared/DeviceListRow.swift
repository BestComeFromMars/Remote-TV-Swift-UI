//
//  DeviceListRow.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 12/4/26.
//

import SwiftUI

struct DeviceListRow: View {
    let device: TVDevice

    var body: some View {
        DeviceCardView(device: device)
    }
}
