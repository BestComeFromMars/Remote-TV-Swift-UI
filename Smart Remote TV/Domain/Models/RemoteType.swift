//
//  RemoteType.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 13/4/26.
//

import Foundation

enum RemoteType: String, Codable, CaseIterable, Identifiable {
    case basic
    case smart
    case full

    var id: String { rawValue }

    var title: String {
        switch self {
        case .basic: return "Basic"
        case .smart: return "Smart"
        case .full: return "Full"
        }
    }
}
