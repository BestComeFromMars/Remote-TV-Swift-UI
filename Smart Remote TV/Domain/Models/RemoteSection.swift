//
//  RemoteSection.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 12/4/26.
//

import Foundation

enum RemoteSection: String, CaseIterable, Identifiable {
    case home = "Home"
    case control = "Control"
    case devices = "Devices"
    case profile = "Profile"

    var id: String { rawValue }
}
