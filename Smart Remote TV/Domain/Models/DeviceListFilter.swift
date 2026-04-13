//
//  DeviceListFilter.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 13/4/26.
//

import Foundation

enum DeviceListFilter: String, CaseIterable, Identifiable {
    case recent
    case saved
    case nearby
    case sameNetwork
    case brand
    case connectedRecently
    case all

    var id: String { rawValue }

    var title: String {
        switch self {
        case .recent: return "Recent"
        case .saved: return "Saved"
        case .nearby: return "Nearby"
        case .sameNetwork: return "Same Network"
        case .brand: return "Brand"
        case .connectedRecently: return "Connected Recently"
        case .all: return "All"
        }
    }
}
