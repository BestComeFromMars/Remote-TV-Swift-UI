//
//  TVBrand.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 13/4/26.
//

import Foundation

enum TVBrand: String, Codable, CaseIterable, Identifiable {
    case samsung
    case lg
    case sony
    case tcl
    case androidTV
    case roku
    case fireTV
    case googleTV
    case unknown

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .samsung: return "Samsung"
        case .lg: return "LG"
        case .sony: return "Sony"
        case .tcl: return "TCL"
        case .androidTV: return "Android TV"
        case .roku: return "Roku"
        case .fireTV: return "Fire TV"
        case .googleTV: return "Google TV"
        case .unknown: return "Unknown"
        }
    }

    var suggestedRemoteType: RemoteType {
        switch self {
        case .samsung, .lg, .sony:
            return .smart
        case .tcl, .androidTV, .googleTV:
            return .full
        case .roku, .fireTV:
            return .basic
        case .unknown:
            return .basic
        }
    }
}
